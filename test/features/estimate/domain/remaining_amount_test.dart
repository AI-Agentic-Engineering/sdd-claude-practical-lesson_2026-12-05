import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose.dart';
import 'package:medicine_level_tracker/features/estimate/domain/estimate.dart';
import 'package:medicine_level_tracker/features/estimate/domain/remaining_amount.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine.dart';

import '../../doses/dose_fixtures.dart';
import '../../medicines/medicine_fixtures.dart';

/// The hand-calculated reference cases (spec §6, accuracy: within 0.01 mg).
void main() {
  final ibuprofen = medicine(id: fixtureIdFor(1), amount: 4);
  final paracetamol = medicine(id: fixtureIdFor(2), name: 'Paracetamol');

  DateTime march(int day, int hour, [int minute = 0]) =>
      DateTime.utc(2026, 3, day, hour, minute);

  var nextDose = 0;
  setUp(() => nextDose = 0);

  Dose taken(DateTime at, {Medicine? of, double mg = 100}) => dose(
    id: doseIdFor(++nextDose),
    medicineId: (of ?? ibuprofen).id,
    amountMg: mg,
    takenAt: at,
  );

  Estimate estimate(
    List<Dose> doses,
    DateTime moment, {
    List<Medicine>? medicines,
  }) => calculateEstimate(
    medicines: medicines ?? [ibuprofen],
    doses: doses,
    moment: moment,
  );

  void expectRow(EstimateRow row, double mg, int dosesCounted) {
    expect(row.remainingMg, closeTo(mg, 0.01));
    expect(row.dosesCounted, dosesCounted);
  }

  test('AC-01: one Dose decays by half every Half-life; a Medicine without '
      'Doses has 0', () {
    final result = estimate(
      [taken(march(1, 8))],
      march(1, 16),
      medicines: [ibuprofen, paracetamol],
    );

    expect(result.rows.map((r) => r.medicine), [ibuprofen, paracetamol]);
    expectRow(result.rows[0], 25, 1);
    expect(result.rows[1].remainingMg, 0);
    expect(result.rows[1].dosesCounted, 0);
  });

  test('AC-01: the rows keep the order of the Medicines received', () {
    final result = estimate(
      [taken(march(1, 8))],
      march(1, 16),
      medicines: [paracetamol, ibuprofen],
    );

    expect(result.rows.map((r) => r.medicine), [paracetamol, ibuprofen]);
    expectRow(result.rows[1], 25, 1);
  });

  test('AC-02: repeated Doses add up', () {
    final result = estimate([
      taken(march(1, 8)),
      taken(march(1, 12)),
    ], march(1, 16));

    expectRow(result.rows.single, 75, 2);
  });

  test('AC-02b: the amount depends on the real time elapsed', () {
    // 08:00 in Kyiv (UTC+2) and 15:00 in Warsaw (UTC+1), 8 hours later.
    final result = estimate([taken(march(1, 6))], march(1, 14));

    expectRow(result.rows.single, 25, 1);
  });

  group('AC-08: only Doses at or before the moment count', () {
    test('at 12:00 only the 08:00 Dose is counted', () {
      final result = estimate([
        taken(march(1, 8)),
        taken(march(1, 20)),
      ], march(1, 12));

      expectRow(result.rows.single, 50, 1);
    });

    test('before every Dose: 0 with 0 Doses counted', () {
      final result = estimate([
        taken(march(1, 8)),
        taken(march(1, 20)),
      ], march(1, 7, 59));

      expect(result.rows.single.remainingMg, 0);
      expect(result.rows.single.dosesCounted, 0);
    });

    test('a Dose exactly at the moment counts in full, one a minute later '
        'does not', () {
      final result = estimate([
        taken(march(1, 8)),
        taken(march(1, 8, 1)),
      ], march(1, 8));

      expect(result.rows.single.remainingMg, 100);
      expect(result.rows.single.dosesCounted, 1);
    });
  });

  test('AC-09: a future moment only decays the logged Doses', () {
    // It is 10:00; the calculation needs only the moment, 16:00.
    final result = estimate([taken(march(1, 8))], march(1, 16));

    expectRow(result.rows.single, 25, 1);
  });

  test('AC-05b: whether any Dose is logged ignores the moment', () {
    expect(estimate([], march(1, 8)).anyDoseLogged, isFalse);
    expect(
      estimate([taken(march(1, 8))], march(1, 7)).anyDoseLogged,
      isTrue,
      reason: 'a Dose after the moment is still a logged Dose',
    );
  });

  group('AC-11: extreme Half-lives and Doses give a usable amount', () {
    EstimateRow rowFor(Medicine extreme, List<Dose> doses, [DateTime? at]) {
      final result = estimate(
        [...doses, taken(march(1, 8))],
        at ?? march(1, 16),
        medicines: [extreme, ibuprofen],
      );
      expect(result.rows.every((r) => !r.remainingMg.isNaN), isTrue);
      if (at == null) expectRow(result.rows[1], 25, 1);
      return result.rows[0];
    }

    Medicine extreme(double amount, HalfLifeUnit unit) => medicine(
      id: fixtureIdFor(9),
      name: 'Extreme',
      amount: amount,
      unit: unit,
    );

    for (final hours in [0.000001, 1e-300]) {
      test('a Half-life of $hours hours leaves less than 0.01 mg', () {
        final fast = extreme(hours, HalfLifeUnit.hours);
        final row = rowFor(fast, [taken(march(0, 8), of: fast)]);

        expect(row.remainingMg, inInclusiveRange(0, 0.0099));
        expect(row.dosesCounted, 1);
      });
    }

    for (final days in [1e10, 1e300, double.maxFinite]) {
      test('a Half-life of $days days keeps 100 mg', () {
        final slow = extreme(days, HalfLifeUnit.days);
        final row = rowFor(slow, [taken(march(0, 8), of: slow)]);

        expectRow(row, 100, 1);
      });
    }

    test('two Doses of 1e308 mg give more than 1,000,000 mg', () {
      final huge = extreme(4, HalfLifeUnit.hours);
      final at = march(1, 8);
      final row = rowFor(huge, [
        taken(at, of: huge, mg: 1e308),
        taken(at, of: huge, mg: 1e308),
      ], at);

      expect(row.remainingMg, greaterThan(1000000));
      expect(row.dosesCounted, 2);
    });

    test('a Dose exactly at the moment counts in full even with a Half-life '
        'of 1e-300 hours', () {
      final fastest = extreme(1e-300, HalfLifeUnit.hours);
      final row = rowFor(fastest, [taken(march(1, 16), of: fastest)]);

      expect(row.remainingMg, 100);
    });
  });

  test('AC-13: a new Half-life applies to every Dose', () {
    final doses = [taken(march(1, 8)), taken(march(1, 12))];
    final changed = ibuprofen.copyWith(
      halfLife: const HalfLife(8, HalfLifeUnit.hours),
    );

    final result = estimate(doses, march(1, 16), medicines: [changed]);

    expectRow(result.rows.single, 120.71, 2);
  });
}
