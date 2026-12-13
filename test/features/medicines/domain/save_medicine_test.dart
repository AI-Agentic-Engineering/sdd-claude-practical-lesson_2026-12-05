import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_failure.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_name.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_repository.dart';
import 'package:medicine_level_tracker/features/medicines/domain/save_medicine.dart';

/// In-memory repository: exercises the domain rules, not persistence.
class FakeMedicineRepository implements MedicineRepository {
  final rows = <String, Medicine>{};
  int writes = 0;
  Object? failWith;

  @override
  Stream<List<Medicine>> watchAll() => Stream.value(
    rows.values.toList()..sort((a, b) => a.name.key.compareTo(b.name.key)),
  );

  @override
  Future<Medicine?> findById(String id) async => rows[id];

  @override
  Future<String?> findIdByNameKey(String key) async {
    for (final m in rows.values) {
      if (m.name.key == key) return m.id;
    }
    return null;
  }

  @override
  Future<DuplicateName?> insert(Medicine medicine) async {
    if (failWith != null) throw failWith!;
    writes++;
    rows[medicine.id] = medicine;
    return null;
  }

  @override
  Future<DuplicateName?> update(Medicine medicine) async {
    if (failWith != null) throw failWith!;
    writes++;
    rows[medicine.id] = medicine;
    return null;
  }

  @override
  Future<void> delete(String id) async => rows.remove(id);
}

const ibuprofenId = '01938f6e-0000-7000-8000-000000000001';
const paracetamolId = '01938f6e-0000-7000-8000-000000000002';
const newId = '01938f6e-0000-7000-8000-0000000000ff';

Medicine medicine(String id, String name, double amount, HalfLifeUnit unit) =>
    Medicine(
      id: id,
      name: (MedicineName.parse(name) as Valid<MedicineName>).value,
      halfLife: HalfLife(amount, unit),
    );

