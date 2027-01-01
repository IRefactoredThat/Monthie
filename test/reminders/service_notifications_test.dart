import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/reminders/reminder.dart';
import 'package:monthie/reminders/reminder_notification.dart';
import 'package:monthie/reminders/reminder_timer.dart';
import 'package:monthie/reminders/service_notifications.dart';
import 'package:monthie/storage/event_storage.dart';

/// A desktop that notifications can't always be shown on.
final class _FakeDesktop() extends LinuxFlutterLocalNotificationsPlugin {
  final shownTitles = <String?>[];
  bool isReady = true;

  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    LinuxNotificationDetails? notificationDetails,
    String? payload,
  }) async {
    if (!isReady) throw StateError('Nothing can show notifications');
    shownTitles.add(title);
  }
}

void main() {
  late EventStorage eventStorage;
  late _FakeDesktop desktop;
  late ServiceNotifications notifications;
  late Directory unitFolder;

  setUp(() {
    debugDefaultTargetPlatformOverride = .linux;
    desktop = _FakeDesktop();
    FlutterLocalNotificationsPlatform.instance = desktop;
    eventStorage = EventStorage(path: ':memory:');
    unitFolder = Directory.systemTemp.createTempSync();
    notifications = ServiceNotifications(
      eventStorage: eventStorage,
      timer: ReminderTimer(
        unitFolder: unitFolder,
        executable: 'monthie',
        run: (_, _) async => ProcessResult(0, 0, '', ''),
      ),
    );
  });
  tearDown(() {
    eventStorage.dispose();
    unitFolder.deleteSync(recursive: true);
    debugDefaultTargetPlatformOverride = null;
  });

  /// A notification that is due after some minutes, or was before.
  ReminderNotification createNotification(int minutes, {String uid = 'uid'}) {
    final start = DateTime.utc(2026, 12, 22);
    return ReminderNotification(
      Reminder(
        occurrence: CalendarEvent(
          uid: uid,
          title: 'Reminder $minutes',
          period: TimedPeriod(start: start, end: start, timeZoneId: 'UTC'),
        ),
        dueUtc: DateTime.now().toUtc().add(Duration(minutes: minutes)),
      ),
    );
  }

  test('only due notifications are shown, and only once', () async {
    await notifications.schedule(createNotification(-1));
    await notifications.schedule(createNotification(5));
    await notifications.applyChanges();
    await notifications.applyChanges();

    expect(desktop.shownTitles, ['Reminder -1']);
  });

  test('only the last missed notification of an event is shown', () async {
    await notifications.schedule(createNotification(-1));
    await notifications.schedule(createNotification(-5));
    await notifications.schedule(createNotification(-3, uid: 'other'));
    await notifications.applyChanges();

    expect(
      desktop.shownTitles,
      unorderedEquals(['Reminder -1', 'Reminder -3']),
    );
  });

  test('notification that could not be shown is tried again', () async {
    final notification = createNotification(-1);
    await notifications.schedule(notification);
    desktop.isReady = false;
    await expectLater(notifications.applyChanges(), throwsStateError);
    // Otherwise it would be left out once the app is started again.
    expect(eventStorage.getReminderCheck(), isNull);
    expect(await notifications.getScheduledIds(), {notification.id});

    desktop.isReady = true;
    await notifications.applyChanges();
    expect(desktop.shownTitles, ['Reminder -1']);
    expect(eventStorage.getReminderCheck(), isNotNull);
    expect(await notifications.getScheduledIds(), isEmpty);
  });
}
