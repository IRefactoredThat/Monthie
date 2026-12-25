import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:monthie/home/month_header.dart';

void main() {
  testWidgets('shows the name and year of the month', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonthHeader(
            month: DateTime(2026, 12),
            onPreviousMonth: () {},
            onNextMonth: () {},
          ),
        ),
      ),
    );

    expect(find.text('December'), findsOneWidget);
    expect(find.text('2026'), findsOneWidget);
  });
}
