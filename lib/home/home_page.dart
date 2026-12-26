import 'package:material_ui/material_ui.dart';
import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/calendar/events_by_day.dart';
import 'package:monthie/calendar/month_grid.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';
import 'package:monthie/home/day_events.dart';
import 'package:monthie/home/month_pager.dart';

class const MyHomePage({super.key, required this.title})
    extends StatefulWidget {
  final String title;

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

  final _today = DateTime.now().dayOnly;

  late final _events = EventsByDay(
    firstDay: DateTime(_today.year - 1),
    lastDay: DateTime(_today.year + 2),
    events: [
      CalendarEvent(
        id: 1,
        title: 'Trip',
        description: 'Field trip!',
        period: AllDayPeriod(
          firstDay: _today,
          lastDay: DateTime(_today.year, _today.month, _today.day + 2),
        ),
      ),
      CalendarEvent(
        id: 2,
        title: 'Dentists',
        description: 'Teeth!',
        period: TimedPeriod(
          start: DateTime.now(),
          end: DateTime.now().add(const Duration(hours: 1)),
          timeZoneId: "UTC",
        ),
      ),
    ],
  );

  void _showToday() {
    final today = DateUtils.dateOnly(DateTime.now());
    _selectedDate.value = today;
    _pageControler.jumpToPage(MonthGrid.monthToIndex(today));
  }

  @override
  void dispose() {
    _selectedDate.dispose();
    _pageControler.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        // Keeps the color of the month header below while events are scrolled.
        scrolledUnderElevation: 0,
        title: Text(widget.title),
        actions: [
          IconButton(
            onPressed: _showToday,
            icon: const Icon(Icons.date_range_rounded),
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
              events: _events,
            ),
          ),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: _selectedDate,
              builder: (context, date, child) =>
                  DayEvents(date: date, events: _events[date]),
            ),
          ),
        ],
      ),
    );
  }
}
