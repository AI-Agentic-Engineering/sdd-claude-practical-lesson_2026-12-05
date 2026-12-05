import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_failure.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_name.dart';

MedicineName valid(String text) {
  final result = MedicineName.parse(text);
  expect(result, isA<Valid<MedicineName>>(), reason: 'for "$text"');
  return (result as Valid<MedicineName>).value;
}

void main() {
  group('MedicineName.parse rejects invalid names (AC-03)', () {
    final cases = {
      'empty': '',
      'only spaces': '   ',
      '101 characters': 'a' * 101,
      '101 emoji': '💊' * 101,
    };

    cases.forEach((label, text) {
      test('$label is InvalidName', () {
        final result = MedicineName.parse(text);

        expect(result, const Invalid<MedicineName>(InvalidName()));
        expect(
          (result as Invalid<MedicineName>).failure.message,
          'The name is required and can be at most 100 characters.',
        );
      });
    });
  });

  group('MedicineName.parse accepts 1–100 user-perceived characters', () {
    test('exactly 100 characters is valid', () {
      expect(valid('a' * 100).value, 'a' * 100);
    });

    test('100 emoji count as 100 characters and are valid', () {
      expect(valid('💊' * 100).value, '💊' * 100);
    });

    test('100 multi-code-point emoji (family) are valid', () {
      const family = '👨‍👩‍👧';
      expect(valid(family * 100).value, family * 100);
    });

    test('one character is valid', () {
      expect(valid('X').value, 'X');
    });

    test('100 characters plus surrounding spaces is valid (trimmed)', () {
      expect(valid('  ${'a' * 100}  ').value, 'a' * 100);
    });
  });

  test('surrounding spaces are trimmed, inner spaces kept', () {
    expect(valid('  Ibuprofen  Forte ').value, 'Ibuprofen  Forte');
  });

  group('name key ignores letter case and surrounding spaces (AC-04)', () {
    test('"ibuprofen " and "Ibuprofen" share a key', () {
      expect(valid('ibuprofen ').key, valid('Ibuprofen').key);
      expect(valid('Ibuprofen').key, 'ibuprofen');
    });

    test('"Ібупрофен" and "ібупрофен " share a key (Cyrillic folds)', () {
      expect(valid('Ібупрофен').key, valid('ібупрофен ').key);
    });

    test('"  Ibuprofen  " has the same key as "ibuprofen"', () {
      expect(valid('  Ibuprofen  ').key, valid('ibuprofen').key);
    });

    test('different names have different keys', () {
      expect(valid('Ibuprofen').key, isNot(valid('Paracetamol').key));
    });
  });

  test('MedicineName has value equality on the trimmed value', () {
    expect(valid('Ibuprofen '), valid('Ibuprofen'));
    expect(valid('Ibuprofen'), isNot(valid('IBUPROFEN')));
  });

  test('Medicine entity has value equality over id, name and half-life', () {
    final a = Medicine(
      id: 'id-1',
      name: valid('Ibuprofen'),
      halfLife: const HalfLife(2, HalfLifeUnit.hours),
    );
    final b = Medicine(
      id: 'id-1',
      name: valid('Ibuprofen'),
      halfLife: const HalfLife(2, HalfLifeUnit.hours),
    );

    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(
      a,
      isNot(
        Medicine(
          id: 'id-2',
          name: valid('Ibuprofen'),
          halfLife: const HalfLife(2, HalfLifeUnit.hours),
        ),
      ),
    );
    expect(
      a.copyWith(halfLife: const HalfLife(4, HalfLifeUnit.hours)).halfLife,
      const HalfLife(4, HalfLifeUnit.hours),
    );
  });
}
