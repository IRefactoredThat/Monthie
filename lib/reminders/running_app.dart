/// @docImport 'package:monthie/reminders/reminder_service.dart';
/// @docImport 'package:monthie/reminders/timed_notifications.dart';
library;

import 'package:dbus/dbus.dart';
import 'package:flutter/services.dart';
import 'package:monthie/reminders/reminder_notification.dart';

/// Makes the open app reachable on Linux, for the notifications that are shown by
/// another process.
///
/// Only used with [TimedNotifications], where that is the [ReminderService].
final class RunningApp({
  required final ValueChanged<NotificationPayload> _onOpened,
}) extends DBusObject {
  this : super(_path);

  // By convention the ID of the app
  static const _name = 'com.monthie.app';
  static final _path = DBusObjectPath('/${_name.replaceAll('.', '/')}');
  static const _openMethod = 'OpenEvent';
  static const _window = MethodChannel('monthie/window');

  Future<void> register() async {
    final client = DBusClient.session();
    await client.registerObject(this);
    // Only the first window gets the name, if there are several.
    await client.requestName(_name, flags: {.doNotQueue});
  }

  /// Opens the event of a notification in the open app.
  ///
  /// Returns `false` if the app isn't open, or doesn't know how to.
  static Future<bool> open(NotificationPayload payload) async {
    final client = DBusClient.session();
    try {
      await client.callMethod(
        destination: _name,
        path: _path,
        interface: _name,
        name: _openMethod,
        values: [DBusString('$payload')],
        replySignature: DBusSignature(''),
        noAutoStart: true,
      );
      return true;
    } on DBusMethodResponseException {
      return false;
    } finally {
      await client.close();
    }
  }

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall methodCall) async {
    if (methodCall.interface != _name || methodCall.name != _openMethod) {
      return DBusMethodErrorResponse.unknownMethod();
    }
    if (methodCall.signature != DBusSignature('s')) {
      return DBusMethodErrorResponse.invalidArgs();
    }

    final payload = NotificationPayload.tryParse(
      methodCall.values[0].asString(),
    );
    if (payload == null) return DBusMethodErrorResponse.invalidArgs();

    _onOpened(payload);
    await _window.invokeMethod<void>('present');
    return DBusMethodSuccessResponse();
  }
}
