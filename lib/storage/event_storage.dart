import 'package:flutter/foundation.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/event_type.dart';
import 'package:sqlite3/sqlite3.dart';

/// The local database of events and event types.
///
/// Notifies its listeners after each change.
final class EventStorage({required String path}) extends ChangeNotifier {
  this {
    // SQLite ignores references between tables otherwise.
    _db.execute('PRAGMA foreign_keys = ON');
    _migrate();
  }

  static const _defaultTypeTitle = 'Personal';

  // Each entry brings the database from the version of its index to the next
  // one. Append to it to change the tables, and never edit a released entry.
  static const _migrations = [
    '''
    CREATE TABLE event_types (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL,
      color INTEGER NOT NULL
    );
    INSERT INTO event_types (id, title, color)
    VALUES (${EventType.defaultId}, '$_defaultTypeTitle', ${EventType.defaultColor});
    CREATE TABLE events (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      uid TEXT NOT NULL UNIQUE,
      title TEXT NOT NULL,
      location TEXT NOT NULL,
      description TEXT NOT NULL,
      type_id INTEGER NOT NULL REFERENCES event_types (id),
      start_utc INTEGER NOT NULL,
      end_utc INTEGER NOT NULL,
      is_all_day INTEGER NOT NULL,
      time_zone_id TEXT NOT NULL
    );
    CREATE INDEX events_start_utc ON events (start_utc);
    CREATE INDEX events_type_id ON events (type_id);
    ''',
  ];

  static const _eventColumns =
      'id, uid, title, location, description, type_id, '
      'start_utc, end_utc, is_all_day, time_zone_id';

  final Database _db = sqlite3.open(path);

  /// The events that may be shown on the days from [firstDay] to [lastDay].
  ///
  /// It can include events just outside of the range.
  List<CalendarEvent> getEvents({
    required DateTime firstDay,
    required DateTime lastDay,
  }) {
    // One more day on each side, for daylight savings and time zone differences.
    final start = DateTime.utc(firstDay.year, firstDay.month, firstDay.day - 1);
    final end = DateTime.utc(lastDay.year, lastDay.month, lastDay.day + 2);

    return _db
        .select(
          'SELECT $_eventColumns FROM events '
          'WHERE start_utc < ? AND end_utc >= ? ORDER BY id',
          [_toSeconds(end), _toSeconds(start)],
        )
        .map(_readEvent)
        .toList();
  }

  /// The event with an [id], or `null` if it doesn't exist.
  CalendarEvent? getEvent(int id) => _db
      .select('SELECT $_eventColumns FROM events WHERE id = ?', [id])
      .map(_readEvent)
      .firstOrNull;

  /// Adds an event, or replaces the one with the same [CalendarEvent.uid].
  ///
  /// Returns the key of the event.
  int saveEvent(CalendarEvent event) {
    final period = event.period;
    final rows = _db.select(
      '''
      INSERT INTO events (
        uid, title, location, description, type_id,
        start_utc, end_utc, is_all_day, time_zone_id
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT (uid) DO UPDATE SET
        title = excluded.title,
        location = excluded.location,
        description = excluded.description,
        type_id = excluded.type_id,
        start_utc = excluded.start_utc,
        end_utc = excluded.end_utc,
        is_all_day = excluded.is_all_day,
        time_zone_id = excluded.time_zone_id
      RETURNING id
      ''',
      [
        event.uid,
        event.title,
        event.location,
        event.description,
        event.typeId,
        _toSeconds(period.startUtc),
        _toSeconds(period.endUtc),
        period.isAllDay ? 1 : 0,
        switch (period) {
          AllDayPeriod() => 'UTC',
          TimedPeriod(:final timeZoneId) => timeZoneId,
        },
      ],
    );

    notifyListeners();
    return rows.single['id'] as int;
  }

  /// Deletes the event with an [id].
  void deleteEvent(int id) {
    _db.execute('DELETE FROM events WHERE id = ?', [id]);
    notifyListeners();
  }

  /// Every event type, the default one first.
  List<EventType> getEventTypes() => [
    for (final row in _db.select(
      'SELECT id, title, color FROM event_types ORDER BY id',
    ))
      EventType(
        id: row['id'] as int,
        title: row['title'] as String,
        color: row['color'] as int,
      ),
  ];

  @override
  void dispose() {
    _db.close();
    super.dispose();
  }

  void _migrate() {
    for (
      var version = _db.userVersion;
      version < _migrations.length;
      version++
    ) {
      _db.execute('BEGIN');
      try {
        _db.execute(_migrations[version]);
        _db.userVersion = version + 1;
        _db.execute('COMMIT');
      } catch (_) {
        _db.execute('ROLLBACK');
        rethrow;
      }
    }
  }

  static CalendarEvent _readEvent(Row row) => CalendarEvent(
    id: row['id'] as int,
    uid: row['uid'] as String,
    title: row['title'] as String,
    location: row['location'] as String,
    description: row['description'] as String,
    typeId: row['type_id'] as int,
    period: EventPeriod.fromStorage(
      startUtc: _fromSeconds(row['start_utc'] as int),
      endUtc: _fromSeconds(row['end_utc'] as int),
      isAllDay: row['is_all_day'] == 1,
      timeZoneId: row['time_zone_id'] as String,
    ),
  );

  static int _toSeconds(DateTime date) =>
      date.millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond;

  static DateTime _fromSeconds(int seconds) =>
      DateTime.fromMillisecondsSinceEpoch(
        seconds * Duration.millisecondsPerSecond,
        isUtc: true,
      );
}
