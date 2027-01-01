import 'package:flutter/foundation.dart';
import 'package:monthie/reminders/notifications.dart';
import 'package:monthie/reminders/reminder_notification.dart';

/// Notifications that are only kept in memory.
final class FakeNotifications() implements Notifications {
  final scheduled = <int, ReminderNotification>{};
  final shown = <int, ReminderNotification>{};
  bool isAllowed = true;
  int permissionRequestCount = 0;
  int scheduleCount = 0;

  late ValueChanged<NotificationPayload> open;
  late ValueChanged<NotificationPayload> snooze;

  @override
  int maxScheduledCount = 10;

  @override
  bool isShownBySystem = true;

  /// The titles of the scheduled notifications.
  List<String> get scheduledTitles => [
    for (final notification in scheduled.values) notification.title,
  ];

  /// Shows everything that is due, like the system does.
  void showUntil(DateTime now) {
    for (final notification in scheduled.values.toList()) {
      if (notification.dueUtc.isAfter(now)) continue;

      scheduled.remove(notification.id);
      shown[notification.id] = notification;
    }
  }

  @override
  Future<void> initialize({
    required ValueChanged<NotificationPayload> onOpened,
    required ValueChanged<NotificationPayload> onSnoozed,
  }) async {
    open = onOpened;
    snooze = onSnoozed;
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequestCount++;
    return isAllowed;
  }

  @override
  Future<Set<int>> getScheduledIds() async => scheduled.keys.toSet();

  @override
  Future<Set<int>> getShownIds() async => shown.keys.toSet();

  @override
  Future<void> schedule(ReminderNotification notification) async {
    scheduleCount++;
    scheduled[notification.id] = notification;
  }

  @override
  Future<void> applyChanges() async {}

  @override
  Future<void> cancel(int id) async {
    scheduled.remove(id);
    shown.remove(id);
  }
}
