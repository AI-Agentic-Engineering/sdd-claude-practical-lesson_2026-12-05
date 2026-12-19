import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/estimate/presentation/remaining_amount_format.dart';
import 'package:medicine_level_tracker/l10n/l10n.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final uk = lookupAppLocalizations(const Locale('uk'));

  const cases = [
    (12.5, 1, '12.5 mg'),
    (0.374, 1, '0.37 mg'),
    (120.7107, 2, '120.71 mg'),
    (25.0, 1, '25 mg'),
    (0.004, 1, 'less than 0.01 mg'),
    (0.0099999, 1, 'less than 0.01 mg'),
    (0.0, 1, 'less than 0.01 mg'),
    (0.0, 0, '0 mg'),
    (0.01, 1, '0.01 mg'),
    (1000000.0, 1, '1000000 mg'),
    (1000000.001, 1, 'more than 1,000,000 mg'),
    (double.infinity, 2, 'more than 1,000,000 mg'),
  ];

  for (final (mg, dosesCounted, text) in cases) {
    test('AC-03: $mg mg with $dosesCounted counted is "$text"', () {
      expect(formatRemainingAmount(en, mg, dosesCounted: dosesCounted), text);
    });
  }

  const ukCases = [
    (12.5, 1, '12,5 мг'),
    (120.7107, 2, '120,71 мг'),
    (0.004, 1, 'менше ніж 0,01 мг'),
    (0.0, 0, '0 мг'),
    (1000000.001, 1, 'понад 1\u00a0000\u00a0000 мг'),
  ];

  for (final (mg, dosesCounted, text) in ukCases) {
    test('docs/adr/0004: $mg mg with $dosesCounted counted is "$text" in '
        'Ukrainian', () {
      expect(formatRemainingAmount(uk, mg, dosesCounted: dosesCounted), text);
    });
  }
}
