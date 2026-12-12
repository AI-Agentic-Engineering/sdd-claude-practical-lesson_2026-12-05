import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_amount.dart';

void main() {
  final takenAt = DateTime.utc(2026, 3, 1, 8);

  Dose dose({
    String id = 'd1',
    String medicineId = 'm1',
    double mg = 250,
    DateTime? at,
  }) => Dose(
    id: id,
    medicineId: medicineId,
    amount: DoseAmount(mg),
    takenAt: at ?? takenAt,
  );

  test('Doses with the same fields are equal', () {
    expect(dose(), dose());
    expect(dose().hashCode, dose().hashCode);
  });

  test('any differing field makes Doses differ', () {
    expect(dose(), isNot(dose(id: 'd2')));
    expect(dose(), isNot(dose(medicineId: 'm2')));
    expect(dose(), isNot(dose(mg: 150)));
    expect(dose(), isNot(dose(at: DateTime.utc(2026, 3, 1, 9))));
  });

  test('takenAt must be UTC', () {
    expect(
      () => dose(at: DateTime(2026, 3, 1, 8)),
      throwsA(isA<AssertionError>()),
    );
  });

  test('takenAt must be a whole minute', () {
    expect(
      () => dose(at: DateTime.utc(2026, 3, 1, 8, 0, 30)),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => dose(at: DateTime.utc(2026, 3, 1, 8, 0, 0, 1)),
      throwsA(isA<AssertionError>()),
    );
  });

  test('copyWith keeps the id and Medicine (AC-09)', () {
    final corrected = dose().copyWith(
      amount: DoseAmount(150),
      takenAt: DateTime.utc(2026, 3, 1, 7, 30),
    );
    expect(corrected.id, 'd1');
    expect(corrected.medicineId, 'm1');
    expect(corrected.amount, DoseAmount(150));
    expect(corrected.takenAt, DateTime.utc(2026, 3, 1, 7, 30));
  });
}
