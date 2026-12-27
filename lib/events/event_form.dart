import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/event_draft.dart';
import 'package:monthie/events/event_form_rows.dart';
import 'package:monthie/events/event_type.dart';
import 'package:monthie/storage/event_storage.dart';

class const EventForm({
  super.key,
  required final EventStorage eventStorage,
  required final DateTime selectedDate,
}) extends StatefulWidget {
  @override
  State<EventForm> createState() => _EventFormState();
}

class _EventFormState() extends State<EventForm> {
  this {
    _title.addListener(() => _draft.title = _title.text);
    _location.addListener(() => _draft.location = _location.text);
    _description.addListener(() => _draft.description = _description.text);
  }

  late final EventDraft _draft = EventDraft(day: widget.selectedDate);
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

  void rename() {
    final event = _draft.toEvent();
    if (event == null) {
      return; // Show "Enter a title" here.
    }

    widget.eventStorage.saveEvent(event);
    Navigator.pop(context);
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
                onPressed: () => rename(),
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
                value: false,
                onChanged: (isAllDay) {
                  if (isAllDay) {}
                },
              ),
              DateTimeRow(
                icon: Icons.calendar_month,
                name: 'Start',
                date: 'Mon, 1 Jan 2024',
                time: '09:00',
                onPickDate: () {},
                onPickTime: () {},
              ),
              DateTimeRow(
                icon: Icons.calendar_month,
                name: 'End',
                date: 'Mon, 1 Jan 2024',
                time: '10:00',
                onPickDate: () {},
                onPickTime: () {},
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
