import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:monthie/app_theme.dart';
import 'package:monthie/home/home_page.dart';
import 'package:monthie/reminders/local_notifications.dart';
import 'package:monthie/reminders/reminder_notification.dart';
import 'package:monthie/reminders/reminder_scheduler.dart';
import 'package:monthie/reminders/reminder_service.dart';
import 'package:monthie/reminders/reminder_timer.dart';
import 'package:monthie/reminders/running_app.dart';
import 'package:monthie/reminders/timed_notifications.dart';
import 'package:monthie/storage/event_storage.dart';
import 'package:monthie/storage/open_event_storage.dart';

Future<void> main(List<String> arguments) async {
  WidgetsFlutterBinding.ensureInitialized();

  final eventStorage = await openEventStorage();
  if (arguments case [ReminderService.showRemindersArgument]) {
    // Without runApp, no window is shown.
    try {
      await ReminderService(eventStorage).run();
      exit(0);
    } catch (error, stackTrace) {
      stderr.writeln('$error\n$stackTrace');
      exit(1); // systemd starts it again.
    }
  }

  final reminderTimer = Platform.isLinux
      ? await ReminderTimer.tryCreate()
      : null;
  final reminderScheduler = ReminderScheduler(
    eventStorage: eventStorage,
    notifications: Platform.isLinux
        ? TimedNotifications(reminderTimer)
        : LocalNotifications(),
  );
  runApp(
    MyApp(eventStorage: eventStorage, reminderScheduler: reminderScheduler),
  );
  unawaited(reminderScheduler.start());
  if (reminderTimer != null) {
    unawaited(RunningApp(onOpened: reminderScheduler.open).register());
  }

  if (arguments case [ReminderService.openEventArgument, final text]) {
    if (NotificationPayload.tryParse(text) case final payload?) {
      reminderScheduler.open(payload);
    }
  }
}

class const MyApp({
  super.key,
  required this.eventStorage,
  required this.reminderScheduler,
}) extends StatelessWidget {
  final EventStorage eventStorage;
  final ReminderScheduler reminderScheduler;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Monthie',
      debugShowCheckedModeBanner: false,
      theme: createAppTheme(.light),
      darkTheme: createAppTheme(.dark),
      themeMode: .dark,
      home: MyHomePage(
        title: 'Calendar',
        eventStorage: eventStorage,
        reminderScheduler: reminderScheduler,
      ),
    );
  }
}
