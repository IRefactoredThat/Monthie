import 'package:monthie/storage/event_storage.dart';
import 'package:path_provider/path_provider.dart';

/// Opens the database of the app.
Future<EventStorage> openEventStorage() async {
  final directory = await getApplicationSupportDirectory();
  return EventStorage(path: '${directory.path}/storage.db');
}
