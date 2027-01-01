import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_draft.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/repetition_rule.dart';
import 'package:uuid/v7.dart';

/// The occurrences of a repeating event that a change is for.
enum SeriesScope() {
  occurrence,
  following,
  all,
}

/// Changes a saved event, for one or more of its occurrences if it repeats.
final class SeriesEditor({
  /// The event as it is saved.
  required final CalendarEvent series,

  /// The edited event, or one occurrence of it.
  required final EventDraft draft,
}) {
  /// When the edited occurrence took place before it was edited.
  late final EventPeriod occurrence = draft.original?.period ?? series.period;

  late final DateTime _day = occurrence.plannedDay;

  bool get _isFirst => !occurrence.startUtc.isAfter(series.period.startUtc);

  /// What the event can be deleted for.
  List<SeriesScope> get deletionScopes => [
    if (series.repetition != null) ...[
      .occurrence,
      if (!_isFirst)
        .following, // first occurence + following scope = all scope
    ],
    .all,
  ];

  /// What the changes of the draft can be for.
  ///
  /// A single occurrence can't repeat in another way.
  List<SeriesScope> get changeScopes => [
    for (final scope in deletionScopes)
      if (scope != .occurrence || !draft.hasNewRepetition) scope,
  ];

  /// The events to save for a change.
  ///
  /// The [edited] event is the one that the draft became.
  List<CalendarEvent> createChange(CalendarEvent edited, SeriesScope scope) =>
      switch (scope) {
        .occurrence => [createWithoutOccurrence(), _createOccurrence(edited)],
        .following => [createEnded(), _apply(edited, _createFollowing())],
        .all => [_apply(edited, series)],
      };

  /// The repeating event without the edited occurrence.
  CalendarEvent createWithoutOccurrence() => series.copyWith(
    excludedDays: [...series.excludedDays, _day],
    completedDays: [
      for (final day in series.completedDays)
        if (day != _day) day,
    ],
  );

  /// The repeating event so that it ends before the edited occurrence.
  CalendarEvent createEnded() => series.copyWith(
    repetition: series.repetition?.withEnd(lastDay: _day.addDays(-1)),
    excludedDays: [
      for (final day in series.excludedDays)
        if (day.isBefore(_day)) day,
    ],
    completedDays: [
      for (final day in series.completedDays)
        if (day.isBefore(_day)) day,
    ],
  );

  CalendarEvent _createOccurrence(CalendarEvent edited) => CalendarEvent(
    seriesUid: series.uid,
    title: edited.title,
    location: edited.location,
    description: edited.description,
    typeId: edited.typeId,
    period: edited.period,
    isTask: edited.isTask,
    hasDueDate: edited.hasDueDate,
    isCompleted: series.completedDays.contains(_day),
    reminders: edited.reminders,
  );

  /// The repeating event from the edited occurrence on, as a new event.
  CalendarEvent _createFollowing() {
    final repetition = series.repetition;
    final start = series.period.plannedDay;

    return series.copyWith(
      uid: const UuidV7().generate(),
      period: occurrence,
      repetition: switch (repetition?.count) {
        null => repetition,
        final count => repetition?.withEnd(
          count:
              count -
              repetition
                  .getDays(
                    start: start,
                    firstDay: start,
                    lastDay: _day.addDays(-1),
                  )
                  .length,
        ),
      },
      excludedDays: [
        for (final day in series.excludedDays)
          if (!day.isBefore(_day)) day,
      ],
      completedDays: [
        for (final day in series.completedDays)
          if (!day.isBefore(_day)) day,
      ],
    );
  }

  /// Makes the changes to a [target] whose first occurrence can be another one,
  /// other than the [edited] one.
  CalendarEvent _apply(CalendarEvent edited, CalendarEvent target) {
    if (!draft.hasNewTimes && !draft.hasNewRepetition) {
      return target.copyWith(
        title: edited.title,
        location: edited.location,
        description: edited.description,
        typeId: edited.typeId,
        reminders: edited.reminders,
      );
    }

    final targetDay = target.period.plannedDay;
    final period = draft.hasNewTimes
        ? edited.period.moveTo(
            edited.period.plannedDay.addDays(_day.daysUntil(targetDay)),
          )
        : target.period;
    final movedDayCount = targetDay.daysUntil(period.plannedDay);
    final repetition = _withCountOf(target, edited.repetition);

    // Completion is kept for the whole task or for each day, depending on
    // whether it repeats.
    final completedDays = target.repetition == null && target.isCompleted
        ? [targetDay]
        : target.completedDays;

    return CalendarEvent(
      uid: target.uid,
      title: edited.title,
      location: edited.location,
      description: edited.description,
      typeId: edited.typeId,
      period: period,
      repetition: repetition,
      excludedDays: [
        if (repetition != null)
          for (final day in target.excludedDays) day.addDays(movedDayCount),
      ],
      // It is no longer one of the occurrences when it repeats itself.
      seriesUid: repetition == null ? target.seriesUid : null,
      isTask: edited.isTask,
      hasDueDate: edited.hasDueDate,
      isCompleted: repetition == null && completedDays.contains(targetDay),
      completedDays: [
        if (repetition != null)
          for (final day in completedDays) day.addDays(movedDayCount),
      ],
      reminders: edited.reminders,
    ).startOnMatchingDay();
  }

  // The draft has the number of times of the whole series, which is only meant
  // for the target if the user changed it.
  RepetitionRule? _withCountOf(CalendarEvent target, RepetitionRule? edited) =>
      edited != null && edited.count == series.repetition?.count
      ? edited.withEnd(count: target.repetition?.count, lastDay: edited.lastDay)
      : edited;
}
