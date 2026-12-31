import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/calendar/events_by_day.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_draft.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/repetition_rule.dart';
import 'package:monthie/events/series_editor.dart';

void main() {
  DateTime december(int day, [int hour = 0]) => DateTime(2026, 12, day, hour);

  final start = december(1, 9);

  TimedPeriod timed(DateTime start, DateTime end) =>
      TimedPeriod(start: start, end: end, timeZoneId: 'Europe/Berlin');

  CalendarEvent createTask({
    String rule = '',
    DateTime? due,
    bool isCompleted = false,
    List<DateTime> completedDays = const [],
  }) => CalendarEvent(
    title: 'Shopping',
    isTask: true,
    hasDueDate: due != null,
    period: timed(start, due ?? start),
    repetition: RepetitionRule.tryParse(rule),
    isCompleted: isCompleted,
    completedDays: completedDays,
  );

  /// Opens the occurrence of a day in December.
  SeriesEditor edit(CalendarEvent task, [int day = 1]) => SeriesEditor(
    series: task,
    draft: EventDraft.fromEvent(
      task.copyWith(period: task.period.moveTo(december(day))),
      'Europe/Berlin',
    ),
  );

  List<CalendarEvent> save(SeriesEditor editor, [SeriesScope scope = .all]) =>
      editor.createChange((editor.draft.toEvent() as ValidDraft).event, scope);

  List<bool> completions(CalendarEvent task) => [
    for (final occurrence in task.getOccurrences(
      firstDay: DateTime(2026, 11),
      lastDay: DateTime(2027, 1, 31),
    ))
      occurrence.isCompleted,
  ];

  test('completion of an occurrence does not change the others', () {
    final task = createTask(rule: 'FREQ=DAILY;COUNT=3');
    final completed = task
        .withCompletion(december(2), isCompleted: true)
        .withCompletion(december(2), isCompleted: true);

    expect(completions(completed), [false, true, false]);
    expect(
      completed.withCompletion(december(2), isCompleted: false).completedDays,
      isEmpty,
    );
  });

  test('task with a due date is only shown on the day it starts', () {
    final task = createTask(due: december(4, 9));
    EventsByDay arrangeFrom(int day) => EventsByDay(
      events: [task],
      firstDay: december(day),
      lastDay: december(31),
    );

    expect(arrangeFrom(1)[december(1)], hasLength(1));
    expect(arrangeFrom(1)[december(2)], isEmpty);
    expect(arrangeFrom(2)[december(2)], isEmpty);
  });

  test('due date can be added and removed', () {
    final adding = edit(createTask());
    expect(adding.draft.end, december(1, 10));
    adding.draft
      ..hasDueDate = true
      ..end = december(3, 9);
    final withDueDate = save(adding).single;
    expect(withDueDate.hasDueDate, isTrue);
    expect(withDueDate.period, timed(start, december(3, 9)));

    final removing = edit(withDueDate)..draft.hasDueDate = false;
    final without = save(removing).single;
    expect(without.hasDueDate, isFalse);
    expect(without.period, timed(start, start));
  });

  test('due date is only a change while the task has it', () {
    final draft = edit(createTask()).draft
      ..hasDueDate = true
      ..end = december(3, 9);
    expect(draft.hasChanges, isTrue);

    draft.hasDueDate = false;
    expect(draft.hasChanges, isFalse);
  });

  test('due date before the start is only a mistake while it is used', () {
    final draft = edit(createTask(due: december(2, 9))).draft
      ..end = december(1, 8);
    expect(
      draft.toEvent(),
      isA<InvalidDraft>().having(
        (draft) => draft.error,
        'error',
        DraftError.endsBeforeStart,
      ),
    );

    draft.hasDueDate = false;
    expect(draft.toEvent(), isA<ValidDraft>());
  });

  test('new all-day task late in the evening is due on the same day', () {
    final draft = EventDraft(
      title: 'Shopping',
      start: december(1, 23),
      end: december(2),
      timeZoneId: 'Europe/Berlin',
      isTask: true,
      isAllDay: true,
    );
    expect(draft.hasChanges, isFalse);

    draft.hasDueDate = true;
    expect(
      (draft.toEvent() as ValidDraft).event.period,
      AllDayPeriod(firstDay: december(1), lastDay: december(1)),
    );
  });

  test('completion stays when the task is renamed or moved', () {
    final task = createTask(isCompleted: true);
    final renamed = edit(task)..draft.title = 'Groceries';
    final moved = edit(task)..draft.moveStart(december(5, 9));

    for (final editor in [renamed, moved]) {
      final change = save(editor).single;
      expect(change.isTask, isTrue);
      expect(change.isCompleted, isTrue);
    }
  });

  test('completion stays on its day when the task starts to repeat', () {
    final repeating = edit(createTask(isCompleted: true))
      ..draft.repetition = RepetitionRule.tryParse('FREQ=DAILY;COUNT=3');
    final series = save(repeating).single;
    expect(completions(series), [true, false, false]);

    final single = save(edit(series)..draft.repetition = null).single;
    expect(single.isCompleted, isTrue);
    expect(single.completedDays, isEmpty);
  });

  test('completion moves with the series', () {
    final editor = edit(
      createTask(rule: 'FREQ=DAILY;COUNT=3', completedDays: [december(2)]),
    )..draft.moveStart(december(4, 9));
    final moved = save(editor).single;

    expect(moved.completedDays, [december(5)]);
    expect(completions(moved), [false, true, false]);
  });

  test('changed and split occurrences keep their completion', () {
    final editor = edit(
      createTask(
        rule: 'FREQ=DAILY;COUNT=4',
        completedDays: [december(1), december(3)],
      ),
      3,
    )..draft.title = 'Groceries';

    final [series, occurrence] = save(editor, .occurrence);
    expect(completions(series), [true, false, false]);
    expect(occurrence.isTask, isTrue);
    expect(occurrence.isCompleted, isTrue);

    final [ended, following] = save(editor, .following);
    expect(completions(ended), [true, false]);
    expect(completions(following), [true, false]);
  });
}
