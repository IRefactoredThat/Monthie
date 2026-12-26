extension DayOnly on DateTime {
  /// The local day with this year, month and day, at midnight.
  DateTime get dayOnly => DateTime(year, month, day);
}
