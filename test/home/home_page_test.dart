import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_form.dart';
import 'package:monthie/events/event_form_rows.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/repetition_rule.dart';
import 'package:monthie/events/event_type.dart';
import 'package:monthie/home/day_cell.dart';
import 'package:monthie/home/day_events.dart';
import 'package:monthie/home/event_card.dart';
import 'package:monthie/home/event_dots.dart';
import 'package:monthie/home/home_page.dart';
import 'package:monthie/home/month_header.dart';
import 'package:monthie/home/month_view.dart';
import 'package:monthie/reminders/reminder_notification.dart';
import 'package:monthie/reminders/reminder_scheduler.dart';
import 'package:monthie/storage/event_storage.dart';

import '../reminders/fake_notifications.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final today = DateUtils.dateOnly(DateTime.now());
  final thisMonth = DateTime(today.year, today.month);

  late EventStorage eventStorage;
  late FakeNotifications notifications;
  late ReminderScheduler reminderScheduler;

  /// Sets the time zone of the device, which tests can't ask for.
  void setTimeZone(String? timeZoneId) => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('flutter_timezone'),
        timeZoneId == null ? null : (_) async => timeZoneId,
      );

  setUp(() async {
    eventStorage = EventStorage(path: ':memory:');
    notifications = FakeNotifications();
    reminderScheduler = ReminderScheduler(
      eventStorage: eventStorage,
      notifications: notifications,
    );
    await reminderScheduler.start();
    setTimeZone('Europe/Berlin');
  });
  tearDown(() {
    reminderScheduler.dispose();
    eventStorage.dispose();
    setTimeZone(null);
  });

  final todayButton = find.descendant(
    of: find.byType(AppBar),
    matching: find.byTooltip('Show today'),
  );

  Future<void> pumpHomePage(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: MyHomePage(
        title: 'Calendar',
        eventStorage: eventStorage,
        reminderScheduler: reminderScheduler,
      ),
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

  /// Opens the form for a new `Event` or `Task`.
  Future<void> openNew(WidgetTester tester, String kind) async {
    await tester.tap(find.byTooltip('Add event or task'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(kind));
    await tester.pumpAndSettle();
  }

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

  testWidgets('tapped occurrence of a repeating event is opened', (
    tester,
  ) async {
    eventStorage.saveEvent(
      CalendarEvent(
        title: 'Training',
        period: AllDayPeriod(firstDay: dayOfMonth(1), lastDay: dayOfMonth(1)),
        repetition: const RepetitionRule(unit: .day),
      ),
    );
    await pumpHomePage(tester);
    await tester.tap(cell(dayOfMonth(15)));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.repeat), findsOne);

    await tester.tap(find.byType(EventCard));
    await tester.pumpAndSettle();
    final start = tester.widget<DateTimeRow>(find.byType(DateTimeRow).first);
    expect(DateUtils.dateOnly(start.value), dayOfMonth(15));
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

    await openNew(tester, 'Event');
    await tester.enterText(find.widgetWithText(TextField, 'Title*'), 'Lunch');
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(EventCard, 'Lunch'), findsOne);
  });

  testWidgets('nothing is added when the choice is cancelled', (tester) async {
    await pumpHomePage(tester);
    await tester.tap(find.byTooltip('Add event or task'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(EventForm), findsNothing);
  });

  testWidgets('new task is for the selected day and can be completed', (
    tester,
  ) async {
    await pumpHomePage(tester);
    await tester.tap(cell(dayOfMonth(15)));
    await tester.pumpAndSettle();
    await openNew(tester, 'Task');
    expect(find.text('New task'), findsOne);
    await tester.enterText(
      find.widgetWithText(TextField, 'Title*'),
      'Shopping',
    );
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Any time'), findsOne);

    CalendarEvent task() => eventStorage
        .getEvents(firstDay: dayOfMonth(15), lastDay: dayOfMonth(15))
        .single;
    expect(task().isTask, isTrue);
    expect(
      task().period,
      AllDayPeriod(firstDay: dayOfMonth(15), lastDay: dayOfMonth(15)),
    );

    await tester.tap(find.byTooltip('Mark as completed'));
    await tester.pumpAndSettle();
    expect(find.byType(EventForm), findsNothing);
    expect(task().isCompleted, isTrue);
    expect(
      tester.widget<Text>(find.text('Shopping')).style?.decoration,
      TextDecoration.lineThrough,
    );

    await tester.tap(find.byTooltip('Mark as not completed'));
    await tester.pumpAndSettle();
    expect(task().isCompleted, isFalse);
  });

  testWidgets('repeating task is only completed on the shown day', (
    tester,
  ) async {
    eventStorage.saveEvent(
      CalendarEvent(
        title: 'Laundry',
        period: AllDayPeriod(firstDay: dayOfMonth(1), lastDay: dayOfMonth(1)),
        repetition: const RepetitionRule(unit: .day),
        isTask: true,
      ),
    );
    await pumpHomePage(tester);
    await tester.tap(cell(dayOfMonth(15)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mark as completed'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Mark as not completed'), findsOne);

    await tester.tap(cell(dayOfMonth(16)));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Mark as completed'), findsOne);
  });

  testWidgets('events can not be completed', (tester) async {
    saveEvent(today.day);
    await pumpHomePage(tester);

    expect(find.byType(EventCard), findsOne);
    expect(find.byTooltip('Mark as completed'), findsNothing);
  });

  testWidgets('each new event starts with an empty form', (tester) async {
    await pumpHomePage(tester);
    await openNew(tester, 'Event');
    await tester.enterText(find.widgetWithText(TextField, 'Title*'), 'Lunch');
    await tester.tap(find.byType(Switch));
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();

    await openNew(tester, 'Event');
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

    // Without a title, this must not save the first event's title again.
    await tester.tap(find.byTooltip('Create'));
    await tester.pumpAndSettle();
    expect(find.byType(EventForm), findsOne);
  });

  testWidgets('new event has the time zone the device is in by then', (
    tester,
  ) async {
    await pumpHomePage(tester);

    for (final timeZoneId in ['Europe/Berlin', 'Asia/Tokyo']) {
      setTimeZone(timeZoneId);
      await openNew(tester, 'Event');
      await tester.enterText(
        find.widgetWithText(TextField, 'Title*'),
        timeZoneId,
      );
      await tester.tap(find.byTooltip('Create'));
      await tester.pumpAndSettle();
    }

    final events = eventStorage.getEvents(firstDay: today, lastDay: today);
    expect(events, hasLength(2));
    for (final event in events) {
      expect((event.period as TimedPeriod).timeZoneId, event.title);
    }
  });

  /// Opens the only event of today, and saves it after [change].
  Future<CalendarEvent> editEvent(
    WidgetTester tester, {
    Future<void> Function()? change,
  }) async {
    await pumpHomePage(tester);
    await tester.tap(find.byType(EventCard));
    await tester.pumpAndSettle();
    await change?.call();
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();

    return eventStorage.getEvents(firstDay: today, lastDay: today).single;
  }

  testWidgets('edited event keeps the time zone it was planned in', (
    tester,
  ) async {
    final period = TimedPeriod(
      start: today.copyWith(hour: 14, minute: 30),
      end: today.copyWith(hour: 15, minute: 45),
      timeZoneId: 'Asia/Tokyo',
    );
    eventStorage.saveEvent(CalendarEvent(title: 'Lunch', period: period));

    final event = await editEvent(
      tester,
      change: () =>
          tester.enterText(find.widgetWithText(TextField, 'Title*'), 'Dinner'),
    );

    expect(event.title, 'Dinner');
    expect(event.period, period);
  });

  testWidgets(
    'all-day event that gets a time has the time zone of the device',
    (tester) async {
      saveEvent(today.day);

      final event = await editEvent(
        tester,
        change: () => tester.tap(find.byType(Switch)),
      );

      expect(
        event.period,
        TimedPeriod(
          start: today.copyWith(hour: 9),
          end: today.copyWith(hour: 10),
          timeZoneId: 'Europe/Berlin',
        ),
      );
    },
  );

  testWidgets('event is shown in the color of its type', (tester) async {
    const color = Color(0xFF4285F4);
    final typeId = eventStorage.saveEventType(
      EventType(title: 'Work', color: color.toARGB32()),
    );
    eventStorage.saveEvent(
      CalendarEvent(
        title: 'Meeting',
        typeId: typeId,
        period: AllDayPeriod(firstDay: today, lastDay: today),
      ),
    );
    await pumpHomePage(tester);

    expect(tester.widget<EventCard>(find.byType(EventCard)).color, color);

    Color? dotColor() {
      final dot = tester.widget<Container>(
        find.descendant(
          of: find.descendant(
            of: cell(today),
            matching: find.byType(EventDots),
          ),
          matching: find.byType(Container),
        ),
      );
      return (dot.decoration! as BoxDecoration).color;
    }

    // On the selected day, the dot has the color of the number instead.
    final colors = Theme.of(tester.element(cell(today))).colorScheme;
    expect(dotColor(), colors.onPrimary);

    final otherDay = DateTime(
      today.year,
      today.month,
      today.day == 15 ? 16 : 15,
    );
    await tester.tap(cell(otherDay));
    await tester.pumpAndSettle();
    expect(dotColor(), color);
  });

  testWidgets('new events and tasks have a reminder', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 1800);
    addTearDown(tester.view.reset);
    await pumpHomePage(tester);

    await openNew(tester, 'Event');
    expect(find.text('1 hour before'), findsOne);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();

    await openNew(tester, 'Task');
    expect(find.text('Same day, 09:00'), findsOne);
  });

  group('tapped notification', () {
    void tapNotification(CalendarEvent event) =>
        notifications.open(NotificationPayload.of(event));

    CalendarEvent saveDaily() {
      final event = CalendarEvent(
        title: 'Training',
        period: AllDayPeriod(firstDay: today, lastDay: today),
        repetition: const RepetitionRule(unit: .day),
      );
      eventStorage.saveEvent(event);
      return event;
    }

    testWidgets('opens its occurrence', (tester) async {
      await pumpHomePage(tester);
      final event = saveDaily();
      final day = DateTime(today.year, today.month, today.day + 3);
      tapNotification(event.copyWith(period: event.period.moveTo(day)));
      await tester.pumpAndSettle();

      final form = tester.widget<EventForm>(find.byType(EventForm));
      expect(form.eventDraft.title, 'Training');
      expect(DateUtils.dateOnly(form.eventDraft.start), day);
    });

    testWidgets('does not replace an open form', (tester) async {
      await pumpHomePage(tester);
      await openNew(tester, 'Event');
      await tester.enterText(find.widgetWithText(TextField, 'Title*'), 'Lunch');
      tapNotification(saveDaily());
      await tester.pumpAndSettle();

      expect(find.byType(EventForm), findsOne);
      expect(find.text('Lunch'), findsOne);
    });
  });
}
