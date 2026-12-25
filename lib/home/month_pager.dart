import 'package:material_ui/material_ui.dart';
import 'package:monthie/home/month_view.dart';

class MonthPager extends StatefulWidget {
  const MonthPager({super.key, required this.selectedDate});

  /// The selected day, updated when the user taps another one.
  final ValueNotifier<DateTime> selectedDate;

  @override
  State<MonthPager> createState() => _MonthPagerState();
}

class _MonthPagerState extends State<MonthPager> {
  static const _pageDuration = Duration(milliseconds: 300);
  static const _pageCurve = Curves.easeOut;

  static int monthToIndex(DateTime date) =>
      date.year * DateTime.monthsPerYear + date.month - 1;
  static DateTime indexToMonth(int index) => DateTime(
    index ~/ DateTime.monthsPerYear,
    index % DateTime.monthsPerYear + 1,
  );

  final _pageController = PageController(
    initialPage: monthToIndex(DateTime.now()),
  );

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
        itemCount: 9999 * DateTime.monthsPerYear,
        itemBuilder: (context, index) => MonthView(
          month: indexToMonth(index),
          selectedDate: widget.selectedDate,
          onDaySelected: _selectDay,
          onPreviousMonth: _showPreviousMonth,
          onNextMonth: _showNextMonth,
        ),
      ),
    );
  }

  void _showPreviousMonth() =>
      _pageController.previousPage(duration: _pageDuration, curve: _pageCurve);

  void _showNextMonth() =>
      _pageController.nextPage(duration: _pageDuration, curve: _pageCurve);

  void _selectDay(DateTime date) {
    widget.selectedDate.value = date;
    _pageController.animateToPage(
      monthToIndex(date),
      duration: _pageDuration,
      curve: _pageCurve,
    );
  }
}
