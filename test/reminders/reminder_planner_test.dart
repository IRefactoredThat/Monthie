import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/repetition_rule.dart';
import 'package:monthie/reminders/reminder_planner.dart';
import 'package:monthie/reminders/reminder_times.dart';

void main() {
  const minutesPerDay = Duration.minutesPerDay;
  final now = DateTime(2026, 12, 23, 10).toUtc();

  DateTime later(int minutes) => now.add(Duration(minutes: minutes));

  CalendarEvent createTimed(
    int minutesFromNow,
    List<int> reminders, {
    String rule = '',
  }) => CalendarEvent(
    title: 'Event',
    period: TimedPeriod(
      start: later(minutesFromNow),
      end: later(minutesFromNow + 60),
      timeZoneId: 'UTC',
    ),
    repetition: RepetitionRule.tryParse(rule),
    reminders: reminders,
  );

  List<DateTime> duesOf(CalendarEvent event, {required int untilMinutes}) => [
    for (final reminder in ReminderPlanner.getReminders(
      [event],
      after: now,
      until: later(untilMinutes),
    ))
      reminder.dueUtc,
  ];

  for (final (minutesFromNow, reminders, expected) in [
    (90, [60, 10], 30),
    (20, [60, 10], 10),
    (20, [60], null),
    (20, <int>[], null),
  ]) {
    test('first of $reminders is after $expected minutes '
        'for an event in $minutesFromNow', () {
      expect(
        ReminderPlanner.getFirstReminder(
          createTimed(minutesFromNow, reminders),
          now,
        ),
        expected == null ? null : later(expected),
      );
    });
  }

  test('first reminder of a repeating event can be of a later occurrence', () {
    expect(
      ReminderPlanner.getFirstReminder(
        createTimed(20, [60], rule: 'FREQ=DAILY'),
        now,
      ),
      later(minutesPerDay + 20 - 60),
    );
    expect(
      ReminderPlanner.getFirstReminder(
        createTimed(minutesPerDay, [
          10,
          2 * minutesPerDay - 5,
        ], rule: 'FREQ=DAILY'),
        now,
      ),
      later(5),
    );
  });

  test('range excludes its start and includes its end', () {
    final event = createTimed(60, [0, 30, 60]);

    expect(duesOf(event, untilMinutes: 60), [later(60), later(30)]);
    expect(duesOf(event, untilMinutes: 59), [later(30)]);
  });

  test('all-day event reminds at a time of the clock', () {
    // The clocks change in many time zones on some of these days.
    for (final firstDay in [
      DateTime(2026, 12, 25),
      DateTime(2027, 3, 14),
      DateTime(2027, 3, 28),
      DateTime(2027, 10, 31),
    ]) {
      final event = CalendarEvent(
        title: 'Holiday',
        period: AllDayPeriod(firstDay: firstDay, lastDay: firstDay),
        reminders: [
          ReminderTimes.createAllDay(1),
          ReminderTimes.createAllDay(0),
        ],
      );

      expect(
        ReminderPlanner.getReminders(
          [event],
          after: now,
          until: later(400 * minutesPerDay),
        ).map((reminder) => reminder.dueUtc.toLocal()),
        [
          DateTime(firstDay.year, firstDay.month, firstDay.day - 1, 9),
          DateTime(firstDay.year, firstDay.month, firstDay.day, 9),
        ],
      );
    }
  });

  test('each occurrence of a repeating event reminds', () {
    final event = createTimed(-7 * minutesPerDay, [
      7 * minutesPerDay,
    ], rule: 'FREQ=WEEKLY;BYDAY=WE');

    expect(duesOf(event, untilMinutes: 14 * minutesPerDay), [
      later(7 * minutesPerDay),
      later(14 * minutesPerDay),
    ]);
  });

  test('completed tasks do not remind', () {
    final task = createTimed(60, [10], rule: 'FREQ=DAILY;COUNT=2');

    expect(
      duesOf(
        task.withCompletion(task.period.plannedDay, isCompleted: true),
        untilMinutes: 2 * minutesPerDay,
      ),
      [later(minutesPerDay + 50)],
    );
    expect(
      duesOf(
        createTimed(60, [10]).copyWith(isCompleted: true),
        untilMinutes: minutesPerDay,
      ),
      isEmpty,
    );
  });

  test('events close to the first or last date do not stop others', () {
    for (final year in [1, 5, 9995, 9999]) {
      for (final minutes in [
        ReminderTimes.maxMinutes,
        -ReminderTimes.maxMinutes,
      ]) {
        final start = DateTime(year, 6, 1, 9);
        final extreme = [
          CalendarEvent(
            title: 'Timed',
            period: TimedPeriod(start: start, end: start, timeZoneId: 'UTC'),
            reminders: [minutes],
          ),
          CalendarEvent(
            title: 'All day',
            period: AllDayPeriod(firstDay: start, lastDay: start),
            reminders: [minutes],
          ),
        ];
        final reminders = ReminderPlanner.getReminders(
          [
            ...extreme,
            createTimed(60, [10]),
          ],
          after: now,
          until: later(minutesPerDay),
        );

        expect(reminders.single.dueUtc, later(50));
        for (final event in extreme) {
          ReminderPlanner.getFirstReminder(event, now);
        }
      }
    }
  });
}
