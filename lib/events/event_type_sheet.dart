import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/confirm.dart';
import 'package:monthie/events/event_type.dart';
import 'package:monthie/events/event_type_editor.dart';
import 'package:monthie/storage/event_storage.dart';

/// A bottom sheet to pick an event type, and to add, edit and delete them.
///
/// Closes with the id of the picked type.
class const EventTypeSheet({
  super.key,
  required final EventStorage eventStorage,
  required final int selectedId,
}) extends StatefulWidget {
  @override
  State<EventTypeSheet> createState() => _EventTypeSheetState();
}

class _EventTypeSheetState() extends State<EventTypeSheet> {
  bool _isEditing = false;

  /// The type in the editor, or `null` for a new one.
  EventType? _editedType;

  void _showEditor(EventType? eventType) => setState(() {
    _isEditing = true;
    _editedType = eventType;
  });

  void _showList() => setState(() => _isEditing = false);

  void _save(EventType eventType) {
    final id = widget.eventStorage.saveEventType(eventType);
    if (eventType.hasId) {
      _showList();
    } else {
      Navigator.pop(context, id); // A new type is picked right away.
    }
  }

  Future<void> _delete(EventType eventType) async {
    final isConfirmed = await confirm(
      context,
      title: 'Delete "${eventType.title}"?',
      actionName: 'Delete',
      message: 'Its events are kept and move to the default type.',
    );
    if (!isConfirmed || !mounted) return;

    widget.eventStorage.deleteEventType(eventType.id);
    _showList();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isEditing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showList();
      },
      child: Padding(
        // Keeps the sheet above the keyboard.
        padding: .only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: _isEditing ? _buildEditor() : _buildList(context),
        ),
      ),
    );
  }

  Widget _buildEditor() {
    final eventType = _editedType;

    return EventTypeEditor(
      eventType: eventType,
      onBack: _showList,
      onSave: _save,
      onDelete: eventType == null || eventType.id == EventType.defaultId
          ? null
          : () => _delete(eventType),
    );
  }

  Widget _buildList(BuildContext context) {
    final eventTypes = widget.eventStorage.getEventTypes();
    // The selected type may have been deleted in this sheet.
    final selectedId = eventTypes.any((type) => type.id == widget.selectedId)
        ? widget.selectedId
        : EventType.defaultId;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const .fromLTRB(16, 0, 16, 8),
          child: Text(
            'Event type',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const .only(bottom: 16),
            children: [
              for (final eventType in eventTypes)
                ListTile(
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: Color(eventType.color),
                  ),
                  title: Text(eventType.title),
                  selected: eventType.id == selectedId,
                  trailing: Row(
                    mainAxisSize: .min,
                    children: [
                      if (eventType.id == selectedId) const Icon(Icons.check),
                      IconButton(
                        icon: const Icon(Icons.edit),
                        tooltip: 'Edit ${eventType.title}',
                        onPressed: () => _showEditor(eventType),
                      ),
                    ],
                  ),
                  onTap: () => Navigator.pop(context, eventType.id),
                ),
              ListTile(
                leading: const SizedBox(width: 28, child: Icon(Icons.add)),
                title: const Text('New type'),
                onTap: () => _showEditor(null),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
