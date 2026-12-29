import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/calendar/events_by_day.dart';
import 'package:monthie/calendar/month_grid.dart';
import 'package:monthie/home/day_cell.dart';
import 'package:monthie/storage/event_storage.dart';

/// A six-week grid of a month's days, starting on Monday.
class const MonthView({
  super.key,
  required this.month,
  required this.selectedDate,
  required this.onDaySelected,
  required this.eventStorage,
}) extends StatelessWidget {
  final DateTime month;
  final ValueListenable<DateTime> selectedDate;
  final ValueChanged<DateTime> onDaySelected;
  final EventStorage eventStorage;

  @override
  Widget build(BuildContext context) {
    final firstDay = MonthGrid.firstDay(month);

    DateTime dayAt(int index) =>
        DateTime(firstDay.year, firstDay.month, firstDay.day + index);

    final lastDay = dayAt(MonthGrid.dayCount - 1);
    final events = EventsByDay(
      events: eventStorage.getEvents(firstDay: firstDay, lastDay: lastDay),
      firstDay: firstDay,
      lastDay: lastDay,
    );

    final typeColors = eventStorage.getTypeColors();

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
                events: events,
                typeColors: typeColors,
              ),
          ],
        );
      },
    );
  }
}
