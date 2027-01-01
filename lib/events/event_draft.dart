import 'package:collection/collection.dart';
import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/event_type.dart';
import 'package:monthie/events/repetition_rule.dart';
import 'package:monthie/reminders/reminder_times.dart';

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
  DateTime? end,
  bool isAllDay,
  String location,
  String description,
  int typeId,
  RepetitionRule? repetition,

  // As sorted text, since == doesn't compare the contents of lists.
  String reminders,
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

  /// Whether this is a task.
  final bool isTask = false,
  this.hasDueDate = false,
  this.reminders = const [],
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

  /// Whether a task is due at its [end], which is ignored otherwise.
  bool hasDueDate;

  /// When to remind of the event, in minutes before its start.
  List<int> reminders;

  bool _isAllDay = false;
  bool _endedAtMidnight = false;
  late final _DraftValues _initialValues;

  this {
    _setAllDay(isAllDay);
    _initialValues = _values;
  }

  _DraftValues get _values => (
    title: title,
    start: start,
    end: hasEnd ? end : null,
    isAllDay: _isAllDay,
    location: location,
    description: description,
    typeId: typeId,
    repetition: repetition,
    reminders: (reminders.toList()..sort()).join(','),
  );

  /// Whether any value differs from when the draft was created.
  bool get hasChanges => _values != _initialValues;

  /// Whether the [end] is used, which a task only does as its due date.
  bool get hasEnd => !isTask || hasDueDate;

  /// Whether the event takes place at another time than before.
  bool get hasNewTimes =>
      (_isAllDay, start, hasEnd ? end : null) !=
      (_initialValues.isAllDay, _initialValues.start, _initialValues.end);

  /// Whether the event repeats in another way than before.
  bool get hasNewRepetition => repetition != _initialValues.repetition;

  /// Whether the event reminds at other times than before.
  bool get hasNewReminders =>
      hasNewRepetition ||
      (_isAllDay, start, _values.reminders) !=
          (
            _initialValues.isAllDay,
            _initialValues.start,
            _initialValues.reminders,
          );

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
  ///
  /// Adapts the reminders, or replaces the ones that a new event has by default.
  void setAllDay(bool value) {
    if (value == _isAllDay) return;

    final hasDefaultReminders =
        original == null &&
        const ListEquality<int>().equals(
          reminders,
          ReminderTimes.getDefaults(isAllDay: _isAllDay),
        );
    reminders = hasDefaultReminders
        ? ReminderTimes.getDefaults(isAllDay: value)
        : ReminderTimes.convert(reminders, isAllDay: value);
    _setAllDay(value);
  }

  void _setAllDay(bool value) {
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
    if (hasEnd && _endsBeforeStart) return const InvalidDraft(.endsBeforeStart);

    final usedEnd = hasEnd ? end : start;
    final period = _isAllDay
        ? AllDayPeriod(firstDay: start, lastDay: usedEnd)
        : TimedPeriod(start: start, end: usedEnd, timeZoneId: _timeZoneId);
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
        isTask: isTask,
        hasDueDate: isTask && hasDueDate,
        reminders: reminders,
      ),
    );
  }

  static EventDraft fromEvent(CalendarEvent event, String timeZoneId) {
    final period = event.period;
    return EventDraft(
      original: event,
      start: period.isAllDay ? period.firstDay.copyWith(hour: 9) : period.start,
      end: switch (event) {
        _ when period.isAllDay => period.lastDay.copyWith(hour: 10),
        // Gives the task a useful due date, in case it gets one.
        CalendarEvent(isTask: true, hasDueDate: false) => period.start.add(
          const Duration(hours: 1),
        ),
        _ => period.end,
      },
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
      isTask: event.isTask,
      hasDueDate: event.hasDueDate,
      reminders: event.reminders,
    );
  }
}
