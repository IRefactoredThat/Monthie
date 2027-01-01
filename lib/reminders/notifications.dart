import 'package:flutter/foundation.dart';
import 'package:monthie/reminders/reminder_notification.dart';

/// The notifications of the device.
abstract interface class Notifications() {
  /// How many notifications can be scheduled at once.
  int get maxScheduledCount;

  /// Whether the system shows scheduled notifications on its own once they are due.
  ///
  /// Otherwise, the app has to, and those it missed while it wasn't running are
  /// scheduled as well.
  bool get isShownBySystem;

  /// Has to be called once before notifications are scheduled.
  ///
  /// Calls [onOpened] when a notification is tapped, also if that started the app,
  /// and [onSnoozed] for its snooze button.
  Future<void> initialize({
    required ValueChanged<NotificationPayload> onOpened,
    required ValueChanged<NotificationPayload> onSnoozed,
  });

  /// Asks the user to allow notifications, unless they already chose.
  ///
  /// Returns `false` as well if the system doesn't support them.
  Future<bool> requestPermission();

  /// The [ReminderNotification.id]s of the notifications that aren't shown yet.
  Future<Set<int>> getScheduledIds();

  /// The [ReminderNotification.id]s of the notifications that are shown.
  Future<Set<int>> getShownIds();

  /// Shows a notification once it is due.
  Future<void> schedule(ReminderNotification notification);

  /// Called after all changes of the scheduled notifications.
  ///
  /// Only needed where [isShownBySystem] is `false`, to show those that are due or
  /// to set the timer.
  Future<void> applyChanges();

  /// Removes a notification, whether it is shown or not.
  Future<void> cancel(int id);
}
