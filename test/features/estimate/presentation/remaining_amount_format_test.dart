import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/estimate/presentation/remaining_amount_format.dart';

void main() {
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
      expect(formatRemainingAmount(mg, dosesCounted: dosesCounted), text);
    });
  }
}
