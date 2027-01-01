/// @docImport 'package:monthie/reminders/reminder_service.dart';
library;

import 'package:collection/collection.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:monthie/reminders/local_notifications.dart';
import 'package:monthie/reminders/reminder.dart';
import 'package:monthie/reminders/reminder_notification.dart';
import 'package:monthie/reminders/reminder_timer.dart';
import 'package:monthie/storage/event_storage.dart';

/// The notifications of the [ReminderService], which shows those that are due itself
/// as Linux can't schedule them.
///
/// The [ReminderTimer] starts the service again for the others.
final class ServiceNotifications({
  required final EventStorage _eventStorage,
  required final ReminderTimer _timer,
}) extends LocalNotifications {
  final _scheduled = <int, ReminderNotification>{};

  /// When the next notification is due, or `null` if there is none.
  DateTime? get nextUtc =>
      _scheduled.values.map((notification) => notification.dueUtc).minOrNull;

  @override
  bool get isShownBySystem => false;

  Future<void> _showDue() async {
    final now = DateTime.now().toUtc();
    final due = [
      for (final notification in _scheduled.values)
        if (!notification.dueUtc.isAfter(now)) notification,
    ];
    if (due.isEmpty) return;

    // One for each event is enough, if several were missed.
    final shown = {
      for (final notification in due.sortedBy((due) => due.dueUtc))
        notification.payload: notification,
    };
    for (final notification in shown.values) {
      await plugin.show(
        id: notification.id,
        title: notification.title,
        body: notification.text,
        payload: notification.payload,
        notificationDetails: createDetails(notification),
      );
    }

    for (final notification in due) {
      _scheduled.remove(notification.id);
    }
    _eventStorage.saveReminderCheck(
      ReminderCheck(checkedUtc: now, nextUtc: nextUtc),
    );
  }

  @override
  Future<Set<int>> getScheduledIds() async => _scheduled.keys.toSet();

  // Includes those that were shown before the service was started.
  @override
  Future<Set<int>> getShownIds() async {
    final linuxPlugin = plugin
        .resolvePlatformSpecificImplementation<
          LinuxFlutterLocalNotificationsPlugin
        >();
    return {...?(await linuxPlugin?.getSystemIdMap())?.keys};
  }

  @override
  Future<void> schedule(ReminderNotification notification) async =>
      _scheduled[notification.id] = notification;

  @override
  Future<void> applyChanges() async {
    await _showDue();
    await _timer.setTimes([
      for (final notification in _scheduled.values) notification.dueUtc,
    ]);
  }

  @override
  Future<void> cancel(int id) async {
    _scheduled.remove(id);
    if ((await getShownIds()).contains(id)) await super.cancel(id);
  }
}
