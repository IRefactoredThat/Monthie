import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/calendar/events_by_day.dart';
import 'package:monthie/calendar/month_grid.dart';
import 'package:monthie/home/day_cell.dart';

/// A six-week grid of a month's days, starting on Monday.
class const MonthView({
  super.key,
  required this.month,
  required this.selectedDate,
  required this.onDaySelected,
  required this.events,
}) extends StatelessWidget {
  final DateTime month;
  final ValueListenable<DateTime> selectedDate;
  final ValueChanged<DateTime> onDaySelected;
  final EventsByDay events;

  @override
  Widget build(BuildContext context) {
    final firstDay = MonthGrid.firstDay(month);

    DateTime dayAt(int index) =>
        DateTime(firstDay.year, firstDay.month, firstDay.day + index);

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 8.0;
        final dayHeight = constraints.maxHeight / MonthGrid.weekCount - spacing;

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
            for (var i = 0; i < MonthGrid.dayCount; i++)
              DayCell(
                date: dayAt(i),
                isInMonth: dayAt(i).month == month.month,
                selectedDate: selectedDate,
                onSelected: onDaySelected,
                events: events[dayAt(i)],
              ),
          ],
        );
      },
    );
  }
}
