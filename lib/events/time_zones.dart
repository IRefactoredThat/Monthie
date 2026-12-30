import 'package:timezone/data/latest_all.dart';
import 'package:timezone/timezone.dart';

final _database = () {
  initializeTimeZones();
  return timeZoneDatabase;
}();

/// The time zone with an ID such as `Europe/Berlin`, or UTC if it's unknown.
Location findTimeZone(String id) => _database.locations[id] ?? UTC;
