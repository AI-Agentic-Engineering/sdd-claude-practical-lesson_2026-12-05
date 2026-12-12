import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_amount.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_failure.dart';

void main() {
  const valid = [
    ('250', 250.0),
    ('0.5', 0.5),
    ('0,5', 0.5),
    (' 1,25 ', 1.25),
    ('2500', 2500.0),
  ];
  for (final (text, mg) in valid) {
    test('AC-03: "$text" is a valid amount of $mg mg', () {
      expect(DoseAmount.parse(text), DoseValid(DoseAmount(mg)));
    });
  }

  const invalid = ['', '   ', '0', '-1', 'abc', 'NaN', 'Infinity'];
  for (final text in invalid) {
    test('AC-03: "$text" is rejected with InvalidAmount', () {
      final result = DoseAmount.parse(text);
      expect(result, const DoseInvalid<DoseAmount>(InvalidAmount()));
    });
  }

  test('AC-03: InvalidAmount explains the amount rule', () {
    expect(
      const InvalidAmount().message,
      'The amount must be a positive number of mg.',
    );
  });

  test('AC-04: FutureTime explains the time rule', () {
    expect(
      const FutureTime().message,
      'A Dose can only be logged for a time that has already passed.',
    );
  });

  test('AC-03: NoMedicineChosen explains the Medicine rule', () {
    expect(const NoMedicineChosen().message, 'Choose a Medicine.');
  });

  test('failures compare by type', () {
    expect(const InvalidAmount(), const InvalidAmount());
    expect(const InvalidAmount(), isNot(const FutureTime()));
    expect(const NoMedicineChosen(), isNot(const InvalidAmount()));
  });

  test('amounts compare by mg', () {
    expect(DoseAmount(250), DoseAmount(250.0));
    expect(DoseAmount(250), isNot(DoseAmount(150)));
  });
}
