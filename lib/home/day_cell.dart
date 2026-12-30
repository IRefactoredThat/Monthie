import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/calendar/events_by_day.dart';
import 'package:monthie/home/event_dots.dart';

/// A selectable day in a month's grid, with dots for its events.
class const DayCell({
  super.key,
  required this.date,
  required this.isInMonth,
  required this.selectedDate,
  required this.onSelected,
  required this.events,
  required this.typeColors,
}) extends StatelessWidget {
  static const _otherMonthOpacity = 0.3;
  static const _dotsAlignment = Alignment(0, 0.65);

  final DateTime date;
  final bool isInMonth;
  final ValueListenable<DateTime> selectedDate;
  final ValueChanged<DateTime> onSelected;
  final EventsByDay events;

  /// The color of each event type by its id.
  final Map<int, int> typeColors;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isToday = DateUtils.isSameDay(date, DateTime.now());

    return ValueListenableBuilder(
      valueListenable: selectedDate,
      builder: (context, selected, child) {
        final isSelected = date == selected;

        final background = isSelected
            ? colors.primary
            : colors.primary.withAlpha(0);
        final foreground = isSelected
            ? colors.onPrimary
            : isToday
            ? colors.primary
            : isInMonth
            ? colors.onSurface
            : colors.onSurface.withValues(alpha: _otherMonthOpacity);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          decoration: ShapeDecoration(
            shape: StadiumBorder(
              side: isToday ? BorderSide(color: colors.primary) : .none,
            ),
            color: background,
          ),
          child: TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: foreground,
            ),
            onPressed: () => onSelected(date),
            // The dots are on top of the cell instead of below the number, so
            // that the numbers of all days stay in line.
            child: Stack(
              alignment: .center,
              children: [
                Text('${date.day}'),
                if (events[date].isNotEmpty)
                  Align(
                    alignment: _dotsAlignment,
                    child: EventDots(
                      events: events[date],
                      typeColors: typeColors,
                      // Selected day dots use onPrimary for better visibility
                      color: isSelected ? colors.onPrimary : null,
                      opacity: isInMonth ? 1 : _otherMonthOpacity,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
