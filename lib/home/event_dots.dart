import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_type.dart';

/// A dot for each of a day's events, up to [maxCount].
class const EventDots({
  super.key,
  required final List<CalendarEvent> events,

  /// The color of each event type by its id.
  required final Map<int, int> typeColors,
  final double opacity = 1,
}) extends StatelessWidget {
  static const maxCount = 3;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      spacing: 3,
      children: [
        for (final event in events.take(maxCount))
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              shape: .circle,
              color: Color(typeColors[event.typeId] ?? EventType.defaultColor)
                  .withValues(alpha: opacity),
            ),
          ),
      ],
    );
  }
}
