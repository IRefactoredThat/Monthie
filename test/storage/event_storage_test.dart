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
    id: 0,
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
        id: 0,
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
      final id = storage.saveEvent(event);

      expect(storage.getEvent(id)?.id, id);
      expectSame(storage.getEvent(id), event);
    }
  });

  test('saving an existing event replaces it', () {
    final event = allDay(22);
    final id = storage.saveEvent(event);
    final updated = CalendarEvent(
      id: id,
      uid: event.uid,
      title: 'Updated',
      period: allDay(23).period,
    );

    expect(storage.saveEvent(updated), id);
    expect(eventsOn(22), hasLength(1));
    expectSame(storage.getEvent(id), updated);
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
          id: 0,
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
    final id = storage.saveEvent(allDay(22));

    storage.deleteEvent(id);

    expect(storage.getEvent(id), isNull);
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

  test('event of a missing type is rejected', () {
    final event = CalendarEvent(
      id: 0,
      title: 'Event',
      typeId: 42,
      period: allDay(22).period,
    );

    expect(() => storage.saveEvent(event), throwsA(isA<SqliteException>()));
  });

  test('every change is announced', () {
    var changeCount = 0;
    storage.addListener(() => changeCount++);

    final id = storage.saveEvent(allDay(22));
    storage.deleteEvent(id);

    expect(changeCount, 2);
  });

  test('events are kept when the database is opened again', () {
    final folder = Directory.systemTemp.createTempSync('monthie');
    addTearDown(() => folder.deleteSync(recursive: true));
    final path = '${folder.path}/events.db';
    final event = allDay(22);

    final first = EventStorage(path: path);
    final id = first.saveEvent(event);
    first.dispose();

    final second = EventStorage(path: path);
    addTearDown(second.dispose);
    expectSame(second.getEvent(id), event);
    expect(second.getEventTypes(), hasLength(1));
  });
}
