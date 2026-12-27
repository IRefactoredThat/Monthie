import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/event_type.dart';
import 'package:uuid/v7.dart';

final class CalendarEvent({
  String? uid,

  /// The key in the storage, or `null` if the event did not come from there.
  final int? id,
  required final String title,
  required final EventPeriod period,
  final String location = '',
  final String description = '',
  final typeId = EventType.defaultId,
}) {
  final String uid = uid ?? const UuidV7().generate();
}
