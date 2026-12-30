import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/event_type.dart';

enum DraftError() {
  missingTitle,
  endsBeforeStart,
}

sealed class const DraftResult() {}

final class const ValidDraft(final CalendarEvent event) extends DraftResult;

final class const InvalidDraft(final DraftError error) extends DraftResult;

final class EventDraft({
  required this.start,
  required this.end,
  required final String timeZoneId,

  /// The [CalendarEvent.uid] of the edited event, or `null` for a new event.
  final String? uid,
}) {
  String title = '';
  DateTime start, end;
  String location = '';
  String description = '';
  int typeId = EventType.defaultId;
  bool _isAllDay = false;
  bool _endedAtMidnight = false;

  bool get _endsBeforeStart =>
      _isAllDay ? end.dayOnly.isBefore(start.dayOnly) : end.isBefore(start);

  /// Moves the start, and the end by the same number of days and clock time.
  void moveStart(DateTime newStart) {
    final length = _asUtc(end).difference(_asUtc(start));
    start = newStart;
    // An end before the start is a mistake, so there is no duration to add.
    if (!length.isNegative) {
      end = _asLocal(_asUtc(newStart).add(length));
    }
  }

  static DateTime _asUtc(DateTime date) => date.copyWith(isUtc: true);

  static DateTime _asLocal(DateTime date) => date.copyWith(isUtc: false);

  /// Whether the event covers whole days.
  bool get isAllDay => _isAllDay;

  /// Turns whole days on or off, and keeps the end on the same last day.
  void setAllDay(bool value) {
    if (value == _isAllDay) return;
    _isAllDay = value;

    if (value) {
      _endedAtMidnight = end == end.dayOnly && end.isAfter(start);
      if (_endedAtMidnight) {
        // midnight would count as next day so keep end at previous day
        end = end.subtract(const Duration(microseconds: 1));
      }
    } else if (_endedAtMidnight) {
      end = DateTime(end.year, end.month, end.day + 1);
    }
  }

  DraftResult toEvent() {
    if (title.trim().isEmpty) return const InvalidDraft(.missingTitle);
    if (_endsBeforeStart) return const InvalidDraft(.endsBeforeStart);

    return ValidDraft(
      CalendarEvent(
        uid: uid,
        title: title.trim(),
        location: location.trim(),
        description: description.trim(),
        typeId: typeId,
        period: _isAllDay
            ? AllDayPeriod(firstDay: start, lastDay: end)
            : TimedPeriod(start: start, end: end, timeZoneId: timeZoneId),
      ),
    );
  }

  static EventDraft fromEvent(CalendarEvent event, String timeZoneId) {
    final period = event.period;
    final draft = EventDraft(
      uid: event.uid,
      start: period.isAllDay ? period.firstDay.copyWith(hour: 9) : period.start,
      end: period.isAllDay ? period.lastDay.copyWith(hour: 10) : period.end,
      timeZoneId: timeZoneId,
    );
    draft.description = event.description;
    // Not [setAllDay], as the end is already on the last day.
    draft._isAllDay = period.isAllDay;
    draft.location = event.location;
    draft.title = event.title;
    draft.typeId = event.typeId;
    return draft;
  }
}
