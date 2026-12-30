import 'package:flutter_test/flutter_test.dart';
import 'package:monthie/events/repetition_rule.dart';
import 'package:monthie/events/repetition_texts.dart';

void main() {
  for (final (rule, expected) in [
    ('', 'Does not repeat'),
    ('FREQ=DAILY', 'Every day'),
    ('FREQ=WEEKLY;INTERVAL=2;BYDAY=MO,WE', 'Every 2 weeks on Mon, Wed'),
    ('FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR,SA,SU', 'Every week on all days'),
    ('FREQ=MONTHLY;BYMONTHDAY=23', 'Every month on day 23'),
    ('FREQ=MONTHLY;BYMONTHDAY=-1', 'Every month on the last day'),
    ('FREQ=MONTHLY;BYDAY=2TU', 'Every month on the second Tuesday'),
    ('FREQ=MONTHLY;BYDAY=-1FR', 'Every month on the last Friday'),
    ('FREQ=YEARLY;INTERVAL=4;BYMONTH=2;BYMONTHDAY=29', 'Every 4 years'),
  ]) {
    test('"$rule" is described as "$expected"', () {
      expect(RepetitionTexts.describe(RepetitionRule.tryParse(rule)), expected);
    });
  }
}
