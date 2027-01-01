import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/reminders/reminder_texts.dart';
import 'package:monthie/reminders/reminder_times.dart';

void main() {
  for (final (times, isAllDay, expected) in [
    ([10, 1440], true, [-540, 900]),
    ([-540, 900, 360], false, [0, 1440]),
    (<int>[], true, <int>[]),
  ]) {
    test('$times become $expected with a change of all day', () {
      expect(ReminderTimes.convert(times, isAllDay: isAllDay), expected);
    });
  }

  test('time of an all-day event keeps its day', () {
    for (final (dayCount, hour) in [(0, 0), (0, 23), (1, 0), (3, 20)]) {
      final minutes = ReminderTimes.createAllDay(dayCount, hour: hour);
      expect(ReminderTimes.getDaysBefore(minutes), dayCount);
    }
  });

  test('offered times are in order and within the limit', () {
    for (final times in [ReminderTimes.timed, ReminderTimes.allDay]) {
      expect(times.isSorted((a, b) => a.compareTo(b)), isTrue);
      expect(times.last, lessThan(ReminderTimes.maxMinutes));
    }
    expect(ReminderTimes.allDay.map(ReminderTimes.getDaysBefore), [0, 1, 2, 7]);
  });

  test('times are described with the largest unit that fits', () {
    String timed(int minutes) =>
        ReminderTexts.describe(minutes, isAllDay: false);
    String allDay(int minutes) =>
        ReminderTexts.describe(minutes, isAllDay: true);

    expect(timed(0), 'At the start');
    expect(timed(1), '1 minute before');
    expect(timed(90), '90 minutes before');
    expect(timed(120), '2 hours before');
    expect(timed(1440), '1 day before');
    expect(timed(20160), '2 weeks before');
    expect(allDay(-540), 'Same day, 09:00');
    expect(allDay(0), 'Same day, 00:00');
    expect(
      allDay(ReminderTimes.createAllDay(1, hour: 20, minute: 30)),
      '1 day before, 20:30',
    );
    expect(allDay(ReminderTimes.createAllDay(7)), '1 week before, 09:00');
  });

  test('coming reminder is described relative to today', () {
    final now = DateTime(2026, 12, 23, 22);
    String describe(DateTime reminder, {bool isNew = true}) =>
        ReminderTexts.describeComing(reminder, now: now, isNew: isNew);

    expect(
      describe(DateTime(2026, 12, 23, 23)),
      'First reminder today at 23:00',
    );
    expect(
      describe(DateTime(2026, 12, 24, 1), isNew: false),
      'Next reminder tomorrow at 01:00',
    );
    expect(
      describe(DateTime(2026, 12, 28, 9)),
      'First reminder on Mon, 28 Dec at 09:00',
    );
    expect(
      describe(DateTime(2027, 1, 4, 9)),
      'First reminder on Mon, 4 Jan 2027 at 09:00',
    );
  });
}
