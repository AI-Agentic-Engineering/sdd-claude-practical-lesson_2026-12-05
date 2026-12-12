import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/text/decimal_input.dart';

void main() {
  group('parseDecimal (AC-03)', () {
    const valid = [
      ('0.5', 0.5),
      (' 0,5 ', 0.5),
      ('1,5', 1.5),
      ('1.5', 1.5),
      ('2500', 2500.0),
      ('250', 250.0),
      ('0.000125', 0.000125),
    ];
    for (final (text, value) in valid) {
      test('"$text" parses to $value', () {
        expect(parseDecimal(text), value);
      });
    }

    const invalid = ['', '   ', 'abc', 'Infinity', 'NaN', '-Infinity', '1.2.3'];
    for (final text in invalid) {
      test('"$text" is not a finite number', () {
        expect(parseDecimal(text), isNull);
      });
    }

    test('zero and negatives parse — the caller checks > 0', () {
      expect(parseDecimal('0'), 0.0);
      expect(parseDecimal('-5'), -5.0);
    });
  });

  group('formatDecimal (AC-06)', () {
    const cases = [
      (250.0, '250'),
      (0.5, '0.5'),
      (2.0, '2'),
      (1.5, '1.5'),
      (0.0000001, '0.0000001'),
      (1.5e-7, '0.00000015'),
      (1e20, '100000000000000000000'),
      (1.5e22, '15000000000000000000000'),
    ];
    for (final (value, text) in cases) {
      test('$value is shown as "$text"', () {
        expect(formatDecimal(value), text);
      });
    }

    test('the shown text parses back to the same value', () {
      for (final value in [1e20, 9.3e18, 1.5e22, 1e-7, 1.5e-7, 2.0, 0.5]) {
        expect(parseDecimal(formatDecimal(value)), value);
      }
    });
  });
}
