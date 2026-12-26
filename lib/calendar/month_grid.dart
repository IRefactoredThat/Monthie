/// The days that a month page shows: six full weeks around the month.
abstract final class MonthGrid() {
  /// The number of weeks shown.
  static const weekCount = 6;

  /// The number of days shown.
  static const dayCount = weekCount * DateTime.daysPerWeek;

  /// The number of months from January of year 0 to the month of [date].
  static int monthToIndex(DateTime date) =>
      date.year * DateTime.monthsPerYear + date.month - 1;

  /// The first day of the month with an index from [monthToIndex].
  static DateTime indexToMonth(int index) => DateTime(
    index ~/ DateTime.monthsPerYear,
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
