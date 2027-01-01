import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/event_type.dart';
import 'package:monthie/events/repetition_rule.dart';
import 'package:monthie/reminders/reminder.dart';
import 'package:monthie/storage/event_storage.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late EventStorage storage;

  setUp(() => storage = EventStorage(path: ':memory:'));
  tearDown(() => storage.dispose());

  DateTime december(int day, [int hour = 0]) => DateTime(2026, 12, day, hour);

  CalendarEvent allDay(int firstDay, [int? lastDay]) => CalendarEvent(
    title: 'Event',
    period: AllDayPeriod(
      firstDay: december(firstDay),
      lastDay: december(lastDay ?? firstDay),
    ),
  );

  List<CalendarEvent> eventsOn(int day) =>
      storage.getEvents(firstDay: december(day), lastDay: december(day));

  void expectSame(CalendarEvent? actual, CalendarEvent expected) {
    expect(actual?.uid, expected.uid);
    expect(actual?.title, expected.title);
    expect(actual?.location, expected.location);
    expect(actual?.description, expected.description);
    expect(actual?.typeId, expected.typeId);
    expect(actual?.period, expected.period);
    expect(actual?.repetition, expected.repetition);
    expect(actual?.excludedDays, expected.excludedDays);
    expect(actual?.seriesUid, expected.seriesUid);
    expect(actual?.isTask, expected.isTask);
    expect(actual?.hasDueDate, expected.hasDueDate);
    expect(actual?.isCompleted, expected.isCompleted);
    expect(actual?.completedDays, expected.completedDays);
    expect(actual?.reminders, expected.reminders);
  }

  CalendarEvent weekly() => allDay(1).copyWith(
    repetition: RepetitionRule.from(.week, december(1)),
    excludedDays: [december(8), december(15)],
  );

  CalendarEvent occurrenceOf(CalendarEvent series, int day) => CalendarEvent(
    title: 'Changed',
    period: allDay(day).period,
    seriesUid: series.uid,
  );

  CalendarEvent task({RepetitionRule? repetition}) => CalendarEvent(
    title: 'Task',
    isTask: true,
    hasDueDate: true,
    period: allDay(1, 3).period,
    repetition: repetition,
  );

  test('saved events are read back unchanged', () {
    for (final event in [
      CalendarEvent(
        title: 'Dentist\'s "visit"',
        location: 'Main street 1',
        description: 'Bring\nthe card',
        period: TimedPeriod(
          start: december(22, 9),
          end: december(22, 10),
          timeZoneId: 'Europe/Berlin',
        ),
      ),
      allDay(24, 26),
      allDay(25).copyWith(reminders: [-540, 0, 900]),
      weekly(),
      occurrenceOf(weekly(), 9),
      task().copyWith(isCompleted: true),
      task(repetition: const RepetitionRule(unit: .day))
          .copyWith(completedDays: [december(1), december(4)]),
    ]) {
      final uid = storage.saveEvent(event);

      expect(storage.getEvent(uid)?.uid, uid);
      expectSame(storage.getEvent(uid), event);
    }
  });

  test('saving an existing event replaces it', () {
    final event = allDay(22);
    final uid = storage.saveEvent(event);
    final updated = CalendarEvent(
      uid: event.uid,
      title: 'Updated',
      period: allDay(23).period,
    );

    expect(storage.saveEvent(updated), uid);
    expect(eventsOn(22), hasLength(1));
    expectSame(storage.getEvent(uid), updated);
  });

  test('range includes events that only overlap it', () {
    storage.saveEvent(allDay(1, 31));
    storage.saveEvent(allDay(1));
    storage.saveEvent(allDay(31));

    expect(eventsOn(15), hasLength(1));
  });

  test('event early or late on a day is in its range', () {
    for (final hour in [0, 23]) {
      storage.saveEvent(
        CalendarEvent(
          title: 'Event',
          period: TimedPeriod(
            start: december(15, hour),
            end: december(15, hour + 1),
            timeZoneId: 'UTC',
          ),
        ),
      );
    }

    expect(eventsOn(15), hasLength(2));
  });

  test('deleted event is gone', () {
    final uid = storage.saveEvent(allDay(22));

    storage.deleteEvent(uid);

    expect(storage.getEvent(uid), isNull);
  });

  test('task can be completed and undone', () {
    final uid = storage.saveEvent(task());

    storage.setCompleted(task().copyWith(uid: uid), isCompleted: true);
    expect(storage.getEvent(uid)?.isCompleted, isTrue);

    storage.setCompleted(task().copyWith(uid: uid), isCompleted: false);
    expect(storage.getEvent(uid)?.isCompleted, isFalse);
  });

  test('only the given occurrence of a repeating task is completed', () {
    final series = task(repetition: const RepetitionRule(unit: .day));
    storage.saveEvent(series);
    final occurrence = series.copyWith(
      period: series.period.moveTo(december(4)),
    );

    storage.setCompleted(occurrence, isCompleted: true);

    expectSame(
      storage.getEvent(series.uid),
      series.copyWith(completedDays: [december(4)]),
    );
  });

  test('events and missing tasks are not completed', () {
    final event = allDay(1);
    storage.saveEvent(event);

    storage.setCompleted(event, isCompleted: true);
    storage.setCompleted(task(), isCompleted: true);

    expect(storage.getEvent(event.uid)?.isCompleted, isFalse);
    expect(eventsOn(1), hasLength(1));
  });

  test('repeating event is found long after its start', () {
    storage.saveEvent(weekly());
    final day = DateTime(2036, 12, 2);

    expect(storage.getEvents(firstDay: day, lastDay: day), hasLength(1));
  });

  test('changed occurrences are deleted with their series', () {
    final series = weekly();
    final other = allDay(1);
    storage.saveEvents([
      series,
      occurrenceOf(series, 8),
      occurrenceOf(series, 15),
      other,
    ]);
    List<String> uids() => [
      for (final event in storage.getEvents(
        firstDay: december(1),
        lastDay: december(31),
      ))
        event.uid,
    ];
    expect(uids(), hasLength(4));

    storage.saveEndedSeries(series, end: allDay(15).period.startUtc);
    expect(uids(), hasLength(3));

    storage.deleteEvent(series.uid);
    expect(uids(), [other.uid]);
  });

  test('new database has the default type', () {
    expect(storage.getEventTypes(), const [
      EventType(
        id: EventType.defaultId,
        title: 'Personal',
        color: EventType.defaultColor,
      ),
    ]);
  });

  test('new event types are added with their own ids', () {
    const work = EventType(title: 'Work', color: 0xFF112233);
    const school = EventType(title: 'School', color: 0xFF445566);

    final workId = storage.saveEventType(work);
    final schoolId = storage.saveEventType(school);

    expect(storage.getEventTypes().skip(1), [
      EventType(id: workId, title: work.title, color: work.color),
      EventType(id: schoolId, title: school.title, color: school.color),
    ]);
  });

  test('saving an existing event type replaces it', () {
    final id = storage.saveEventType(
      const EventType(title: 'Work', color: 0xFF112233),
    );
    final updated = EventType(id: id, title: 'Office', color: 0xFF445566);

    expect(storage.saveEventType(updated), id);
    expect(storage.getEventTypes().skip(1), [updated]);
    expect(storage.getEventType(id), updated);
  });

  test('events of a deleted type move to the default type', () {
    CalendarEvent eventOf(int typeId) => CalendarEvent(
      title: 'Event',
      typeId: typeId,
      period: allDay(22).period,
    );
    final deletedId = storage.saveEventType(
      const EventType(title: 'Work', color: 0xFF112233),
    );
    final keptId = storage.saveEventType(
      const EventType(title: 'School', color: 0xFF445566),
    );
    final movedUid = storage.saveEvent(eventOf(deletedId));
    final otherUid = storage.saveEvent(eventOf(keptId));

    storage.deleteEventType(deletedId);

    expect(storage.getEventType(deletedId), isNull);
    expect(storage.getEventTypes().map((type) => type.id), [
      EventType.defaultId,
      keptId,
    ]);
    expect(storage.getEvent(movedUid)?.typeId, EventType.defaultId);
    expect(storage.getEvent(otherUid)?.typeId, keptId);
  });

  test("default event type can't be deleted", () {
    final types = storage.getEventTypes();

    storage.deleteEventType(EventType.defaultId);

    expect(storage.getEventTypes(), types);
  });

  test('event of a missing type is rejected', () {
    final event = CalendarEvent(
      title: 'Event',
      typeId: 42,
      period: allDay(22).period,
    );

    expect(() => storage.saveEvent(event), throwsA(isA<SqliteException>()));
  });

  test('every change is announced', () {
    var changeCount = 0;
    storage.addListener(() => changeCount++);

    final uid = storage.saveEvent(allDay(22));
    storage.deleteEvent(uid);
    final typeId = storage.saveEventType(
      const EventType(title: 'Work', color: 0xFF112233),
    );
    storage.deleteEventType(typeId);

    expect(changeCount, 4);
  });

  String createDatabasePath() {
    final folder = Directory.systemTemp.createTempSync('monthie');
    addTearDown(() => folder.deleteSync(recursive: true));
    return '${folder.path}/events.db';
  }

  test('events of version 0.1.0 are kept', () {
    final path = createDatabasePath();
    sqlite3.open(path)
      ..execute('''
        CREATE TABLE event_types (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          color INTEGER NOT NULL
        );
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
        INSERT INTO event_types VALUES (1, 'Personal', 0);
        INSERT INTO events
        VALUES ('old', 'Old', '', '', 1, 1798000000, 1798003600, 0, 'UTC');
        PRAGMA user_version = 1;
      ''')
      ..close();

    final storage = EventStorage(path: path);
    addTearDown(storage.dispose);
    final event = storage.getEvent('old');
    expect(event?.title, 'Old');
    expect(event?.repetition, isNull);
    expect(event?.excludedDays, isEmpty);
    expect(event?.seriesUid, isNull);
    expect(event?.isTask, isFalse);
    expect(event?.completedDays, isEmpty);
    expect(event?.reminders, isEmpty);
  });

  test('events are kept when the database is opened again', () {
    final path = createDatabasePath();
    final event = allDay(22);

    final first = EventStorage(path: path);
    final uid = first.saveEvent(event);
    first.dispose();

    final second = EventStorage(path: path);
    addTearDown(second.dispose);
    expectSame(second.getEvent(uid), event);
    expect(second.getEventTypes(), hasLength(1));
  });

  test('snoozed reminder is kept when its event changes', () {
    final event = allDay(22).copyWith(reminders: [0]);
    storage
      ..saveEvent(event)
      ..saveEvent(allDay(23));
    expect(storage.getEventsWithReminders().single.uid, event.uid);

    SnoozedReminder snooze(int hour) => SnoozedReminder(
      eventUid: event.uid,
      occurrenceStartUtc: event.period.startUtc,
      dueUtc: DateTime.utc(2026, 12, 22, hour),
    );
    storage
      ..saveSnoozedReminder(snooze(9))
      ..saveSnoozedReminder(snooze(10))
      ..deleteSnoozedReminder(snooze(9)) // Snoozed once more since.
      ..saveEvent(event.copyWith(title: 'Updated'));

    final snoozed = storage.getSnoozedReminders().single;
    expect(snoozed.eventUid, event.uid);
    expect(snoozed.occurrenceStartUtc, event.period.startUtc);
    expect(snoozed.dueUtc, DateTime.utc(2026, 12, 22, 10));

    storage.deleteSnoozedReminder(snoozed);
    expect(storage.getSnoozedReminders(), isEmpty);
  });

  test('reminders of a saved event can be changed', () {
    final event = allDay(22).copyWith(reminders: [0]);
    storage
      ..saveEvent(event)
      ..saveEvent(event.copyWith(reminders: [-540, 900]));

    expect(storage.getEvent(event.uid)?.reminders, [-540, 900]);
  });

  test('only the last reminder check is kept', () {
    expect(storage.getReminderCheck(), isNull);

    final checkedUtc = DateTime.utc(2026, 12, 22, 9);
    storage
      ..saveReminderCheck(
        ReminderCheck(checkedUtc: checkedUtc, nextUtc: checkedUtc),
      )
      ..saveReminderCheck(ReminderCheck(checkedUtc: checkedUtc, nextUtc: null));

    expect(storage.getReminderCheck()?.checkedUtc, checkedUtc);
    expect(storage.getReminderCheck()?.nextUtc, isNull);
  });
}
