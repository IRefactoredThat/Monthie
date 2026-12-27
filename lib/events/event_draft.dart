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
}
