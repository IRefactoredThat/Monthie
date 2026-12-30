extension DayOnly on DateTime {
  /// The local day with this year, month and day, at midnight.
  DateTime get dayOnly => DateTime(year, month, day);

  /// The day that is [count] days after this one, at midnight.
  ///
  /// Adding a [Duration] instead could end up on the wrong day, since a day has 23
  /// or 25 hours when the clocks change.
  DateTime addDays(int count) => DateTime(year, month, day + count);

  /// The number of days from this one to [other], ignoring the times.
  int daysUntil(DateTime other) => DateTime.utc(
    other.year,
    other.month,
    other.day,
  ).difference(DateTime.utc(year, month, day)).inDays;
}

/// A day as text such as `20261231`, for storage. See [parseDay].
String formatDay(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}'
    '${day.month.toString().padLeft(2, '0')}'
    '${day.day.toString().padLeft(2, '0')}';

/// Converts a [String] from [formatDay] into date.
DateTime parseDay(String text) => DateTime.parse(text).dayOnly;
