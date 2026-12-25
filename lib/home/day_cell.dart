import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// A selectable day in a month's grid.
class DayCell extends StatelessWidget {
  const DayCell({
    super.key,
    required this.date,
    required this.isInMonth,
    required this.selectedDate,
    required this.onSelected,
  });

  final DateTime date;
  final bool isInMonth;
  final ValueListenable<DateTime> selectedDate;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isToday = DateUtils.isSameDay(date, DateTime.now());

    return ValueListenableBuilder(
      valueListenable: selectedDate,
      builder: (context, selected, child) {
        final isSelected = date == selected;

        final background = isSelected
            ? colors.primaryContainer
            : isToday
            ? colors.surfaceContainerHighest
            : colors.primaryContainer.withAlpha(0);
        final foreground = isSelected
            ? colors.primary
            : isInMonth
            ? colors.onSurface
            : colors.onSurface.withValues(alpha: 0.3);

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
            onPressed: () => onSelected(date),
            child: Text('${date.day}'),
          ),
        );
      },
    );
  }
}
