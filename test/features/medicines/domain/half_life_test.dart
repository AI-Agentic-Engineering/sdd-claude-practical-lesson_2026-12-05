import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_failure.dart';

void main() {
  group('HalfLife.parse rejects invalid amounts (AC-02)', () {
    const invalid = [
      '',
      '   ',
      '0',
      '-1',
      '-2',
      'abc',
      'NaN',
      'Infinity',
      '1e400',
      '2 hours',
    ];

    for (final text in invalid) {
      test('"$text" is InvalidHalfLife', () {
        final result = HalfLife.parse(text, HalfLifeUnit.hours);

        expect(result, isA<Invalid<HalfLife>>());
        final failure = (result as Invalid<HalfLife>).failure;
        expect(failure, isA<InvalidHalfLife>());
        expect(
          failure.message,
          'The Half-life must be a positive number of hours or days.',
        );
      });
    }
  });

  group('HalfLife.parse accepts positive finite amounts', () {
    test('"1,5" (comma decimal separator) parses to 1.5', () {
      expect(
        HalfLife.parse('1,5', HalfLifeUnit.hours),
        const Valid(HalfLife(1.5, HalfLifeUnit.hours)),
      );
    });

    test('" 1.5 " is trimmed and parses to 1.5', () {
      expect(
        HalfLife.parse(' 1.5 ', HalfLifeUnit.days),
        const Valid(HalfLife(1.5, HalfLifeUnit.days)),
      );
    });

    test('" 2 " parses to 2 hours', () {
      expect(
        HalfLife.parse(' 2 ', HalfLifeUnit.hours),
        const Valid(HalfLife(2, HalfLifeUnit.hours)),
      );
    });

    test('a very small positive amount "0.01" is accepted', () {
      expect(
        HalfLife.parse('0.01', HalfLifeUnit.hours),
        const Valid(HalfLife(0.01, HalfLifeUnit.hours)),
      );
    });
  });

  group('HalfLife.hours is never rounded or refused (estimate-view AC-11)', () {
    const cases = [
      (58.0, HalfLifeUnit.days, 1392.0),
      (2.0, HalfLifeUnit.hours, 2.0),
      (1.5, HalfLifeUnit.hours, 1.5),
      (0.000001, HalfLifeUnit.hours, 0.000001),
      (1e-300, HalfLifeUnit.hours, 1e-300),
      (1e10, HalfLifeUnit.days, 2.4e11),
    ];

    for (final (amount, unit, hours) in cases) {
      test('$amount ${unit.name} is $hours hours', () {
        expect(HalfLife(amount, unit).hours, hours);
      });
    }

    test('1e300 days is 2.4e301 hours, without an exception', () {
      final hours = const HalfLife(1e300, HalfLifeUnit.days).hours;

      expect(hours / 2.4e301, closeTo(1, 1e-12));
    });

    test('the largest double, in days, is infinite and still positive', () {
      expect(
        const HalfLife(double.maxFinite, HalfLifeUnit.days).hours,
        double.infinity,
      );
    });
  });

  test('HalfLifeUnit names match the stored column values', () {
    expect(HalfLifeUnit.values.map((u) => u.name), ['hours', 'days']);
  });

  test('HalfLife has value equality', () {
    expect(
      const HalfLife(2, HalfLifeUnit.hours),
      const HalfLife(2, HalfLifeUnit.hours),
    );
    expect(
      const HalfLife(2, HalfLifeUnit.hours),
      isNot(const HalfLife(2, HalfLifeUnit.days)),
    );
  });
}
