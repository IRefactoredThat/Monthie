import 'package:flutter_timezone/flutter_timezone.dart';

/// The ID of the device's time zone, such as `Europe/Berlin`.
Future<String> getLocalTimeZoneId() async {
  try {
    return (await FlutterTimezone.getLocalTimezone()).identifier;
  } on Exception {
    return 'UTC'; // Only a label: the event's times are right without it.
  }
}
