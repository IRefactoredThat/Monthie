import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_draft.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/repetition_rule.dart';

void main() {
  final start = DateTime(2026, 7, 1, 9);
  final end = DateTime(2026, 7, 2, 10);

  late EventDraft draft;

  EventDraft draftIn(String timeZoneId) =>
      EventDraft(start: start, end: end, timeZoneId: timeZoneId)
        ..title = 'Trip';

  setUp(() => draft = draftIn('Europe/Berlin'));

  test('event has the trimmed texts of the draft', () {
    draft
      ..title = ' Trip '
      ..location = ' Berlin '
      ..description = ' By train\n';

    final ValidDraft(:event) = draft.toEvent() as ValidDraft;
    expect(event.title, 'Trip');
    expect(event.location, 'Berlin');
    expect(event.description, 'By train');
  });

  test('draft with a time becomes a timed event', () {
    final period = (draft.toEvent() as ValidDraft).event.period;
    expect(period, isA<TimedPeriod>());
    expect(period.start, start);
    expect(period.end, end);
  });

  test('draft without a time becomes an all-day event', () {
    draft.setAllDay(true);
    final period = (draft.toEvent() as ValidDraft).event.period;
    expect(
      period,
      AllDayPeriod(firstDay: DateTime(2026, 7), lastDay: DateTime(2026, 7, 2)),
    );
  });

  for (final period in [
    TimedPeriod(start: start, end: end, timeZoneId: 'Europe/Berlin'),
    AllDayPeriod(firstDay: start, lastDay: end),
  ]) {
    test('unchanged draft of an event keeps its ${period.runtimeType}', () {
      final original = CalendarEvent(
        title: 'Trip',
        location: 'Berlin',
        description: 'By train',
        period: period,
      );
      final draft = EventDraft.fromEvent(original, 'Europe/Berlin');

      final ValidDraft(:event) = draft.toEvent() as ValidDraft;
      expect(event.uid, original.uid);
      expect(event.title, 'Trip');
      expect(event.location, 'Berlin');
      expect(event.description, 'By train');
      expect(event.typeId, original.typeId);
      expect(event.period, period);
    });
  }

  test('all-day draft leaves out the day that starts at its end', () {
    draft
      ..end = DateTime(2026, 7, 3)
      ..setAllDay(true);

    expect(
      (draft.toEvent() as ValidDraft).event.period,
      AllDayPeriod(firstDay: DateTime(2026, 7), lastDay: DateTime(2026, 7, 2)),
    );
  });

  test('last day picked for an all-day draft is part of the event', () {
    draft
      ..end = DateTime(2026, 7, 2)
      ..setAllDay(true)
      ..end = DateTime(2026, 7, 3);

    expect(
      (draft.toEvent() as ValidDraft).event.period,
      AllDayPeriod(firstDay: DateTime(2026, 7), lastDay: DateTime(2026, 7, 3)),
    );
  });

  test('end at midnight is kept when all day is turned on and off', () {
    draft
      ..end = DateTime(2026, 7, 3)
      ..setAllDay(true)
      ..setAllDay(false);

    expect(draft.end, DateTime(2026, 7, 3));
  });

  test('all-day event has a length once it gets a time', () {
    final event = CalendarEvent(
      title: 'Trip',
      period: AllDayPeriod(firstDay: start, lastDay: start),
    );
    final draft = EventDraft.fromEvent(event, 'UTC')..setAllDay(false);

    expect(draft.start, DateTime(2026, 7, 1, 9));
    expect(draft.end, DateTime(2026, 7, 1, 10));
  });

  Matcher isInvalid(DraftError error) =>
      isA<InvalidDraft>().having((draft) => draft.error, 'error', error);

  final changes = <String, void Function(EventDraft)>{
    'title': (draft) => draft.title = 'Dinner',
    'start': (draft) => draft.moveStart(DateTime(2026, 7, 3)),
    'end': (draft) => draft.end = DateTime(2026, 7, 4),
    'all day': (draft) => draft.setAllDay(true),
    'location': (draft) => draft.location = 'Berlin',
    'description': (draft) => draft.description = 'By train',
    'type': (draft) => draft.typeId = 42,
    'repetition': (draft) =>
        draft.repetition = RepetitionRule.from(.day, start),
  };
  for (final MapEntry(key: name, value: change) in changes.entries) {
    test('draft has changes once its $name differs', () {
      final draft = EventDraft.fromEvent(
        CalendarEvent(
          title: 'Trip',
          period: TimedPeriod(
            start: start,
            end: end,
            timeZoneId: 'Europe/Berlin',
          ),
        ),
        'Europe/Berlin',
      );
      expect(draft.hasChanges, isFalse);

      change(draft);
      expect(draft.hasChanges, isTrue);
    });
  }

  test('repetition moves with the start', () {
    draft
      ..repetition = RepetitionRule.from(.week, start)
      ..moveStart(DateTime(2026, 7, 3));

    expect(draft.repetition.toString(), 'FREQ=WEEKLY;BYDAY=FR');
  });

  test('draft with a blank title is not an event', () {
    draft.title = '  ';

    expect(draft.toEvent(), isInvalid(.missingTitle));
  });

  test('draft that ends before it starts is not an event', () {
    draft.end = start.subtract(const Duration(minutes: 1));

    expect(draft.toEvent(), isInvalid(.endsBeforeStart));
  });

  test('all-day draft ignores the times', () {
    draft
      ..setAllDay(true)
      ..end = DateTime(2026, 7, 1, 8);

    expect(draft.toEvent(), isA<ValidDraft>());
  });

  test('moving the start keeps the length', () {
    draft.moveStart(DateTime(2026, 7, 10, 14));

    expect(draft.start, DateTime(2026, 7, 10, 14));
    expect(draft.end, DateTime(2026, 7, 11, 15));
  });

  // Every day of a year, to include those on which the clocks change in the
  // time zone the tests run in.
  final daysOf2026 = [for (var i = 1; i <= 365; i++) DateTime(2026, 1, i)];

  test('moving the start keeps the number of whole days', () {
    for (final day in daysOf2026) {
      final draft =
          EventDraft(
              start: DateTime(2026, 7),
              end: DateTime(2026, 7, 2),
              timeZoneId: 'Europe/Berlin',
            )
            ..title = 'Holiday'
            ..setAllDay(true)
            ..moveStart(day);

      expect(
        (draft.toEvent() as ValidDraft).event.period,
        AllDayPeriod(firstDay: day, lastDay: day),
      );
    }
  });

  test('moving the start keeps the time an event ends at', () {
    for (final day in daysOf2026) {
      final draft = EventDraft(
        start: DateTime(2026, 7, 1, 22),
        end: DateTime(2026, 7, 2, 8, 30),
        timeZoneId: 'Europe/Berlin',
      )..moveStart(DateTime(day.year, day.month, day.day, 21));

      expect(draft.end, DateTime(day.year, day.month, day.day + 1, 7, 30));
    }
  });

  test('moving the start keeps an end that was before it', () {
    draft
      ..end = DateTime(2026, 7, 1, 8)
      ..moveStart(DateTime(2026, 7, 1, 7));

    expect(draft.end, DateTime(2026, 7, 1, 8));
  });

  for (final timeZoneId in [
    'UTC',
    'Europe/Berlin',
    'America/Argentina/Buenos_Aires',
    'Asia/Kolkata',
    'Pacific/Auckland',
  ]) {
    test('timed event is planned in $timeZoneId', () {
      final event = (draftIn(timeZoneId).toEvent() as ValidDraft).event;

      expect(
        event.period,
        TimedPeriod(start: start, end: end, timeZoneId: timeZoneId),
      );
    });
  }

  group('reminders', () {
    test('of a new event are only a default until they change', () {
      EventDraft draftWith(List<int> reminders) => EventDraft(
        start: start,
        end: end,
        timeZoneId: 'UTC',
        reminders: reminders,
      )..setAllDay(true);

      final withDefault = draftWith([60]);
      expect(withDefault.reminders, [-540]);
      expect((withDefault..setAllDay(false)).reminders, [60]);

      final withOther = draftWith([10]);
      expect(withOther.reminders, [-540]);
      expect((withOther..setAllDay(true)).reminders, [-540]);
    });

    test('of a saved event are adapted, also if they are the default', () {
      final event = CalendarEvent(
        title: 'Trip',
        period: AllDayPeriod(firstDay: start, lastDay: end),
        reminders: const [-540, 900],
      );
      final draft = EventDraft.fromEvent(event, 'UTC');
      expect(draft.reminders, event.reminders);

      draft.setAllDay(false);
      expect(draft.reminders, [0, Duration.minutesPerDay]);
    });

    test('only change with the start, the repetition or the times', () {
      EventDraft edited(void Function(EventDraft) edit) {
        final draft = EventDraft(
          start: start,
          end: end,
          timeZoneId: 'UTC',
          reminders: [60, 10],
        );
        edit(draft);
        return draft;
      }

      for (final edit in <void Function(EventDraft)>[
        (draft) => draft.title = 'Run',
        (draft) => draft.end = end.add(const Duration(hours: 1)),
        (draft) => draft.reminders = [10, 60],
      ]) {
        expect(edited(edit).hasNewReminders, isFalse);
      }
      expect(edited((draft) => draft.reminders = [10, 60]).hasChanges, isFalse);
      for (final edit in <void Function(EventDraft)>[
        (draft) => draft.reminders = [10],
        (draft) => draft.moveStart(start.subtract(const Duration(hours: 1))),
        (draft) => draft.repetition = const RepetitionRule(unit: .day),
      ]) {
        expect(edited(edit).hasNewReminders, isTrue);
        expect(edited(edit).hasChanges, isTrue);
      }
    });
  });
}
