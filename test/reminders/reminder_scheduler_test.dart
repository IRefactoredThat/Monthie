import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/repetition_rule.dart';
import 'package:monthie/reminders/reminder.dart';
import 'package:monthie/reminders/reminder_notification.dart';
import 'package:monthie/reminders/reminder_scheduler.dart';
import 'package:monthie/storage/event_storage.dart';

import 'fake_notifications.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final start = DateTime(2026, 12, 23, 10).toUtc();

  late EventStorage eventStorage;
  late FakeNotifications notifications;
  late ReminderScheduler scheduler;
  late DateTime now;

  setUp(() async {
    now = start;
    eventStorage = EventStorage(path: ':memory:');
    notifications = FakeNotifications();
    scheduler = ReminderScheduler(
      eventStorage: eventStorage,
      notifications: notifications,
      getNow: () => now,
    );
    await scheduler.start();
  });
  tearDown(() {
    scheduler.dispose();
    eventStorage.dispose();
  });

  DateTime later(int minutes) => start.add(Duration(minutes: minutes));

  CalendarEvent createEvent(
    int minutesFromStart,
    List<int> reminders, {
    String title = 'Event',
    String rule = '',
    bool isTask = false,
  }) => CalendarEvent(
    title: title,
    period: TimedPeriod(
      start: later(minutesFromStart),
      end: later(minutesFromStart + 60),
      timeZoneId: 'UTC',
    ),
    repetition: RepetitionRule.tryParse(rule),
    reminders: reminders,
    isTask: isTask,
  );

  /// Lets time pass, and updates the notifications.
  Future<void> passTo(int minutes) async {
    now = later(minutes);
    notifications.showUntil(now);
    await scheduler.update();
  }

  List<DateTime> scheduledTimes() => [
    for (final notification in notifications.scheduled.values)
      notification.dueUtc,
  ]..sort();

  test('saved event is scheduled for each of its reminders', () async {
    eventStorage.saveEvent(createEvent(60, [10, 30]));
    await scheduler.update();

    expect(scheduledTimes(), [later(30), later(50)]);
  });

  test(
    'reminders that passed before the event was saved are left out',
    () async {
      eventStorage.saveEvent(createEvent(20, [30, 10]));
      await scheduler.update();

      expect(scheduledTimes(), [later(10)]);
    },
  );

  test(
    'only the next reminders are scheduled, and later ones follow',
    () async {
      notifications.maxScheduledCount = 3;
      eventStorage.saveEvent(createEvent(60, [0], rule: 'FREQ=DAILY'));
      eventStorage.saveEvent(createEvent(90, [0], title: 'Other'));
      await scheduler.update();
      const day = Duration.minutesPerDay;
      expect(scheduledTimes(), [later(60), later(90), later(day + 60)]);

      await passTo(90);
      expect(scheduledTimes(), [
        later(day + 60),
        later(2 * day + 60),
        later(3 * day + 60),
      ]);
    },
  );

  test('unchanged notifications are not scheduled again', () async {
    final event = createEvent(60, [10, 30]);
    eventStorage.saveEvent(event);
    await scheduler.update();
    await scheduler.update();
    expect(notifications.scheduleCount, 2);

    eventStorage.saveEvent(event.copyWith(title: 'Renamed'));
    await scheduler.update();
    expect(notifications.scheduledTitles, ['Renamed', 'Renamed']);
  });

  test('changes during an update are not lost', () async {
    eventStorage
      ..saveEvent(createEvent(60, [10], title: 'First'))
      ..saveEvent(createEvent(60, [10], title: 'Second'));
    await scheduler.update();

    expect(notifications.scheduledTitles, ['First', 'Second']);
  });

  test('notifications of a deleted event are removed', () async {
    final uid = eventStorage.saveEvent(createEvent(60, [10, 30]));
    await scheduler.update();
    await passTo(30);
    expect(notifications.shown, hasLength(1));
    expect(notifications.scheduled, hasLength(1));

    eventStorage.deleteEvent(uid);
    await scheduler.update();

    expect(notifications.shown, isEmpty);
    expect(notifications.scheduled, isEmpty);
  });

  test('only the completed occurrence of a task is removed', () async {
    final task = createEvent(60, [0], rule: 'FREQ=DAILY;COUNT=2', isTask: true);
    eventStorage.saveEvent(task);
    await scheduler.update();
    await passTo(60);
    expect(notifications.shown, hasLength(1));

    eventStorage.setCompleted(task, isCompleted: true);
    await scheduler.update();

    expect(notifications.shown, isEmpty);
    expect(scheduledTimes(), [later(Duration.minutesPerDay + 60)]);
  });

  test('notification that the system shows late is kept', () async {
    eventStorage.saveEvent(createEvent(60, [0]));
    await scheduler.update();

    now = later(61);
    await scheduler.update();

    expect(scheduledTimes(), [later(60)]);
  });

  group('snoozed reminder', () {
    late CalendarEvent event;
    late NotificationPayload payload;

    setUp(() async {
      event = createEvent(60, [0], isTask: true);
      eventStorage.saveEvent(event);
      await scheduler.update();
      await passTo(60);
      payload = NotificationPayload.tryParse(
        notifications.shown.values.single.payload,
      )!;
      notifications.shown
          .clear(); // As the system does when a button is tapped.
      await scheduler.snooze(payload);
    });

    test('comes back once', () async {
      expect(scheduledTimes(), [later(70)]);

      await passTo(70);
      expect(notifications.shown.values.single.title, 'Event');

      notifications.shown.clear();
      await passTo(71);
      expect(notifications.scheduled, isEmpty);
      expect(notifications.shown, isEmpty);
    });

    test('can be snoozed again', () async {
      await passTo(75);
      notifications.shown.clear();
      await scheduler.snooze(payload);

      expect(scheduledTimes(), [later(85)]);
      expect(eventStorage.getSnoozedReminders(), hasLength(1));
    });

    test('is dropped when the event moves', () async {
      eventStorage.saveEvent(
        event.copyWith(period: createEvent(120, []).period),
      );
      await scheduler.update();

      expect(scheduledTimes(), [later(120)]);
      expect(eventStorage.getSnoozedReminders(), isEmpty);
    });

    test('is dropped when the task is completed', () async {
      eventStorage.setCompleted(event, isCompleted: true);
      await scheduler.update();

      expect(notifications.scheduled, isEmpty);
      expect(eventStorage.getSnoozedReminders(), isEmpty);
    });

    test('is deleted with its event', () async {
      eventStorage.deleteEvent(event.uid);
      expect(eventStorage.getSnoozedReminders(), isEmpty);

      eventStorage.saveSnoozedReminder(
        SnoozedReminder(
          eventUid: event.uid,
          occurrenceStartUtc: later(60),
          dueUtc: later(70),
        ),
      );
      expect(eventStorage.getSnoozedReminders(), isEmpty);
    });
  });

  test('tapped notification opens its occurrence', () async {
    final event = createEvent(60, [0], rule: 'FREQ=DAILY');
    eventStorage.saveEvent(event);
    final second = later(Duration.minutesPerDay + 60);

    // Nothing listens yet, as when a notification starts the app.
    notifications
      ..open(
        NotificationPayload(eventUid: 'deleted', occurrenceStartUtc: second),
      )
      ..open(
        NotificationPayload(eventUid: event.uid, occurrenceStartUtc: second),
      );

    final opened = await scheduler.openedEvents.first;
    expect(opened.uid, event.uid);
    expect(opened.period.startUtc, second);
  });

  test('payload is read back unchanged', () {
    final payload = NotificationPayload(
      eventUid: 'an uid/of a file@example.com',
      occurrenceStartUtc: DateTime.utc(1965, 3, 4, 5),
    );
    final parsed = NotificationPayload.tryParse('$payload');

    expect(parsed?.eventUid, payload.eventUid);
    expect(parsed?.occurrenceStartUtc, payload.occurrenceStartUtc);
    expect(NotificationPayload.tryParse(''), isNull);
    expect(NotificationPayload.tryParse('other text'), isNull);
  });

  test('notification tells the day unless it is the day of the event', () {
    ReminderNotification notify(int minutesBefore) => ReminderNotification(
      Reminder(
        occurrence: CalendarEvent(
          uid: 'lunch',
          title: 'Lunch',
          location: 'Cafe',
          period: TimedPeriod(
            start: DateTime(2026, 12, 23, 12),
            end: DateTime(2026, 12, 23, 13),
            timeZoneId: 'UTC',
          ),
        ),
        dueUtc: DateTime(2026, 12, 23, 12, -minutesBefore).toUtc(),
      ),
    );

    expect(notify(10).text, '12:00 – 13:00 · Cafe');
    expect(
      notify(Duration.minutesPerDay).text,
      'Wed, 23 Dec · 12:00 – 13:00 · Cafe',
    );
    expect(notify(10).id, notify(10).id);
    expect(notify(10).id, isNot(notify(11).id));
  });

  group('where the app shows notifications itself', () {
    setUp(() => notifications.isShownBySystem = false);

    test('reminders that were missed are scheduled', () async {
      eventStorage.saveEvent(createEvent(60, [30]));
      await scheduler.update();

      // Nothing ran when it was due.
      now = later(45);
      notifications.scheduled.clear();
      await scheduler.update();

      expect(scheduledTimes(), [later(30)]);
    });

    test('reminders that were missed for a day are left out', () async {
      eventStorage.saveEvent(createEvent(60, [30]));
      await scheduler.update();
      now = later(30 + Duration.minutesPerDay + 1);
      notifications.scheduled.clear();
      await scheduler.update();

      expect(scheduledTimes(), isEmpty);
    });

    test(
      'reminders that passed before the event was saved are left out',
      () async {
        await scheduler.update();
        now = later(45);
        eventStorage.saveEvent(createEvent(60, [30, 10]));
        await scheduler.update();

        expect(scheduledTimes(), [later(50)]);
      },
    );
  });
}
