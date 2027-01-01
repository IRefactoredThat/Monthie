import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/calendar/month_grid.dart';

/// A title above rows that look like one card.
class const FormSection({
  super.key,
  final String? title,
  required final List<Widget> rows,

  /// What is wrong with the rows, shown below them, or `null` if they're fine.
  final String? error,
}) extends StatelessWidget {
  static const _outerRadius = Radius.circular(15);
  static const _innerRadius = Radius.circular(5);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 3,
      children: [
        if (title case final title?)
          Padding(
            padding: const .symmetric(vertical: 10),
            child: Text(title, style: theme.textTheme.titleLarge),
          ),
        for (final (index, row) in rows.indexed)
          Material(
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: .vertical(
              top: index == 0 ? _outerRadius : _innerRadius,
              bottom: index == rows.length - 1 ? _outerRadius : _innerRadius,
            ),
            clipBehavior: .antiAlias,
            child: ListTileTheme.merge(
              // Lines the tiles up with a [TextRow].
              contentPadding: const .symmetric(horizontal: 12),
              child: row,
            ),
          ),
        if (error case final error?)
          Padding(
            padding: const .symmetric(horizontal: 16),
            child: Semantics(
              liveRegion: true, // Lets screen readers announce error.
              child: Text(
                error,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A text field without a border, for a [FormSection].
///
/// Its [label] moves above the text while the field is focused or filled.
class const TextRow({
  super.key,
  required final IconData icon,
  required final String label,
  final TextEditingController? controller,
  final FocusNode? focusNode,
  final bool isMultiline = false,

  /// Whether to mark the field as wrong. The [FormSection] tells the reason.
  final bool hasError = false,
}) extends StatelessWidget {
  /// Makes the row as high as a [ListTile] with a subtitle.
  static const _verticalPadding = 14.0;

  /// Added to the 4 pixels that Flutter leaves between the label and the text.
  static const _extraLabelGap = 4.0;

  /// How much smaller Flutter makes the label once it's above the text.
  static const _labelScale = 0.75;

  @override
  Widget build(BuildContext context) {
    final labelSize = Theme.of(context).textTheme.bodyLarge!.fontSize!;

    return TextField(
      controller: controller,
      focusNode: focusNode,
      minLines: 1,
      maxLines: isMultiline ? null : 1,
      textCapitalization: .sentences,
      decoration: InputDecoration(
        label: Text(label, style: TextStyle(fontSize: labelSize)),
        // Only sets the space above the text, which depends on this size.
        labelStyle: TextStyle(
          fontSize: labelSize + _extraLabelGap / _labelScale,
        ),
        // Only turns the label and the cursor red.
        error: hasError ? const SizedBox.shrink() : null,
        prefixIcon: Icon(icon),
        border: .none,
        contentPadding: const .only(
          top: _verticalPadding,
          right: 12,
          bottom: _verticalPadding,
        ),
      ),
    );
  }
}

/// Buttons to pick a date and, unless [isAllDay], a time.
class const DateTimeRow({
  super.key,
  required final IconData icon,
  required final String name,
  required final DateTime value,
  required final ValueChanged<DateTime> onChanged,
  final bool isAllDay = false,

  /// The first day that can be picked, or `null` for any.
  final DateTime? firstDate,
}) extends StatelessWidget {
  static final _date = DateFormat('E, d MMM y');
  static final _time = DateFormat.Hm();

  Future<void> _pickDate(BuildContext context) async {
    final firstDate = this.firstDate ?? MonthGrid.firstAllowedDay;
    final date = await showDatePicker(
      context: context,
      initialDate: value.isBefore(firstDate) ? firstDate : value,
      firstDate: firstDate,
      lastDate: MonthGrid.lastAllowedDay,
    );
    if (date == null || !context.mounted) return; // Cancelled.

    onChanged(
      DateTime(date.year, date.month, date.day, value.hour, value.minute),
    );
  }

  Future<void> _pickTime(BuildContext context) async {
    final time = await showTimePicker(
      context: context,
      initialTime: .fromDateTime(value),
    );
    if (time == null || !context.mounted) return;

    onChanged(
      DateTime(value.year, value.month, value.day, time.hour, time.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(name),
      subtitle: Padding(
        padding: const .only(top: 8),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => _pickDate(context),
              child: Text(_date.format(value)),
            ),
            if (!isAllDay)
              OutlinedButton(
                onPressed: () => _pickTime(context),
                child: Text(_time.format(value)),
              ),
          ],
        ),
      ),
    );
  }
}

/// An option that looks like the selected day of the calendar when it's chosen.
class const OptionChip({
  super.key,
  required final String label,
  required final bool isSelected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return FilterChip(
      label: Text(label),
      labelStyle: TextStyle(
        color: isSelected ? colors.onPrimary : colors.onSurfaceVariant,
      ),
      backgroundColor: colors.surfaceContainerHigh, // Same as the row.
      selectedColor: colors.primary,
      showCheckmark: false, // Would move the other options.
      selected: isSelected,
      onSelected: (_) => onTap(),
    );
  }
}
