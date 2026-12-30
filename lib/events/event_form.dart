import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/confirm.dart';
import 'package:monthie/events/event_draft.dart';
import 'package:monthie/events/event_form_rows.dart';
import 'package:monthie/events/event_type.dart';
import 'package:monthie/events/event_type_sheet.dart';
import 'package:monthie/storage/event_storage.dart';

class const EventForm({
  super.key,
  required final EventStorage eventStorage,
  required final EventDraft eventDraft,
}) extends StatefulWidget {
  @override
  State<EventForm> createState() => _EventFormState();
}

class _EventFormState() extends State<EventForm> {
  late final _title = TextEditingController(text: widget.eventDraft.title);
  late final _location = TextEditingController(
    text: widget.eventDraft.location,
  );
  late final _description = TextEditingController(
    text: widget.eventDraft.description,
  );

  @override
  void initState() {
    super.initState();
    _title.addListener(() => widget.eventDraft.title = _title.text);
    _location.addListener(() => widget.eventDraft.location = _location.text);
    _description.addListener(
      () => widget.eventDraft.description = _description.text,
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _description.dispose();
    super.dispose();
  }

  void _save() {
    switch (widget.eventDraft.toEvent()) {
      case ValidDraft(:final event):
        widget.eventStorage.saveEvent(event);
        Navigator.pop(context);
      case InvalidDraft(:final error):
        final message = switch (error) {
          .missingTitle => 'Enter a title',
          .endsBeforeStart => "The end can't be before the start",
        };
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _pickType() async {
    final eventDraft = widget.eventDraft;
    final pickedId = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true, // Lets the sheet grow above the keyboard.
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => EventTypeSheet(
        eventStorage: widget.eventStorage,
        selectedId: eventDraft.typeId,
      ),
    );
    if (!mounted) return;

    // Also without a pick, as the current type may have been edited or deleted.
    setState(() {
      final id = pickedId ?? eventDraft.typeId;
      eventDraft.typeId =
          widget.eventStorage.getEventType(id)?.id ?? EventType.defaultId;
    });
  }

  Future<void> _discard() async {
    final isConfirmed = await confirm(
      context,
      title: 'Discard changes?',
      actionName: 'Discard',
    );
    if (!isConfirmed || !mounted) return;

    Navigator.pop(context);
  }

  Future<void> _delete(String uid) async {
    final isConfirmed = await confirm(
      context,
      title: 'Delete this event?',
      actionName: 'Delete',
    );
    if (!isConfirmed || !mounted) return;

    widget.eventStorage.deleteEvent(uid);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final uid = widget.eventDraft.original?.uid;
    final eventType = widget.eventStorage.getEventType(
      widget.eventDraft.typeId,
    );

    return ListenableBuilder(
      listenable: Listenable.merge([_title, _location, _description]),
      builder: (context, child) => PopScope(
        canPop: !widget.eventDraft.hasChanges,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _discard();
        },
        child: child!,
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Text(uid == null ? 'New event' : 'Edit event'),
          actions: [
            if (uid != null)
              IconButton(
                icon: const Icon(Icons.delete),
                tooltip: 'Delete',
                onPressed: () => _delete(uid),
              ),
            SizedBox(
              width: 56, // Same as the slot of the close button.
              child: Center(
                child: IconButton(
                  icon: const Icon(Icons.check),
                  tooltip: uid == null ? 'Create' : 'Save',
                  onPressed: _save,
                ),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const .all(20),
          children: [
            FormSection(
              rows: [
                TextRow(icon: Icons.title, hint: 'Title', controller: _title),
              ],
            ),
            FormSection(
              title: 'Time',
              rows: [
                SwitchListTile(
                  secondary: const Icon(Icons.schedule),
                  title: const Text('All day'),
                  subtitle: const Text('Has no time, only a day'),
                  value: widget.eventDraft.isAllDay,
                  onChanged: (isAllDay) =>
                      setState(() => widget.eventDraft.setAllDay(isAllDay)),
                ),
                DateTimeRow(
                  icon: Icons.calendar_month,
                  name: 'Start',
                  value: widget.eventDraft.start,
                  isAllDay: widget.eventDraft.isAllDay,
                  onChanged: (start) =>
                      setState(() => widget.eventDraft.moveStart(start)),
                ),
                DateTimeRow(
                  icon: Icons.calendar_month,
                  name: 'End',
                  value: widget.eventDraft.end,
                  isAllDay: widget.eventDraft.isAllDay,
                  onChanged: (end) {
                    setState(() => widget.eventDraft.end = end);
                  },
                ),
              ],
            ),
            FormSection(
              title: 'Details',
              rows: [
                ListTile(
                  leading: const Icon(Icons.label),
                  title: const Text('Event type'),
                  subtitle: Text(eventType?.title ?? ''),
                  trailing: CircleAvatar(
                    radius: 14,
                    backgroundColor: Color(
                      eventType?.color ?? EventType.defaultColor,
                    ),
                  ),
                  onTap: _pickType,
                ),
                TextRow(
                  icon: Icons.location_on,
                  hint: 'Location',
                  controller: _location,
                ),
                TextRow(
                  icon: Icons.description,
                  hint: 'Notes',
                  isMultiline: true,
                  controller: _description,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
