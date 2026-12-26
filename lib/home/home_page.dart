import 'package:material_ui/material_ui.dart';
import 'package:monthie/calendar/month_grid.dart';
import 'package:monthie/home/day_events.dart';
import 'package:monthie/home/month_pager.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final _pageControler = PageController(
    initialPage: MonthGrid.monthToIndex(DateTime.now()),
  );
  final _selectedDate = ValueNotifier<DateTime>(
    DateUtils.dateOnly(DateTime.now()),
  );

  final Map<DateTime, List<String>> _events = {
    DateUtils.dateOnly(DateTime.now().subtract(const Duration(days: 30))): [
      'Pay rent',
      'Gym',
    ],
    DateUtils.dateOnly(DateTime.now().add(const Duration(days: 20))): [
      'Dentist',
    ],
    DateUtils.dateOnly(DateTime.now().add(const Duration(days: 2))): [
      'Lunch with friends',
      'Study Flutter',
    ],
  };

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
            ),
          ),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: _selectedDate,
              builder: (context, date, child) =>
                  DayEvents(date: date, events: _events[date] ?? const []),
            ),
          ),
        ],
      ),
    );
  }
}
