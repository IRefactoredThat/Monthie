import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// The name and year of the shown month, between arrows to the months around it.
class MonthHeader extends StatelessWidget {
  const MonthHeader({
    super.key,
    required this.month,
    required this.onPreviousMonth,
    required this.onNextMonth,
  });

  final DateTime month;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const .symmetric(horizontal: 8, vertical: 20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.inversePrimary,
        borderRadius: const BorderRadius.vertical(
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
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      key: ValueKey<DateTime>(month),
                      DateFormat.MMMM().format(month),
                      textScaler: const TextScaler.linear(3.5),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      key: ValueKey<int>(month.year),
                      month.year.toString(),
                      textScaler: const TextScaler.linear(1.5),
                    ),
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
    );
  }
}
