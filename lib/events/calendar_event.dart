import 'package:collection/collection.dart';
import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/event_type.dart';
import 'package:monthie/events/repetition_rule.dart';
import 'package:monthie/reminders/reminder_times.dart';
import 'package:uuid/v7.dart';

/// An event or a task in the calendar.
final class CalendarEvent({
  String? uid,
  required final String title,

  /// When the event takes place, for the first time if it repeats.
  required final EventPeriod period,
  final String location = '',
  final String description = '',
  final int typeId = EventType.defaultId,

  /// How the event repeats, or `null` if it takes place once.
  ///
  /// Its days are in the time zone the event was planned in.
  final RepetitionRule? repetition,

  /// The [EventPeriod.plannedDay]s on which a repeating event doesn't start.
  final List<DateTime> excludedDays = const [],

  /// The [uid] of the repeating event that this is a changed occurrence of, or
  /// `null`.
  final String? seriesUid,

  /// Whether this is a task, which can be completed.
  final bool isTask = false,

  /// Whether a task has a due date, which is the end of its [period].
  ///
  /// Without one, the period has no duration or covers one day.
  final bool hasDueDate = false,

  /// Whether a task is completed.
  ///
  /// For a repeating one only its occurrences tell, see [completedDays].
  final bool isCompleted = false,

  /// The [EventPeriod.plannedDay]s of the completed occurrences of a repeating
  /// task.
  final List<DateTime> completedDays = const [],

  /// When to remind of the event, in minutes before its start.
  ///
  /// See [ReminderTimes].
  final List<int> reminders = const [],
}) {
  final String uid = uid ?? const UuidV7().generate();

  CalendarEvent copyWith({
    String? uid,
    String? title,
    EventPeriod? period,
    String? location,
    String? description,
    int? typeId,
    RepetitionRule? repetition,
    List<DateTime>? excludedDays,
    bool? isCompleted,
    List<DateTime>? completedDays,
    List<int>? reminders,
  }) => CalendarEvent(
    uid: uid ?? this.uid,
    title: title ?? this.title,
    period: period ?? this.period,
    location: location ?? this.location,
    description: description ?? this.description,
    typeId: typeId ?? this.typeId,
    repetition: repetition ?? this.repetition,
    excludedDays: excludedDays ?? this.excludedDays,
    seriesUid: seriesUid,
    isTask: isTask,
    hasDueDate: hasDueDate,
    isCompleted: isCompleted ?? this.isCompleted,
    completedDays: completedDays ?? this.completedDays,
    reminders: reminders ?? this.reminders,
  );

  /// The event at each time it may be shown on the days from [firstDay] to
  /// [lastDay], which is only itself if it doesn't repeat.
  ///
  /// It can include occurrences just outside of the range.
  Iterable<CalendarEvent> getOccurrences({
    required DateTime firstDay,
    required DateTime lastDay,
  }) {
    final repetition = this.repetition;
    if (repetition == null) return [this];

    // One more day for an event that passes midnight, and one for the difference
    // between time zones.
    final dayCount = period.endUtc.difference(period.startUtc).inDays + 2;

    return repetition
        .getDays(
          start: period.plannedDay,
          firstDay: firstDay.addDays(-dayCount),
          lastDay: lastDay.addDays(1),
        )
        .where((day) => !excludedDays.contains(day))
        .map(
          (day) => copyWith(
            period: period.moveTo(day),
            isCompleted: completedDays.contains(day),
          ),
        );
  }

  /// The occurrence that starts at a time, or `null` if there is none.
  CalendarEvent? findOccurrence(DateTime startUtc) => getOccurrences(
    firstDay: startUtc,
    lastDay: startUtc,
  ).firstWhereOrNull((occurrence) => occurrence.period.startUtc == startUtc);

  /// Completes a task or undoes it, only on the [plannedDay] if it repeats.
  CalendarEvent withCompletion(
    DateTime plannedDay, {
    required bool isCompleted,
  }) => repetition == null
      ? copyWith(isCompleted: isCompleted)
      : copyWith(
          completedDays: [
            for (final day in completedDays)
              if (day != plannedDay) day,
            if (isCompleted) plannedDay,
          ],
        );

  /// Moves a repeating event to the first day from its start on which it repeats.
  CalendarEvent startOnMatchingDay() => switch (repetition) {
    null => this,
    final repetition => copyWith(
      period: period.moveTo(repetition.getFirstMatchingDay(period.plannedDay)),
    ),
  };
}
