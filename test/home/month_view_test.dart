import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/home/day_cell.dart';
import 'package:monthie/home/event_dots.dart';
import 'package:monthie/home/month_view.dart';
import 'package:monthie/storage/event_storage.dart';

void main() {
  late ValueNotifier<DateTime> selectedDate;
  late EventStorage eventStorage;

  setUp(() {
    selectedDate = ValueNotifier(DateTime(2026, 12, 25));
    eventStorage = EventStorage(path: ':memory:');
  });
  tearDown(() {
    selectedDate.dispose();
    eventStorage.dispose();
  });

  Future<List<DayCell>> pumpMonth(
    WidgetTester tester,
    DateTime month, {
    List<CalendarEvent> events = const [],
  }) async {
    events.forEach(eventStorage.saveEvent);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonthView(
            month: month,
            selectedDate: selectedDate,
            onDaySelected: (_) {},
            eventStorage: eventStorage,
          ),
        ),
      ),
    );
    return tester.widgetList<DayCell>(find.byType(DayCell)).toList();
  }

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

  group('dots', () {
    CalendarEvent event(int firstDay, int lastDay) => CalendarEvent(
      id: 0,
      title: 'Event',
      period: AllDayPeriod(
        firstDay: DateTime(2026, 12, firstDay),
        lastDay: DateTime(2026, 12, lastDay),
      ),
    );

    Finder cell(int day) => find.byWidgetPredicate(
      (widget) => widget is DayCell && widget.date == DateTime(2026, 12, day),
    );

    int dotCount(int day) => find
        .descendant(
          of: find.descendant(of: cell(day), matching: find.byType(EventDots)),
          matching: find.byType(Container),
        )
        .evaluate()
        .length;

    testWidgets('are on each day with events, up to the maximum', (
      tester,
    ) async {
      await pumpMonth(
        tester,
        DateTime(2026, 12),
        events: [
          event(8, 10),
          event(10, 10),
          for (var i = 0; i < 5; i++) event(15, 15),
        ],
      );

      expect(
        [for (var day = 7; day <= 11; day++) dotCount(day)],
        [0, 1, 1, 2, 0],
      );
      expect(dotCount(15), EventDots.maxCount);
    });

    testWidgets('do not move the number', (tester) async {
      await pumpMonth(tester, DateTime(2026, 12), events: [event(8, 8)]);

      for (final day in [8, 9]) {
        expect(
          tester.getCenter(
            find.descendant(of: cell(day), matching: find.text('$day')),
          ),
          tester.getCenter(cell(day)),
        );
      }
    });
  });
}
