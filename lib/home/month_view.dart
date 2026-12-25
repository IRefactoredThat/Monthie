import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/home/day_cell.dart';

/// A month's name above a six-week grid of its days.
class MonthView extends StatelessWidget {
  const MonthView({
    super.key,
    required this.month,
    required this.selectedDate,
    required this.onDaySelected,
    required this.onPreviousMonth,
    required this.onNextMonth,
  });

  final DateTime month;
  final ValueListenable<DateTime> selectedDate;
  final ValueChanged<DateTime> onDaySelected;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  @override
  Widget build(BuildContext context) {
    final daysBefore = month.weekday - 1;

    DateTime dayAt(int index) =>
        DateTime(month.year, month.month, 1 - daysBefore + index);

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const .symmetric(horizontal: 8, vertical: 20),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.inversePrimary,
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(40),
              top: Radius.zero,
            ),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Previous month',
                onPressed: onPreviousMonth,
              ),
              Expanded(
                child: FittedBox(
                  fit: .scaleDown,
                  child: Column(
                    spacing: 12,
                    children: [
                      Text(
                        DateFormat.MMMM().format(month),
                        textScaler: const TextScaler.linear(3.5),
                      ),
                      Text(
                        month.year.toString(),
                        textScaler: const TextScaler.linear(1.5),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Next month',
                onPressed: onNextMonth,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 30, 8, 8),
          child: Row(
            spacing: 8.0,
            children: [
              // The grid's first row is a full week, starting on Monday.
              for (var i = 0; i < DateTime.daysPerWeek; i++)
                Expanded(
                  child: Text(
                    DateFormat.E().format(dayAt(i)),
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
                    DayCell(
                      date: dayAt(i),
                      isInMonth: dayAt(i).month == month.month,
                      selectedDate: selectedDate,
                      onSelected: onDaySelected,
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
