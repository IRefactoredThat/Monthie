/// The days that a month page shows: six full weeks around the month.
abstract final class MonthGrid() {
  static const _firstYear = 1900;
  static const _lastYear = 2200;

  /// The first day that can be shown or picked.
  static final firstAllowedDay = DateTime(_firstYear);

  /// The last day that can be shown or picked.
  static final lastAllowedDay = DateTime(_lastYear, 12, 31);

  /// The number of months that can be shown.
  static const monthCount =
      (_lastYear - _firstYear + 1) * DateTime.monthsPerYear;

  /// The number of weeks shown.
  static const weekCount = 6;

  /// The number of days shown.
  static const dayCount = weekCount * DateTime.daysPerWeek;

  static int monthToIndex(DateTime date) =>
      (date.year - _firstYear) * DateTime.monthsPerYear + date.month - 1;

  static DateTime indexToMonth(int index) => DateTime(
    _firstYear + index ~/ DateTime.monthsPerYear,
    index % DateTime.monthsPerYear + 1,
  );

  /// The first day shown for the month of [date].
  ///
  /// The first column is [firstDayOfWeek], such as [DateTime.monday].
  static DateTime firstDay(
    DateTime date, {
    int firstDayOfWeek = DateTime.monday,
  }) {
    final firstOfMonth = DateTime(date.year, date.month);
    final daysBefore =
        (firstOfMonth.weekday - firstDayOfWeek) % DateTime.daysPerWeek;

    return DateTime(date.year, date.month, 1 - daysBefore);
  }
}
