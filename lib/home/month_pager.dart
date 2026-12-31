import 'package:material_ui/material_ui.dart';
import 'package:monthie/calendar/month_grid.dart';
import 'package:monthie/home/month_header.dart';
import 'package:monthie/home/month_view.dart';
import 'package:monthie/home/weekday_labels.dart';
import 'package:monthie/storage/event_storage.dart';

class const MonthPager({
  super.key,
  required this.selectedDate,
  required this.pageController,
  required this.eventStorage,
}) extends StatefulWidget {
  /// The selected day, updated when the user taps another one.
  final ValueNotifier<DateTime> selectedDate;
  final PageController pageController;
  final EventStorage eventStorage;

  @override
  State<MonthPager> createState() => _MonthPagerState();
}

class _MonthPagerState() extends State<MonthPager> {
  static const _pageDuration = Duration(milliseconds: 300);
  static const _pageCurve = Curves.easeOut;

  /// The month of the page that is mostly visible.
  late final _shownMonth = ValueNotifier<DateTime>(
    MonthGrid.indexToMonth(widget.pageController.initialPage),
  );

  @override
  void dispose() {
    _shownMonth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ValueListenableBuilder(
          valueListenable: _shownMonth,
          builder: (context, month, child) => MonthHeader(
            month: month,
            onPreviousMonth: _showPreviousMonth,
            onNextMonth: _showNextMonth,
            onPickDay: _pickDay,
          ),
        ),
        const WeekdayLabels(),
        Expanded(
          child: ScrollConfiguration(
            // Desktop ignores mouse dragging unless we allow it.
            behavior: ScrollConfiguration.of(context)
                .copyWith(dragDevices: {.touch, .mouse, .trackpad, .stylus}),
            child: PageView.builder(
              controller: widget.pageController,
              onPageChanged: (index) =>
                  _shownMonth.value = MonthGrid.indexToMonth(index),
              itemBuilder: (context, index) => index >= MonthGrid.monthCount
                  ? null
                  : ListenableBuilder(
                      listenable: widget.eventStorage,
                      builder: (_, _) => MonthView(
                        month: MonthGrid.indexToMonth(index),
                        selectedDate: widget.selectedDate,
                        onDaySelected: _selectDay,
                        eventStorage: widget.eventStorage,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  void _showPreviousMonth() => widget.pageController.previousPage(
    duration: _pageDuration,
    curve: _pageCurve,
  );

  void _showNextMonth() => widget.pageController.nextPage(
    duration: _pageDuration,
    curve: _pageCurve,
  );

  Future<void> _pickDay() async {
    final day = await showDatePicker(
      context: context,
      initialDate: widget.selectedDate.value,
      firstDate: MonthGrid.firstAllowedDay,
      lastDate: MonthGrid.lastAllowedDay,
    );
    if (day == null || !mounted) return;

    widget.selectedDate.value = day;
    widget.pageController.jumpToPage(MonthGrid.monthToIndex(day));
  }

  void _selectDay(DateTime date) {
    if (date.isBefore(MonthGrid.firstAllowedDay) ||
        date.isAfter(MonthGrid.lastAllowedDay)) {
      return;
    }

    widget.selectedDate.value = date;
    widget.pageController.animateToPage(
      MonthGrid.monthToIndex(date),
      duration: _pageDuration,
      curve: _pageCurve,
    );
  }
}
