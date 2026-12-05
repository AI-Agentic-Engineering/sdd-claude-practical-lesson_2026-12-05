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

  group('HalfLife.elapsed is the only conversion to elapsed time', () {
    test('58 days is 1392 hours', () {
      expect(
        const HalfLife(58, HalfLifeUnit.days).elapsed,
        const Duration(hours: 1392),
      );
    });

    test('2 hours is 2 hours', () {
      expect(
        const HalfLife(2, HalfLifeUnit.hours).elapsed,
        const Duration(hours: 2),
      );
    });

    test('1.5 hours is 90 minutes', () {
      expect(
        const HalfLife(1.5, HalfLifeUnit.hours).elapsed,
        const Duration(minutes: 90),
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
