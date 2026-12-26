import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/home/event_card.dart';

/// A day's date above the events planned for it.
class const DayEvents({super.key, required this.date, required this.events})
    extends StatelessWidget {
  final DateTime date;
  final List<CalendarEvent> events;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const .fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          Text(
            DateFormat('EEEE, d MMMM').format(date),
            style: theme.textTheme.titleLarge,
          ),
          Expanded(
            child: events.isEmpty
                ? Text(
                    'Nothing planned',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                : ListView.separated(
                    padding: .only(
                      bottom: 16 + MediaQuery.paddingOf(context).bottom,
                    ),
                    itemCount: events.length,
                    itemBuilder: (context, index) =>
                        EventCard(event: events[index]),
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 6),
                  ),
          ),
        ],
      ),
    );
  }
}
