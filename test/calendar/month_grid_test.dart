import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/calendar/month_grid.dart';

void main() {
  test('index and month convert back and forth', () {
    for (var month = 1; month <= DateTime.monthsPerYear; month++) {
      final date = DateTime(2026, month);

      expect(MonthGrid.indexToMonth(MonthGrid.monthToIndex(date)), date);
    }
  });

  test('every day of a month has the same index', () {
    expect(
      MonthGrid.monthToIndex(DateTime(2026, 12, 31)),
      MonthGrid.monthToIndex(DateTime(2026, 12)),
    );
  });

  test('December and January are next to each other', () {
    expect(
      MonthGrid.monthToIndex(DateTime(2027, 1)),
      MonthGrid.monthToIndex(DateTime(2026, 12)) + 1,
    );
  });

  for (final (firstDayOfWeek, expectedDay) in [
    (DateTime.monday, 30),
    (DateTime.sunday, 29),
    (DateTime.saturday, 28),
  ]) {
    test('weekday $firstDayOfWeek is in the first column', () {
      expect(
        MonthGrid.firstDay(
          DateTime(2026, 12, 22),
          firstDayOfWeek: firstDayOfWeek,
        ),
        DateTime(2026, 11, expectedDay),
      );
    });
  }

  test('every month fits in the grid', () {
    for (
      var month = DateTime(2020);
      month.year < 2040;
      month = DateTime(month.year, month.month + 1)
    ) {
      final nextMonth = DateTime(month.year, month.month + 1);

      for (
        var weekday = DateTime.monday;
        weekday <= DateTime.sunday;
        weekday++
      ) {
        final first = MonthGrid.firstDay(month, firstDayOfWeek: weekday);
        final end = DateTime(
          first.year,
          first.month,
          first.day + MonthGrid.dayCount,
        );

        expect(first.weekday, weekday);
        expect(first.isAfter(month), isFalse);
        expect(end.isBefore(nextMonth), isFalse);
      }
    }
  });

  test('allowed days are in the first and last month', () {
    expect(MonthGrid.monthToIndex(MonthGrid.firstAllowedDay), 0);
    expect(
      MonthGrid.monthToIndex(MonthGrid.lastAllowedDay),
      MonthGrid.monthCount - 1,
    );
  });
}
