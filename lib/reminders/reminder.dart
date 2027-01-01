/// @docImport 'package:monthie/reminders/notifications.dart';
/// @docImport 'package:monthie/reminders/service_notifications.dart';
/// @docImport 'package:monthie/reminders/timed_notifications.dart';
library;

import 'package:monthie/events/calendar_event.dart';

/// A reminder of an event.
final class const Reminder({
  /// The event this reminder is for.
  required final CalendarEvent occurrence,

  /// When to remind.
  required final DateTime dueUtc,
});

/// A reminder that is shown again later.
final class const SnoozedReminder({
  /// Uid of the event reminder is for.
  required final String eventUid,

  /// The start of the occurrence it is about.
  required final DateTime occurrenceStartUtc,

  /// When to show it again.
  required final DateTime dueUtc,
});

/// A check for due reminders, to find those that were missed since.
///
/// Only used for [ServiceNotifications] and [TimedNotifications], as the system
/// doesn't show those on its own. See [Notifications.isShownBySystem].
final class const ReminderCheck({
  /// Reminders that were due until then don't have to be shown anymore.
  required final DateTime checkedUtc,

  /// When the next reminder was due after that, or `null` if there was none.
  required final DateTime? nextUtc,
}) {
  static const _missedTimeThreshold = Duration(days: 1);

  /// Returns a time after which all reminders still have to be shown.
  ///
  /// This is [nowUtc] if no reminders were missed. Otherwise it is [checkedUtc],
  /// or a later time if that is too long ago for its reminders to be of use.
  DateTime getShownUntil(DateTime nowUtc) {
    final nextUtc = this.nextUtc;
    if (nextUtc == null || nextUtc.isAfter(nowUtc)) return nowUtc;

    final oldest = nowUtc.subtract(_missedTimeThreshold);
    return checkedUtc.isBefore(oldest) ? oldest : checkedUtc;
  }
}
