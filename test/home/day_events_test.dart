import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/calendar/events_by_day.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/home/day_events.dart';

void main() {
  Future<void> pumpDay(
    WidgetTester tester,
    DateTime date,
    EventPeriod period,
  ) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: DayEvents(
          date: date,
          events: EventsByDay(
            events: [
              CalendarEvent(
                id: 1,
                title: 'Trip',
                description: 'Bring snacks',
                period: period,
              ),
            ],
            firstDay: DateTime(2026),
            lastDay: DateTime(2028),
          )[date],
        ),
      ),
    ),
  );

  testWidgets('event is shown on each of its days, also in another year', (
    tester,
  ) async {
    final period = AllDayPeriod(
      firstDay: DateTime(2026, 12, 30),
      lastDay: DateTime(2027, 1, 2),
    );

    for (var day = 30; day <= 33; day++) {
      await pumpDay(tester, DateTime(2026, 12, day), period);

      expect(find.text('Trip'), findsOne);
      expect(find.text('30 Dec – 2 Jan'), findsOne);
      expect(find.text('Bring snacks'), findsOne);
    }

    await pumpDay(tester, DateTime(2027, 1, 3), period);
    expect(find.text('Trip'), findsNothing);
    expect(find.text('Nothing planned'), findsOne);
  });

  for (final (period, text) in [
    (
      AllDayPeriod(
        firstDay: DateTime(2026, 5, 5),
        lastDay: DateTime(2026, 5, 5),
      ),
      'All day',
    ),
    (
      TimedPeriod(
        start: DateTime(2026, 5, 5, 9, 30),
        end: DateTime(2026, 5, 5, 10),
        timeZoneId: 'UTC',
      ),
      '09:30 – 10:00',
    ),
    (
      TimedPeriod(
        start: DateTime(2026, 5, 5, 22),
        end: DateTime(2026, 5, 6, 1),
        timeZoneId: 'UTC',
      ),
      '5 May 22:00 – 6 May 01:00',
    ),
  ]) {
    testWidgets('time is shown as $text', (tester) async {
      await pumpDay(tester, DateTime(2026, 5, 5), period);

      expect(find.text(text), findsOne);
    });
  }
}
