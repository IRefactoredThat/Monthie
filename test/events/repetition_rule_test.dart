import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/calendar/month_grid.dart';
import 'package:monthie/events/repetition_rule.dart';

void main() {
  // The fourth of five Wednesdays in its month.
  final start = DateTime(2026, 12, 23);

  RepetitionRule parse(String text) => RepetitionRule.tryParse(text)!;

  /// The first days of an event with a rule, such as `12-23 12-30`.
  String firstDays(RepetitionRule rule, int count) => rule
      .getDays(
        start: start,
        firstDay: MonthGrid.firstAllowedDay,
        lastDay: MonthGrid.lastAllowedDay,
      )
      .take(count)
      .map(DateFormat('MM-dd').format)
      .join(' ');

  for (final (text, expected) in [
    ('FREQ=DAILY;INTERVAL=3', '12-23 12-26 12-29 01-01'),
    ('FREQ=DAILY;BYDAY=MO,TU,WE,TH,FR', '12-23 12-24 12-25 12-28'),
    ('FREQ=WEEKLY;BYDAY=WE', '12-23 12-30 01-06 01-13'),
    ('FREQ=WEEKLY;BYDAY=MO,WE', '12-23 12-28 12-30 01-04'),
    ('FREQ=WEEKLY;INTERVAL=2;BYDAY=WE,SU', '12-23 12-27 01-06 01-10'),
    ('FREQ=MONTHLY;BYMONTHDAY=23', '12-23 01-23 02-23 03-23'),
    ('FREQ=MONTHLY;BYMONTHDAY=31', '12-23 12-31 01-31 03-31'),
    ('FREQ=MONTHLY;BYMONTHDAY=-1', '12-23 12-31 01-31 02-28'),
    ('FREQ=MONTHLY;BYDAY=4WE', '12-23 01-27 02-24 03-24'),
    ('FREQ=MONTHLY;BYDAY=-1WE', '12-23 12-30 01-27 02-24'),
    ('FREQ=YEARLY;BYMONTH=12;BYMONTHDAY=23', '12-23 12-23 12-23 12-23'),
    ('FREQ=YEARLY;BYMONTH=3;BYDAY=-1SU', '12-23 03-28 03-26 03-25'),
    ('FREQ=WEEKLY;COUNT=2;BYDAY=WE', '12-23 12-30'),
    ('FREQ=WEEKLY;UNTIL=20270106;BYDAY=WE', '12-23 12-30 01-06'),
    // Never matches, so the search has to end.
    ('FREQ=YEARLY;BYMONTH=2;BYMONTHDAY=30', '12-23'),
  ]) {
    test('$text is on $expected', () {
      expect(firstDays(parse(text), 4), expected);
    });
  }

  test('leap day is skipped in other years', () {
    final leapDay = DateTime(2024, 2, 29);

    expect(
      RepetitionRule.from(.year, leapDay).getDays(
        start: leapDay,
        firstDay: DateTime(2020),
        lastDay: DateTime(2033),
      ),
      [leapDay, DateTime(2028, 2, 29), DateTime(2032, 2, 29)],
    );
  });

  for (final text in [
    'FREQ=DAILY;INTERVAL=5',
    'FREQ=WEEKLY;INTERVAL=3;BYDAY=MO,FR,SU',
    'FREQ=MONTHLY;INTERVAL=5;BYDAY=2TU',
    'FREQ=YEARLY;INTERVAL=2;BYMONTH=12;BYMONTHDAY=23',
    'FREQ=WEEKLY;COUNT=200;BYDAY=WE',
  ]) {
    test('$text has the same days in a range far from the start', () {
      final rule = parse(text);
      final allDays = rule
          .getDays(start: start, firstDay: start, lastDay: DateTime(2039))
          .toList();

      for (
        var firstDay = start.addDays(-20);
        firstDay.year < 2038;
        firstDay = firstDay.addDays(17)
      ) {
        final lastDay = firstDay.addDays(40);
        expect(
          rule.getDays(start: start, firstDay: firstDay, lastDay: lastDay),
          allDays.where(
            (day) => !day.isBefore(firstDay) && !day.isAfter(lastDay),
          ),
        );
      }
    });
  }

  for (final text in [
    'FREQ=MONTHLY;INTERVAL=2;COUNT=5;BYMONTH=1,3;BYDAY=-1MO,2TU',
    'FREQ=WEEKLY;UNTIL=20270106;BYDAY=WE',
    'FREQ=YEARLY;BYMONTH=12;BYMONTHDAY=23',
  ]) {
    test('$text is read back unchanged', () {
      final rule = parse(text);

      expect(rule.toString(), text);
      expect(parse(text), rule);
      expect(parse(text).hashCode, rule.hashCode);
    });
  }

  for (final text in [
    '',
    'nonsense',
    'COUNT=3',
    'FREQ=HOURLY',
    'FREQ=DAILY;INTERVAL=0',
    'FREQ=DAILY;COUNT=0',
    'FREQ=DAILY;UNTIL=tomorrow',
    'FREQ=WEEKLY;BYDAY=M',
    'FREQ=WEEKLY;BYDAY=XX',
    'FREQ=YEARLY;BYWEEKNO=20',
  ]) {
    test('"$text" is not a rule', () {
      expect(RepetitionRule.tryParse(text), isNull);
    });
  }

  for (final (unit, expected) in [
    (RepetitionUnit.day, 'FREQ=DAILY'),
    (RepetitionUnit.week, 'FREQ=WEEKLY;BYDAY=WE'),
    (RepetitionUnit.month, 'FREQ=MONTHLY;BYMONTHDAY=23'),
    (RepetitionUnit.year, 'FREQ=YEARLY;BYMONTH=12;BYMONTHDAY=23'),
  ]) {
    test('new rule of a ${unit.name} repeats on the day of the start', () {
      expect(RepetitionRule.from(unit, start).toString(), expected);
    });
  }

  for (final (pattern, expected) in [
    (MonthlyPattern.sameDate, '12-23 01-23 02-23'),
    (MonthlyPattern.sameWeekday, '12-23 01-27 02-24'),
    (MonthlyPattern.lastWeekday, '12-23 12-30 01-27'),
    (MonthlyPattern.lastDay, '12-23 12-31 01-31'),
  ]) {
    test('monthly pattern ${pattern.name} is recognized', () {
      final rule = RepetitionRule.from(
        .month,
        start,
      ).withMonthlyPattern(pattern, start);

      expect(rule.monthlyPattern, pattern);
      expect(firstDays(rule, 3), expected);
    });
  }

  for (final text in [
    'FREQ=WEEKLY;BYDAY=WE',
    'FREQ=MONTHLY;BYMONTHDAY=1,2',
    'FREQ=MONTHLY;BYDAY=1MO,2MO',
    'FREQ=MONTHLY;BYMONTHDAY=13;BYDAY=FR',
  ]) {
    test('$text has no monthly pattern', () {
      expect(parse(text).monthlyPattern, isNull);
    });
  }

  group('rule moves with the event', () {
    for (final (to, text, expected) in [
      (DateTime(2026, 12, 31), 'WEEKLY;BYDAY=WE', 'WEEKLY;BYDAY=TH'),
      (DateTime(2026, 12, 31), 'WEEKLY;BYDAY=MO,WE', 'WEEKLY;BYDAY=MO,TH'),
      (DateTime(2026, 12, 31), 'WEEKLY;BYDAY=WE,TH', 'WEEKLY;BYDAY=TH'),
      (
        DateTime(2026, 12, 31),
        'MONTHLY;BYMONTHDAY=23',
        'MONTHLY;BYMONTHDAY=31',
      ),
      (DateTime(2026, 12, 31), 'MONTHLY;BYDAY=4WE', 'MONTHLY;BYDAY=5TH'),
      (
        DateTime(2027, 1, 27),
        'YEARLY;BYMONTH=12;BYMONTHDAY=23',
        'YEARLY;BYMONTH=1;BYMONTHDAY=27',
      ),
      (DateTime(2027, 1, 27), 'MONTHLY;BYMONTHDAY=-1', 'MONTHLY;BYMONTHDAY=27'),
      (DateTime(2027, 1, 31), 'MONTHLY;BYMONTHDAY=-1', 'MONTHLY;BYMONTHDAY=-1'),
      (DateTime(2027, 1, 31), 'MONTHLY;BYDAY=-1WE', 'MONTHLY;BYDAY=-1SU'),
      (DateTime(2027, 1, 7), 'MONTHLY;BYDAY=-1WE', 'MONTHLY;BYDAY=1TH'),
      (DateTime(2027, 1, 27), 'MONTHLY;BYDAY=2MO', 'MONTHLY;BYDAY=2MO'),
      (DateTime(2026, 12, 23), 'WEEKLY;BYDAY=WE', 'WEEKLY;BYDAY=WE'),
    ]) {
      test('to ${formatDay(to)}: $text', () {
        expect(
          parse('FREQ=$text').moveDay(from: start, to: to).toString(),
          'FREQ=$expected',
        );
      });
    }
  });

  for (final (text, expected) in [
    ('FREQ=DAILY;BYDAY=SA,SU', 'FREQ=DAILY;BYDAY=SU,MO'),
    ('FREQ=WEEKLY;BYDAY=TU,WE', 'FREQ=WEEKLY;BYDAY=WE,TH'),
    ('FREQ=MONTHLY;BYMONTHDAY=23', 'FREQ=MONTHLY;BYMONTHDAY=24'),
    (
      'FREQ=WEEKLY;UNTIL=20261231;BYDAY=WE',
      'FREQ=WEEKLY;UNTIL=20270101;BYDAY=TH',
    ),
  ]) {
    test('$text shifts to another time zone', () {
      final nextDay = start.addDays(1);
      final shifted = parse(text).shiftDays(from: start, to: nextDay);

      expect(shifted.toString(), expected);
      expect(shifted.shiftDays(from: nextDay, to: start).toString(), text);
    });
  }

  for (final (text, expected) in [
    ('FREQ=WEEKLY;BYDAY=MO', DateTime(2026, 12, 28)),
    ('FREQ=WEEKLY;BYDAY=WE', DateTime(2026, 12, 23)),
    ('FREQ=YEARLY;BYMONTH=2;BYMONTHDAY=30', DateTime(2026, 12, 23)),
  ]) {
    test('first day of $text is ${formatDay(expected)}', () {
      expect(parse(text).getFirstMatchingDay(start), expected);
    });
  }
}
