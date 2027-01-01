import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/calendar/events_by_day.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_draft.dart';
import 'package:monthie/events/event_form.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/event_type.dart';
import 'package:monthie/events/event_type_sheet.dart';
import 'package:monthie/events/repetition_rule.dart';
import 'package:monthie/reminders/reminder_scheduler.dart';
import 'package:monthie/storage/event_storage.dart';

import '../reminders/fake_notifications.dart';

void main() {
  final day = DateTime(2026, 7, 15);

  late EventStorage eventStorage;
  late FakeNotifications notifications;

  setUp(() {
    eventStorage = EventStorage(path: ':memory:');
    notifications = FakeNotifications();
  });
  tearDown(() => eventStorage.dispose());

  /// Opens the form for an event from 09:00 to 10:00 on [day].
  ///
  /// Opens it for [event] instead if there is one.
  Future<void> openForm(
    WidgetTester tester, {
    CalendarEvent? event,
    List<int> reminders = const [],
  }) async {
    // High enough to show every row without scrolling.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 1800);
    addTearDown(tester.view.reset);

    final eventDraft = event != null
        ? EventDraft.fromEvent(event, 'Asia/Kolkata')
        : EventDraft(
            timeZoneId: 'Asia/Kolkata',
            start: DateTime(day.year, day.month, day.day, 9),
            end: DateTime(day.year, day.month, day.day, 10),
            reminders: reminders,
          );
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute<void>(
            builder: (context) => EventForm(
              eventStorage: eventStorage,
              eventDraft: eventDraft,
              reminderScheduler: ReminderScheduler(
                eventStorage: eventStorage,
                notifications: notifications,
              ),
            ),
          ),
        );
    await tester.pumpAndSettle();
  }

  Future<void> enterText(WidgetTester tester, String label, String text) =>
      tester.enterText(find.widgetWithText(TextField, label), text);

  Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> create(WidgetTester tester) =>
      tapAndSettle(tester, find.byTooltip('Create'));

  List<CalendarEvent> savedEvents() => eventStorage.getEvents(
    firstDay: DateTime(2026, 7),
    lastDay: DateTime(2026, 7, 31),
  );

  testWidgets('entered event is saved and the form is closed', (tester) async {
    await openForm(tester);
    await enterText(tester, 'Title*', 'Lunch');
    await enterText(tester, 'Location', 'Cafe');
    await enterText(tester, 'Notes', 'Bring cake');
    await create(tester);

    final event = savedEvents().single;
    expect(event.title, 'Lunch');
    expect(event.location, 'Cafe');
    expect(event.description, 'Bring cake');
    expect(
      event.period,
      TimedPeriod(
        start: DateTime(2026, 7, 15, 9),
        end: DateTime(2026, 7, 15, 10),
        timeZoneId: 'Asia/Kolkata',
      ),
    );
    expect(find.byType(EventForm), findsNothing);
  });

  CalendarEvent saveLunch() {
    final event = CalendarEvent(
      title: 'Lunch',
      location: 'Cafe',
      description: 'Bring cake',
      period: AllDayPeriod(firstDay: day, lastDay: day),
    );
    eventStorage.saveEvent(event);
    return event;
  }

  testWidgets('edited event replaces the saved one', (tester) async {
    final lunch = saveLunch();
    await openForm(tester, event: lunch);
    expect(find.text('Edit event'), findsOne);
    expect(find.text('Cafe'), findsOne);
    expect(find.text('Bring cake'), findsOne);

    await enterText(tester, 'Title*', 'Dinner');
    await tapAndSettle(tester, find.byTooltip('Save'));

    final event = savedEvents().single;
    expect(event.uid, lunch.uid);
    expect(event.title, 'Dinner');
    expect(event.location, 'Cafe');
    expect(event.period, lunch.period);
    expect(find.byType(EventForm), findsNothing);
  });

  testWidgets('event is only deleted once confirmed', (tester) async {
    await openForm(tester, event: saveLunch());
    await tapAndSettle(tester, find.byTooltip('Delete'));
    await tapAndSettle(tester, find.text('Cancel'));
    expect(savedEvents(), hasLength(1));
    expect(find.byType(EventForm), findsOne);

    await tapAndSettle(tester, find.byTooltip('Delete'));
    await tapAndSettle(tester, find.text('Delete'));
    expect(savedEvents(), isEmpty);
    expect(find.byType(EventForm), findsNothing);
  });

  group('going back', () {
    Future<void> goBack(WidgetTester tester) async {
      await tester.pump(); // Shows entered text, as on a device.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    testWidgets('closes an unchanged form', (tester) async {
      await openForm(tester, event: saveLunch());
      await goBack(tester);

      expect(find.byType(EventForm), findsNothing);
    });

    testWidgets('closes the form once changes are undone', (tester) async {
      await openForm(tester, event: saveLunch());
      await enterText(tester, 'Title*', 'Dinner');
      await tapAndSettle(tester, find.byType(Switch));
      await enterText(tester, 'Title*', 'Lunch');
      await tapAndSettle(tester, find.byType(Switch));
      await goBack(tester);

      expect(find.byType(EventForm), findsNothing);
    });

    testWidgets('keeps changes unless they are discarded', (tester) async {
      await openForm(tester, event: saveLunch());
      await enterText(tester, 'Title*', 'Dinner');

      await goBack(tester);
      await tapAndSettle(tester, find.text('Cancel'));
      expect(find.byType(EventForm), findsOne);
      expect(find.text('Dinner'), findsOne);

      await tapAndSettle(tester, find.byType(BackButton));
      await tapAndSettle(tester, find.text('Discard'));
      expect(find.byType(EventForm), findsNothing);
      expect(savedEvents().single.title, 'Lunch');
    });

    testWidgets('asks after a change without text', (tester) async {
      await openForm(tester);
      await tapAndSettle(tester, find.byType(Switch));
      await goBack(tester);

      expect(find.text('Discard changes?'), findsOne);
      expect(find.byType(EventForm), findsOne);
    });
  });

  group('task', () {
    CalendarEvent saveTask({
      RepetitionRule? repetition,
      bool isCompleted = false,
    }) {
      final task = CalendarEvent(
        title: 'Shopping',
        period: AllDayPeriod(firstDay: day, lastDay: day),
        repetition: repetition,
        isTask: true,
        isCompleted: isCompleted,
      );
      eventStorage.saveEvent(task);
      return task;
    }

    testWidgets('only has a day at first', (tester) async {
      await openForm(tester, event: saveTask());

      expect(find.text('Edit task'), findsOne);
      expect(find.text('Day'), findsOne);
      expect(find.text('All day'), findsNothing);
      expect(find.text('Due'), findsNothing);
      expect(find.text('09:00'), findsNothing);
    });

    testWidgets('can get a time and a due date', (tester) async {
      await openForm(tester, event: saveTask());
      await tapAndSettle(tester, find.text('Set a time'));
      expect(find.text('09:00'), findsOne);
      await tapAndSettle(tester, find.text('Due date'));
      expect(find.text('Start'), findsOne);
      expect(find.text('Due'), findsOne);

      await tapAndSettle(tester, find.text('Wed, 15 Jul 2026').last);
      await tapAndSettle(tester, find.text('20'));
      await tapAndSettle(tester, find.text('OK'));
      await tapAndSettle(tester, find.byTooltip('Save'));

      final task = savedEvents().single;
      expect(task.isTask, isTrue);
      expect(task.hasDueDate, isTrue);
      expect(
        task.period,
        TimedPeriod(
          start: DateTime(2026, 7, 15, 9),
          end: DateTime(2026, 7, 20, 10),
          timeZoneId: 'Asia/Kolkata',
        ),
      );
    });

    testWidgets('stays completed when edited', (tester) async {
      await openForm(tester, event: saveTask(isCompleted: true));
      await enterText(tester, 'Title*', 'Groceries');
      await enterText(tester, 'Location', 'Market');
      await tapAndSettle(tester, find.byTooltip('Save'));

      final task = savedEvents().single;
      expect(task.title, 'Groceries');
      expect(task.location, 'Market');
      expect(task.isCompleted, isTrue);
    });

    testWidgets('is called a task when it is deleted', (tester) async {
      await openForm(tester, event: saveTask());
      await tapAndSettle(tester, find.byTooltip('Delete'));
      expect(find.text('Delete this task?'), findsOne);
      await tapAndSettle(tester, find.text('Cancel'));

      await openForm(
        tester,
        event: saveTask(repetition: const RepetitionRule(unit: .day)),
      );
      await tapAndSettle(tester, find.byTooltip('Delete'));
      expect(find.text('Only this task'), findsOne);
      expect(find.text('All tasks'), findsOne);
    });
  });

  testWidgets('new event has no delete button', (tester) async {
    await openForm(tester);

    expect(find.byTooltip('Delete'), findsNothing);
  });

  testWidgets('event without a title is not saved', (tester) async {
    await openForm(tester);
    await create(tester);

    expect(savedEvents(), isEmpty);
    expect(find.byType(EventForm), findsOne);
    expect(find.text('Enter a title'), findsOne);

    await enterText(tester, 'Title*', 'Lunch');
    await tester.pumpAndSettle();
    expect(find.text('Enter a title'), findsNothing);
  });

  testWidgets('missing title is scrolled into view', (tester) async {
    await openForm(tester);
    tester.view.physicalSize = const Size(400, 400);
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    final title = find.widgetWithText(TextField, 'Title*');
    expect(title, findsNothing);

    await create(tester);
    expect(find.text('Enter a title').hitTestable(), findsOne);
    expect(tester.widget<TextField>(title).focusNode!.hasFocus, isTrue);
    final list = tester.widget<ListView>(find.byType(ListView));
    expect(list.controller!.offset, 0);
  });

  testWidgets('event that ends before it starts is not saved', (tester) async {
    await openForm(
      tester,
      event: CalendarEvent(
        title: 'Lunch',
        period: TimedPeriod(
          start: day.copyWith(hour: 10),
          end: day.copyWith(hour: 9),
          timeZoneId: 'Asia/Kolkata',
        ),
      ),
    );
    await tapAndSettle(tester, find.byTooltip('Save'));

    expect(savedEvents(), isEmpty);
    expect(find.byType(EventForm), findsOne);
    expect(find.text("The end can't be before the start"), findsOne);
  });

  testWidgets('all-day event has no times', (tester) async {
    await openForm(tester);
    await enterText(tester, 'Title*', 'Holiday');
    expect(find.text('09:00'), findsOne);
    expect(find.text('10:00'), findsOne);

    await tapAndSettle(tester, find.byType(Switch));
    expect(find.text('09:00'), findsNothing);
    expect(find.text('10:00'), findsNothing);

    await create(tester);
    expect(
      savedEvents().single.period,
      AllDayPeriod(firstDay: day, lastDay: day),
    );
  });

  testWidgets('times are kept when all day is turned on and off', (
    tester,
  ) async {
    await openForm(tester);
    await tapAndSettle(tester, find.byType(Switch));
    await tapAndSettle(tester, find.byType(Switch));

    expect(find.text('09:00'), findsOne);
    expect(find.text('10:00'), findsOne);
  });

  testWidgets('picked date keeps the time', (tester) async {
    await openForm(tester);
    await enterText(tester, 'Title*', 'Trip');
    await tapAndSettle(tester, find.text('Wed, 15 Jul 2026').last);
    await tapAndSettle(tester, find.text('20'));
    await tapAndSettle(tester, find.text('OK'));
    expect(find.text('Mon, 20 Jul 2026'), findsOne);

    await create(tester);
    final period = savedEvents().single.period;
    expect(period.start, DateTime(2026, 7, 15, 9));
    expect(period.end, DateTime(2026, 7, 20, 10));
  });

  testWidgets('picked time keeps the date', (tester) async {
    await openForm(tester);
    await enterText(tester, 'Title*', 'Lunch');
    await tapAndSettle(tester, find.text('10:00'));
    await tapAndSettle(tester, find.byIcon(Icons.keyboard_outlined));
    final fields = find.descendant(
      of: find.byType(TimePickerDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.first, '11');
    await tester.enterText(fields.last, '45');
    await tapAndSettle(tester, find.text('OK'));
    expect(find.text('11:45'), findsOne);

    await create(tester);
    expect(savedEvents().single.period.end, DateTime(2026, 7, 15, 11, 45));
  });

  testWidgets('cancelled picker changes nothing', (tester) async {
    await openForm(tester);
    await tapAndSettle(tester, find.text('Wed, 15 Jul 2026').first);
    await tapAndSettle(tester, find.text('20'));
    await tapAndSettle(tester, find.text('Cancel'));

    expect(find.text('Wed, 15 Jul 2026'), findsExactly(2));
  });

  group('repetition', () {
    Future<void> pick(WidgetTester tester, String row, String option) async {
      await tapAndSettle(tester, find.text(row));
      await tapAndSettle(tester, find.text(option).last);
    }

    Future<void> enterNumber(
      WidgetTester tester,
      String row,
      String number,
    ) async {
      await tapAndSettle(tester, find.text(row));
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        number,
      );
      await tapAndSettle(tester, find.text('OK'));
    }

    Future<void> openNew(WidgetTester tester, String unit) async {
      await openForm(tester);
      await enterText(tester, 'Title*', 'Training');
      await pick(tester, 'How often', unit);
    }

    testWidgets('new event does not repeat', (tester) async {
      await openForm(tester);
      expect(find.text('Does not repeat'), findsOne);
      expect(find.text('Repeat every'), findsNothing);

      await enterText(tester, 'Title*', 'Training');
      await create(tester);
      expect(savedEvents().single.repetition, isNull);
    });

    testWidgets('weekly event has the chosen days and interval', (
      tester,
    ) async {
      await openNew(tester, 'Weekly');
      expect(find.text('Every week on Wed'), findsOne);

      await tapAndSettle(tester, find.text('Mon'));
      // Zero is not accepted, so the dialog stays open.
      await enterNumber(tester, 'Repeat every', '0');
      await tester.enterText(find.byType(TextField).last, '2');
      await tapAndSettle(tester, find.text('OK'));
      expect(find.text('Every 2 weeks on Mon, Wed'), findsOne);

      await create(tester);
      expect(
        savedEvents().single.repetition.toString(),
        'FREQ=WEEKLY;INTERVAL=2;BYDAY=MO,WE',
      );
    });

    testWidgets('the only weekday stays selected', (tester) async {
      await openNew(tester, 'Weekly');
      await tapAndSettle(tester, find.text('Wed'));

      expect(find.text('Every week on Wed'), findsOne);
    });

    testWidgets('new event starts on the first day it repeats on', (
      tester,
    ) async {
      await openNew(tester, 'Weekly');
      await tapAndSettle(tester, find.text('Fri'));
      await tapAndSettle(tester, find.text('Wed'));
      await create(tester);

      expect(savedEvents().single.period.firstDay, DateTime(2026, 7, 17));
    });

    testWidgets('monthly event can be on a weekday', (tester) async {
      await openNew(tester, 'Monthly');
      expect(find.text('Every month on day 15'), findsOne);

      await pick(tester, 'On this day', 'The third Wednesday');
      expect(find.text('Every month on the third Wednesday'), findsOne);

      await create(tester);
      expect(
        savedEvents().single.repetition.toString(),
        'FREQ=MONTHLY;BYDAY=3WE',
      );
    });

    testWidgets('event can stop after a number of times or on a date', (
      tester,
    ) async {
      await openNew(tester, 'Daily');
      await pick(tester, 'Stop repeating', 'After a number of times');
      expect(find.text('10 times'), findsOne);
      await enterNumber(tester, 'How many times', '1');
      expect(find.text('1 time'), findsOne);

      await pick(tester, 'Stop repeating', 'On a date');
      expect(find.text('How many times'), findsNothing);
      await tapAndSettle(tester, find.text('Thu, 15 Oct 2026'));
      await tapAndSettle(tester, find.text('20'));
      await tapAndSettle(tester, find.text('OK'));
      expect(find.text('Tue, 20 Oct 2026'), findsOne);

      // The limit is kept when it repeats in another way.
      await pick(tester, 'How often', 'Weekly');
      await create(tester);
      expect(
        savedEvents().single.repetition.toString(),
        'FREQ=WEEKLY;UNTIL=20261020;BYDAY=WE',
      );
    });

    testWidgets('last day can be picked after the event moved past it', (
      tester,
    ) async {
      final event = CalendarEvent(
        title: 'Training',
        period: AllDayPeriod(firstDay: day, lastDay: day),
        repetition: RepetitionRule(unit: .day, lastDay: DateTime(2026, 7, 1)),
      );
      await openForm(tester, event: event);
      await tapAndSettle(tester, find.text('Wed, 1 Jul 2026'));
      await tapAndSettle(tester, find.text('OK'));

      expect(find.text('Wed, 15 Jul 2026'), findsExactly(3));
    });

    testWidgets('repetition can be turned off', (tester) async {
      await openNew(tester, 'Yearly');
      expect(find.text('Every year'), findsOne);
      await pick(tester, 'How often', 'Never');

      expect(find.text('Does not repeat'), findsOne);
    });

    group('of a saved event', () {
      late CalendarEvent series;

      setUp(() {
        final firstDay = DateTime(2026, 7, 1);
        series = CalendarEvent(
          title: 'Training',
          period: AllDayPeriod(firstDay: firstDay, lastDay: firstDay),
          repetition: RepetitionRule.from(.week, firstDay),
        );
        eventStorage.saveEvent(series);
      });

      /// Opens the third of the five occurrences in July.
      Future<void> openOccurrence(WidgetTester tester) => openForm(
        tester,
        event: series.copyWith(period: series.period.moveTo(day)),
      );

      /// The days and titles of July, such as `1 Training`.
      List<String> occurrences() => [
        for (var day = 1; day <= 31; day++)
          for (final event in EventsByDay(
            events: savedEvents(),
            firstDay: DateTime(2026, 7),
            lastDay: DateTime(2026, 7, 31),
          )[DateTime(2026, 7, day)])
            '$day ${event.title}',
      ];

      for (final (scope, expected) in [
        ('Only this event', '1 Training, 8 Training, 15 Run, 22 Training'),
        ('This and following events', '1 Training, 8 Training, 15 Run, 22 Run'),
        ('All events', '1 Run, 8 Run, 15 Run, 22 Run'),
      ]) {
        testWidgets('can be changed for: $scope', (tester) async {
          await openOccurrence(tester);
          await enterText(tester, 'Title*', 'Run');
          await tapAndSettle(tester, find.byTooltip('Save'));
          expect(find.text('Save changes for'), findsOne);
          await tapAndSettle(tester, find.text(scope));

          expect(find.byType(EventForm), findsNothing);
          expect(occurrences().take(4).join(', '), expected);
          expect(occurrences(), hasLength(5));
        });
      }

      for (final (scope, expected) in [
        ('Only this event', [1, 8, 22, 29]),
        ('This and following events', [1, 8]),
        ('All events', <int>[]),
      ]) {
        testWidgets('can be deleted for: $scope', (tester) async {
          await openOccurrence(tester);
          await tapAndSettle(tester, find.byTooltip('Delete'));
          await tapAndSettle(tester, find.text(scope));

          expect(find.byType(EventForm), findsNothing);
          expect(occurrences(), [for (final day in expected) '$day Training']);
        });
      }

      testWidgets('is kept when no scope is chosen', (tester) async {
        await openOccurrence(tester);
        await enterText(tester, 'Title*', 'Run');
        for (final button in ['Save', 'Delete']) {
          await tapAndSettle(tester, find.byTooltip(button));
          await tester.tapAt(const Offset(200, 10));
          await tester.pumpAndSettle();
        }

        expect(find.byType(EventForm), findsOne);
        expect(occurrences().toSet(), hasLength(5));
        expect(occurrences().first, '1 Training');
      });
    });
  });

  group('event type', () {
    const blue = 0xFF4285F4;

    int addWork() =>
        eventStorage.saveEventType(const EventType(title: 'Work', color: blue));

    CalendarEvent saveEventOf(int typeId) {
      final event = CalendarEvent(
        title: 'Meeting',
        typeId: typeId,
        period: AllDayPeriod(firstDay: day, lastDay: day),
      );
      eventStorage.saveEvent(event);
      return event;
    }

    Future<void> openSheet(WidgetTester tester) =>
        tapAndSettle(tester, find.text('Event type'));

    /// Expects the closed sheet's form to show a type.
    void expectShown(WidgetTester tester, String title, int color) {
      expect(find.byType(EventTypeSheet), findsNothing);
      expect(find.text(title), findsOne);
      expect(
        tester.widget<CircleAvatar>(find.byType(CircleAvatar)).backgroundColor,
        Color(color),
      );
    }

    testWidgets('picked type is shown and saved', (tester) async {
      final workId = addWork();
      await openForm(tester);
      await enterText(tester, 'Title*', 'Meeting');
      await openSheet(tester);
      await tapAndSettle(tester, find.text('Work'));
      expectShown(tester, 'Work', blue);

      await create(tester);
      expect(savedEvents().single.typeId, workId);
    });

    testWidgets('new type is added and picked', (tester) async {
      await openForm(tester);
      await enterText(tester, 'Title*', 'Meeting');
      await openSheet(tester);
      await tapAndSettle(tester, find.text('New type'));

      // Does nothing without a name.
      await tapAndSettle(tester, find.text('Add type'));
      expect(eventStorage.getEventTypes(), hasLength(1));

      await tester.enterText(find.widgetWithText(TextField, 'Name'), ' Work ');
      await tapAndSettle(tester, find.byTooltip('Blue'));
      await tapAndSettle(tester, find.text('Add type'));
      expectShown(tester, 'Work', blue);

      await create(tester);
      final work = eventStorage.getEventTypes().last;
      expect(work, EventType(id: work.id, title: 'Work', color: blue));
      expect(savedEvents().single.typeId, work.id);
    });

    testWidgets('edited type is updated in the form', (tester) async {
      await openForm(tester, event: saveEventOf(addWork()));
      await openSheet(tester);
      await tapAndSettle(tester, find.byTooltip('Edit Work'));
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Office');
      await tapAndSettle(tester, find.text('Save type'));

      // Closes the sheet without picking a type.
      await tester.tapAt(const Offset(200, 10));
      await tester.pumpAndSettle();
      expectShown(tester, 'Office', blue);
    });

    testWidgets('event whose type is deleted can still be saved', (
      tester,
    ) async {
      await openForm(tester, event: saveEventOf(addWork()));
      await openSheet(tester);
      await tapAndSettle(tester, find.byTooltip('Edit Work'));
      await tapAndSettle(tester, find.byTooltip('Delete type'));
      await tapAndSettle(tester, find.text('Delete'));
      await tester.tapAt(const Offset(200, 10));
      await tester.pumpAndSettle();
      expectShown(tester, 'Personal', EventType.defaultColor);

      await tapAndSettle(tester, find.byTooltip('Save'));
      expect(savedEvents().single.typeId, EventType.defaultId);
    });

    testWidgets("default type can't be deleted", (tester) async {
      await openForm(tester);
      await openSheet(tester);
      await tapAndSettle(tester, find.byTooltip('Edit Personal'));

      expect(find.byTooltip('Delete type'), findsNothing);
    });

    testWidgets('going back from the editor shows the types', (tester) async {
      await openForm(tester);
      await openSheet(tester);
      await tapAndSettle(tester, find.text('New type'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byTooltip('Edit Personal'), findsOne);
    });

    testWidgets('editor fits above the keyboard', (tester) async {
      await openForm(tester);
      await openSheet(tester);
      await tapAndSettle(tester, find.text('New type'));
      tester.view.physicalSize = const Size(360, 640);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Add type'));
      await tester.pumpAndSettle();

      expect(
        tester.getBottomLeft(find.text('Add type')).dy,
        lessThanOrEqualTo(340),
      );
    });
  });

  group('reminders', () {
    Future<void> pick(WidgetTester tester, List<String> options) async {
      await tapAndSettle(tester, find.text('Add reminder'));
      for (final option in options) {
        await tapAndSettle(tester, find.text(option));
      }
    }

    testWidgets('can be added and removed', (tester) async {
      await openForm(tester, reminders: [60]);
      await enterText(tester, 'Title*', 'Lunch');
      await pick(tester, ['10 minutes before']);
      expect(notifications.permissionRequestCount, 1);

      await tapAndSettle(tester, find.text('1 hour before'));
      expect(find.text('1 hour before'), findsNothing);
      await create(tester);

      expect(savedEvents().single.reminders, [10]);
    });

    testWidgets('that are already set are not offered again', (tester) async {
      await openForm(tester, reminders: [60]);
      await tapAndSettle(tester, find.text('Add reminder'));

      expect(find.text('1 hour before'), findsOne);
      expect(find.text('2 hours before'), findsOne);
    });

    testWidgets('can be at another time', (tester) async {
      await openForm(tester);
      expect(find.text('No reminders'), findsOne);
      await pick(tester, ['Other time', 'Hours before']);
      await tester.enterText(find.byType(TextField).last, '3');
      await tapAndSettle(tester, find.text('OK'));

      expect(find.text('3 hours before'), findsOne);
    });

    testWidgets('of an all-day event are at a time of the day', (tester) async {
      await openForm(tester, reminders: [60]);
      await tapAndSettle(tester, find.text('All day'));
      expect(find.text('Same day, 09:00'), findsOne);

      await pick(tester, ['Other time', 'Days before']);
      await tester.enterText(find.byType(TextField).last, '3');
      await tapAndSettle(tester, find.text('OK'));
      await tapAndSettle(tester, find.text('OK')); // Of the time picker.
      expect(find.text('3 days before, 09:00'), findsOne);
    });

    /// An event tomorrow, so its reminders haven't passed.
    CalendarEvent saveTomorrow({List<int> reminders = const []}) {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day + 1, 12);
      final event = CalendarEvent(
        title: 'Lunch',
        reminders: reminders,
        period: TimedPeriod(start: start, end: start, timeZoneId: 'UTC'),
      );
      eventStorage.saveEvent(event);
      return event;
    }

    testWidgets('are announced when they change', (tester) async {
      await openForm(tester, event: saveTomorrow());
      await pick(tester, ['1 hour before']);
      await tapAndSettle(tester, find.byTooltip('Save'));

      expect(find.text('Next reminder tomorrow at 11:00'), findsOne);
    });

    testWidgets('are not announced for other changes', (tester) async {
      await openForm(tester, event: saveTomorrow(reminders: [60]));
      await enterText(tester, 'Title*', 'Dinner');
      await tapAndSettle(tester, find.byTooltip('Save'));

      expect(find.byType(SnackBar), findsNothing);
      expect(notifications.permissionRequestCount, 0);
    });

    testWidgets('that passed are announced for a new event', (tester) async {
      await openForm(tester, reminders: [60]); // In July 2026.
      await enterText(tester, 'Title*', 'Lunch');
      await create(tester);

      expect(find.text('No reminder, its time has already passed'), findsOne);
    });

    testWidgets('need notifications to be allowed', (tester) async {
      notifications.isAllowed = false;
      await openForm(tester);
      await pick(tester, ['At the start']);

      expect(find.textContaining('Allow notifications'), findsOne);
      expect(find.text('At the start'), findsOne);
    });

    testWidgets('need systemd on Linux', (tester) async {
      notifications.isAllowed = false;
      await openForm(tester);
      await pick(tester, ['At the start']);

      expect(find.textContaining('systemd'), findsOne);
    }, variant: TargetPlatformVariant.only(.linux));
  });
}
