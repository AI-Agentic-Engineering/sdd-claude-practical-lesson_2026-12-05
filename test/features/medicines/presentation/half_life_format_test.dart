import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_failure.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/half_life_format.dart';

void main() {
  const cases = [
    (HalfLife(1, HalfLifeUnit.days), '1 day'),
    (HalfLife(58, HalfLifeUnit.days), '58 days'),
    (HalfLife(2, HalfLifeUnit.hours), '2 hours'),
    (HalfLife(2.0, HalfLifeUnit.hours), '2 hours'),
    (HalfLife(1, HalfLifeUnit.hours), '1 hour'),
    (HalfLife(1.5, HalfLifeUnit.hours), '1.5 hours'),
    (HalfLife(0.01, HalfLifeUnit.hours), '0.01 hours'),
  ];

  for (final (halfLife, text) in cases) {
    test('AC-05: $halfLife is shown as "$text"', () {
      expect(formatHalfLife(halfLife), text);
    });
  }

  test('the amount field text drops a trailing ".0"', () {
    expect(formatAmount(2.0), '2');
    expect(formatAmount(1.5), '1.5');
  });

  group('review R-3: extreme amounts', () {
    test('very large whole amounts are not capped at the int maximum', () {
      expect(formatAmount(1e20), '100000000000000000000');
      expect(formatAmount(1e21), '1000000000000000000000');
      expect(formatAmount(1.5e22), '15000000000000000000000');
    });

    test('very small amounts are written without an exponent', () {
      expect(formatAmount(0.0000001), '0.0000001');
      expect(formatAmount(1.5e-7), '0.00000015');
    });

    test('AC-07/AC-09: re-saving the prefilled amount keeps the stored '
        'Half-life', () {
      for (final amount in [1e20, 9.3e18, 1.5e22, 1e-7, 1.5e-7, 2.0, 1.5]) {
        final reparsed = HalfLife.parse(
          formatAmount(amount),
          HalfLifeUnit.days,
        );
        expect(
          reparsed,
          isA<Valid<HalfLife>>().having(
            (v) => v.value,
            'value',
            HalfLife(amount, HalfLifeUnit.days),
          ),
          reason: 'amount $amount',
        );
      }
    });
  });
}
