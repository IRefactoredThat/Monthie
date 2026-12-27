import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/event_draft.dart';
import 'package:monthie/events/event_form_rows.dart';
import 'package:monthie/events/event_type.dart';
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
  this {
    _title.addListener(() => widget.eventDraft.title = _title.text);
    _location.addListener(() => widget.eventDraft.location = _location.text);
    _description.addListener(
      () => widget.eventDraft.description = _description.text,
    );
  }

  final _title = TextEditingController();
  final _location = TextEditingController();
  final _description = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _description.dispose();
    super.dispose();
  }

  void showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  void _save() {
    switch (widget.eventDraft.toEvent()) {
      case ValidDraft(:final event):
        widget.eventStorage.saveEvent(event);
        Navigator.pop(context);
      case InvalidDraft(:final error):
        final message = switch (error) {
          .missingTitle => 'Enter a title',
          .endsBeforeStart => 'The end must be after the start',
        };
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New event'),
        actions: [
          SizedBox(
            width: 56, // Same as the slot of the close button.
            child: Center(
              child: IconButton(
                icon: const Icon(Icons.check),
                tooltip: 'Create',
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
                value: !widget.eventDraft.hasTime,
                onChanged: (isAllDay) =>
                    setState(() => widget.eventDraft.hasTime = !isAllDay),
              ),
              DateTimeRow(
                icon: Icons.calendar_month,
                name: 'Start',
                value: widget.eventDraft.start,
                hasTime: widget.eventDraft.hasTime,
                onChanged: (start) {
                  setState(() => widget.eventDraft.start = start);
                },
              ),
              DateTimeRow(
                icon: Icons.calendar_month,
                name: 'End',
                value: widget.eventDraft.end,
                hasTime: widget.eventDraft.hasTime,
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
                subtitle: const Text('Personal'),
                trailing: const CircleAvatar(
                  radius: 14,
                  backgroundColor: Color(EventType.defaultColor),
                ),
                onTap: () {},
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
    );
  }
}
