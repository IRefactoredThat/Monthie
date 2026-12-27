import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/event_type.dart';

final class EventDraft({required DateTime day}) {
  String title = '';
  EventPeriod period = AllDayPeriod(firstDay: day, lastDay: day);
  String location = '';
  String description = '';
  int typeId = EventType.defaultId;

  /// The event, or `null` without a title.
  CalendarEvent? toEvent() {
    if (title.trim().isEmpty) return null;

    return CalendarEvent(
      title: title.trim(),
      location: location.trim(),
      description: description.trim(),
      typeId: typeId,
      period: period,
    );
  }
}
