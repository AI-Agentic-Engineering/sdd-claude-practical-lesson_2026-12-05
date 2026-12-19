import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_failure.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/half_life_format.dart';
import 'package:medicine_level_tracker/l10n/l10n.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final uk = lookupAppLocalizations(const Locale('uk'));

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
      expect(formatHalfLife(en, halfLife), text);
    });
  }

  // docs/adr/0004: Ukrainian plural forms and the decimal comma.
  const ukCases = [
    (HalfLife(1, HalfLifeUnit.hours), '1 година'),
    (HalfLife(2, HalfLifeUnit.hours), '2 години'),
    (HalfLife(5, HalfLifeUnit.hours), '5 годин'),
    (HalfLife(11, HalfLifeUnit.hours), '11 годин'),
    (HalfLife(21, HalfLifeUnit.hours), '21 година'),
    (HalfLife(24, HalfLifeUnit.hours), '24 години'),
    (HalfLife(1.5, HalfLifeUnit.hours), '1,5 години'),
    (HalfLife(0.5, HalfLifeUnit.hours), '0,5 години'),
    (HalfLife(1, HalfLifeUnit.days), '1 день'),
    (HalfLife(3, HalfLifeUnit.days), '3 дні'),
    (HalfLife(58, HalfLifeUnit.days), '58 днів'),
    (HalfLife(2.5, HalfLifeUnit.days), '2,5 дня'),
    (HalfLife(1001, HalfLifeUnit.days), '1001 день'),
    (HalfLife(1e20, HalfLifeUnit.days), '100000000000000000000 днів'),
  ];

  for (final (halfLife, text) in ukCases) {
    test('docs/adr/0004: $halfLife is shown in Ukrainian as "$text"', () {
      expect(formatHalfLife(uk, halfLife), text);
    });
  }

  test('English keeps the plural for fractions and large amounts', () {
    expect(
      formatHalfLife(en, const HalfLife(0.5, HalfLifeUnit.hours)),
      '0.5 hours',
    );
    expect(
      formatHalfLife(en, const HalfLife(1001, HalfLifeUnit.days)),
      '1001 days',
    );
  });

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
