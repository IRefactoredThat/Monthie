import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/home/day_cell.dart';
import 'package:monthie/home/day_events.dart';
import 'package:monthie/home/home_page.dart';
import 'package:monthie/home/month_header.dart';
import 'package:monthie/home/month_view.dart';

void main() {
  final today = DateUtils.dateOnly(DateTime.now());
  final thisMonth = DateTime(today.year, today.month);

  final todayButton = find.descendant(
    of: find.byType(AppBar),
    matching: find.byType(IconButton),
  );

  Future<void> pumpHomePage(WidgetTester tester) =>
      tester.pumpWidget(const MaterialApp(home: MyHomePage(title: 'Calendar')));

  Future<void> showNextMonth(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
  }

  void expectToday(WidgetTester tester) {
    expect(tester.widget<MonthView>(find.byType(MonthView)).month, thisMonth);
    expect(
      tester.widget<MonthHeader>(find.byType(MonthHeader)).month,
      thisMonth,
    );
    expect(tester.widget<DayEvents>(find.byType(DayEvents)).date, today);
  }

  testWidgets('today button returns when today is still selected', (
    tester,
  ) async {
    await pumpHomePage(tester);
    await showNextMonth(tester);
    await showNextMonth(tester);
    expect(
      tester.widget<MonthView>(find.byType(MonthView)).month,
      DateTime(thisMonth.year, thisMonth.month + 2),
    );

    await tester.tap(todayButton);
    await tester.pumpAndSettle();

    expectToday(tester);
  });

  testWidgets('today button selects today when another day is selected', (
    tester,
  ) async {
    await pumpHomePage(tester);
    await showNextMonth(tester);
    final otherDay = DateTime(thisMonth.year, thisMonth.month + 1, 15);
    await tester.tap(
      find.byWidgetPredicate(
        (widget) => widget is DayCell && widget.date == otherDay,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<DayEvents>(find.byType(DayEvents)).date, otherDay);

    await tester.tap(todayButton);
    await tester.pumpAndSettle();

    expectToday(tester);
  });
}
