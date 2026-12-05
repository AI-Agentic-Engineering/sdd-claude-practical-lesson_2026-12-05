import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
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
}
