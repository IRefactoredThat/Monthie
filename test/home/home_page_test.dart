import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_form.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/home/day_cell.dart';
import 'package:monthie/home/day_events.dart';
import 'package:monthie/home/event_card.dart';
import 'package:monthie/home/event_dots.dart';
import 'package:monthie/home/home_page.dart';
import 'package:monthie/home/month_header.dart';
import 'package:monthie/home/month_view.dart';
import 'package:monthie/storage/event_storage.dart';

void main() {
  final today = DateUtils.dateOnly(DateTime.now());
  final thisMonth = DateTime(today.year, today.month);

  late EventStorage eventStorage;

  setUp(() => eventStorage = EventStorage(path: ':memory:'));
  tearDown(() => eventStorage.dispose());

  final todayButton = find.descendant(
    of: find.byType(AppBar),
    matching: find.byTooltip('Show today'),
  );

  Future<void> pumpHomePage(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: MyHomePage(title: 'Calendar', eventStorage: eventStorage),
    ),
  );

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

  Finder cell(DateTime date) => find.byWidgetPredicate(
    (widget) => widget is DayCell && widget.date == date,
  );

  DateTime dayOfMonth(int day) =>
      DateTime(thisMonth.year, thisMonth.month, day);

  void saveEvent(int day) => eventStorage.saveEvent(
    CalendarEvent(
      title: 'Event',
      period: AllDayPeriod(firstDay: dayOfMonth(day), lastDay: dayOfMonth(day)),
    ),
  );

  testWidgets('event is only shown on its own day', (tester) async {
    saveEvent(15);
    await pumpHomePage(tester);

    final daysWithDots = <int>[];
    final daysWithCards = <int>[];
    for (var day = 12; day <= 18; day++) {
      final dots = find.descendant(
        of: cell(dayOfMonth(day)),
        matching: find.byType(EventDots),
      );
      if (dots.evaluate().isNotEmpty) daysWithDots.add(day);

      await tester.tap(cell(dayOfMonth(day)));
      await tester.pumpAndSettle();
      if (find.byType(EventCard).evaluate().isNotEmpty) daysWithCards.add(day);
    }

    expect(daysWithDots, [15]);
    expect(daysWithCards, [15]);
  });

  testWidgets('saved event is shown right away', (tester) async {
    await pumpHomePage(tester);
    await tester.tap(cell(dayOfMonth(15)));
    await tester.pumpAndSettle();
    expect(find.byType(EventCard), findsNothing);

    saveEvent(15);
    await tester.pump();

    expect(find.byType(EventCard), findsOne);
    expect(find.byType(EventDots), findsWidgets);
  });

  testWidgets('new event is added to the selected day', (tester) async {
    await pumpHomePage(tester);
    await tester.tap(cell(dayOfMonth(15)));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add event'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Lunch');
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(EventCard, 'Lunch'), findsOne);
  });

  testWidgets('each new event starts with an empty form', (tester) async {
    await pumpHomePage(tester);
    await tester.tap(find.byTooltip('Add event'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Lunch');
    await tester.tap(find.byType(Switch));
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add event'));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

    // Without a title, this must not save the first event's title again.
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    expect(find.byType(EventForm), findsOne);
  });
}
