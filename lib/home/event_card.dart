import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/event_period.dart';

/// An event's title, time and description next to a bar in its color.
///
/// A task also has a button to complete it.
class const EventCard({
  super.key,
  required final CalendarEvent event,
  required final Color color,
  required final VoidCallback onTap,
  required final VoidCallback onCompletionToggled,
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
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: .start,
                        spacing: 2,
                        children: [
                          Text(
                            event.title,
                            style: event.isCompleted
                                ? theme.textTheme.titleMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    decoration: .lineThrough,
                                  )
                                : theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: .ellipsis,
                          ),
                          Row(
                            spacing: 4,
                            children: [
                              Flexible(
                                child: Text(
                                  event.isTask
                                      ? _taskText(event)
                                      : _periodText(event.period),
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
                    if (event.isTask)
                      IconButton(
                        icon: Icon(
                          event.isCompleted
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                        ),
                        color: event.isCompleted
                            ? colors.primary
                            : colors.onSurfaceVariant,
                        tooltip: event.isCompleted
                            ? 'Mark as not completed'
                            : 'Mark as completed',
                        onPressed: onCompletionToggled,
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

  static String _taskText(CalendarEvent task) {
    final period = task.period;
    final start = period.isAllDay ? 'Any time' : _time.format(period.start);
    if (!task.hasDueDate) return start;

    final dueDay = period.isAllDay ? period.lastDay : period.end.dayOnly;
    final due = [
      if (dueDay != period.firstDay) _day.format(dueDay),
      if (!period.isAllDay) _time.format(period.end),
    ].join(' ');
    if (due.isEmpty) return 'Due this day';

    // Without a time, or when due at its start, only the due date is useful.
    return period.isAllDay || period.startUtc == period.endUtc
        ? 'Due $due'
        : '$start · due $due';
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
