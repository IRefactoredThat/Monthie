import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/home/month_header.dart';

void main() {
  Future<void> pumpHeader(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: .topCenter,
          child: MonthHeader(
            month: DateTime(2026, 12),
            onPreviousMonth: () {},
            onNextMonth: () {},
            onPickDay: () {},
          ),
        ),
      ),
    ),
  );

  testWidgets('shows the name and year of the month', (tester) async {
    await pumpHeader(tester);

    expect(find.text('December'), findsOneWidget);
    expect(find.text('2026'), findsOneWidget);
  });

  testWidgets('tooltip does not cover the year', (tester) async {
    await pumpHeader(tester);

    await tester.longPress(find.byTooltip('Pick a day'));
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(find.text('Pick a day')).dy,
      greaterThan(tester.getBottomLeft(find.text('2026')).dy),
    );
  });
}