void main() {
  late FakeMedicineRepository repo;
  late SaveMedicine save;
  late int idsIssued;

  setUp(() {
    repo = FakeMedicineRepository();
    idsIssued = 0;
    save = SaveMedicine(
      repo,
      newId: () {
        idsIssued++;
        return newId;
      },
    );
  });

  void seedIbuprofen() => repo.rows[ibuprofenId] = medicine(
    ibuprofenId,
    'Ibuprofen',
    2,
    HalfLifeUnit.hours,
  );

  void seedParacetamol() => repo.rows[paracetamolId] = medicine(
    paracetamolId,
    'Paracetamol',
    2,
    HalfLifeUnit.hours,
  );

  group('add', () {
    test(
      'AC-01: a valid medicine is saved as a new medicine with a fresh id',
      () async {
        final result = await save(
          nameText: 'Ibuprofen',
          amountText: '2',
          unit: HalfLifeUnit.hours,
        );

        final expected = medicine(newId, 'Ibuprofen', 2, HalfLifeUnit.hours);
        expect(result, SaveResult.saved(expected));
        expect(repo.rows.values, [expected]);
        expect(idsIssued, 1);
      },
    );

    test('surrounding spaces in the name are trimmed before saving', () async {
      await save(
        nameText: '  Ibuprofen  ',
        amountText: '2',
        unit: HalfLifeUnit.hours,
      );

      expect(repo.rows.values.single.name.value, 'Ibuprofen');
    });

    for (final amount in ['', '0', '-1', 'abc', '   ']) {
      test(
        'AC-02: Half-life "$amount" is refused and nothing is written',
        () async {
          final result = await save(
            nameText: 'Ibuprofen',
            amountText: amount,
            unit: HalfLifeUnit.hours,
          );

          expect(result, const SaveResult.rejected([InvalidHalfLife()]));
          expect(repo.writes, 0);
        },
      );
    }

    for (final name in ['', '   ', 'a' * 101]) {
      test(
        'AC-03: name of ${name.length} chars is refused, nothing written',
        () async {
          final result = await save(
            nameText: name,
            amountText: '2',
            unit: HalfLifeUnit.hours,
          );

          expect(result, const SaveResult.rejected([InvalidName()]));
          expect(repo.writes, 0);
        },
      );
    }

    test('an invalid name and Half-life are both reported together', () async {
      final result = await save(
        nameText: ' ',
        amountText: '0',
        unit: HalfLifeUnit.hours,
      );

      expect(
        result,
        const SaveResult.rejected([InvalidName(), InvalidHalfLife()]),
      );
      expect(repo.writes, 0);
    });

    test('AC-04: "ibuprofen " is refused when "Ibuprofen" exists', () async {
      seedIbuprofen();

      final result = await save(
        nameText: 'ibuprofen ',
        amountText: '2',
        unit: HalfLifeUnit.hours,
      );

      expect(result, const SaveResult.rejected([DuplicateName()]));
      expect(repo.writes, 0);
      expect(repo.rows, hasLength(1));
    });

    test('AC-04: "ібупрофен " is refused when "Ібупрофен" exists', () async {
      repo.rows[ibuprofenId] = medicine(
        ibuprofenId,
        'Ібупрофен',
        2,
        HalfLifeUnit.hours,
      );

      final result = await save(
        nameText: 'ібупрофен ',
        amountText: '2',
        unit: HalfLifeUnit.hours,
      );

      expect(result, const SaveResult.rejected([DuplicateName()]));
      expect(repo.writes, 0);
    });

    test(
      'a UNIQUE violation reported by the repository is a DuplicateName',
      () async {
        final racing = _RacingRepository();
        final result = await SaveMedicine(racing, newId: () => newId)(
          nameText: 'Ibuprofen',
          amountText: '2',
          unit: HalfLifeUnit.hours,
        );

        expect(result, const SaveResult.rejected([DuplicateName()]));
      },
    );

    test(
      'an unexpected storage failure propagates (not a MedicineFailure)',
      () async {
        repo.failWith = StateError('disk full');

        expect(
          save(
            nameText: 'Ibuprofen',
            amountText: '2',
            unit: HalfLifeUnit.hours,
          ),
          throwsA(isA<StateError>()),
        );
      },
    );
  });

  group('edit', () {
    test(
      'AC-07 / AC-09: changing the Half-life updates the same medicine',
      () async {
        seedIbuprofen();

        final result = await save(
          id: ibuprofenId,
          nameText: 'Ibuprofen',
          amountText: '4',
          unit: HalfLifeUnit.hours,
        );

        final expected = medicine(
          ibuprofenId,
          'Ibuprofen',
          4,
          HalfLifeUnit.hours,
        );
        expect(result, SaveResult.saved(expected));
        expect(repo.rows.values, [expected]);
        expect(idsIssued, 0);
      },
    );

    test(
      'AC-09: renaming keeps the id and leaves no entry under the old name',
      () async {
        seedIbuprofen();

        await save(
          id: ibuprofenId,
          nameText: 'Ibuprofen Forte',
          amountText: '2',
          unit: HalfLifeUnit.hours,
        );

        expect(repo.rows.keys, [ibuprofenId]);
        expect(repo.rows[ibuprofenId]!.name.value, 'Ibuprofen Forte');
        expect(await repo.findIdByNameKey('ibuprofen'), isNull);
        expect(idsIssued, 0);
      },
    );

    test('AC-08: renaming "Paracetamol" to "IBUPROFEN" is refused', () async {
      seedIbuprofen();
      seedParacetamol();

      final result = await save(
        id: paracetamolId,
        nameText: 'IBUPROFEN',
        amountText: '2',
        unit: HalfLifeUnit.hours,
      );

      expect(result, const SaveResult.rejected([DuplicateName()]));
      expect(repo.writes, 0);
      expect(repo.rows[paracetamolId]!.name.value, 'Paracetamol');
    });

    test(
      'AC-08: renaming "Ibuprofen" to "IBUPROFEN" (own name) is saved',
      () async {
        seedIbuprofen();
        seedParacetamol();

        final result = await save(
          id: ibuprofenId,
          nameText: 'IBUPROFEN',
          amountText: '2',
          unit: HalfLifeUnit.hours,
        );

        expect(
          result,
          SaveResult.saved(
            medicine(ibuprofenId, 'IBUPROFEN', 2, HalfLifeUnit.hours),
          ),
        );
        expect(repo.rows[ibuprofenId]!.name.value, 'IBUPROFEN');
        expect(repo.rows, hasLength(2));
      },
    );

    for (final (label, name, amount, failure) in [
      ('Half-life', 'Ibuprofen', '0', const InvalidHalfLife()),
      ('name', '  ', '4', const InvalidName()),
    ]) {
      test('AC-08b: an invalid $label is refused like when adding, and the '
          'stored Half-life stays 2 hours', () async {
        seedIbuprofen();

        final result = await save(
          id: ibuprofenId,
          nameText: name,
          amountText: amount,
          unit: HalfLifeUnit.hours,
        );

        expect(result, SaveResult.rejected([failure]));
        expect(repo.writes, 0);
        expect(
          repo.rows[ibuprofenId]!.halfLife,
          const HalfLife(2, HalfLifeUnit.hours),
        );
      });
    }
  });
}

/// A repository whose duplicate check misses but whose index rejects the
/// write: the backstop path of ADR-0002.
class _RacingRepository extends FakeMedicineRepository {
  @override
  Future<DuplicateName?> insert(Medicine medicine) async =>
      const DuplicateName();
}
