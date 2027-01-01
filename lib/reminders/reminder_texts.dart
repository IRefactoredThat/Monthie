import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/reminders/reminder_times.dart';

/// The times of reminders as text.
abstract final class ReminderTexts() {
  /// Why there are no reminders. Linux always allows them, but not every
  /// distribution has what they need.
  static String get notAllowed => defaultTargetPlatform == .linux
      ? 'Reminders need systemd, which this system doesn\'t have'
      : 'Allow notifications in the settings of your device to be reminded';

  static const passed = 'No reminder, its time has already passed';

  static const _units = [
    (minutes: 7 * ReminderTimes.minutesPerDay, name: 'week'),
    (minutes: ReminderTimes.minutesPerDay, name: 'day'),
    (minutes: 60, name: 'hour'),
    (minutes: 1, name: 'minute'),
  ];

  static final _time = DateFormat.Hm();
  static final _day = DateFormat('E, d MMM');
  static final _dayOfOtherYear = DateFormat('E, d MMM y');

  /// When a reminder is, such as `2 hours before` or `Same day, 09:00`.
  static String describe(int minutesBefore, {required bool isAllDay}) {
    if (!isAllDay) {
      return minutesBefore == 0
          ? 'At the start'
          : _describeOffset(minutesBefore);
    }

    final dayCount = ReminderTimes.getDaysBefore(minutesBefore);
    final dayMinutes = dayCount * ReminderTimes.minutesPerDay;
    final day = dayCount == 0 ? 'Same day' : _describeOffset(dayMinutes);
    // Any day without a change of the clocks.
    final time = DateTime(2024, 1, 1, 0, dayMinutes - minutesBefore);
    return '$day, ${_time.format(time)}';
  }

  /// A message about the first reminder of a new event, or the next one of a
  /// changed event.
  static String describeComing(
    DateTime reminder, {
    required DateTime now,
    required bool isNew,
  }) {
    final day = switch (now.daysUntil(reminder)) {
      0 => 'today',
      1 => 'tomorrow',
      _ when reminder.year == now.year => 'on ${_day.format(reminder)}',
      _ => 'on ${_dayOfOtherYear.format(reminder)}',
    };
    return '${isNew ? 'First' : 'Next'} reminder $day '
        'at ${_time.format(reminder)}';
  }

  static String _describeOffset(int minutes) {
    final unit = _units.firstWhere((unit) => minutes % unit.minutes == 0);
    final count = minutes ~/ unit.minutes;
    return '$count ${unit.name}${count == 1 ? '' : 's'} before';
  }
}
