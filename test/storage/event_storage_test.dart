import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/event_type.dart';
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
  }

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

  test('events are kept when the database is opened again', () {
    final folder = Directory.systemTemp.createTempSync('monthie');
    addTearDown(() => folder.deleteSync(recursive: true));
    final path = '${folder.path}/events.db';
    final event = allDay(22);

    final first = EventStorage(path: path);
    final uid = first.saveEvent(event);
    first.dispose();

    final second = EventStorage(path: path);
    addTearDown(second.dispose);
    expectSame(second.getEvent(uid), event);
    expect(second.getEventTypes(), hasLength(1));
  });
}
