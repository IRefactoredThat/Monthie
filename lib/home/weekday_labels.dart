import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// The names of the weekdays above the columns of a month's grid.
class const WeekdayLabels({super.key}) extends StatelessWidget {
  static final _monday = DateTime(2024, 1, 1);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 30, 8, 8),
      child: Row(
        spacing: 8.0,
        children: [
          for (var i = 0; i < DateTime.daysPerWeek; i++)
            Expanded(
              child: Text(
                DateFormat.E().format(
                  DateTime(_monday.year, _monday.month, _monday.day + i),
                ),
                textAlign: .center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
