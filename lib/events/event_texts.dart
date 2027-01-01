import 'package:intl/intl.dart';
import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';

/// The times of events as text.
abstract final class EventTexts() {
  static final _weekday = DateFormat('E, d MMM');
  static final _day = DateFormat('d MMM');
  static final _time = DateFormat.Hm();

  /// When an event takes place, without the day if it is only on one.
  static String describeTimes(CalendarEvent event) =>
      event.isTask ? _describeTask(event) : _describePeriod(event.period);

  /// What a reminder that is shown on a [day] says about an event.
  static String describeReminder(CalendarEvent event, DateTime day) {
    final period = event.period;
    // The times of an event over several days already have its days.
    final hasDays = !event.isTask && period.firstDay != period.lastDay;

    return [
      if (period.firstDay != day.dayOnly && !hasDays)
        _weekday.format(period.firstDay),
      describeTimes(event),
      if (event.location.isNotEmpty) event.location,
    ].join(' · ');
  }

  static String _describeTask(CalendarEvent task) {
    final period = task.period;
    final start = period.isAllDay ? 'Any time' : _time.format(period.start);
    if (!task.hasDueDate) return start;

    final dueDay = period.isAllDay ? period.lastDay : period.end.dayOnly;
    final due = [
      if (dueDay != period.firstDay) _day.format(dueDay),
      if (!period.isAllDay) _time.format(period.end),
    ].join(' ');
    if (due.isEmpty) return 'Due this day';

    // Without a time, or when due at its start, only the due date is useful.
    return period.isAllDay || period.startUtc == period.endUtc
        ? 'Due $due'
        : '$start · due $due';
  }

  static String _describePeriod(EventPeriod period) {
    final isOneDay = period.firstDay == period.lastDay;

    return switch (period) {
      AllDayPeriod() when isOneDay => 'All day',
      AllDayPeriod(:final firstDay, :final lastDay) =>
        '${_day.format(firstDay)} – ${_day.format(lastDay)}',
      TimedPeriod(:final start, :final end) when isOneDay =>
        '${_time.format(start)} – ${_time.format(end)}',
      TimedPeriod(:final start, :final end) =>
        '${_day.format(start)} ${_time.format(start)} – '
            '${_day.format(end)} ${_time.format(end)}',
    };
  }
}
