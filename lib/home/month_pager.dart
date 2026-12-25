import 'package:material_ui/material_ui.dart';
import 'package:monthie/home/month_view.dart';

/// The current year's months, one per page.
class MonthPager extends StatefulWidget {
  const MonthPager({super.key, required this.selectedDate});

  /// The selected day, updated when the user taps another one.
  final ValueNotifier<DateTime> selectedDate;

  @override
  State<MonthPager> createState() => _MonthPagerState();
}

class _MonthPagerState extends State<MonthPager> {
  final _year = DateTime.now().year;
  final _pageController = PageController(initialPage: DateTime.now().month - 1);

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      // Desktop ignores mouse dragging unless we allow it.
      behavior: ScrollConfiguration.of(context)
          .copyWith(dragDevices: {.touch, .mouse, .trackpad, .stylus}),
      child: PageView.builder(
        controller: _pageController,
        itemCount: DateTime.monthsPerYear,
        itemBuilder: (context, index) => MonthView(
          month: DateTime(_year, index + 1),
          selectedDate: widget.selectedDate,
          onDaySelected: _selectDay,
        ),
      ),
    );
  }

  void _selectDay(DateTime date) {
    widget.selectedDate.value = date;

    // Go to that day's month, if the calendar has a page for it.
    if (date.year == _year) {
      _pageController.animateToPage(
        date.month - 1,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }
}
