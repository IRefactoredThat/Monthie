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

  test('all-day period keeps its number of days when moved', () {
    // Daylight saving starts in the meantime in Berlin.
    final period = AllDayPeriod(
      firstDay: DateTime(2026, 3, 27),
      lastDay: DateTime(2026, 3, 30),
    );

    expect(
      period.moveTo(DateTime(2026, 12, 30)),
      AllDayPeriod(
        firstDay: DateTime(2026, 12, 30),
        lastDay: DateTime(2027, 1, 2),
      ),
    );
  });

  group('timed period moved', () {
    TimedPeriod inBerlin(DateTime startUtc) => TimedPeriod(
      start: startUtc,
      end: startUtc.add(const Duration(hours: 1)),
      timeZoneId: 'Europe/Berlin',
    );
    // 18:00 in Berlin.
    final winter = inBerlin(DateTime.utc(2026, 1, 15, 17));

    test('into summer keeps its time in its own time zone', () {
      expect(
        winter.moveTo(DateTime(2026, 7, 15)),
        inBerlin(DateTime.utc(2026, 7, 15, 16)),
      );
    });

    test('to a day that skips its time starts after the gap', () {
      final night = inBerlin(DateTime.utc(2026, 1, 15, 1, 30));

      expect(
        night.moveTo(DateTime(2026, 3, 29)),
        inBerlin(DateTime.utc(2026, 3, 29, 1, 30)),
      );
    });

    test('to its own day stays the same', () {
      expect(winter.plannedDay, DateTime(2026, 1, 15));
      expect(winter.moveTo(DateTime(2026, 1, 15)), same(winter));
    });

    test('in an unknown time zone is moved in UTC', () {
      final period = TimedPeriod(
        start: DateTime.utc(2026, 1, 15, 17),
        end: DateTime.utc(2026, 1, 15, 18),
        timeZoneId: 'Nowhere',
      );

      expect(
        period.moveTo(DateTime(2026, 7, 15)).startUtc,
        DateTime.utc(2026, 7, 15, 17),
      );
    });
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
