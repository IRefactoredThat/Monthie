import 'dart:math';

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/choose.dart';
import 'package:monthie/events/event_form_rows.dart';
import 'package:monthie/events/number_dialog.dart';
import 'package:monthie/reminders/reminder_texts.dart';
import 'package:monthie/reminders/reminder_times.dart';

/// The row of the event form to choose when to remind of the event.
class const ReminderSection({
  super.key,

  /// The current reminders, in minutes before the start of the event.
  required final List<int> reminders,
  required final bool isAllDay,
  required final ValueChanged<int> onAdded,
  required final ValueChanged<int> onRemoved,
}) extends StatelessWidget {
  Future<void> _add(BuildContext context) async {
    final times = isAllDay ? ReminderTimes.allDay : ReminderTimes.timed;
    final picked = await choose(
      context,
      title: 'Remind me',
      options: {
        for (final minutes in times.whereNot(reminders.contains))
          (minutes: minutes): ReminderTexts.describe(
            minutes,
            isAllDay: isAllDay,
          ),
        (minutes: null): 'Other time',
      },
    );
    if (picked == null || !context.mounted) return;

    final minutes = picked.minutes ?? await _enterTime(context);
    if (minutes == null || !context.mounted) return;

    onAdded(minutes);
  }

  Future<int?> _enterTime(BuildContext context) async {
    const sameDay = 0;
    final units = {
      if (isAllDay)
        sameDay: 'On the same day'
      else ...const {1: 'Minutes before', 60: 'Hours before'},
      ReminderTimes.minutesPerDay: 'Days before',
      7 * ReminderTimes.minutesPerDay: 'Weeks before',
    };
    final unit = await choose(context, title: 'Remind me', options: units);
    if (unit == null || !context.mounted) return null;

    final count = unit == sameDay
        ? 0
        : await showDialog<int>(
            context: context,
            builder: (context) =>
                NumberDialog(title: units[unit]!, initialValue: 1),
          );
    if (count == null || !context.mounted) return null;

    final minutes = min(count * unit, ReminderTimes.maxMinutes);
    if (!isAllDay) return minutes;

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: ReminderTimes.allDayHour, minute: 0),
    );
    if (time == null) return null;

    return ReminderTimes.createAllDay(
      minutes ~/ ReminderTimes.minutesPerDay,
      hour: time.hour,
      minute: time.minute,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormSection(
      title: 'Reminders',
      rows: [
        ListTile(
          leading: const Icon(Icons.notifications),
          title: const Text('Remind me'),
          subtitle: Column(
            crossAxisAlignment: .start,
            spacing: 8,
            children: [
              Text(
                reminders.isEmpty
                    ? 'No reminders'
                    : 'Tap a reminder to remove it',
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final minutes in reminders.sorted(
                    (a, b) => a.compareTo(b),
                  ))
                    OptionChip(
                      label: ReminderTexts.describe(
                        minutes,
                        isAllDay: isAllDay,
                      ),
                      isSelected: true,
                      onTap: () => onRemoved(minutes),
                    ),
                  OptionChip(
                    label: 'Add reminder',
                    isSelected: false,
                    onTap: () => _add(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
