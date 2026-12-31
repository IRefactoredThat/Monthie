import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/calendar/month_grid.dart';
import 'package:monthie/home/day_cell.dart';
import 'package:monthie/home/month_pager.dart';
import 'package:monthie/home/month_header.dart';
import 'package:monthie/home/month_view.dart';
import 'package:monthie/home/weekday_labels.dart';
import 'package:monthie/storage/event_storage.dart';

void main() {
  final today = DateUtils.dateOnly(DateTime.now());
  final thisMonth = DateTime(today.year, today.month);

  late ValueNotifier<DateTime> selectedDate;
  late PageController pageController;
  late EventStorage eventStorage;

  setUp(() {
    selectedDate = ValueNotifier(today);
    pageController = PageController(initialPage: MonthGrid.monthToIndex(today));
    eventStorage = EventStorage(path: ':memory:');
  });
  tearDown(() {
    selectedDate.dispose();
    pageController.dispose();
    eventStorage.dispose();
  });

  Future<void> pumpPager(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MonthPager(
          selectedDate: selectedDate,
          pageController: pageController,
          eventStorage: eventStorage,
        ),
      ),
    ),
  );

  // Fails if more than one month is visible, so it also checks that the pager has settled.
  DateTime shownMonth(WidgetTester tester) {
    final month = tester.widget<MonthView>(find.byType(MonthView)).month;
    expect(
      tester.widget<MonthHeader>(find.byType(MonthHeader)).month,
      month,
      reason: 'the header shows the month of the grid',
    );
    return month;
  }

  Future<void> swipe(WidgetTester tester, {required bool forward}) async {
    await tester.fling(
      find.byType(PageView),
      Offset(forward ? -300 : 300, 0),
      1000,
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapDay(WidgetTester tester, DateTime date) async {
    await tester.tap(
      find.byWidgetPredicate(
        (widget) => widget is DayCell && widget.date == date,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('opens on the current month', (tester) async {
    await pumpPager(tester);

    expect(shownMonth(tester), thisMonth);
  });

  for (final forward in [true, false]) {
    testWidgets(
      'swiping ${forward ? 'forward' : 'back'} shows each month in order',
      (tester) async {
        await pumpPager(tester);

        // More than a year, so it passes December and January in any month it runs.
        for (var i = 1; i <= 13; i++) {
          await swipe(tester, forward: forward);

          final offset = forward ? i : -i;
          expect(
            shownMonth(tester),
            DateTime(thisMonth.year, thisMonth.month + offset),
          );
        }
      },
    );
  }

  testWidgets('selecting a day in another year stays on its month', (
    tester,
  ) async {
    await pumpPager(tester);
    final january = DateTime(today.year + 1);
    while (shownMonth(tester) != january) {
      await swipe(tester, forward: true);
    }

    final day = DateTime(january.year, january.month, 15);
    await tapDay(tester, day);

    expect(selectedDate.value, day);
    expect(shownMonth(tester), january);

    await swipe(tester, forward: false);
    expect(shownMonth(tester), DateTime(today.year, 12));
  });

  testWidgets('selecting a day of the next month shows that month', (
    tester,
  ) async {
    await pumpPager(tester);
    final nextMonth = DateTime(thisMonth.year, thisMonth.month + 1);

    // Six weeks always include the first day of the next month.
    await tapDay(tester, nextMonth);

    expect(selectedDate.value, nextMonth);
    expect(shownMonth(tester), nextMonth);
  });

  testWidgets('arrows show the next and previous month', (tester) async {
    await pumpPager(tester);

    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(shownMonth(tester), DateTime(thisMonth.year, thisMonth.month + 1));

    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
    }
    expect(shownMonth(tester), DateTime(thisMonth.year, thisMonth.month - 1));

    // Only the shown month changes.
    expect(selectedDate.value, today);
  });

  Finder inPicker(Finder finder) =>
      find.descendant(of: find.byType(DatePickerDialog), matching: finder);

  testWidgets('tapping the header picks a day of any month', (tester) async {
    await pumpPager(tester);

    await tester.tap(find.byTooltip('Pick a day'));
    await tester.pumpAndSettle();
    await tester.tap(inPicker(find.byIcon(Icons.arrow_drop_down)));
    await tester.pumpAndSettle();
    await tester.tap(inPicker(find.text('${today.year + 2}')));
    await tester.pumpAndSettle();
    await tester.tap(inPicker(find.text('15')));
    await tester.tap(inPicker(find.text('OK')));
    await tester.pumpAndSettle();

    expect(selectedDate.value, DateTime(today.year + 2, today.month, 15));
    expect(shownMonth(tester), DateTime(today.year + 2, today.month));
  });

  testWidgets('cancelling the picker keeps the month and day', (tester) async {
    await pumpPager(tester);
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Pick a day'));
    await tester.pumpAndSettle();
    await tester.tap(inPicker(find.text('Cancel')));
    await tester.pumpAndSettle();

    expect(selectedDate.value, today);
    expect(shownMonth(tester), DateTime(thisMonth.year, thisMonth.month + 1));
  });

  testWidgets('only the grid moves while swiping', (tester) async {
    await pumpPager(tester);
    final headerPosition = tester.getTopLeft(find.byType(MonthHeader));
    final labelsPosition = tester.getTopLeft(find.byType(WeekdayLabels));
    final gridPosition = tester.getTopLeft(find.byType(MonthView));

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(PageView)),
    );
    await gesture.moveBy(const Offset(-50, 0));
    await gesture.moveBy(const Offset(-100, 0));
    await tester.pump();

    expect(tester.getTopLeft(find.byType(MonthHeader)), headerPosition);
    expect(tester.getTopLeft(find.byType(WeekdayLabels)), labelsPosition);
    expect(
      tester.getTopLeft(find.byType(MonthView).first).dx,
      lessThan(gridPosition.dx),
    );

    await gesture.up();
    await tester.pumpAndSettle();
  });

  Future<void> jumpTo(WidgetTester tester, DateTime date) async {
    pageController.jumpToPage(MonthGrid.monthToIndex(date));
    await tester.pumpAndSettle();
  }

  for (final (name, day, tooltip) in [
    ('first', MonthGrid.firstAllowedDay, 'Previous month'),
    ('last', MonthGrid.lastAllowedDay, 'Next month'),
  ]) {
    testWidgets('$name allowed month has no month beyond it', (tester) async {
      await pumpPager(tester);
      await jumpTo(tester, day);
      final month = DateTime(day.year, day.month);
      expect(shownMonth(tester), month);

      await tester.tap(find.byTooltip(tooltip));
      await tester.pumpAndSettle();
      expect(shownMonth(tester), month);

      await swipe(tester, forward: day == MonthGrid.lastAllowedDay);
      expect(shownMonth(tester), month);
    });
  }

  testWidgets('only allowed days can be selected', (tester) async {
    await pumpPager(tester);
    final lastDay = MonthGrid.lastAllowedDay;
    await jumpTo(tester, lastDay);

    // The six weeks of the last month also show days after it.
    await tapDay(
      tester,
      DateTime(lastDay.year, lastDay.month, lastDay.day + 1),
    );
    expect(selectedDate.value, today);
    expect(shownMonth(tester), DateTime(lastDay.year, lastDay.month));

    await tapDay(tester, lastDay);
    expect(selectedDate.value, lastDay);
  });
}
