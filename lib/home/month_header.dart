import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// The name and year of the shown month, between arrows to the months around it.
///
/// Tapping the name and year lets the user pick a day of any month.
class const MonthHeader({
  super.key,
  required this.month,
  required this.onPreviousMonth,
  required this.onNextMonth,
  required this.onPickDay,
}) extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onPickDay;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.primaryContainer,
      borderRadius: const .vertical(bottom: .circular(40)),
      child: Padding(
        padding: const .all(8),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              color: colors.onPrimaryContainer,
              tooltip: 'Previous month',
              onPressed: onPreviousMonth,
            ),
            Expanded(
              child: Tooltip(
                message: 'Pick a day',
                // Below the year, which the default position would cover.
                positionDelegate: (context) => positionDependentBox(
                  size: context.overlaySize,
                  childSize: context.tooltipSize,
                  target: context.target,
                  verticalOffset: context.targetSize.height / 2,
                  preferBelow: true,
                ),
                child: InkWell(
                  onTap: onPickDay,
                  borderRadius: const .all(.circular(24)),
                  child: Padding(
                    padding: const .symmetric(vertical: 12),
                    child: FittedBox(
                      fit: .scaleDown,
                      child: Column(
                        spacing: 12,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Text(
                              key: ValueKey<DateTime>(month),
                              DateFormat.MMMM().format(month),
                              style: TextStyle(
                                color: colors.onPrimaryContainer,
                              ),
                              textScaler: const TextScaler.linear(3.5),
                            ),
                          ),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Text(
                              key: ValueKey<int>(month.year),
                              month.year.toString(),
                              style: TextStyle(
                                color: colors.onPrimaryContainer,
                              ),
                              textScaler: const TextScaler.linear(1.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              color: colors.onPrimaryContainer,
              tooltip: 'Next month',
              onPressed: onNextMonth,
            ),
          ],
        ),
      ),
    );
  }
}
