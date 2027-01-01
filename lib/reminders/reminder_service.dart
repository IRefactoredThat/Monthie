/// @docImport 'package:monthie/reminders/timed_notifications.dart';
library;

import 'dart:async';
import 'dart:io';

import 'package:monthie/reminders/reminder_notification.dart';
import 'package:monthie/reminders/reminder_scheduler.dart';
import 'package:monthie/reminders/reminder_timer.dart';
import 'package:monthie/reminders/running_app.dart';
import 'package:monthie/reminders/service_notifications.dart';
import 'package:monthie/storage/event_storage.dart';

/// Shows the reminders that are due on Linux, without opening the app.
///
/// The [ReminderTimer] starts it. It shows them with [ServiceNotifications], while
/// the app itself uses [TimedNotifications].
final class ReminderService(final EventStorage _eventStorage) {
  /// Starts the service instead of the app.
  static const showRemindersArgument = '--show-reminders';

  /// Starts the app with the event of a notification, whose payload follows.
  static const openEventArgument = '--open';

  // Changes of the events in the app can make a notification outdated.
  static const _updateInterval = Duration(seconds: 5);

  // The timer doesn't start the service again while it's still running.
  static const _minWait = Duration(seconds: 30);

  /// Runs until all notifications are closed, as it handles their buttons.
  Future<void> run() async {
    final timer = await ReminderTimer.tryCreate();
    if (timer == null) throw StateError('The service needs systemd');

    final notifications = ServiceNotifications(
      eventStorage: _eventStorage,
      timer: timer,
    );
    Future<void> opening = Future.value();
    final scheduler = ReminderScheduler(
      eventStorage: _eventStorage,
      notifications: notifications,
      onOpened: (payload) => opening = _open(payload),
    );
    await scheduler.start();

    while (true) {
      final wasShown = (await notifications.getShownIds()).isNotEmpty;
      // Includes a reminder that was snoozed just before.
      await scheduler.update();
      await opening;

      final isShown = (await notifications.getShownIds()).isNotEmpty;
      final nextUtc = notifications.nextUtc;
      final isSoon =
          nextUtc != null &&
          nextUtc.isBefore(DateTime.now().toUtc().add(_minWait));
      if (!wasShown && !isShown && !isSoon) return;

      await Future<void>.delayed(_updateInterval);
    }
  }

  static Future<void> _open(NotificationPayload payload) async {
    if (await RunningApp.open(payload)) return;

    // On its own, as systemd would close it together with the service.
    await Process.run('systemd-run', [
      '--user',
      '--collect',
      '--quiet',
      '--',
      Platform.resolvedExecutable,
      openEventArgument,
      '$payload',
    ]);
  }
}
