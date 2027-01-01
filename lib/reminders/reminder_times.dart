import 'dart:math';

/// The times of reminders in minutes before the start of an event.
///
/// An all-day event starts at midnight, so the reminders on its first day are
/// negative.
abstract final class ReminderTimes() {
  static const minutesPerDay = Duration.minutesPerDay;

  /// The longest time before the start, ten years.
  static const maxMinutes = 3653 * minutesPerDay;

  /// The usual hour of a reminder of an all-day event, which nobody wants at
  /// midnight.
  static const allDayHour = 9;

  /// The times offered for an event with a start time.
  static const timed = [
    0,
    5,
    10,
    15,
    30,
    60,
    120,
    minutesPerDay,
    7 * minutesPerDay,
  ];

  /// The times offered for an all-day event.
  static final List<int> allDay = [
    for (final dayCount in [0, 1, 2, 7]) createAllDay(dayCount),
  ];

  /// The reminders of a new event.
  static List<int> getDefaults({required bool isAllDay}) => [
    isAllDay ? createAllDay(0) : 60,
  ];

  /// Adapts the [times] to an event that changes to an all-day event or back.
  static List<int> convert(List<int> times, {required bool isAllDay}) => {
    for (final minutes in times)
      isAllDay
          ? createAllDay(max(0, minutes) ~/ minutesPerDay)
          : getDaysBefore(minutes) * minutesPerDay,
  }.toList();

  /// How many days before an all-day event a reminder is.
  static int getDaysBefore(int minutes) => (minutes / minutesPerDay).ceil();

  /// The time of a reminder that is [dayCount] days before an all-day event, or
  /// on its first day if that is 0.
  static int createAllDay(
    int dayCount, {
    int hour = allDayHour,
    int minute = 0,
  }) => dayCount * minutesPerDay - hour * Duration.minutesPerHour - minute;
}
