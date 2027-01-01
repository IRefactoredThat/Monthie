import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/home/event_card.dart';
import 'package:monthie/home/home_page.dart';
import 'package:monthie/home/month_pager.dart';
import 'package:monthie/reminders/reminder_scheduler.dart';
import 'package:monthie/storage/event_storage.dart';

import '../reminders/fake_notifications.dart';

void main() {
  /// Shows the home page on a phone whose width is not a whole number.
  Future<void> pumpPhone(WidgetTester tester) async {
    tester.view.devicePixelRatio = 2.625;
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.padding = const FakeViewPadding(top: 136, bottom: 126);
    addTearDown(tester.view.reset);

    final today = DateTime.now();
    final eventStorage = EventStorage(path: ':memory:');
    addTearDown(eventStorage.dispose);
    for (final title in ['Trip', 'Birthday', 'Holiday']) {
      eventStorage.saveEvent(
        CalendarEvent(
          title: title,
          description: 'A description',
          period: AllDayPeriod(firstDay: today, lastDay: today),
        ),
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: MyHomePage(
          title: 'Calendar',
          eventStorage: eventStorage,
          reminderScheduler: ReminderScheduler(
            eventStorage: eventStorage,
            notifications: FakeNotifications(),
          ),
        ),
      ),
    );
  }

  // Errors while laying out a page fail these tests.
  testWidgets('months can be swiped', (tester) async {
    await pumpPhone(tester);

    await tester.fling(find.byType(MonthPager), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
  });

  testWidgets('last event can be scrolled above the navigation bar', (
    tester,
  ) async {
    await pumpPhone(tester);

    await tester.drag(find.byType(EventCard).first, const Offset(0, -500));
    await tester.pumpAndSettle();

    expect(
      tester.getBottomLeft(find.byType(EventCard).last).dy,
      lessThan((2400 - 126) / 2.625),
    );
  });
}
