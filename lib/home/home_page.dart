import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:monthie/calendar/events_by_day.dart';
import 'package:monthie/calendar/month_grid.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/choose.dart';
import 'package:monthie/events/event_draft.dart';
import 'package:monthie/events/event_form.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/events/local_time_zone.dart';
import 'package:monthie/home/day_events.dart';
import 'package:monthie/home/month_pager.dart';
import 'package:monthie/reminders/reminder_scheduler.dart';
import 'package:monthie/reminders/reminder_times.dart';
import 'package:monthie/storage/event_storage.dart';

class const MyHomePage({
  super.key,
  required this.title,
  required this.eventStorage,
  required this.reminderScheduler,
}) extends StatefulWidget {
  final String title;
  final EventStorage eventStorage;
  final ReminderScheduler reminderScheduler;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState() extends State<MyHomePage> {
  final _pageControler = PageController(
    initialPage: MonthGrid.monthToIndex(DateTime.now()),
  );
  final _selectedDate = ValueNotifier<DateTime>(
    DateUtils.dateOnly(DateTime.now()),
  );

  late final StreamSubscription<CalendarEvent> _openedEvents;

  @override
  void initState() {
    super.initState();
    _openedEvents = widget.reminderScheduler.openedEvents.listen(_openEvent);
  }

  void _openEvent(CalendarEvent event) {
    // An event that is being edited stays open, so its changes aren't lost.
    if (Navigator.canPop(context)) return;

    _editEvent(event);
  }

  void _showToday() {
    final today = DateUtils.dateOnly(DateTime.now());
    _selectedDate.value = today;
    _pageControler.jumpToPage(MonthGrid.monthToIndex(today));
  }

  Future<void> _editEvent(CalendarEvent event) async {
    final timeZoneId = switch (event.period) {
      TimedPeriod(:final timeZoneId) => timeZoneId,
      AllDayPeriod() => await getLocalTimeZoneId(),
    };
    final eventDraft = EventDraft.fromEvent(event, timeZoneId);
    _showEventForm(eventDraft);
  }

  Future<void> _addNew() async {
    final isTask = await choose(
      context,
      title: 'What do you want to add?',
      options: const {false: 'Event', true: 'Task'},
      descriptions: const {
        false: 'Something that happens, like a meeting',
        true: 'Something to do and check off, like shopping',
      },
    );
    if (isTask == null) return;

    final timeZoneId = await getLocalTimeZoneId();
    final day = _selectedDate.value;
    final hour = (DateTime.now().hour + 1).clamp(0, 23);
    final eventDraft = EventDraft(
      start: DateTime(day.year, day.month, day.day, hour),
      end: DateTime(day.year, day.month, day.day, hour + 1),
      timeZoneId: timeZoneId,
      isTask: isTask,
      // A task is mostly for a single day
      isAllDay: isTask,
      reminders: ReminderTimes.getDefaults(isAllDay: isTask),
    );

    _showEventForm(eventDraft);
  }

  void _toggleCompletion(CalendarEvent task) =>
      widget.eventStorage.setCompleted(task, isCompleted: !task.isCompleted);

  void _showEventForm(EventDraft eventDraft) {
    if (!mounted) {
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => EventForm(
          eventStorage: widget.eventStorage,
          eventDraft: eventDraft,
          reminderScheduler: widget.reminderScheduler,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _openedEvents.cancel();
    _selectedDate.dispose();
    _pageControler.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
        // Keeps the color of the month header below while events are scrolled.
        scrolledUnderElevation: 0,
        title: Text(widget.title),
        actions: [
          IconButton(
            onPressed: _showToday,
            icon: const Icon(Icons.date_range_rounded),
            tooltip: 'Show today',
          ),
          IconButton(
            onPressed: _addNew,
            icon: const Icon(Icons.add),
            tooltip: 'Add event or task',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 2,
            child: MonthPager(
              selectedDate: _selectedDate,
              pageController: _pageControler,
              eventStorage: widget.eventStorage,
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.eventStorage,
              builder: (_, _) => ValueListenableBuilder(
                valueListenable: _selectedDate,
                builder: (context, date, child) => DayEvents(
                  date: date,
                  onEventTap: _editEvent,
                  onCompletionToggled: _toggleCompletion,
                  typeColors: widget.eventStorage.getTypeColors(),
                  events: EventsByDay(
                    events: widget.eventStorage.getEvents(
                      firstDay: date,
                      lastDay: date,
                    ),
                    firstDay: date,
                    lastDay: date,
                  )[date],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
