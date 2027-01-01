import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_draft.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/repetition_rule.dart';
import 'package:monthie/events/series_editor.dart';

void main() {
  DateTime december(int day, [int hour = 0]) => DateTime(2026, 12, day, hour);

  CalendarEvent createSeries(
    String rule, {
    List<DateTime> excludedDays = const [],
  }) => CalendarEvent(
    title: 'Training',
    period: AllDayPeriod(firstDay: december(1), lastDay: december(1)),
    repetition: RepetitionRule.tryParse(rule),
    excludedDays: excludedDays,
  );

  /// Opens the occurrence of a day in December.
  SeriesEditor edit(CalendarEvent series, int day) => SeriesEditor(
    series: series,
    draft: EventDraft.fromEvent(
      series.copyWith(period: series.period.moveTo(december(day))),
      'UTC',
    ),
  );

  List<CalendarEvent> save(SeriesEditor editor, SeriesScope scope) =>
      editor.createChange((editor.draft.toEvent() as ValidDraft).event, scope);

  /// The days in December on which events start.
  List<int> startDays(List<CalendarEvent> events) => events
      .expand(
        (event) =>
            event.getOccurrences(firstDay: december(1), lastDay: december(31)),
      )
      .map((event) => event.period.firstDay)
      .where((day) => day.month == DateTime.december && day.year == 2026)
      .map((day) => day.day)
      .sorted((a, b) => a.compareTo(b));

  test('change of one occurrence leaves the others', () {
    final series = createSeries('FREQ=WEEKLY;BYDAY=TU');
    final editor = edit(series, 8)..draft.moveStart(december(9));
    final changes = save(editor, .occurrence);

    expect(startDays(changes), [1, 9, 15, 22, 29]);
    expect(changes.first.uid, series.uid);
    expect(changes.last.uid, isNot(series.uid));
    expect(changes.last.seriesUid, series.uid);
    expect(changes.last.repetition, isNull);
  });

  test('change of following occurrences splits the series', () {
    final series = createSeries('FREQ=WEEKLY;COUNT=5;BYDAY=TU');
    final editor = edit(series, 15)..draft.moveStart(december(17));
    final changes = save(editor, .following);

    expect(startDays(changes), [1, 8, 17, 24, 31]);
    expect(changes.last.uid, isNot(series.uid));
    expect(changes.last.repetition?.count, 3);
  });

  test('change of all occurrences moves the first and excluded ones too', () {
    final series = createSeries(
      'FREQ=WEEKLY;BYDAY=TU',
      excludedDays: [december(22)],
    );
    final editor = edit(series, 15)..draft.moveStart(december(16));
    final changes = save(editor, .all);

    expect(changes.single.uid, series.uid);
    expect(startDays(changes), [2, 9, 16, 30]);
  });

  test('change of the title keeps when the series takes place', () {
    final series = createSeries(
      'FREQ=WEEKLY;BYDAY=TU,FR',
      excludedDays: [december(4)],
    );
    final editor = edit(series, 15)..draft.title = 'Run';
    final change = save(editor, .all).single;

    expect(change.title, 'Run');
    expect(change.period, series.period);
    expect(change.repetition, series.repetition);
    expect(change.excludedDays, series.excludedDays);
  });

  test('changed number of times is for the edited occurrences', () {
    final editor = edit(createSeries('FREQ=WEEKLY;COUNT=5;BYDAY=TU'), 15);
    editor.draft.repetition = editor.draft.repetition?.withEnd(count: 2);

    expect(startDays(save(editor, .following)), [1, 8, 15, 22]);
  });

  test('event starts on the first day of a new rule', () {
    final editor = edit(createSeries(''), 1);
    editor.draft.repetition = RepetitionRule.tryParse(
      'FREQ=WEEKLY;BYDAY=MO,FR',
    );

    expect(startDays(save(editor, .all)), [4, 7, 11, 14, 18, 21, 25, 28]);
  });

  test('series without its rule only takes place once', () {
    final series = createSeries(
      'FREQ=WEEKLY;BYDAY=TU',
      excludedDays: [december(8)],
    );
    final editor = edit(series, 15)..draft.repetition = null;
    final change = save(editor, .all).single;

    expect(startDays([change]), [1]);
    expect(change.excludedDays, isEmpty);
  });

  test('changed occurrence that is edited again stays part of its series', () {
    final occurrence = CalendarEvent(
      title: 'Training',
      period: AllDayPeriod(firstDay: december(9), lastDay: december(9)),
      seriesUid: 'series',
    );
    final moved = edit(occurrence, 9)..draft.moveStart(december(10));
    expect(save(moved, .all).single.seriesUid, 'series');

    final repeating = edit(occurrence, 9)
      ..draft.repetition = RepetitionRule.from(.day, december(9));
    expect(save(repeating, .all).single.seriesUid, isNull);
  });

  test('deleted occurrences are gone', () {
    final editor = edit(createSeries('FREQ=WEEKLY;BYDAY=TU'), 15);

    expect(startDays([editor.createWithoutOccurrence()]), [1, 8, 22, 29]);
    expect(startDays([editor.createEnded()]), [1, 8]);
  });

  test('excluded days stay with their part of the series', () {
    final series = createSeries(
      'FREQ=WEEKLY;BYDAY=TU',
      excludedDays: [december(8), december(22)],
    );
    final editor = edit(series, 15)..draft.title = 'Run';
    final [ended, following] = save(editor, .following);

    expect(ended.excludedDays, [december(8)]);
    expect(following.excludedDays, [december(22)]);
  });

  test('only fitting scopes are offered', () {
    final series = createSeries('FREQ=WEEKLY;BYDAY=TU');
    final editor = edit(series, 15);
    expect(editor.changeScopes, SeriesScope.values);
    expect(editor.deletionScopes, SeriesScope.values);

    editor.draft.repetition = null;
    expect(editor.changeScopes, [SeriesScope.following, SeriesScope.all]);

    final first = edit(series, 1);
    expect(first.deletionScopes, [SeriesScope.occurrence, SeriesScope.all]);
    first.draft.repetition = null;
    expect(first.changeScopes, [SeriesScope.all]);

    expect(edit(createSeries(''), 1).changeScopes, [SeriesScope.all]);
  });

  // Whatever the time zone of the tests is, one of these is on another day.
  for (final timeZoneId in ['Pacific/Kiritimati', 'Pacific/Pago_Pago']) {
    for (final hour in [0, 12, 23]) {
      test('days of a series planned in $timeZoneId stay at $hour:00', () {
        final period = TimedPeriod(
          start: december(1, hour),
          end: december(1, hour + 1),
          timeZoneId: timeZoneId,
        );
        final series = CalendarEvent(
          title: 'Call',
          period: period,
          repetition: RepetitionRule.from(.week, period.plannedDay),
        );
        final occurrence = series
            .getOccurrences(firstDay: december(15), lastDay: december(15))
            .singleWhere((event) => event.period.firstDay == december(15));
        final editor = SeriesEditor(
          series: series,
          draft: EventDraft.fromEvent(occurrence, timeZoneId),
        );

        // The user sees the days of their own time zone.
        final repetition = editor.draft.repetition!;
        expect(repetition.weekdays.single.weekday, DateTime.tuesday);

        editor.draft.repetition = repetition.copyWith(interval: 2);
        final change = save(editor, .all).single;
        expect(change.period, period);
        expect(change.repetition, series.repetition!.copyWith(interval: 2));
        expect(startDays([change]), [1, 15, 29]);
      });
    }
  }

  test('days between two dates ignore daylight saving', () {
    expect(DateTime(2026, 3, 1, 23).daysUntil(DateTime(2026, 4)), 31);
  });

  for (final scope in SeriesScope.values) {
    test('reminders are changed for $scope', () {
      final series = createSeries('FREQ=WEEKLY;BYDAY=TU')
          .copyWith(reminders: [60]);
      final editor = edit(series, 8)..draft.reminders = [10];
      final changes = save(editor, scope);
      expect(changes.last.reminders, [10]);
      if (scope != .all) expect(changes.first.reminders, [60]);

      final moved = edit(series, 8)
        ..draft.reminders = [10]
        ..draft.moveStart(december(9));
      expect(save(moved, scope).last.reminders, [10]);
    });
  }
}
