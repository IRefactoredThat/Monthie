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
  bool hasTime = true;

  bool get _endsBeforeStart =>
      hasTime ? end.isBefore(start) : end.dayOnly.isBefore(start.dayOnly);

  void moveStart(DateTime newStart) {
    final length = end.difference(start);
    start = newStart;
    // An end before the start is a mistake, so there is no length to keep.
    if (!length.isNegative) {
      end = newStart.add(length);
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
        period: hasTime
            ? TimedPeriod(start: start, end: end, timeZoneId: timeZoneId)
            : AllDayPeriod(firstDay: start, lastDay: end),
      ),
    );
  }

  static EventDraft fromEvent(CalendarEvent event, String timeZoneId) {
    final period = event.period;
    final draft = EventDraft(
      uid: event.uid,
      start: period.start,
      // The end of an all-day period is midnight after its last day.
      end: period.isAllDay ? period.lastDay : period.end,
      timeZoneId: timeZoneId,
    );
    draft.description = event.description;
    draft.hasTime = !period.isAllDay;
    draft.location = event.location;
    draft.title = event.title;
    draft.typeId = event.typeId;
    return draft;
  }
}
