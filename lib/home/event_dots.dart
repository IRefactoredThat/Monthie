import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_type.dart';

/// A dot for each of a day's events, up to [maxCount].
class const EventDots({
  super.key,
  required final List<CalendarEvent> events,
  final double opacity = 1,
}) extends StatelessWidget {
  static const maxCount = 3;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      spacing: 3,
      children: [
        for (final _ in events.take(maxCount))
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              shape: .circle,
              color: const Color(EventType.defaultColor)
                  .withValues(alpha: opacity),
            ),
          ),
      ],
    );
  }
}
