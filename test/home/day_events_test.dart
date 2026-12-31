import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/calendar/events_by_day.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/home/day_events.dart';
import 'package:monthie/home/event_card.dart';

void main() {
  Future<void> pumpDay(
    WidgetTester tester,
    DateTime date,
    EventPeriod period, {
    String location = '',
    ValueChanged<CalendarEvent>? onEventTap,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: DayEvents(
          date: date,
          typeColors: const {},
          onEventTap: onEventTap ?? (_) {},
          onCompletionToggled: (_) {},
          events: EventsByDay(
            events: [
              CalendarEvent(
                title: 'Trip',
                description: 'Bring snacks',
                location: location,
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

  for (final (period, hasDueDate, text) in [
    (
      AllDayPeriod(
        firstDay: DateTime(2026, 5, 5),
        lastDay: DateTime(2026, 5, 5),
      ),
      false,
      'Any time',
    ),
    (
      AllDayPeriod(
        firstDay: DateTime(2026, 5, 5),
        lastDay: DateTime(2026, 5, 5),
      ),
      true,
      'Due this day',
    ),
    (
      AllDayPeriod(
        firstDay: DateTime(2026, 5, 5),
        lastDay: DateTime(2026, 5, 8),
      ),
      true,
      'Due 8 May',
    ),
    (
      TimedPeriod(
        start: DateTime(2026, 5, 5, 9),
        end: DateTime(2026, 5, 5, 9),
        timeZoneId: 'UTC',
      ),
      false,
      '09:00',
    ),
    (
      TimedPeriod(
        start: DateTime(2026, 5, 5, 9),
        end: DateTime(2026, 5, 5, 9),
        timeZoneId: 'UTC',
      ),
      true,
      'Due 09:00',
    ),
    (
      TimedPeriod(
        start: DateTime(2026, 5, 5, 9),
        end: DateTime(2026, 5, 6),
        timeZoneId: 'UTC',
      ),
      true,
      '09:00 · due 6 May 00:00',
    ),
  ]) {
    testWidgets('time of a task is shown as $text', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: EventCard(
              event: CalendarEvent(
                title: 'Shopping',
                period: period,
                isTask: true,
                hasDueDate: hasDueDate,
              ),
              color: Colors.blue,
              onTap: () {},
              onCompletionToggled: () {},
            ),
          ),
        ),
      );

      expect(find.text(text), findsOne);
    });
  }

  final oneDay = AllDayPeriod(
    firstDay: DateTime(2026, 5, 5),
    lastDay: DateTime(2026, 5, 5),
  );

  testWidgets('location is only shown when there is one', (tester) async {
    await pumpDay(tester, DateTime(2026, 5, 5), oneDay);
    expect(find.byIcon(Icons.location_on), findsNothing);

    await pumpDay(tester, DateTime(2026, 5, 5), oneDay, location: 'Cafe');
    expect(find.byIcon(Icons.location_on), findsOne);
    expect(find.text('Cafe'), findsOne);
  });

  testWidgets('tapped event is passed on', (tester) async {
    final tapped = <CalendarEvent>[];
    await pumpDay(tester, DateTime(2026, 5, 5), oneDay, onEventTap: tapped.add);
    await tester.tap(find.text('Trip'));

    expect(tapped.single.title, 'Trip');
  });

  testWidgets('long location stays on one line', (tester) async {
    await pumpDay(tester, DateTime(2026, 5, 5), oneDay, location: 'Cafe');
    final height = tester.getSize(find.text('Cafe')).height;

    // An overflowing row would also fail this test.
    final location = 'A very long address ' * 20;
    await pumpDay(tester, DateTime(2026, 5, 5), oneDay, location: location);

    expect(tester.getSize(find.text(location)).height, height);
  });
}
