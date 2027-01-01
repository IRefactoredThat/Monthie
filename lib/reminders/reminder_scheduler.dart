import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/reminders/notifications.dart';
import 'package:monthie/reminders/reminder.dart';
import 'package:monthie/reminders/reminder_notification.dart';
import 'package:monthie/reminders/reminder_planner.dart';
import 'package:monthie/storage/event_storage.dart';

/// Keeps the notifications of the device up to date with the reminders of the
/// events.
final class ReminderScheduler({
  required final EventStorage _eventStorage,
  required final Notifications _notifications,
  final DateTime Function() _getNow = DateTime.now,

  /// Called when a notification is tapped, instead of adding its event to
  /// [openedEvents].
  ///
  /// For the [ReminderService], which has no window to open events in.
  final ValueChanged<NotificationPayload>? _onOpened,
}) {
  static const snoozeMinutes = 10;

  // Long enough for events that repeat every year.
  static const _scheduledTime = Duration(days: 366);

  // A notification that is shown for longer is removed.
  static const _shownTime = Duration(days: 30);

  final _openedEvents = StreamController<CalendarEvent>();
  AppLifecycleListener? _lifecycleListener;
  Future<void>? _runningUpdate;
  bool _isOutdated = false;

  /// Emits the occurrence of an event when its notification is tapped.
  ///
  /// Keeps it until there is a listener, as the tap may have just started the app.
  Stream<CalendarEvent> get openedEvents => _openedEvents.stream;

  /// Updates the notifications now, and after each change of the events.
  Future<void> start() async {
    await _notifications.initialize(
      onOpened: _onOpened ?? open,
      onSnoozed: snooze,
    );
    _eventStorage.addListener(update);
    // The time zone can be another one since, and there is room for later
    // reminders if some were shown.
    _lifecycleListener = AppLifecycleListener(onResume: update);
    await update();
  }

  void dispose() {
    _eventStorage.removeListener(update);
    _lifecycleListener?.dispose();
    _openedEvents.close();
  }

  /// Asks the user to allow notifications, unless they already did.
  Future<bool> requestPermission() async {
    final isAllowed = await _notifications.requestPermission();
    if (isAllowed) await update();
    return isAllowed;
  }

  /// Shows the reminder of a notification again later.
  Future<void> snooze(NotificationPayload payload) async {
    _eventStorage.saveSnoozedReminder(
      SnoozedReminder(
        eventUid: payload.eventUid,
        occurrenceStartUtc: payload.occurrenceStartUtc,
        dueUtc: _getNow().toUtc().add(const Duration(minutes: snoozeMinutes)),
      ),
    );
    await update();
  }

  /// Schedules the next reminders, and removes outdated notifications.
  Future<void> update() {
    // Changes during an update are part of another one after it.
    _isOutdated = true;
    return _runningUpdate ??= _updateWhileOutdated().whenComplete(
      () => _runningUpdate = null,
    );
  }

  Future<void> _updateWhileOutdated() async {
    while (_isOutdated) {
      _isOutdated = false;
      await _updateOnce();
    }
  }

  Future<void> _updateOnce() async {
    final now = _getNow().toUtc();
    final notifications = [
      for (final reminder in [
        ...ReminderPlanner.getReminders(
          _eventStorage.getEventsWithReminders(),
          after: now.subtract(_shownTime),
          until: now.add(_scheduledTime),
        ),
        ..._getSnoozedReminders(now),
      ])
        ReminderNotification(reminder),
    ];

    final shownUntil = _notifications.isShownBySystem
        ? now
        : _eventStorage.getReminderCheck()?.getShownUntil(now) ?? now;
    final isUpcoming = groupBy(
      notifications,
      (notification) => notification.dueUtc.isAfter(shownUntil),
    );
    final upcoming = (isUpcoming[true] ?? [])
        .sortedBy((notification) => notification.dueUtc)
        .take(_notifications.maxScheduledCount)
        .toList();

    if (!_notifications.isShownBySystem) {
      _eventStorage.saveReminderCheck(
        ReminderCheck(
          checkedUtc: shownUntil,
          nextUtc: upcoming.firstOrNull?.dueUtc,
        ),
      );
    }

    final scheduledIds = await _notifications.getScheduledIds();
    final shownIds = await _notifications.getShownIds();
    final currentIds = {
      for (final notification in upcoming) notification.id,
      // They are shown, or about to be if the system is late.
      for (final notification in isUpcoming[false] ?? const []) notification.id,
    };

    for (final id in scheduledIds.union(shownIds).difference(currentIds)) {
      await _notifications.cancel(id);
    }
    for (final notification in upcoming) {
      if (!scheduledIds.contains(notification.id)) {
        await _notifications.schedule(notification);
      }
    }
    await _notifications.applyChanges();
  }

  /// Returns the snoozed reminders, and deletes outdated ones.
  ///
  /// They are outdated if their occurrence was completed or no longer exists, or if
  /// they were due a long time ago.
  List<Reminder> _getSnoozedReminders(DateTime now) {
    final reminders = <Reminder>[];
    for (final snoozed in _eventStorage.getSnoozedReminders()) {
      final occurrence = _eventStorage
          .getEvent(snoozed.eventUid)
          ?.findOccurrence(snoozed.occurrenceStartUtc);

      if (occurrence == null ||
          occurrence.isCompleted ||
          snoozed.dueUtc.isBefore(now.subtract(_shownTime))) {
        _eventStorage.deleteSnoozedReminder(snoozed);
      } else {
        reminders.add(Reminder(occurrence: occurrence, dueUtc: snoozed.dueUtc));
      }
    }
    return reminders;
  }

  /// Opens the event of a notification. See [openedEvents].
  void open(NotificationPayload payload) {
    final occurrence = _eventStorage
        .getEvent(payload.eventUid)
        ?.findOccurrence(payload.occurrenceStartUtc);
    if (occurrence != null) _openedEvents.add(occurrence);
  }
}
