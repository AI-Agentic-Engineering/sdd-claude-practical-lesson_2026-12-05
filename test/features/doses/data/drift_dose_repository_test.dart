import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/features/doses/data/drift_dose_repository.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_amount.dart';
import 'package:medicine_level_tracker/features/medicines/data/drift_medicine_repository.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_name.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_failure.dart';

import '../../medicines/medicine_fixtures.dart';
import '../dose_fixtures.dart';

void main() {
  late AppDatabase db;
  late DriftDoseRepository repository;

  final ibuprofen = medicine(id: fixtureIdFor(1), name: 'Ibuprofen');
  final paracetamol = medicine(id: fixtureIdFor(2), name: 'Paracetamol');

  DateTime march(int day, int hour, [int minute = 0]) =>
      DateTime.utc(2026, 3, day, hour, minute);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftDoseRepository(db);
    await seedMedicines(db, [ibuprofen, paracetamol]);
  });

  tearDown(() => db.close());

  test(
    'AC-06: the history lists only that Medicine\'s Doses, newest first',
    () async {
      final first = dose(
        id: doseIdFor(1),
        medicineId: ibuprofen.id,
        takenAt: march(1, 8),
      );
      final second = dose(
        id: doseIdFor(2),
        medicineId: ibuprofen.id,
        amountMg: 150,
        takenAt: march(1, 14),
      );
      final third = dose(
        id: doseIdFor(3),
        medicineId: ibuprofen.id,
        takenAt: march(2, 8),
      );
      final other = dose(
        id: doseIdFor(4),
        medicineId: paracetamol.id,
        amountMg: 500,
        takenAt: march(1, 9),
      );
      await seedDoses(db, [first, other, third, second]);

      expect(await repository.watchForMedicine(ibuprofen.id).first, [
        third,
        second,
        first,
      ]);
    },
  );

  test(
    'AC-02b: two Doses in the same minute list the later-logged first',
    () async {
      final earlier = dose(id: doseIdFor(1), medicineId: ibuprofen.id);
      final later = dose(id: doseIdFor(2), medicineId: ibuprofen.id);
      await seedDoses(db, [earlier, later]);

      expect(await repository.watchForMedicine(ibuprofen.id).first, [
        later,
        earlier,
      ]);
    },
  );

  test('taken-at reads back as the same UTC instant', () async {
    await seedDoses(db, [
      dose(medicineId: ibuprofen.id, takenAt: march(1, 8, 41)),
    ]);

    final read = await repository.findById(doseFixtureId);
    expect(read!.takenAt.isUtc, isTrue);
    expect(read.takenAt, march(1, 8, 41));
  });

  test('findById of an unknown id is null', () async {
    expect(await repository.findById(doseIdFor(99)), isNull);
  });

  test('AC-01: an inserted Dose appears on the watched history', () async {
    final history = repository.watchForMedicine(ibuprofen.id);
    expect(await history.first, isEmpty);

    final logged = dose(medicineId: ibuprofen.id);
    await repository.insert(logged);

    expect(await history.first, [logged]);
  });

  test(
    'AC-09: update keeps the id and the row count, and never the Medicine',
    () async {
      final original = dose(medicineId: ibuprofen.id, amountMg: 2500);
      await seedDoses(db, [original]);

      // Even a Dose carrying another Medicine id must not move it.
      await repository.update(
        dose(
          medicineId: paracetamol.id,
          amountMg: 250,
          takenAt: march(1, 7, 30),
        ),
      );

      expect(await repository.watchForMedicine(ibuprofen.id).first, [
        original.copyWith(amount: DoseAmount(250), takenAt: march(1, 7, 30)),
      ]);
      expect(await repository.watchForMedicine(paracetamol.id).first, isEmpty);
    },
  );

  test('updating a Dose that no longer exists is unexpected', () {
    expect(repository.update(dose(medicineId: ibuprofen.id)), throwsStateError);
  });

  test('AC-11: delete removes only that Dose', () async {
    final kept = dose(id: doseIdFor(1), medicineId: ibuprofen.id);
    final removed = dose(id: doseIdFor(2), medicineId: ibuprofen.id);
    await seedDoses(db, [kept, removed]);

    await repository.delete(removed.id);

    expect(await repository.watchForMedicine(ibuprofen.id).first, [kept]);
  });

  test('AC-12: countForMedicine counts that Medicine\'s Doses', () async {
    await seedDoses(db, [
      dose(id: doseIdFor(1), medicineId: ibuprofen.id),
      dose(id: doseIdFor(2), medicineId: ibuprofen.id),
      dose(id: doseIdFor(3), medicineId: ibuprofen.id),
      dose(id: doseIdFor(4), medicineId: paracetamol.id),
    ]);

    expect(await repository.countForMedicine(ibuprofen.id), 3);
    expect(await repository.countForMedicine(paracetamol.id), 1);
    expect(await repository.countForMedicine(fixtureIdFor(9)), 0);
  });

  test('renaming the Medicine leaves its Doses unchanged', () async {
    final logged = dose(medicineId: ibuprofen.id);
    await seedDoses(db, [logged]);

    final renamed = ibuprofen.copyWith(
      name: (MedicineName.parse('Ibuprofen 400') as Valid<MedicineName>).value,
    );
    await DriftMedicineRepository(db).update(renamed);

    expect(await repository.watchForMedicine(ibuprofen.id).first, [logged]);
  });

  test(
    'AC-13: after the Medicine is deleted its history emits an empty list',
    () async {
      await seedDoses(db, [dose(medicineId: ibuprofen.id)]);
      final history = repository.watchForMedicine(ibuprofen.id);
      expect(await history.first, hasLength(1));

      await DriftMedicineRepository(db).delete(ibuprofen.id);

      expect(await history.first, isEmpty);
    },
  );

  test(
    'a Dose for an unknown Medicine is refused (a bug, not a user error)',
    () {
      expect(
        repository.insert(dose(medicineId: fixtureIdFor(9))),
        throwsA(isA<SqliteException>()),
      );
    },
  );

  test('the history query uses the doses_medicine_id_taken_at_id index and '
      'needs no temp B-tree to sort', () async {
    final query = repository.historyQuery(ibuprofen.id).constructQuery();
    final plan = await db
        .customSelect(
          'EXPLAIN QUERY PLAN ${query.sql}',
          variables: [for (final v in query.boundVariables) Variable(v)],
        )
        .map((row) => row.read<String>('detail'))
        .get();

    expect(plan.join('\n'), contains('doses_medicine_id_taken_at_id'));
    expect(plan.join('\n'), isNot(contains('TEMP B-TREE')));
  });
}
