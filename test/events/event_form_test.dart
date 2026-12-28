import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_draft.dart';
import 'package:monthie/events/event_form.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/storage/event_storage.dart';

void main() {
  final day = DateTime(2026, 7, 15);

  late EventStorage eventStorage;

  setUp(() => eventStorage = EventStorage(path: ':memory:'));
  tearDown(() => eventStorage.dispose());

  /// Opens the form for an event from 09:00 to 10:00 on [day].
  ///
  /// Opens it for [event] instead if there is one.
  Future<void> openForm(WidgetTester tester, {CalendarEvent? event}) async {
    // High enough to show every row without scrolling.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 1200);
    addTearDown(tester.view.reset);

    final eventDraft = event != null
        ? EventDraft.fromEvent(event, 'Asia/Kolkata')
        : EventDraft(
            timeZoneId: 'Asia/Kolkata',
            start: DateTime(day.year, day.month, day.day, 9),
            end: DateTime(day.year, day.month, day.day, 10),
          );
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute<void>(
            builder: (context) =>
                EventForm(eventStorage: eventStorage, eventDraft: eventDraft),
          ),
        );
    await tester.pumpAndSettle();
  }

  Future<void> enterText(WidgetTester tester, String hint, String text) =>
      tester.enterText(find.widgetWithText(TextField, hint), text);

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
    await enterText(tester, 'Title', 'Lunch');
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

    await enterText(tester, 'Title', 'Dinner');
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
    await enterText(tester, 'Title', 'Holiday');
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
    await enterText(tester, 'Title', 'Trip');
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
    await enterText(tester, 'Title', 'Lunch');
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
}
