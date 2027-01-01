/// @docImport 'package:monthie/reminders/service_notifications.dart';
/// @docImport 'package:monthie/reminders/timed_notifications.dart';
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:monthie/reminders/reminder_service.dart';

/// Runs a program, and returns the result of its execution.
typedef RunProcess = Future<ProcessResult> Function(
  String executable,
  List<String> arguments,
);

/// A timer of systemd that starts the [ReminderService] when reminders are due,
/// also while the app is closed and after a restart of the computer.
///
/// Set by [TimedNotifications] in the app, and by [ServiceNotifications] in the
/// service.
final class ReminderTimer({
  required final Directory _unitFolder,
  required final String _executable,
  final RunProcess _run = Process.run,
}) {
  static const _name = 'monthie-reminders';

  // One that is just due may not have started the service yet.
  static const _keptTime = Duration(minutes: 1);

  Future<void> _lastChange = Future.value();

  /// Creates the timer of this user, or returns `null` if the system doesn't use
  /// systemd. It isn't started before [setTimes].
  static Future<ReminderTimer?> tryCreate() async {
    final environment = Platform.environment;
    final configPath = switch (environment['XDG_CONFIG_HOME']) {
      null || '' => '${environment['HOME']}/.config',
      final path => path,
    };
    final timer = ReminderTimer(
      unitFolder: Directory('$configPath/systemd/user'),
      executable: Platform.resolvedExecutable,
    );
    return await timer._control(['show', '--property=Version']) ? timer : null;
  }

  /// Replaces the times at which the service is started.
  Future<void> setTimes(Iterable<DateTime> times) =>
      // One after the other, as each writes the same files.
      _lastChange = _lastChange.then((_) => _setTimes(times));

  Future<void> _setTimes(Iterable<DateTime> times) async {
    final oldest = DateTime.now().subtract(_keptTime);
    final sorted = {
      for (final time in times)
        if (time.isAfter(oldest)) time.toUtc(),
    }.toList()..sort();
    try {
      await (sorted.isEmpty ? _stop() : _start(sorted));
    } on IOException catch (error) {
      debugPrint('The reminder timer could not be changed: $error');
    }
  }

  Future<void> _start(List<DateTime> times) async {
    // The service needs a screen, which this target waits for. Not every desktop
    // has it.
    final target =
        await _control(['is-active', '--quiet', 'graphical-session.target'])
        ? 'graphical-session.target'
        : null;

    final hasNewService = _write('service', [
      '[Unit]',
      'Description=Shows reminders of Monthie',
      'ConditionPathExists=${_escape(_executable)}',
      if (target != null) ...['After=$target', 'PartOf=$target'],
      '',
      '[Service]',
      'ExecStart="${_escape(_executable)}" ${ReminderService.showRemindersArgument}',
      'Restart=on-failure',
      'RestartSec=30',
    ]);
    final hasNewTimer = _write('timer', [
      '[Unit]',
      'Description=Waits for the reminders of Monthie',
      if (target != null) 'PartOf=$target',
      '',
      '[Timer]',
      for (final time in times) 'OnCalendar=${_format(time)}',
      'AccuracySec=1s',
      // Catches up on reminders that were missed while the computer was off.
      'Persistent=true',
      '',
      '[Install]',
      'WantedBy=${target ?? 'default.target'}',
    ]);
    if (!hasNewService && !hasNewTimer) return;

    await _control(['daemon-reload']);
    await _control(['reenable', '$_name.timer']);
    await _control(['restart', '$_name.timer']);
  }

  Future<void> _stop() async {
    final file = _getFile('timer');
    if (!file.existsSync()) return;

    await _control(['disable', '--now', '$_name.timer']);
    file.deleteSync();
    await _control(['daemon-reload']);
  }

  File _getFile(String type) => File('${_unitFolder.path}/$_name.$type');

  /// Returns whether the file changed.
  bool _write(String type, List<String> lines) {
    final file = _getFile(type);
    final text = '${lines.join('\n')}\n';
    if (file.existsSync() && file.readAsStringSync() == text) return false;

    _unitFolder.createSync(recursive: true);
    file.writeAsStringSync(text);
    return true;
  }

  Future<bool> _control(List<String> arguments) async {
    try {
      final result = await _run('systemctl', ['--user', ...arguments]);
      return result.exitCode == 0;
    } on ProcessException {
      return false;
    }
  }

  static String _escape(String path) =>
      path.replaceAll(r'\', r'\\').replaceAll('"', r'\"').replaceAll('%', '%%');

  static String _format(DateTime utc) =>
      '${utc.toIso8601String().substring(0, 19).replaceFirst('T', ' ')} UTC';
}
