import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/event_type.dart';

final class EventDraft({required this.start, required this.end}) {
  String title = '';
  DateTime start, end;
  String location = '';
  String description = '';
  int typeId = EventType.defaultId;
  bool hasTime = true;

  /// The event, or `null` without a title.
  CalendarEvent? toEvent() {
    if (title.trim().isEmpty) return null;
    if (start.isAfter(end)) return null;

    return CalendarEvent(
      title: title.trim(),
      location: location.trim(),
      description: description.trim(),
      typeId: typeId,
      period: hasTime
          ? TimedPeriod(start: start, end: end, timeZoneId: 'UTC')
          : AllDayPeriod(firstDay: start, lastDay: end),
    );
  }
}
