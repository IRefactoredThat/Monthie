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

final class EventDraft({required this.start, required this.end}) {
  String title = '';
  DateTime start, end;
  String location = '';
  String description = '';
  int typeId = EventType.defaultId;
  bool hasTime = true;

  bool get _endsBeforeStart =>
      hasTime ? end.isBefore(start) : end.dayOnly.isBefore(start.dayOnly);

  DraftResult toEvent() {
    if (title.trim().isEmpty) return const InvalidDraft(.missingTitle);
    if (_endsBeforeStart) return const InvalidDraft(.endsBeforeStart);

    return ValidDraft(
      CalendarEvent(
        title: title.trim(),
        location: location.trim(),
        description: description.trim(),
        typeId: typeId,
        period: hasTime
            ? TimedPeriod(start: start, end: end, timeZoneId: 'UTC')
            : AllDayPeriod(firstDay: start, lastDay: end),
      ),
    );
  }
}
