import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:monthie/app_theme.dart';
import 'package:monthie/reminders/notifications.dart';
import 'package:monthie/reminders/reminder_notification.dart';
import 'package:monthie/reminders/reminder_scheduler.dart';
import 'package:monthie/storage/open_event_storage.dart';
import 'package:timezone/timezone.dart';

/// Leaves it to the system to show notifications, so the app can be closed.
base class LocalNotifications() implements Notifications {
  static const _channelId = 'reminders';
  static const _snoozeAction = 'snooze';
  static const _snoozeText = 'Snooze ${ReminderScheduler.snoozeMinutes} min';

  // The app icon on Linux and Windows, which their CMakeLists.txt puts there.
  static String get _iconPath => [
    File(Platform.resolvedExecutable).parent.path,
    'data',
    'monthie.png',
  ].join(Platform.pathSeparator);

  @protected
  final plugin = FlutterLocalNotificationsPlugin();

  // iOS keeps at most 64. Android allows more, depending on the device.
  @override
  int get maxScheduledCount => switch (defaultTargetPlatform) {
    .iOS || .macOS => 60,
    _ => 200,
  };

  @override
  bool get isShownBySystem => true;

  @override
  Future<void> initialize({
    required ValueChanged<NotificationPayload> onOpened,
    required ValueChanged<NotificationPayload> onSnoozed,
  }) async {
    void onResponse(NotificationResponse response) {
      // Some systems keep showing it otherwise.
      if (response.id case final id?) unawaited(cancel(id));
      _handle(response, onOpened: onOpened, onSnoozed: onSnoozed);
    }

    final darwinSettings = DarwinInitializationSettings(
      // Asked for once there is a reminder.
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: [
        DarwinNotificationCategory(
          _channelId,
          actions: [DarwinNotificationAction.plain(_snoozeAction, _snoozeText)],
        ),
      ],
    );
    await plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('ic_reminder'),
        iOS: darwinSettings,
        macOS: darwinSettings,
        linux: LinuxInitializationSettings(
          defaultActionName: 'Open',
          defaultIcon: FilePathLinuxIcon(_iconPath),
        ),
        windows: WindowsInitializationSettings(
          appName: 'Monthie',
          appUserModelId: 'IRefactoredThat.Monthie',
          guid: 'c3fb84da-4937-4556-b512-c0fee73d23cf',
          iconPath: _iconPath,
          // Without it, notifications that are shown can't be removed.
          groupName: _channelId,
        ),
      ),
      onDidReceiveNotificationResponse: onResponse,
      onDidReceiveBackgroundNotificationResponse: _snoozeInBackground,
    );

    // On Linux, a notification can't start the app.
    if (defaultTargetPlatform == .linux) return;

    final launchDetails = await plugin.getNotificationAppLaunchDetails();
    if (launchDetails case NotificationAppLaunchDetails(
      didNotificationLaunchApp: true,
      :final notificationResponse?,
    )) {
      onResponse(notificationResponse);
    }
  }

  static void _handle(
    NotificationResponse response, {
    ValueChanged<NotificationPayload>? onOpened,
    required ValueChanged<NotificationPayload> onSnoozed,
  }) {
    const windowsPrefix = '$_snoozeAction ';
    final text = response.payload ?? '';
    final isWindowsSnooze = text.startsWith(windowsPrefix);
    final payload = NotificationPayload.tryParse(
      isWindowsSnooze ? text.substring(windowsPrefix.length) : text,
    );
    if (payload == null) return;

    if (isWindowsSnooze || response.actionId == _snoozeAction) {
      onSnoozed(payload);
    } else {
      onOpened?.call(payload);
    }
  }

  @override
  Future<bool> requestPermission() async {
    final isAllowed = switch (defaultTargetPlatform) {
      .android =>
        await plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission(),
      .iOS =>
        await plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true),
      .macOS =>
        await plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true),
      _ => true,
    };
    return isAllowed ?? false;
  }

  @override
  Future<Set<int>> getScheduledIds() async => {
    for (final request in await plugin.pendingNotificationRequests())
      request.id,
  };

  @override
  Future<Set<int>> getShownIds() async => {
    for (final notification in await plugin.getActiveNotifications())
      ?notification.id,
  };

  @override
  Future<void> schedule(ReminderNotification notification) async {
    final canBeExact = await plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.canScheduleExactNotifications();

    await plugin.zonedSchedule(
      id: notification.id,
      title: notification.title,
      body: notification.text,
      payload: notification.payload,
      scheduledDate: TZDateTime.from(notification.dueUtc, UTC),
      notificationDetails: createDetails(notification),
      // On Android 12 the user can forbid exact alarms. The reminder is some
      // minutes late then.
      androidScheduleMode: canBeExact ?? false
          ? .exactAllowWhileIdle
          : .inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> applyChanges() async {}

  @override
  Future<void> cancel(int id) => plugin.cancel(id: id);

  @protected
  NotificationDetails createDetails(ReminderNotification notification) {
    const darwinDetails = DarwinNotificationDetails(
      categoryIdentifier: _channelId,
    );

    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        'Reminders',
        importance: .max,
        priority: .high,
        category: .event,
        color: seedColor,
        styleInformation: BigTextStyleInformation(
          [
            notification.text,
            if (notification.description.isNotEmpty) notification.description,
          ].join('\n'),
        ),
        actions: const [AndroidNotificationAction(_snoozeAction, _snoozeText)],
      ),
      iOS: darwinDetails,
      macOS: darwinDetails,
      linux: const LinuxNotificationDetails(
        // Most desktops hide it after some seconds otherwise.
        timeout: LinuxNotificationTimeout.expiresNever(),
        actions: [
          LinuxNotificationAction(key: _snoozeAction, label: _snoozeText),
        ],
      ),
      windows: WindowsNotificationDetails(
        actions: [
          WindowsAction(
            content: _snoozeText,
            // Windows returns this instead of the payload.
            arguments: '$_snoozeAction ${notification.payload}',
          ),
        ],
      ),
    );
  }
}

/// Snoozes a reminder without opening the app, on Android and iOS.
///
/// The system runs this in an isolate of its own.
@pragma('vm:entry-point')
Future<void> _snoozeInBackground(NotificationResponse response) async {
  DartPluginRegistrant.ensureInitialized();

  final snoozed = <NotificationPayload>[];
  LocalNotifications._handle(response, onSnoozed: snoozed.add);
  if (snoozed.isEmpty) return;

  final eventStorage = await openEventStorage();
  try {
    await ReminderScheduler(
      eventStorage: eventStorage,
      notifications: LocalNotifications(),
    ).snooze(snoozed.single);
  } finally {
    eventStorage.dispose();
  }
}
