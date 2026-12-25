import 'dart:math';

import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Monthie',
      theme: ThemeData(useSystemColors: true),
      darkTheme: ThemeData(
        colorScheme: .fromSeed(
          seedColor: .fromARGB(255, 18, 75, 206),
          brightness: .dark,
        ),
      ),
      themeMode: .dark,
      home: const MyHomePage(title: 'Calendar'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final _selectedDate = ValueNotifier<DateTime>(
    DateUtils.dateOnly(DateTime.now()),
  );

  final _year = DateTime.now().year;
  final _pageController = PageController(initialPage: DateTime.now().month - 1);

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

  @override
  void dispose() {
    _selectedDate.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final selectedColor = Theme.of(context).colorScheme.primaryContainer;
    final otherDaysColor = Theme.of(context).colorScheme.onSurface
        .withValues(alpha: 0.3);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Column(
        children: [
          Expanded(
            flex: 2,
            child: ScrollConfiguration(
              // Desktop ignores mouse dragging unless we allow it.
              behavior: ScrollConfiguration.of(context)
                  .copyWith(dragDevices: {.touch, .mouse, .trackpad, .stylus}),
              child: PageView.builder(
                controller: _pageController,
                itemCount: 12,
                itemBuilder: (context, index) =>
                    _buildMonth(index + 1, selectedColor, otherDaysColor),
              ),
            ),
          ),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: _selectedDate,
              builder: (context, date, child) {
                final events = _events[date] ?? [];

                return Padding(
                  padding: const .fromLTRB(20, 12, 8, 0),
                  child: Column(
                    crossAxisAlignment: .stretch,
                    spacing: 10,
                    children: [
                      Text(
                        '${date.weekday.toWeekday()}, ${date.day} ${date.month.toMonth()}',
                        textAlign: .left,
                        textScaler: TextScaler.linear(1.5),
                      ),
                      Expanded(
                        child: events.isEmpty
                            ? Padding(
                                // Matches the default TextButton padding.
                                padding: const .symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Text(
                                  'Nothing planned',
                                  style: TextStyle(color: primaryColor),
                                  textScaler: TextScaler.linear(1.25),
                                ),
                              )
                            : ListView(
                                children: [
                                  for (final event in events)
                                    TextButton(
                                      style: TextButton.styleFrom(
                                        alignment: Alignment.centerLeft,
                                      ),
                                      onPressed: () => {},
                                      child: Text(
                                        event,
                                        textScaler: const TextScaler.linear(
                                          1.25,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonth(int month, Color selectedColor, Color otherDaysColor) {
    return Column(
      children: [
        Padding(
          padding: .fromLTRB(0, 20, 0, 20),
          child: Text(month.toMonth(), textScaler: const TextScaler.linear(3)),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            spacing: 8.0,
            children: [
              for (var i = 1; i <= DateTime.daysPerWeek; i++)
                Expanded(
                  child: Text(
                    i.toWeekday().substring(0, 3),
                    textAlign: .center,
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 8.0;
              const weeks = 6;
              final daysBefore = DateTime(_year, month, 1).weekday - 1;
              final dayHeight = constraints.maxHeight / weeks - spacing;

              return GridView(
                primary: false,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: DateTime.daysPerWeek,
                  mainAxisExtent: max(0, dayHeight),
                  mainAxisSpacing: spacing,
                  crossAxisSpacing: spacing,
                ),
                padding: const .fromLTRB(spacing, 0, spacing, spacing),
                children: [
                  for (var i = 0; i < weeks * DateTime.daysPerWeek; i++)
                    _buildDay(
                      DateTime(_year, month, 1 - daysBefore + i),
                      month,
                      selectedColor,
                      otherDaysColor,
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  void _selectDay(DateTime date) {
    _selectedDate.value = date;

    // Go to that day's month, if the calendar has a page for it.
    final page = (date.year - _year) * 12 + date.month - 1;
    if (page >= 0 && page < 12) {
      _pageController.animateToPage(
        page,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Widget _buildDay(
    DateTime date,
    int month,
    Color selectedColor,
    Color otherDaysColor,
  ) {
    final colors = Theme.of(context).colorScheme;
    final isToday = DateUtils.isSameDay(date, DateTime.now());

    return ValueListenableBuilder(
      valueListenable: _selectedDate,
      builder: (context, selectedDate, child) {
        final isSelected = date == selectedDate;

        final background = isSelected
            ? selectedColor
            : isToday
            ? colors.surfaceContainerHighest
            : selectedColor.withAlpha(0);
        final foreground = isSelected
            ? colors.primary
            : date.month == month
            ? colors.onSurface
            : otherDaysColor;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            color: background,
          ),
          child: TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: foreground,
            ),
            onPressed: () => _selectDay(date),
            child: Text('${date.day}'),
          ),
        );
      },
    );
  }
}

extension on int {
  String toMonth() {
    return switch (this) {
      1 => 'January',
      2 => 'February',
      3 => 'March',
      4 => 'April',
      5 => 'May',
      6 => 'June',
      7 => 'July',
      8 => 'August',
      9 => 'September',
      10 => 'October',
      11 => 'November',
      _ => 'December',
    };
  }

  String toWeekday() {
    return switch (this) {
      1 => 'Monday',
      2 => 'Tuesday',
      3 => 'Wednesday',
      4 => 'Thursday',
      5 => 'Friday',
      6 => 'Saturday',
      _ => 'Sunday',
    };
  }
}
