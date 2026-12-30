import 'package:intl/intl.dart' show toBeginningOfSentenceCase;
import 'package:material_ui/material_ui.dart';
import 'package:monthie/calendar/day_only.dart';
import 'package:monthie/events/choose.dart';
import 'package:monthie/events/event_form_rows.dart';
import 'package:monthie/events/number_dialog.dart';
import 'package:monthie/events/repetition_rule.dart';
import 'package:monthie/events/repetition_texts.dart';

/// What makes an event stop repeating.
enum _Limit(final String title) {
  none('Never'),
  lastDay('On a date'),
  count('After a number of times'),
}

/// The rows of the event form to choose how the event repeats.
class const RepetitionSection({
  super.key,

  /// The current rule, or `null` if the event doesn't repeat.
  required final RepetitionRule? rule,

  /// The start of the event.
  required final DateTime start,
  required final ValueChanged<RepetitionRule?> onChanged,
}) extends StatelessWidget {
  static const _defaultCount = 10;
  static const _defaultMonthCount = 3;

  Future<void> _pickUnit(BuildContext context) async {
    const never = 'never'; // Not null, which stands for a cancelled dialog.
    final picked = await choose<Object>(
      context,
      title: 'Repeat',
      options: const {
        never: 'Never',
        RepetitionUnit.day: 'Daily',
        RepetitionUnit.week: 'Weekly',
        RepetitionUnit.month: 'Monthly',
        RepetitionUnit.year: 'Yearly',
      },
    );
    if (picked == null || !context.mounted) return;

    // Repetion not selected
    if (picked is! RepetitionUnit) {
      onChanged(null);
    } else if (picked != rule?.unit) {
      onChanged(
        RepetitionRule.from(
          picked,
          start,
        ).withEnd(count: rule?.count, lastDay: rule?.lastDay),
      );
    }
  }

  Future<void> _pickInterval(BuildContext context, RepetitionRule rule) async {
    final interval = await showDialog<int>(
      context: context,
      builder: (context) => NumberDialog(
        title: 'Number of ${rule.unit.name}s',
        initialValue: rule.interval,
      ),
    );
    if (interval == null || !context.mounted) return;

    onChanged(rule.copyWith(interval: interval));
  }

  void _toggleWeekday(RepetitionRule rule, int weekday) {
    final weekdays = {for (final day in rule.weekdays) day.weekday};
    if (!weekdays.remove(weekday)) weekdays.add(weekday);
    if (weekdays.isEmpty) return; // An event has to repeat on some day.

    onChanged(
      rule.copyWith(
        weekdays: [
          for (var day = 1; day <= DateTime.daysPerWeek; day++)
            if (weekdays.contains(day)) (ordinal: 0, weekday: day),
        ],
      ),
    );
  }

  Future<void> _pickMonthlyPattern(
    BuildContext context,
    RepetitionRule rule,
  ) async {
    final pattern = await choose(
      context,
      title: 'Repeat on',
      options: {
        for (final pattern in MonthlyPattern.values)
          pattern: toBeginningOfSentenceCase(
            RepetitionTexts.describeDayOfMonth(
              rule.withMonthlyPattern(pattern, start),
            ),
          ),
      },
    );
    if (pattern == null || !context.mounted) return;

    onChanged(rule.withMonthlyPattern(pattern, start));
  }

  Future<void> _pickLimit(BuildContext context, RepetitionRule rule) async {
    final limit = await choose(
      context,
      title: 'Stop repeating',
      options: {for (final limit in _Limit.values) limit: limit.title},
    );
    if (limit == null || limit == _limitOf(rule) || !context.mounted) return;

    onChanged(switch (limit) {
      .none => rule.withEnd(),
      .lastDay => rule.withEnd(
        lastDay: DateTime(
          start.year,
          start.month + _defaultMonthCount,
          start.day,
        ),
      ),
      .count => rule.withEnd(count: _defaultCount),
    });
  }

  Future<void> _pickCount(BuildContext context, RepetitionRule rule) async {
    final count = await showDialog<int>(
      context: context,
      builder: (context) => NumberDialog(
        title: 'Number of times',
        initialValue: rule.count ?? _defaultCount,
      ),
    );
    if (count == null || !context.mounted) return;

    onChanged(rule.withEnd(count: count));
  }

  static _Limit _limitOf(RepetitionRule rule) => switch (rule) {
    RepetitionRule(count: _?) => .count,
    RepetitionRule(lastDay: _?) => .lastDay,
    _ => .none,
  };

  @override
  Widget build(BuildContext context) {
    final rule = this.rule;

    return FormSection(
      title: 'Repeat',
      rows: [
        ListTile(
          leading: const Icon(Icons.repeat),
          title: const Text('How often'),
          subtitle: Text(RepetitionTexts.describe(rule)),
          onTap: () => _pickUnit(context),
        ),
        if (rule != null) ...[
          ListTile(
            leading: const Icon(Icons.more_time),
            title: const Text('Repeat every'),
            subtitle: Text(RepetitionTexts.describeInterval(rule)),
            onTap: () => _pickInterval(context, rule),
          ),
          if (rule.unit == .week)
            ListTile(
              leading: const Icon(Icons.view_week),
              title: const Text('On these days'),
              subtitle: Padding(
                padding: const .only(top: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var day = 1; day <= DateTime.daysPerWeek; day++)
                      _WeekdayChip(
                        weekday: day,
                        isSelected: rule.weekdays.any(
                          (other) => other.weekday == day,
                        ),
                        onTap: () => _toggleWeekday(rule, day),
                      ),
                  ],
                ),
              ),
            ),
          if (rule.unit == .month)
            ListTile(
              leading: const Icon(Icons.today),
              title: const Text('On this day'),
              subtitle: Text(
                toBeginningOfSentenceCase(
                  RepetitionTexts.describeDayOfMonth(rule),
                ),
              ),
              onTap: () => _pickMonthlyPattern(context, rule),
            ),
          ListTile(
            leading: const Icon(Icons.event_busy),
            title: const Text('Stop repeating'),
            subtitle: Text(_limitOf(rule).title),
            onTap: () => _pickLimit(context, rule),
          ),
          if (rule.lastDay case final lastDay?)
            DateTimeRow(
              icon: Icons.calendar_month,
              name: 'Last day',
              value: lastDay,
              firstDate: start,
              isAllDay: true,
              onChanged: (day) => onChanged(rule.withEnd(lastDay: day.dayOnly)),
            ),
          if (rule.count case final count?)
            ListTile(
              leading: const Icon(Icons.numbers),
              title: const Text('How many times'),
              subtitle: Text(RepetitionTexts.describeCount(count)),
              onTap: () => _pickCount(context, rule),
            ),
        ],
      ],
    );
  }
}

/// A weekday that looks like the selected day of the calendar when it's chosen.
class const _WeekdayChip({
  required final int weekday,
  required final bool isSelected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return FilterChip(
      label: Text(RepetitionTexts.shortWeekday(weekday)),
      labelStyle: TextStyle(
        color: isSelected ? colors.onPrimary : colors.onSurfaceVariant,
      ),
      backgroundColor: colors.surfaceContainerHigh, // Same as the row.
      selectedColor: colors.primary,
      showCheckmark: false, // Would move the other days.
      selected: isSelected,
      onSelected: (_) => onTap(),
    );
  }
}
