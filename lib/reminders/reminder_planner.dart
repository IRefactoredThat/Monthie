import 'dart:math';

import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/reminders/reminder.dart';

/// Finds out when events remind.
abstract final class ReminderPlanner() {
  // Long enough for the rarest repetition, a leap day.
  static const _searchedTime = Duration(days: 10 * 366);

  /// The reminders that are due later than [after], but not later than [until].
  ///
  /// Completed tasks don't remind.
  static Iterable<Reminder> getReminders(
    Iterable<CalendarEvent> events, {
    required DateTime after,
    required DateTime until,
  }) sync* {
    for (final event in events) {
      final reminders = event.reminders;
      if (reminders.isEmpty) continue;

      // One more day on each side, as an all-day event starts at another time
      // than in UTC.
      final occurrences = event.getOccurrences(
        firstDay: _addMinutes(after, reminders.reduce(min)).addDays(-1),
        lastDay: _addMinutes(until, reminders.reduce(max)).addDays(1),
      );
      for (final occurrence in occurrences) {
        if (occurrence.isCompleted) continue;

        for (final minutesBefore in reminders) {
          final dueUtc = _getDueUtc(occurrence.period, minutesBefore);
          if (dueUtc.isAfter(after) && !dueUtc.isAfter(until)) {
            yield Reminder(occurrence: occurrence, dueUtc: dueUtc);
          }
        }
      }
    }
  }

  /// When an [event] reminds for the first time after [now], or `null` if it
  /// never does.
  static DateTime? getFirstReminder(CalendarEvent event, DateTime now) {
    final startUtc = event.period.startUtc;
    final found = getReminders(
      [event],
      after: now,
      until: (startUtc.isAfter(now) ? startUtc : now).add(_searchedTime),
    ).firstOrNull;
    if (found == null) return null;

    // A later occurrence can remind earlier, for example a week before.
    return getReminders([event], after: now, until: found.dueUtc)
        .map((reminder) => reminder.dueUtc)
        .reduce((a, b) => a.isBefore(b) ? a : b);
  }

  static DateTime _addMinutes(DateTime time, int minutes) =>
      time.toLocal().add(Duration(minutes: minutes));

  static DateTime _getDueUtc(EventPeriod period, int minutesBefore) =>
      switch (period) {
        TimedPeriod(:final startUtc) => startUtc.subtract(
          Duration(minutes: minutesBefore),
        ),
        AllDayPeriod(:final firstDay) => DateTime(
          firstDay.year,
          firstDay.month,
          firstDay.day,
          0,
          -minutesBefore,
        ).toUtc(),
      };
}
