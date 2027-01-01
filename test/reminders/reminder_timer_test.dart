import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/reminders/reminder_timer.dart';

void main() {
  final time = DateTime.utc(2100, 1, 2, 3, 4, 5);

  late Directory folder;
  late List<String> commands;
  late bool hasGraphicalTarget;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('monthie');
    commands = [];
    hasGraphicalTarget = true;
  });
  tearDown(() => folder.deleteSync(recursive: true));

  ReminderTimer createTimer({String executable = '/opt/monthie'}) =>
      ReminderTimer(
        unitFolder: Directory('${folder.path}/user'),
        executable: executable,
        run: (executable, arguments) async {
          commands.add(arguments[1]);
          final isActive = arguments[1] != 'is-active' || hasGraphicalTarget;
          return ProcessResult(0, isActive ? 0 : 3, '', '');
        },
      );

  File getFile(String type) =>
      File('${folder.path}/user/monthie-reminders.$type');
  List<String> readLines(String type) => getFile(type).readAsLinesSync();

  test('timer starts the service at each time, in order', () async {
    await createTimer().setTimes([
      time.add(const Duration(days: 1)),
      time.toLocal(),
      time,
    ]);

    expect(readLines('timer').where((line) => line.startsWith('OnCalendar')), [
      'OnCalendar=2100-01-02 03:04:05 UTC',
      'OnCalendar=2100-01-03 03:04:05 UTC',
    ]);
    expect(
      readLines('service'),
      contains('ExecStart="/opt/monthie" --show-reminders'),
    );
    expect(commands, ['is-active', 'daemon-reload', 'reenable', 'restart']);
  });

  test('timer is only restarted when something changed', () async {
    await createTimer().setTimes([time]);
    commands.clear();
    await createTimer().setTimes([time]);
    expect(commands, ['is-active']);

    final otherTime = time.add(const Duration(days: 1));
    await createTimer().setTimes([otherTime]);
    expect(commands, contains('restart'));

    commands.clear();
    await createTimer(executable: '/opt/moved').setTimes([otherTime]);
    expect(commands, contains('restart'));
  });

  test('timer is removed when no time is left', () async {
    final timer = createTimer();
    await timer.setTimes([time]);
    commands.clear();
    await timer.setTimes([DateTime.utc(2000)]);

    expect(getFile('timer').existsSync(), isFalse);
    expect(commands, ['disable', 'daemon-reload']);
  });

  test('timer waits for the desktop if it can', () async {
    await createTimer().setTimes([time]);
    expect(readLines('timer'), contains('WantedBy=graphical-session.target'));

    hasGraphicalTarget = false;
    await createTimer().setTimes([time]);
    expect(readLines('timer'), contains('WantedBy=default.target'));
    expect(readLines('service').join(), isNot(contains('graphical-session')));
  });

  test('path of the app is escaped', () async {
    await createTimer(executable: r'/a b/100%/"\monthie').setTimes([time]);

    expect(
      readLines('service'),
      contains(r'ExecStart="/a b/100%%/\"\\monthie" --show-reminders'),
    );
  });
}
