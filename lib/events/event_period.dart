import 'package:monthie/calendar/day_only.dart';

/// When an event takes place: on whole days ([AllDayPeriod]) or between two
/// times ([TimedPeriod]).
///
/// A day is a local [DateTime] at midnight, as in the month grid.
sealed class EventPeriod {
  const EventPeriod();

  /// Creates a period from the values it is stored as.
  factory EventPeriod.fromStorage({
    required DateTime startUtc,
    required DateTime endUtc,
    required bool isAllDay,
    required String timeZoneId,
  }) => isAllDay
      ? AllDayPeriod(
          firstDay: startUtc,
          // The end is midnight after the last day.
          lastDay: endUtc.subtract(const Duration(microseconds: 1)),
        )
      : TimedPeriod(start: startUtc, end: endUtc, timeZoneId: timeZoneId);

  /// The start, for sorting and storage.
  DateTime get startUtc;

  /// The end, which is not part of the event, for sorting and storage.
  DateTime get endUtc;

  /// The start as a local time.
  DateTime get start;

  /// The end as a local time, which is not part of the event.
  DateTime get end;

  /// The first day the event is shown on.
  DateTime get firstDay;

  /// The last day the event is shown on.
  DateTime get lastDay;

  /// Whether the event covers whole days.
  bool get isAllDay;
}

/// Whole days, which are the same dates in every time zone.
///
/// A last day before the first day counts as the first day.
final class AllDayPeriod({
  required DateTime firstDay,
  required DateTime lastDay,
}) extends EventPeriod {
  @override
  final DateTime firstDay = firstDay.dayOnly;

  @override
  final DateTime lastDay =
      (lastDay.isAfter(firstDay) ? lastDay : firstDay).dayOnly;

  // The dates at midnight UTC. Never convert these to a local time, which could
  // move them to another day.
  @override
  DateTime get startUtc =>
      DateTime.utc(firstDay.year, firstDay.month, firstDay.day);

  @override
  DateTime get endUtc =>
      DateTime.utc(lastDay.year, lastDay.month, lastDay.day + 1);

  @override
  DateTime get start => firstDay;

  @override
  DateTime get end => DateTime(lastDay.year, lastDay.month, lastDay.day + 1);

  @override
  bool get isAllDay => true;

  @override
  bool operator ==(Object other) =>
      other is AllDayPeriod &&
      other.firstDay == firstDay &&
      other.lastDay == lastDay;

  @override
  int get hashCode => Object.hash(firstDay, lastDay);
}

/// The time between two instants, which moves with the time zone it is shown in.
///
/// The start and end can be local or UTC times.
final class TimedPeriod({
  required DateTime start,
  required DateTime end,

  /// The time zone the event was planned in, such as `Europe/Berlin`.
  required final String timeZoneId,
}) extends EventPeriod {
  @override
  final DateTime startUtc = start.toUtc();

  @override
  final DateTime endUtc = end.toUtc();

  @override
  DateTime get start => startUtc.toLocal();

  @override
  DateTime get end => endUtc.toLocal();

  @override
  DateTime get firstDay => start.dayOnly;

  // An event that ends at midnight is not on the day that starts then.
  @override
  DateTime get lastDay => endUtc.isAfter(startUtc)
      ? end.subtract(const Duration(microseconds: 1)).dayOnly
      : firstDay;

  @override
  bool get isAllDay => false;

  @override
  bool operator ==(Object other) =>
      other is TimedPeriod &&
      other.startUtc == startUtc &&
      other.endUtc == endUtc &&
      other.timeZoneId == timeZoneId;

  @override
  int get hashCode => Object.hash(startUtc, endUtc, timeZoneId);
}
