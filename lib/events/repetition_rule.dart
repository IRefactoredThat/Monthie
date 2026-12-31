import 'package:collection/collection.dart';
import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/events/repetition_calculator.dart';

/// The unit of time between the repetitions of an event.
enum RepetitionUnit(final String _ruleName) {
  day('DAILY'),
  week('WEEKLY'),
  month('MONTHLY'),
  year('YEARLY'),
}

/// The day of the month that an event repeats on.
enum MonthlyPattern() {
  /// The same date, such as the 23rd.
  sameDate,

  /// The same weekday, such as the second Tuesday.
  sameWeekday,

  /// The last such weekday, such as the last Friday.
  lastWeekday,

  /// The last day of the month.
  lastDay,
}

/// A weekday in a [RepetitionRule], such as [DateTime.monday].
///
/// The ordinal tells which one of the month: 1 is the first, -1 the last, and 0
/// stands for each.
typedef OrdinalWeekday = ({int ordinal, int weekday});

/// How an event repeats. It is stored as the text of an iCalendar RRULE.
///
/// A day is a local [DateTime] at midnight, as in the month grid.
final class const RepetitionRule({
  required final RepetitionUnit unit,

  /// The number of units between repetitions.
  final int interval = 1,

  /// The number of times the event takes place, or `null` without such a limit.
  final int? count,

  /// The last day the event can start on, or `null` without such a limit.
  final DateTime? lastDay,

  /// The months the rule is limited to, from 1.
  final List<int> months = const [],

  /// The days of the month the rule is limited to, from 1. -1 is the last one.
  final List<int> monthDays = const [],

  /// The weekdays the rule is limited to.
  final List<OrdinalWeekday> weekdays = const [],
}) {
  static const _weekdayNames = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

  /// Creates a rule that repeats an event once per unit, on the day of [start].
  factory RepetitionRule.from(RepetitionUnit unit, DateTime start) =>
      switch (unit) {
        .day => RepetitionRule(unit: unit),
        .week => RepetitionRule(
          unit: unit,
          weekdays: [(ordinal: 0, weekday: start.weekday)],
        ),
        .month => RepetitionRule(unit: unit, monthDays: [start.day]),
        .year => RepetitionRule(
          unit: unit,
          months: [start.month],
          monthDays: [start.day],
        ),
      };

  /// Reads the text that [toString] wrote, or returns `null` if it's invalid.
  static RepetitionRule? tryParse(String text) {
    RepetitionUnit? unit;
    var interval = 1;
    int? count;
    DateTime? lastDay;
    var months = const <int>[];
    var monthDays = const <int>[];
    var weekdays = const <OrdinalWeekday>[];

    try {
      for (final part in text.split(';')) {
        final separator = part.indexOf('=');
        if (separator < 0) return null;

        final value = part.substring(separator + 1);
        switch (part.substring(0, separator)) {
          case 'FREQ':
            unit = RepetitionUnit.values.firstWhereOrNull(
              (unit) => unit._ruleName == value,
            );
          case 'INTERVAL':
            interval = int.parse(value);
          case 'COUNT':
            count = int.parse(value);
          case 'UNTIL':
            lastDay = parseDay(value);
          case 'BYMONTH':
            months = value.split(',').map(int.parse).toList();
          case 'BYMONTHDAY':
            monthDays = value.split(',').map(int.parse).toList();
          case 'BYDAY':
            weekdays = value.split(',').map(_parseWeekday).toList();
          default:
            return null;
        }
      }
    } on FormatException {
      return null;
    }

    if (unit == null || interval < 1 || (count != null && count < 1)) {
      return null;
    }
    return RepetitionRule(
      unit: unit,
      interval: interval,
      count: count,
      lastDay: lastDay,
      months: months,
      monthDays: monthDays,
      weekdays: weekdays,
    );
  }

  static OrdinalWeekday _parseWeekday(String text) {
    final nameStart = text.length - 2;
    final index = nameStart < 0
        ? -1
        : _weekdayNames.indexOf(text.substring(nameStart));
    if (index < 0) throw FormatException('Not a weekday', text);

    return (
      ordinal: nameStart == 0 ? 0 : int.parse(text.substring(0, nameStart)),
      weekday: index + 1,
    );
  }

  /// Which one of its weekday in the month [day] is, from 1.
  static int weekdayOrdinal(DateTime day) =>
      (day.day - 1) ~/ DateTime.daysPerWeek + 1;

  /// The day of the month a monthly rule repeats on, or `null` for other rules.
  MonthlyPattern? get monthlyPattern => switch ((unit, monthDays, weekdays)) {
    (.month, [-1], []) => .lastDay,
    (.month, [_], []) => .sameDate,
    (.month, [], [(ordinal: -1, weekday: _)]) => .lastWeekday,
    (.month, [], [_]) => .sameWeekday,
    _ => null,
  };

  /// Changes the day of the month that a monthly rule repeats on.
  RepetitionRule withMonthlyPattern(MonthlyPattern pattern, DateTime start) =>
      copyWith(
        monthDays: switch (pattern) {
          .sameDate => [start.day],
          .lastDay => const [-1],
          .sameWeekday || .lastWeekday => const [],
        },
        weekdays: switch (pattern) {
          .sameWeekday => [
            (ordinal: weekdayOrdinal(start), weekday: start.weekday),
          ],
          .lastWeekday => [(ordinal: -1, weekday: start.weekday)],
          .sameDate || .lastDay => const [],
        },
      );

  RepetitionRule copyWith({
    int? interval,
    List<int>? months,
    List<int>? monthDays,
    List<OrdinalWeekday>? weekdays,
  }) => RepetitionRule(
    unit: unit,
    interval: interval ?? this.interval,
    count: count,
    lastDay: lastDay,
    months: months ?? this.months,
    monthDays: monthDays ?? this.monthDays,
    weekdays: weekdays ?? this.weekdays,
  );

  /// Changes when the event stops repeating, which is never without a limit.
  RepetitionRule withEnd({int? count, DateTime? lastDay}) => RepetitionRule(
    unit: unit,
    interval: interval,
    count: count,
    lastDay: lastDay,
    months: months,
    monthDays: monthDays,
    weekdays: weekdays,
  );

  /// Adapts the rule to an event that moves from one day to another.
  RepetitionRule moveDay({required DateTime from, required DateTime to}) {
    if (from == to) return this;

    return copyWith(
      months: months.length == 1 && months.single == from.month
          ? [to.month]
          : months,
      monthDays: switch (monthDays) {
        [final day] when day == from.day => [to.day],
        // It is only still the last day if the new one is too.
        [-1] when to.addDays(1).day != 1 => [to.day],
        _ => monthDays,
      },
      weekdays: _moveWeekdays(from, to),
    );
  }

  List<OrdinalWeekday> _moveWeekdays(DateTime from, DateTime to) {
    if (unit == .week) {
      return {
        for (final day in weekdays)
          day.weekday == from.weekday
              ? (ordinal: day.ordinal, weekday: to.weekday)
              : day,
      }.toList();
    }

    if (weekdays case [(:final ordinal, :final weekday)]
        when ordinal != 0 && weekday == from.weekday) {
      final isInLastWeek = to.addDays(DateTime.daysPerWeek).month != to.month;
      return [
        (
          ordinal: ordinal == -1 && isInLastWeek ? -1 : weekdayOrdinal(to),
          weekday: to.weekday,
        ),
      ];
    }
    return weekdays;
  }

  /// Changes the days to those in another time zone, in which the event isn't on
  /// the day [from] but on [to].
  RepetitionRule shiftDays({required DateTime from, required DateTime to}) {
    final dayCount = from.daysUntil(to);
    if (dayCount == 0) return this;

    final shifted = switch (unit) {
      .day || .week => copyWith(
        weekdays: [
          for (final (:ordinal, :weekday) in weekdays)
            (
              ordinal: ordinal,
              weekday: (weekday - 1 + dayCount) % DateTime.daysPerWeek + 1,
            ),
        ],
      ),
      .month || .year => moveDay(from: from, to: to),
    };
    return shifted.withEnd(count: count, lastDay: lastDay?.addDays(dayCount));
  }

  /// The first day from [start] on which the rule matches, or [start] if there
  /// is none.
  DateTime getFirstMatchingDay(DateTime start) =>
      RepetitionCalculator(rule: this, start: start).getFirstMatchingDay();

  /// The days from [firstDay] to [lastDay] on which an event starts that first
  /// takes place on [start], which is always one of them.
  Iterable<DateTime> getDays({
    required DateTime start,
    required DateTime firstDay,
    required DateTime lastDay,
  }) => RepetitionCalculator(
    rule: this,
    start: start,
  ).getDays(firstDay: firstDay, lastDay: lastDay);

  @override
  String toString() => [
    'FREQ=${unit._ruleName}',
    if (interval != 1) 'INTERVAL=$interval',
    if (count case final count?) 'COUNT=$count',
    if (lastDay case final lastDay?) 'UNTIL=${formatDay(lastDay)}',
    if (months.isNotEmpty) 'BYMONTH=${months.join(',')}',
    if (monthDays.isNotEmpty) 'BYMONTHDAY=${monthDays.join(',')}',
    if (weekdays.isNotEmpty)
      'BYDAY=${[for (final (:ordinal, :weekday) in weekdays) '${ordinal == 0 ? '' : ordinal}${_weekdayNames[weekday - 1]}'].join(',')}',
  ].join(';');

  @override
  bool operator ==(Object other) =>
      other is RepetitionRule && other.toString() == toString();

  @override
  int get hashCode => toString().hashCode;
}
