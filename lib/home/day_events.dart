import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// A day's date above the events planned for it.
class DayEvents extends StatelessWidget {
  const DayEvents({super.key, required this.date, required this.events});

  final DateTime date;
  final List<String> events;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .fromLTRB(20, 12, 8, 0),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          Text(
            DateFormat('EEEE, d MMMM').format(date),
            textAlign: .left,
            textScaler: const TextScaler.linear(1.5),
          ),
          Expanded(
            child: events.isEmpty
                ? Padding(
                    padding: const .symmetric(horizontal: 12, vertical: 8),
                    child: Text(
                      'Nothing planned',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      textScaler: const TextScaler.linear(1.25),
                    ),
                  )
                : ListView(
                    children: [
                      for (final event in events)
                        TextButton(
                          style: TextButton.styleFrom(
                            alignment: Alignment.centerLeft,
                          ),
                          onPressed: () => {},
                          child: Text(
                            event,
                            textScaler: const TextScaler.linear(1.25),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
