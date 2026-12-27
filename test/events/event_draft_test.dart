import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/events/event_draft.dart';
import 'package:monthie/events/event_period.dart';

void main() {
  final start = DateTime(2026, 7, 1, 9);
  final end = DateTime(2026, 7, 2, 10);

  late EventDraft draft;

  setUp(() => draft = EventDraft(start: start, end: end)..title = 'Trip');

  test('event has the trimmed texts of the draft', () {
    draft
      ..title = ' Trip '
      ..location = ' Berlin '
      ..description = ' By train\n';

    final event = draft.toEvent()!;

    expect(event.title, 'Trip');
    expect(event.location, 'Berlin');
    expect(event.description, 'By train');
  });

  test('draft with a time becomes a timed event', () {
    final period = draft.toEvent()!.period;

    expect(period, isA<TimedPeriod>());
    expect(period.start, start);
    expect(period.end, end);
  });

  test('draft without a time becomes an all-day event', () {
    draft.hasTime = false;

    expect(
      draft.toEvent()!.period,
      AllDayPeriod(firstDay: DateTime(2026, 7), lastDay: DateTime(2026, 7, 2)),
    );
  });

  test('draft with a blank title is not an event', () {
    draft.title = '  ';

    expect(draft.toEvent(), isNull);
  });

  test('draft that ends before it starts is not an event', () {
    draft.end = start.subtract(const Duration(minutes: 1));

    expect(draft.toEvent(), isNull);
  });
}
