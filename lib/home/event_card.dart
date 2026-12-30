import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';

/// An event's title, time and description next to a bar in its color.
class const EventCard({
  super.key,
  required final CalendarEvent event,
  required final Color color,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  static final _day = DateFormat('d MMM');
  static final _time = DateFormat.Hm();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final detailStyle = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );

    return Material(
      color: colors.surfaceContainerHigh,
      borderRadius: const .all(.circular(16)),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const .all(12),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const .all(.circular(3)),
                  ),
                ),
              ),
              Padding(
                padding: const .only(left: 18),
                child: Column(
                  crossAxisAlignment: .start,
                  spacing: 2,
                  children: [
                    Text(
                      event.title,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                    Row(
                      spacing: 4,
                      children: [
                        Flexible(
                          child: Text(
                            _periodText(event.period),
                            style: detailStyle,
                          ),
                        ),
                        if (event.repetition != null)
                          Icon(
                            Icons.repeat,
                            size: 16,
                            color: colors.onSurfaceVariant,
                            semanticLabel: 'Repeats',
                          ),
                      ],
                    ),
                    if (event.description.isNotEmpty)
                      Text(
                        event.description,
                        style: detailStyle,
                        maxLines: 2,
                        overflow: .ellipsis,
                      ),
                    if (event.location.isNotEmpty)
                      Row(
                        spacing: 4,
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 16,
                            color: colors.onSurfaceVariant,
                          ),
                          Expanded(
                            child: Text(
                              event.location,
                              style: detailStyle,
                              maxLines: 1,
                              overflow: .ellipsis,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _periodText(EventPeriod period) {
    final isOneDay = period.firstDay == period.lastDay;

    return switch (period) {
      AllDayPeriod() when isOneDay => 'All day',
      AllDayPeriod(:final firstDay, :final lastDay) =>
        '${_day.format(firstDay)} – ${_day.format(lastDay)}',
      TimedPeriod(:final start, :final end) when isOneDay =>
        '${_time.format(start)} – ${_time.format(end)}',
      TimedPeriod(:final start, :final end) =>
        '${_day.format(start)} ${_time.format(start)} – '
            '${_day.format(end)} ${_time.format(end)}',
    };
  }
}
