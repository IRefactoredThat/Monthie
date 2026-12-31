import 'dart:math';

import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/calendar/month_grid.dart';
import 'package:monthie/events/repetition_rule.dart';

/// Finds the days on which an event starts that repeats by a [RepetitionRule].
final class const RepetitionCalculator({
  required final RepetitionRule _rule,

  /// The first day of the event.
  required final DateTime _start,
}) {
  /// See [RepetitionRule.getFirstMatchingDay].
  DateTime getFirstMatchingDay() =>
      _getMatchingDays(
        _start,
        MonthGrid.lastAllowedDay,
      ).where((day) => !day.isBefore(_start)).firstOrNull ??
      _start;

  /// See [RepetitionRule.getDays].
  Iterable<DateTime> getDays({
    required DateTime firstDay,
    required DateTime lastDay,
  }) sync* {
    if (!_start.isBefore(firstDay) && !_start.isAfter(lastDay)) yield _start;

    final maxCount = _rule.count;
    var count = 1;

    // Only a limited number of times has to be counted from the start.
    for (final day in _getMatchingDays(
      maxCount == null ? firstDay : _start,
      _earliest(lastDay, _rule.lastDay ?? lastDay),
    )) {
      if (!day.isAfter(_start)) continue;

      count++;
      if (maxCount != null && count > maxCount) return;
      if (!day.isBefore(firstDay)) yield day;
    }
  }

  // The days can begin before the first one, but not end after the last one.
  Iterable<DateTime> _getMatchingDays(
    DateTime firstDay,
    DateTime lastDay,
  ) sync* {
    // Also ends the search of a rule that never matches.
    final end = _earliest(lastDay, MonthGrid.lastAllowedDay);

    for (var index = _getFirstPeriodIndex(firstDay); ; index++) {
      final periodStart = _getPeriodStart(index);
      if (periodStart.isAfter(end)) return;

      final dayCount = periodStart.daysUntil(_getPeriodEnd(periodStart));
      for (var i = 0; i < dayCount; i++) {
        final day = periodStart.addDays(i);
        if (day.isAfter(end)) return;
        if (_matches(day)) yield day;
      }
    }
  }

  int _getFirstPeriodIndex(DateTime day) {
    final unitCount = switch (_rule.unit) {
      .day => _start.daysUntil(day),
      .week => _start.daysUntil(day) ~/ DateTime.daysPerWeek,
      .month =>
        (day.year - _start.year) * DateTime.monthsPerYear +
            day.month -
            _start.month,
      .year => day.year - _start.year,
    };

    // One earlier, as the start can be in the middle of its own period.
    return max(0, unitCount ~/ _rule.interval - 1);
  }

  DateTime _getPeriodStart(int index) {
    final unitCount = index * _rule.interval;
    return switch (_rule.unit) {
      .day => _start.addDays(unitCount),
      .week => _start.addDays(
        DateTime.monday - _start.weekday + unitCount * DateTime.daysPerWeek,
      ),
      .month => DateTime(_start.year, _start.month + unitCount),
      .year => DateTime(_start.year + unitCount),
    };
  }

  DateTime _getPeriodEnd(DateTime periodStart) => switch (_rule.unit) {
    .day => periodStart.addDays(1),
    .week => periodStart.addDays(DateTime.daysPerWeek),
    .month => DateTime(periodStart.year, periodStart.month + 1),
    .year => DateTime(periodStart.year + 1),
  };

  bool _matches(DateTime day) {
    final daysInMonth = DateTime(day.year, day.month + 1, 0).day;
    final daysToMonthEnd = daysInMonth - day.day;

    bool matchesWeekday(OrdinalWeekday other) =>
        other.weekday == day.weekday &&
        (other.ordinal == 0 ||
            other.ordinal == RepetitionRule.weekdayOrdinal(day) ||
            other.ordinal == -(daysToMonthEnd ~/ DateTime.daysPerWeek + 1));

    return (_rule.months.isEmpty || _rule.months.contains(day.month)) &&
        (_rule.monthDays.isEmpty ||
            _rule.monthDays.contains(day.day) ||
            _rule.monthDays.contains(-(daysToMonthEnd + 1))) &&
        (_rule.weekdays.isEmpty || _rule.weekdays.any(matchesWeekday));
  }

  static DateTime _earliest(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
}
