import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/event_type.dart';
import 'package:monthie/events/repetition_rule.dart';

enum DraftError() {
  missingTitle,
  endsBeforeStart,
}

sealed class const DraftResult() {}

final class const ValidDraft(final CalendarEvent event) extends DraftResult;

final class const InvalidDraft(final DraftError error) extends DraftResult;

/// The values of an [EventDraft] that the user can change.
typedef _DraftValues = ({
  String title,
  DateTime start,
  DateTime end,
  bool isAllDay,
  String location,
  String description,
  int typeId,
  RepetitionRule? repetition,
});

final class EventDraft({
  required this.start,
  required this.end,
  required final String _timeZoneId,

  /// The edited event, or `null` for a new one.
  ///
  /// For a repeating event, this is the occurrence that is edited.
  final CalendarEvent? original,
  this.title = '',
  this.location = '',
  this.description = '',
  this.typeId = EventType.defaultId,
  this.repetition,
  bool isAllDay = false,
}) {
  String title;
  DateTime start, end;
  String location;
  String description;
  int typeId;

  /// How the event repeats, or `null` if it takes place once.
  ///
  /// Its days are in the time zone of the device, like the [start].
  RepetitionRule? repetition;

  bool _isAllDay = isAllDay;
  bool _endedAtMidnight = false;
  late final _DraftValues _initialValues;

  this {
    _initialValues = _values;
  }

  _DraftValues get _values => (
    title: title,
    start: start,
    end: end,
    isAllDay: _isAllDay,
    location: location,
    description: description,
    typeId: typeId,
    repetition: repetition,
  );

  /// Whether any value differs from when the draft was created.
  bool get hasChanges => _values != _initialValues;

  /// Whether the event takes place at another time than before.
  bool get hasNewTimes =>
      (_isAllDay, start, end) !=
      (_initialValues.isAllDay, _initialValues.start, _initialValues.end);

  /// Whether the event repeats in another way than before.
  bool get hasNewRepetition => repetition != _initialValues.repetition;

  bool get _endsBeforeStart =>
      _isAllDay ? end.dayOnly.isBefore(start.dayOnly) : end.isBefore(start);

  /// Moves the start, and the end by the same number of days and clock time.
  ///
  /// A repeating event then repeats on the new day.
  void moveStart(DateTime newStart) {
    final length = _asUtc(end).difference(_asUtc(start));
    repetition = repetition?.moveDay(from: start.dayOnly, to: newStart.dayOnly);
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

    final period = _isAllDay
        ? AllDayPeriod(firstDay: start, lastDay: end)
        : TimedPeriod(start: start, end: end, timeZoneId: _timeZoneId);
    return ValidDraft(
      CalendarEvent(
        uid: original?.uid,
        seriesUid: original?.seriesUid,
        title: title.trim(),
        location: location.trim(),
        description: description.trim(),
        typeId: typeId,
        period: period,
        repetition: repetition?.shiftDays(
          from: start.dayOnly,
          to: period.plannedDay,
        ),
      ),
    );
  }

  static EventDraft fromEvent(CalendarEvent event, String timeZoneId) {
    final period = event.period;
    return EventDraft(
      original: event,
      start: period.isAllDay ? period.firstDay.copyWith(hour: 9) : period.start,
      end: period.isAllDay ? period.lastDay.copyWith(hour: 10) : period.end,
      timeZoneId: timeZoneId,
      title: event.title,
      location: event.location,
      description: event.description,
      typeId: event.typeId,
      repetition: event.repetition?.shiftDays(
        from: period.plannedDay,
        to: period.firstDay,
      ),
      isAllDay: period.isAllDay,
    );
  }
}
