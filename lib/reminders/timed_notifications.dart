import 'package:flutter/foundation.dart';
import 'package:monthie/reminders/notifications.dart';
import 'package:monthie/reminders/reminder_notification.dart';
import 'package:monthie/reminders/reminder_timer.dart';

/// Instructs [ReminderTimer] to show notifications on Linux, even when the app is not open.
///
/// What it starts also handles their buttons, and removes outdated ones. Without a
/// timer, there are no notifications.
final class TimedNotifications(final ReminderTimer? _timer)
    implements Notifications {
  final _scheduled = <int, ReminderNotification>{};

  @override
  int get maxScheduledCount => 200;

  @override
  bool get isShownBySystem => false;

  @override
  Future<void> initialize({
    required ValueChanged<NotificationPayload> onOpened,
    required ValueChanged<NotificationPayload> onSnoozed,
  }) async {}

  @override
  Future<bool> requestPermission() async => _timer != null;

  @override
  Future<Set<int>> getScheduledIds() async => _scheduled.keys.toSet();

  @override
  Future<Set<int>> getShownIds() async => const {};

  @override
  Future<void> schedule(ReminderNotification notification) async =>
      _scheduled[notification.id] = notification;

  @override
  Future<void> applyChanges() async => _timer?.setTimes([
    for (final notification in _scheduled.values) notification.dueUtc,
  ]);

  @override
  Future<void> cancel(int id) async => _scheduled.remove(id);
}
