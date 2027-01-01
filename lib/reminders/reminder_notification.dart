import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_texts.dart';
import 'package:monthie/reminders/reminder.dart';

/// The occurrence of an event that a notification is about, which it carries as
/// text.
final class const NotificationPayload({
  required final String eventUid,
  required final DateTime occurrenceStartUtc,
}) {
  static NotificationPayload of(CalendarEvent occurrence) =>
      NotificationPayload(
        eventUid: occurrence.uid,
        occurrenceStartUtc: occurrence.period.startUtc,
      );

  static NotificationPayload? tryParse(String text) {
    final separator = text.indexOf(' ');
    if (separator < 0) return null;

    final start = int.tryParse(text.substring(0, separator));
    if (start == null) return null;

    return NotificationPayload(
      eventUid: text.substring(separator + 1),
      occurrenceStartUtc: DateTime.fromMillisecondsSinceEpoch(
        start,
        isUtc: true,
      ),
    );
  }

  @override
  String toString() => '${occurrenceStartUtc.millisecondsSinceEpoch} $eventUid';
}

/// What the notification of a [Reminder] shows.
final class ReminderNotification(Reminder reminder) {
  final DateTime dueUtc = reminder.dueUtc;

  final String title = reminder.occurrence.title;

  /// When and where the event takes place.
  final String text = EventTexts.describeReminder(
    reminder.occurrence,
    reminder.dueUtc.toLocal(),
  );

  /// The notes of the event.
  final String description = reminder.occurrence.description;

  final String payload = '${NotificationPayload.of(reminder.occurrence)}';

  /// Used to identify notification by its content.
  late final int id = _hash(
    [
      dueUtc.millisecondsSinceEpoch,
      payload,
      title,
      text,
      description,
    ].join('\n'),
  );

  // FNV-1a, as hashCode can differ each time the app starts. An ID is a positive
  // number of 32 bits.
  static int _hash(String text) =>
      text.codeUnits.fold(
        0x811C9DC5,
        (hash, unit) => (hash ^ unit) * 0x01000193,
      ) &
      0x7FFFFFFF;
}
