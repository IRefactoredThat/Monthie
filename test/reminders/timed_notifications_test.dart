import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/reminders/timed_notifications.dart';

void main() {
  test('reminders are not possible without a timer', () async {
    final notifications = TimedNotifications(null);

    expect(await notifications.requestPermission(), isFalse);
    await notifications.applyChanges();
  });
}
