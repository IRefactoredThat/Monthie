import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/events/event_period.dart';

void main() {
  TimedPeriod timed(DateTime start, DateTime end) =>
      TimedPeriod(start: start, end: end, timeZoneId: 'Europe/Berlin');

  EventPeriod storeAndRead(EventPeriod period) => EventPeriod.fromStorage(
    startUtc: period.startUtc,
    endUtc: period.endUtc,
    isAllDay: period.isAllDay,
    timeZoneId: switch (period) {
      AllDayPeriod() => 'UTC',
      TimedPeriod(:final timeZoneId) => timeZoneId,
    },
  );

  test('timed period keeps its local times', () {
    final start = DateTime(2026, 7, 1, 9, 30);
    final end = DateTime(2026, 7, 1, 10, 30);
    final period = timed(start, end);

    expect(period.start, start);
    expect(period.end, end);
    expect(period.startUtc, start.toUtc());
    expect(period.isAllDay, isFalse);
  });

  test('timed period past midnight is on both days', () {
    final period = timed(DateTime(2026, 5, 5, 22), DateTime(2026, 5, 6, 1));

    expect(period.firstDay, DateTime(2026, 5, 5));
    expect(period.lastDay, DateTime(2026, 5, 6));
  });

  test('period that ends at midnight is not on the next day', () {
    final period = timed(DateTime(2026, 5, 5, 22), DateTime(2026, 5, 6));

    expect(period.lastDay, DateTime(2026, 5, 5));
  });

  test('period without duration at midnight is on its day', () {
    final midnight = DateTime(2026, 5, 5);

    expect(timed(midnight, midnight).lastDay, midnight);
  });

  test('all-day period is stored as dates at midnight UTC', () {
    final period = AllDayPeriod(
      firstDay: DateTime(2026, 12, 24, 15),
      lastDay: DateTime(2026, 12, 26, 9),
    );

    expect(period.firstDay, DateTime(2026, 12, 24));
    expect(period.lastDay, DateTime(2026, 12, 26));
    expect(period.startUtc, DateTime.utc(2026, 12, 24));
    expect(period.endUtc, DateTime.utc(2026, 12, 27));
    expect(period.isAllDay, isTrue);
  });

  test('all-day period does not end before it starts', () {
    final period = AllDayPeriod(
      firstDay: DateTime(2026, 12, 24),
      lastDay: DateTime(2026, 12, 20),
    );

    expect(period.lastDay, DateTime(2026, 12, 24));
  });

  test('periods stay the same when stored and read', () {
    for (final period in [
      timed(DateTime(2026, 7, 1, 9), DateTime(2026, 7, 1, 10)),
      // Daylight saving starts on the last day in Berlin.
      AllDayPeriod(
        firstDay: DateTime(2026, 3, 27),
        lastDay: DateTime(2026, 3, 29),
      ),
    ]) {
      final readPeriod = storeAndRead(period);

      expect(readPeriod, period);
      expect(readPeriod.hashCode, period.hashCode);
    }
  });
}
