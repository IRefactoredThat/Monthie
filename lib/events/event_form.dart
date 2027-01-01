import 'package:material_ui/material_ui.dart';
import 'package:monthie/events/calendar_event.dart';
import 'package:monthie/events/choose.dart';
import 'package:monthie/events/confirm.dart';
import 'package:monthie/events/event_draft.dart';
import 'package:monthie/events/event_form_rows.dart';
import 'package:monthie/events/event_type.dart';
import 'package:monthie/events/event_type_sheet.dart';
import 'package:monthie/events/repetition_section.dart';
import 'package:monthie/events/series_editor.dart';
import 'package:monthie/reminders/reminder_planner.dart';
import 'package:monthie/reminders/reminder_scheduler.dart';
import 'package:monthie/reminders/reminder_section.dart';
import 'package:monthie/reminders/reminder_texts.dart';
import 'package:monthie/storage/event_storage.dart';

/// Creates or edits an event or a task.
class const EventForm({
  super.key,
  required final EventStorage eventStorage,
  required final EventDraft eventDraft,
  required final ReminderScheduler reminderScheduler,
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

  final _titleFocus = FocusNode();
  final _scrollController = ScrollController();
  bool _isTitleMissing = false;

  /// Changes the saved event, or is `null` for a new event.
  late final SeriesEditor? _editor = switch (widget.eventDraft.original) {
    null => null,
    final original => SeriesEditor(
      // The edited one can be a later occurrence of the saved event.
      series: widget.eventStorage.getEvent(original.uid) ?? original,
      draft: widget.eventDraft,
    ),
  };

  late final String _noun = widget.eventDraft.isTask ? 'task' : 'event';

  @override
  void initState() {
    super.initState();
    _title.addListener(() {
      widget.eventDraft.title = _title.text;
      if (_isTitleMissing && _title.text.trim().isNotEmpty) {
        setState(() => _isTitleMissing = false);
      }
    });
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
    _titleFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    switch (widget.eventDraft.toEvent()) {
      case ValidDraft(:final event):
        await _saveEvent(event);
      case InvalidDraft(error: .missingTitle):
        await _showMissingTitle();
      case InvalidDraft(error: .endsBeforeStart):
        final end = widget.eventDraft.isTask ? 'due date' : 'end';
        _showMessage(
          ScaffoldMessenger.of(context),
          "The $end can't be before the start",
        );
    }
  }

  Future<void> _showMissingTitle() async {
    setState(() => _isTitleMissing = true);
    await _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
    if (!mounted) return;

    _titleFocus.requestFocus();
  }

  Future<void> _saveEvent(CalendarEvent event) async {
    final List<CalendarEvent> changes;
    if (_editor case final editor?) {
      final scope = await _chooseScope(
        title: 'Save changes for',
        scopes: editor.changeScopes,
      );
      if (scope == null || !mounted) return;

      changes = editor.createChange(event, scope);
    } else {
      changes = [event.startOnMatchingDay()];
    }
    widget.eventStorage.saveEvents(changes);

    // The message is shown on the page below.
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    if (_editor == null || widget.eventDraft.hasNewReminders) {
      // The last one is the event that was edited.
      await _showComingReminder(messenger, changes.last);
    }
  }

  Future<void> _showComingReminder(
    ScaffoldMessengerState messenger,
    CalendarEvent event,
  ) async {
    if (event.reminders.isEmpty || event.isCompleted) return;

    final isAllowed = await widget.reminderScheduler.requestPermission();
    if (!messenger.mounted) return;

    final now = DateTime.now();
    final reminder = ReminderPlanner.getFirstReminder(event, now.toUtc());
    _showMessage(messenger, switch (reminder) {
      _ when !isAllowed => ReminderTexts.notAllowed,
      null => ReminderTexts.passed,
      final reminder => ReminderTexts.describeComing(
        reminder.toLocal(),
        now: now,
        isNew: _editor == null,
      ),
    });
  }

  Future<void> _addReminder(int minutesBefore) async {
    setState(
      () => widget.eventDraft.reminders = {
        ...widget.eventDraft.reminders,
        minutesBefore,
      }.toList(),
    );

    final messenger = ScaffoldMessenger.of(context);
    final isAllowed = await widget.reminderScheduler.requestPermission();
    if (isAllowed || !messenger.mounted) return;

    _showMessage(messenger, ReminderTexts.notAllowed);
  }

  void _removeReminder(int minutesBefore) => setState(
    () =>
        widget.eventDraft.reminders = widget.eventDraft.reminders.toList()
          ..remove(minutesBefore),
  );

  static void _showMessage(ScaffoldMessengerState messenger, String text) =>
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));

  /// Returns the only scope without asking, or `null` if it was cancelled.
  Future<SeriesScope?> _chooseScope({
    required String title,
    required List<SeriesScope> scopes,
  }) async => scopes.length == 1
      ? scopes.single
      : await choose(
          context,
          title: title,
          options: {
            for (final scope in scopes)
              scope: switch (scope) {
                .occurrence => 'Only this $_noun',
                .following => 'This and following ${_noun}s',
                .all => 'All ${_noun}s',
              },
          },
        );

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

  Future<void> _delete(SeriesEditor editor) async {
    final scope = editor.series.repetition == null
        ? await _confirmDeletion()
        : await _chooseScope(title: 'Delete', scopes: editor.deletionScopes);
    if (scope == null || !mounted) return;

    final eventStorage = widget.eventStorage;
    switch (scope) {
      case .occurrence:
        eventStorage.saveEvent(editor.createWithoutOccurrence());
      case .following:
        eventStorage.saveEndedSeries(
          editor.createEnded(),
          end: editor.occurrence.startUtc,
        );
      case .all:
        eventStorage.deleteEvent(editor.series.uid);
    }
    Navigator.pop(context);
  }

  Future<SeriesScope?> _confirmDeletion() async {
    final isConfirmed = await confirm(
      context,
      title: 'Delete this $_noun?',
      actionName: 'Delete',
    );
    return isConfirmed ? .all : null;
  }

  @override
  Widget build(BuildContext context) {
    final editor = _editor;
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
          title: Text(editor == null ? 'New $_noun' : 'Edit $_noun'),
          actions: [
            if (editor != null)
              IconButton(
                icon: const Icon(Icons.delete),
                tooltip: 'Delete',
                onPressed: () => _delete(editor),
              ),
            SizedBox(
              width: 56, // Same as the slot of the close button.
              child: Center(
                child: IconButton(
                  icon: const Icon(Icons.check),
                  tooltip: editor == null ? 'Create' : 'Save',
                  onPressed: _save,
                ),
              ),
            ),
          ],
        ),
        body: ListView(
          controller: _scrollController,
          padding: const .all(20),
          children: [
            FormSection(
              error: _isTitleMissing ? 'Enter a title' : null,
              rows: [
                TextRow(
                  icon: Icons.title,
                  label: 'Title*',
                  controller: _title,
                  focusNode: _titleFocus,
                  hasError: _isTitleMissing,
                ),
              ],
            ),
            FormSection(
              title: 'Time',
              rows: [
                if (widget.eventDraft.isTask) ...[
                  SwitchListTile(
                    secondary: const Icon(Icons.schedule),
                    title: const Text('Set a time'),
                    subtitle: const Text('Do it at a certain time of the day'),
                    value: !widget.eventDraft.isAllDay,
                    onChanged: (isTimed) =>
                        setState(() => widget.eventDraft.setAllDay(!isTimed)),
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.task_alt),
                    title: const Text('Due date'),
                    subtitle: const Text('Add a deadline'),
                    value: widget.eventDraft.hasDueDate,
                    onChanged: (hasDueDate) => setState(
                      () => widget.eventDraft.hasDueDate = hasDueDate,
                    ),
                  ),
                ] else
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
                  name: widget.eventDraft.hasEnd ? 'Start' : 'Day',
                  value: widget.eventDraft.start,
                  isAllDay: widget.eventDraft.isAllDay,
                  onChanged: (start) =>
                      setState(() => widget.eventDraft.moveStart(start)),
                ),
                if (widget.eventDraft.hasEnd)
                  DateTimeRow(
                    icon: Icons.calendar_month,
                    name: widget.eventDraft.isTask ? 'Due' : 'End',
                    value: widget.eventDraft.end,
                    isAllDay: widget.eventDraft.isAllDay,
                    onChanged: (end) {
                      setState(() => widget.eventDraft.end = end);
                    },
                  ),
              ],
            ),
            RepetitionSection(
              rule: widget.eventDraft.repetition,
              start: widget.eventDraft.start,
              onChanged: (rule) =>
                  setState(() => widget.eventDraft.repetition = rule),
            ),
            ReminderSection(
              reminders: widget.eventDraft.reminders,
              isAllDay: widget.eventDraft.isAllDay,
              onAdded: _addReminder,
              onRemoved: _removeReminder,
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
                  label: 'Location',
                  controller: _location,
                ),
                TextRow(
                  icon: Icons.description,
                  label: 'Notes',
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
