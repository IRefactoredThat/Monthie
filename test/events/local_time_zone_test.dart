import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/events/local_time_zone.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('flutter_timezone');

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  for (final id in ['Europe/Berlin', 'America/New_York', 'Asia/Kolkata']) {
    test('device in $id has that time zone', () async {
      messenger.setMockMethodCallHandler(channel, (_) async => id);

      expect(await getLocalTimeZoneId(), id);
    });
  }

  test('time zone is UTC when the device does not tell it', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'unavailable'),
    );

    expect(await getLocalTimeZoneId(), 'UTC');
  });
}
