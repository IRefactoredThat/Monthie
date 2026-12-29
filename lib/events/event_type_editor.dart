import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/event_type.dart';

/// Fields for the name and color of a new or existing event type.
class const EventTypeEditor({
  super.key,

  /// The edited type, or `null` for a new one.
  required final EventType? eventType,
  required final VoidCallback onBack,
  required final ValueChanged<EventType> onSave,

  /// Deletes the type, or `null` if it can't be deleted.
  required final VoidCallback? onDelete,
}) extends StatefulWidget {
  /// The colors to choose from, with names for tooltips and screen readers.
  static const colors = [
    ('Violet', EventType.defaultColor),
    ('Blue', 0xFF4285F4),
    ('Cyan', 0xFF26B5CE),
    ('Teal', 0xFF26A69A),
    ('Green', 0xFF4CAF50),
    ('Lime', 0xFFA4C639),
    ('Yellow', 0xFFF2C037),
    ('Orange', 0xFFF58C3B),
    ('Red', 0xFFE5534B),
    ('Pink', 0xFFE86AA6),
    ('Brown', 0xFFA1786A),
    ('Gray', 0xFF8A97A3),
  ];

  @override
  State<EventTypeEditor> createState() => _EventTypeEditorState();
}

class _EventTypeEditorState() extends State<EventTypeEditor> {
  late final _title = TextEditingController(text: widget.eventType?.title);
  late int _color = widget.eventType?.color ?? EventType.defaultColor;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) return;

    widget.onSave(
      EventType(
        id: widget.eventType?.id ?? EventType.newId,
        title: title,
        color: _color,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.eventType == null;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Back to types',
                onPressed: widget.onBack,
              ),
              Expanded(
                child: Text(
                  isNew ? 'New type' : 'Edit type',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (widget.onDelete case final onDelete?)
                IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Delete type',
                  onPressed: onDelete,
                ),
            ],
          ),
          Padding(
            padding: const .all(16),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 16,
              children: [
                TextField(
                  controller: _title,
                  autofocus: isNew,
                  textCapitalization: .sentences,
                  decoration: const InputDecoration(labelText: 'Name'),
                  onSubmitted: (_) => _save(),
                ),
                Wrap(
                  alignment: .center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (name, color) in EventTypeEditor.colors)
                      _ColorButton(
                        name: name,
                        color: Color(color),
                        isSelected: color == _color,
                        onPressed: () => setState(() => _color = color),
                      ),
                  ],
                ),
                ListenableBuilder(
                  listenable: _title,
                  builder: (context, _) => FilledButton(
                    onPressed: _title.text.trim().isEmpty ? null : _save,
                    child: Text(isNew ? 'Add type' : 'Save type'),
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

class const _ColorButton({
  required final String name,
  required final Color color,
  required final bool isSelected,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = ThemeData.estimateBrightnessForColor(color) == .dark;

    return IconButton(
      tooltip: name,
      isSelected: isSelected,
      style: IconButton.styleFrom(
        backgroundColor: color,
        foregroundColor: isDark ? Colors.white : Colors.black,
      ),
      icon: Icon(isSelected ? Icons.check : null),
      onPressed: onPressed,
    );
  }
}
