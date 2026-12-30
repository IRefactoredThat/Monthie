import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/calendar/events_by_day.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/repetition_rule.dart';

void main() {
  // The week in which daylight saving starts in Berlin, on Sunday.
  DateTime march(int day, [int hour = 0]) => DateTime(2026, 3, day, hour);
  final monday = march(23);
  final sunday = march(29);

  CalendarEvent allDay(String title, DateTime firstDay, DateTime lastDay) =>
      CalendarEvent(
        title: title,
        period: AllDayPeriod(firstDay: firstDay, lastDay: lastDay),
      );

  CalendarEvent timed(String title, DateTime start, DateTime end) =>
      CalendarEvent(
        title: title,
        period: TimedPeriod(
          start: start,
          end: end,
          timeZoneId: 'Europe/Berlin',
        ),
      );

  EventsByDay arrange(
    List<CalendarEvent> events, {
    DateTime? firstDay,
    DateTime? lastDay,
  }) => EventsByDay(
    events: events,
    firstDay: firstDay ?? monday,
    lastDay: lastDay ?? sunday,
  );

  List<String> titles(EventsByDay eventsByDay, DateTime day) => [
    for (final event in eventsByDay[day]) event.title,
  ];

  test('event of several days is on each of them', () {
    final eventsByDay = arrange([allDay('Trip', march(24), march(26))]);

    expect(
      [
        for (var day = 23; day <= 29; day++)
          if (eventsByDay[march(day)].isNotEmpty) day,
      ],
      [24, 25, 26],
    );
  });

  test('event past midnight is on both days', () {
    final eventsByDay = arrange([timed('Party', march(24, 22), march(25, 2))]);

    expect(titles(eventsByDay, march(24)), ['Party']);
    expect(titles(eventsByDay, march(25)), ['Party']);
    expect(titles(eventsByDay, march(26)), isEmpty);
  });

  test('event that starts before the range is on the first day', () {
    final eventsByDay = arrange([allDay('Trip', march(1), monday)]);

    expect(titles(eventsByDay, monday), ['Trip']);
    expect(titles(eventsByDay, march(22)), isEmpty);
  });

  test('event that ends after the range is on the last day', () {
    final eventsByDay = arrange([allDay('Trip', sunday, DateTime(2026, 6))]);

    expect(titles(eventsByDay, sunday), ['Trip']);
    expect(titles(eventsByDay, march(30)), isEmpty);
  });

  test('event outside of the range is on no day', () {
    final eventsByDay = arrange([allDay('Trip', march(1), march(3))]);

    expect(titles(eventsByDay, march(2)), isEmpty);
    expect(titles(eventsByDay, monday), isEmpty);
  });

  test('all-day events come first, then the others by start and title', () {
    final eventsByDay = arrange([
      timed('A late one', march(24, 18), march(24, 19)),
      timed('lunch', march(24, 12), march(24, 13)),
      timed('Gym', march(24, 12), march(24, 13)),
      allDay('Holiday', march(24), march(24)),
    ]);

    expect(titles(eventsByDay, march(24)), [
      'Holiday',
      'Gym',
      'lunch',
      'A late one',
    ]);
  });

  test('repeating event is on the days of each occurrence', () {
    final eventsByDay = arrange([
      allDay('Shift', march(1), march(2)).copyWith(
        repetition: const RepetitionRule(unit: .day, interval: 3),
        excludedDays: [march(25)],
      ),
    ]);

    // It starts on the 22nd, 25th and 28th, among others.
    expect(
      [
        for (var day = 23; day <= 29; day++)
          if (eventsByDay[march(day)].isNotEmpty) day,
      ],
      [23, 28, 29],
    );
  });

  // Only tests something in a time zone with daylight saving.
  for (final month in [DateTime.march, DateTime.april, DateTime.october]) {
    test('event is on every day of month $month', () {
      final firstDay = DateTime(2026, month);
      final lastDay = DateTime(2026, month + 1, 0);
      final eventsByDay = arrange(
        [allDay('Trip', firstDay, lastDay)],
        firstDay: firstDay,
        lastDay: lastDay,
      );

      for (var day = 1; day <= lastDay.day; day++) {
        expect(titles(eventsByDay, DateTime(2026, month, day)), ['Trip']);
      }
    });
  }
}
