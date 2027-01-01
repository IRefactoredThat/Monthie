import 'package:flutter/foundation.dart';
import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/event_type.dart';
import 'package:monthie/events/repetition_rule.dart';
import 'package:monthie/reminders/reminder.dart';
import 'package:sqlite3/sqlite3.dart';

/// The local database of events and event types.
///
/// Notifies its listeners after each change.
final class EventStorage({required String path}) extends ChangeNotifier {
  this {
    // SQLite ignores references between tables otherwise.
    _db.execute('PRAGMA foreign_keys = ON');
    // A reminder can be snoozed in the background while the app is open.
    _db.execute('PRAGMA busy_timeout = 5000');
    _migrate();
  }

  static const _defaultTypeTitle = 'Personal';

  // Every change of the tables so far, oldest first. Opening a database runs those
  // it doesn't have yet, so a new one runs them all.
  //
  // To change the tables, add an entry at the end. Never edit a released one, as
  // databases that already have it don't run it again.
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
      uid TEXT PRIMARY KEY NOT NULL,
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
    '''
    ALTER TABLE events ADD COLUMN repetition TEXT NOT NULL DEFAULT '';
    ALTER TABLE events ADD COLUMN excluded_days TEXT NOT NULL DEFAULT '';
    ALTER TABLE events ADD COLUMN series_uid TEXT NOT NULL DEFAULT '';
    CREATE INDEX events_series_uid ON events (series_uid);
    ''',
    '''
    ALTER TABLE events ADD COLUMN is_task INTEGER NOT NULL DEFAULT 0;
    ALTER TABLE events ADD COLUMN has_due_date INTEGER NOT NULL DEFAULT 0;
    ALTER TABLE events ADD COLUMN is_completed INTEGER NOT NULL DEFAULT 0;
    ALTER TABLE events ADD COLUMN completed_days TEXT NOT NULL DEFAULT '';
    ''',
    '''
    ALTER TABLE events ADD COLUMN reminders TEXT NOT NULL DEFAULT '';
    CREATE TABLE snoozed_reminders (
      event_uid TEXT NOT NULL REFERENCES events (uid) ON DELETE CASCADE,
      occurrence_start_utc INTEGER NOT NULL,
      due_utc INTEGER NOT NULL,
      PRIMARY KEY (event_uid, occurrence_start_utc)
    );
    ''',
    '''
    CREATE TABLE reminder_check (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      checked_utc INTEGER NOT NULL,
      next_utc INTEGER
    );
    ''',
  ];

  static const _eventColumns =
      'uid, title, location, description, type_id, '
      'start_utc, end_utc, is_all_day, time_zone_id, '
      'repetition, excluded_days, series_uid, '
      'is_task, has_due_date, is_completed, completed_days, reminders';

  static const _eventTypeColumns = 'id, title, color';

  final Database _db = sqlite3.open(path);

  /// The events that may be shown on the days from [firstDay] to [lastDay].
  ///
  /// It can include events just outside of the range. Repeating events are always
  /// included, see [CalendarEvent.getOccurrences].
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
          "WHERE start_utc < ? AND (end_utc >= ? OR repetition <> '')",
          [_toSeconds(end), _toSeconds(start)],
        )
        .map(_readEvent)
        .toList();
  }

  /// The event with the given [uid], or `null` if it doesn't exist.
  CalendarEvent? getEvent(String uid) => _db
      .select('SELECT $_eventColumns FROM events WHERE uid = ?', [uid])
      .map(_readEvent)
      .firstOrNull;

  /// Adds an event, or replaces the one with the same [CalendarEvent.uid].
  ///
  /// Returns the key of the event.
  String saveEvent(CalendarEvent event) {
    final uid = _saveEvent(event);
    notifyListeners();
    return uid;
  }

  /// Saves several events at once. See [saveEvent].
  void saveEvents(Iterable<CalendarEvent> events) {
    _transaction(() => events.forEach(_saveEvent));
    notifyListeners();
  }

  /// Saves a repeating event that now ends before [end], and deletes its changed
  /// occurrences from then on.
  void saveEndedSeries(CalendarEvent series, {required DateTime end}) {
    _transaction(() {
      _saveEvent(series);
      _db.execute(
        'DELETE FROM events WHERE series_uid = ? AND start_utc >= ?',
        [series.uid, _toSeconds(end)],
      );
    });
    notifyListeners();
  }

  /// Completes a task or undoes it, only for one occurrence if it repeats.
  ///
  /// The [task] can be that occurrence. Does nothing if it isn't a saved task.
  void setCompleted(CalendarEvent task, {required bool isCompleted}) {
    final saved = getEvent(task.uid);
    if (saved == null || !saved.isTask) return;

    saveEvent(
      saved.withCompletion(task.period.plannedDay, isCompleted: isCompleted),
    );
  }

  String _saveEvent(CalendarEvent event) {
    final period = event.period;
    final rows = _db.select(
      '''
      INSERT INTO events (
        uid, title, location, description, type_id,
        start_utc, end_utc, is_all_day, time_zone_id,
        repetition, excluded_days, series_uid,
        is_task, has_due_date, is_completed, completed_days, reminders
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT (uid) DO UPDATE SET
        title = excluded.title,
        location = excluded.location,
        description = excluded.description,
        type_id = excluded.type_id,
        start_utc = excluded.start_utc,
        end_utc = excluded.end_utc,
        is_all_day = excluded.is_all_day,
        time_zone_id = excluded.time_zone_id,
        repetition = excluded.repetition,
        excluded_days = excluded.excluded_days,
        series_uid = excluded.series_uid,
        is_task = excluded.is_task,
        has_due_date = excluded.has_due_date,
        is_completed = excluded.is_completed,
        completed_days = excluded.completed_days,
        reminders = excluded.reminders
      RETURNING uid
      ''',
      [
        event.uid,
        event.title,
        event.location,
        event.description,
        event.typeId,
        _toSeconds(period.startUtc),
        _toSeconds(period.endUtc),
        period.isAllDay,
        switch (period) {
          AllDayPeriod() => 'UTC',
          TimedPeriod(:final timeZoneId) => timeZoneId,
        },
        event.repetition?.toString() ?? '',
        _formatDays(event.excludedDays),
        event.seriesUid ?? '',
        event.isTask,
        event.hasDueDate,
        event.isCompleted,
        _formatDays(event.completedDays),
        event.reminders.join(','),
      ],
    );

    return rows.single['uid'] as String;
  }

  /// Deletes the event with the given [uid], and the changed occurrences of a
  /// repeating one.
  void deleteEvent(String uid) {
    _db.execute('DELETE FROM events WHERE uid = ? OR series_uid = ?', [
      uid,
      uid,
    ]);
    notifyListeners();
  }

  /// Every event that has reminders.
  List<CalendarEvent> getEventsWithReminders() => _db
      .select("SELECT $_eventColumns FROM events WHERE reminders <> ''")
      .map(_readEvent)
      .toList();

  /// The reminders that were snoozed, including those that were shown again since.
  List<SnoozedReminder> getSnoozedReminders() => _db
      .select(
        'SELECT event_uid, occurrence_start_utc, due_utc '
        'FROM snoozed_reminders',
      )
      .map(
        (row) => SnoozedReminder(
          eventUid: row['event_uid'] as String,
          occurrenceStartUtc: _fromSeconds(row['occurrence_start_utc'] as int),
          dueUtc: _fromSeconds(row['due_utc'] as int),
        ),
      )
      .toList();

  /// Saves a reminder to show again later, at most one for each occurrence.
  ///
  /// Does nothing if the event was deleted. This isn't a change of the events, so
  /// listeners aren't notified.
  void saveSnoozedReminder(SnoozedReminder reminder) => _db.execute(
    '''
    INSERT OR REPLACE INTO snoozed_reminders (
      event_uid, occurrence_start_utc, due_utc
    )
    SELECT uid, ?, ? FROM events WHERE uid = ?
    ''',
    [
      _toSeconds(reminder.occurrenceStartUtc),
      _toSeconds(reminder.dueUtc),
      reminder.eventUid,
    ],
  );

  /// Deletes a snoozed reminder, unless it was snoozed once more.
  void deleteSnoozedReminder(SnoozedReminder reminder) => _db.execute(
    'DELETE FROM snoozed_reminders '
    'WHERE event_uid = ? AND occurrence_start_utc = ? AND due_utc = ?',
    [
      reminder.eventUid,
      _toSeconds(reminder.occurrenceStartUtc),
      _toSeconds(reminder.dueUtc),
    ],
  );

  /// The last check for due reminders, or `null` if there was none yet.
  ///
  /// Only used on Linux, see [ReminderCheck].
  ReminderCheck? getReminderCheck() => _db
      .select('SELECT checked_utc, next_utc FROM reminder_check')
      .map(
        (row) => ReminderCheck(
          checkedUtc: _fromSeconds(row['checked_utc'] as int),
          nextUtc: switch (row['next_utc'] as int?) {
            null => null,
            final seconds => _fromSeconds(seconds),
          },
        ),
      )
      .firstOrNull;

  /// Replaces the last check. See [getReminderCheck].
  void saveReminderCheck(ReminderCheck check) => _db.execute(
    'INSERT OR REPLACE INTO reminder_check (id, checked_utc, next_utc) '
    'VALUES (1, ?, ?)',
    [
      _toSeconds(check.checkedUtc),
      if (check.nextUtc case final nextUtc?) _toSeconds(nextUtc) else null,
    ],
  );

  /// Every event type, the default one first.
  List<EventType> getEventTypes() => _db
      .select('SELECT $_eventTypeColumns FROM event_types ORDER BY id')
      .map(_readEventType)
      .toList();

  /// The event type with the given [id], or `null` if it doesn't exist.
  EventType? getEventType(int id) => _db
      .select('SELECT $_eventTypeColumns FROM event_types WHERE id = ?', [id])
      .map(_readEventType)
      .firstOrNull;

  /// The color of every event type by its id, to show many events at once.
  Map<int, int> getTypeColors() => {
    for (final type in getEventTypes()) type.id: type.color,
  };

  /// Updates an event type if it [EventType.hasId], otherwise adds it.
  ///
  /// Returns the key of the event type.
  int saveEventType(EventType eventType) {
    final rows = _db.select(
      '''
      INSERT INTO event_types (
        id, title, color
      )
      VALUES (?, ?, ?)
      ON CONFLICT (id) DO UPDATE SET
        title = excluded.title,
        color = excluded.color
      RETURNING id
      ''',
      [
        // A null id makes SQLite pick the next one.
        eventType.hasId ? eventType.id : null,
        eventType.title,
        eventType.color,
      ],
    );

    notifyListeners();
    return rows.single['id'] as int;
  }

  /// Deletes the event type with the given [id], and moves its events to the
  /// [EventType.defaultId].
  ///
  /// Does nothing for [EventType.defaultId], which always exists.
  void deleteEventType(int id) {
    if (id == EventType.defaultId) return;
    _transaction(() {
      _db.execute('UPDATE events SET type_id = ? WHERE type_id = ?', [
        EventType.defaultId,
        id,
      ]);
      _db.execute('DELETE FROM event_types WHERE id = ?', [id]);
    });
    notifyListeners();
  }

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
      _transaction(() {
        _db.execute(_migrations[version]);
        _db.userVersion = version + 1;
      });
    }
  }

  void _transaction(void Function() action) {
    _db.execute('BEGIN');
    try {
      action();
      _db.execute('COMMIT');
    } catch (_) {
      _db.execute('ROLLBACK');
      rethrow;
    }
  }

  static CalendarEvent _readEvent(Row row) => CalendarEvent(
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
    repetition: RepetitionRule.tryParse(row['repetition'] as String),
    excludedDays: _parseDays(row['excluded_days'] as String),
    seriesUid: switch (row['series_uid'] as String) {
      '' => null,
      final uid => uid,
    },
    isTask: row['is_task'] == 1,
    hasDueDate: row['has_due_date'] == 1,
    isCompleted: row['is_completed'] == 1,
    completedDays: _parseDays(row['completed_days'] as String),
    reminders: [
      for (final minutes in (row['reminders'] as String).split(','))
        if (minutes.isNotEmpty) int.parse(minutes),
    ],
  );

  static EventType _readEventType(Row row) => EventType(
    id: row['id'] as int,
    title: row['title'] as String,
    color: row['color'] as int,
  );

  static String _formatDays(List<DateTime> days) =>
      days.map(formatDay).join(',');

  static List<DateTime> _parseDays(String text) => [
    for (final day in text.split(','))
      if (day.isNotEmpty) parseDay(day),
  ];

  static int _toSeconds(DateTime date) =>
      date.millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond;

  static DateTime _fromSeconds(int seconds) =>
      DateTime.fromMillisecondsSinceEpoch(
        seconds * Duration.millisecondsPerSecond,
        isUtc: true,
      );
}
