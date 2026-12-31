import 'package:collection/collection.dart';
import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/events/calendar_event.dart';

/// Events arranged by the days they are shown on, from one day to another.
///
/// An event is on each day it covers, and a repeating one on those of each of its
/// occurrences. A task is only on the day it starts. On each day, all-day events come first, then the others by start
/// and title.
final class EventsByDay({
  required Iterable<CalendarEvent> events,
  required DateTime firstDay,
  required DateTime lastDay,
}) {
  this {
    final occurrences = events.expand(
      (event) => event.getOccurrences(firstDay: firstDay, lastDay: lastDay),
    );
    for (final event in occurrences.sorted(_compare)) {
      final period = event.period;
      final firstShownDay = _latest(period.firstDay, firstDay.dayOnly);
      final lastShownDay = _earliest(
        event.isTask ? period.firstDay : period.lastDay,
        lastDay.dayOnly,
      );

      for (
        var day = firstShownDay;
        !day.isAfter(lastShownDay);
        day = day.addDays(1)
      ) {
        _eventsByDay.putIfAbsent(day, () => []).add(event);
      }
    }
  }

  final Map<DateTime, List<CalendarEvent>> _eventsByDay = {};

  /// The events of the day of [date].
  List<CalendarEvent> operator [](DateTime date) =>
      _eventsByDay[date.dayOnly] ?? const [];

  static int _compare(CalendarEvent a, CalendarEvent b) {
    if (a.period.isAllDay != b.period.isAllDay) {
      return a.period.isAllDay ? -1 : 1;
    }

    final byStart = a.period.startUtc.compareTo(b.period.startUtc);
    if (byStart != 0) return byStart;

    final byTitle = compareAsciiLowerCaseNatural(a.title, b.title);
    return byTitle != 0 ? byTitle : a.uid.compareTo(b.uid);
  }

  static DateTime _latest(DateTime a, DateTime b) => a.isAfter(b) ? a : b;

  static DateTime _earliest(DateTime a, DateTime b) => a.isBefore(b) ? a : b;
}
