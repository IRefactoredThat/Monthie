import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// The name and year of the shown month, between arrows to the months around it.
class const MonthHeader({
  super.key,
  required this.month,
  required this.onPreviousMonth,
  required this.onNextMonth,
}) extends StatelessWidget {
  final DateTime month;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const .symmetric(horizontal: 8, vertical: 20),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(40),
          top: Radius.zero,
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            color: colors.onPrimaryContainer,
            tooltip: 'Previous month',
            onPressed: onPreviousMonth,
          ),
          Expanded(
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
                      style: TextStyle(color: colors.onPrimaryContainer),
                      textScaler: const TextScaler.linear(3.5),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      key: ValueKey<int>(month.year),
                      month.year.toString(),
                      style: TextStyle(color: colors.onPrimaryContainer),
                      textScaler: const TextScaler.linear(1.5),
                    ),
                  ),
                ],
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
    );
  }
}
