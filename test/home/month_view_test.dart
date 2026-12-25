import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/home/day_cell.dart';
import 'package:monthie/home/month_view.dart';

void main() {
  late ValueNotifier<DateTime> selectedDate;

  setUp(() => selectedDate = ValueNotifier(DateTime(2026, 12, 25)));
  tearDown(() => selectedDate.dispose());

  Future<List<DayCell>> pumpMonth(WidgetTester tester, DateTime month) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonthView(
            month: month,
            selectedDate: selectedDate,
            onDaySelected: (_) {},
            onPreviousMonth: () {},
            onNextMonth: () {},
          ),
        ),
      ),
    );
    return tester.widgetList<DayCell>(find.byType(DayCell)).toList();
  }

  testWidgets('shows the name and year of the month', (tester) async {
    await pumpMonth(tester, DateTime(2026, 12));

    expect(find.text('December'), findsOneWidget);
    expect(find.text('2026'), findsOneWidget);
  });

  testWidgets('starts on the Monday on or before the first day', (
    tester,
  ) async {
    final december = await pumpMonth(tester, DateTime(2026, 12));
    expect(december.first.date, DateTime(2026, 11, 30));

    // This month starts on a Monday.
    final june = await pumpMonth(tester, DateTime(2026, 6));
    expect(june.first.date, DateTime(2026, 6));
  });

  testWidgets('shows six weeks of consecutive days with the whole month', (
    tester,
  ) async {
    // 2028 is a leap year.
    for (var i = 0; i < 36; i++) {
      final month = DateTime(2026, 1 + i);
      final cells = await pumpMonth(tester, month);
      final first = cells.first.date;

      expect(first.weekday, DateTime.monday);
      expect(cells.map((cell) => cell.date), [
        for (var day = 0; day < 42; day++)
          DateTime(first.year, first.month, first.day + day),
      ]);
      expect(
        cells.where((cell) => cell.isInMonth).length,
        DateUtils.getDaysInMonth(month.year, month.month),
      );
    }
  });
}
