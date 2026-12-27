import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/event_form_rows.dart';
import 'package:monthie/events/event_type.dart';

class const EventForm({super.key}) extends StatefulWidget {
  @override
  State<EventForm> createState() => _EventFormState();
}

class _EventFormState() extends State<EventForm> {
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
                onPressed: () {},
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const .all(20),
        children: [
          const FormSection(
            rows: [TextRow(icon: Icons.title, hint: 'Title')],
          ),
          FormSection(
            title: 'Time',
            rows: [
              SwitchListTile(
                secondary: const Icon(Icons.schedule),
                title: const Text('All day'),
                subtitle: const Text('Has no time, only a day'),
                value: false,
                onChanged: (isAllDay) {},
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
              const TextRow(icon: Icons.location_on, hint: 'Location'),
              const TextRow(
                icon: Icons.description,
                hint: 'Notes',
                isMultiline: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
