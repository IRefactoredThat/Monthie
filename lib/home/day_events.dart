import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_type.dart';
import 'package:monthie/home/event_card.dart';

/// Events and tasks planned for the day.
class const DayEvents({
  super.key,
  required this.date,
  required this.events,
  required this.typeColors,
  required this.onEventTap,
  required this.onCompletionToggled,
}) extends StatelessWidget {
  final DateTime date;
  final List<CalendarEvent> events;

  /// The color of each event type by its id.
  final Map<int, int> typeColors;
  final ValueChanged<CalendarEvent> onEventTap;
  final ValueChanged<CalendarEvent> onCompletionToggled;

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
                    itemBuilder: (context, index) {
                      final event = events[index];
                      return EventCard(
                        event: event,
                        color: Color(
                          typeColors[event.typeId] ?? EventType.defaultColor,
                        ),
                        onTap: () => onEventTap(event),
                        onCompletionToggled: () => onCompletionToggled(event),
                      );
                    },
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 6),
                  ),
          ),
        ],
      ),
    );
  }
}
