import 'package:intl/intl.dart';
import 'package:monthie/events/repetition_rule.dart';

/// Repetition rules as text.
abstract final class RepetitionTexts() {
  static const _ordinals = ['first', 'second', 'third', 'fourth', 'fifth'];

  /// How an event repeats, such as `Every 2 weeks on Mon, Wed`.
  static String describe(RepetitionRule? rule) {
    if (rule == null) return 'Does not repeat';

    final interval = 'Every ${describeInterval(rule)}';
    return switch (rule.unit) {
      .day || .year => interval,
      .week => '$interval on ${_describeWeekdays(rule)}',
      .month => '$interval on ${describeDayOfMonth(rule)}',
    };
  }

  /// The time between repetitions, such as `week` or `2 weeks`.
  static String describeInterval(RepetitionRule rule) => rule.interval == 1
      ? rule.unit.name
      : '${rule.interval} ${rule.unit.name}s';

  /// The day a monthly rule repeats on, such as `the second Tuesday`.
  static String describeDayOfMonth(RepetitionRule rule) =>
      switch (rule.monthlyPattern) {
        .sameDate => 'day ${rule.monthDays.single}',
        .lastDay => 'the last day',
        .sameWeekday || .lastWeekday => _describeWeekday(rule.weekdays.single),
        null => 'certain days',
      };

  /// How often an event takes place, such as `10 times`.
  static String describeCount(int count) =>
      count == 1 ? '1 time' : '$count times';

  /// A short name such as `Mon` for [DateTime.monday].
  static String shortWeekday(int weekday) =>
      DateFormat.E().format(_dayOf(weekday));

  static String _describeWeekdays(RepetitionRule rule) =>
      rule.weekdays.length == DateTime.daysPerWeek
      ? 'all days'
      : rule.weekdays.map((day) => shortWeekday(day.weekday)).join(', ');

  static String _describeWeekday(OrdinalWeekday day) {
    final ordinal = day.ordinal < 0 ? 'last' : _ordinals[day.ordinal - 1];
    return 'the $ordinal ${DateFormat.EEEE().format(_dayOf(day.weekday))}';
  }

  // January 2024 starts on a Monday, so its first days have the same numbers as the weekdays.
  static DateTime _dayOf(int weekday) => DateTime(2024, 1, weekday);
}
