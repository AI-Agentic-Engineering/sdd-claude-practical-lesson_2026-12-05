import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/features/medicines/data/drift_medicine_repository.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_failure.dart';

import '../medicine_fixtures.dart';

void main() {
  late AppDatabase db;
  late DriftMedicineRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftMedicineRepository(db);
  });

  tearDown(() => db.close());

  Future<List<Map<String, Object?>>> rawRows() async => [
    for (final row
        in await db
            .customSelect('SELECT * FROM medicines ORDER BY name_key')
            .get())
      row.data,
  ];

  final paracetamol = medicine(id: fixtureIdFor(1), name: 'paracetamol');
  final ibuprofen = medicine(id: fixtureIdFor(2), name: 'Ibuprofen');
  final amiodarone = medicine(
    id: fixtureIdFor(3),
    name: 'Amiodarone',
    amount: 58,
    unit: HalfLifeUnit.days,
  );

  test('AC-05: watchAll lists Medicines sorted by name ignoring case, with '
      'amount and unit unchanged', () async {
    await seedMedicines(db, [paracetamol, ibuprofen, amiodarone]);

    expect(await repository.watchAll().first, [
      amiodarone,
      ibuprofen,
      paracetamol,
    ]);
  });

  test('58 days is read back as 58 days (the unit is not converted)', () async {
    await seedMedicines(db, [amiodarone]);

    expect(
      (await repository.findById(amiodarone.id))!.halfLife,
      const HalfLife(58, HalfLifeUnit.days),
    );
  });

  test(
    'the mapper writes name_key from the trimmed, lowercased name',
    () async {
      await seedMedicines(db, [medicine(name: '  Ібупрофен ')]);

      final row = (await rawRows()).single;
      expect(row['name'], 'Ібупрофен');
      expect(row['name_key'], 'ібупрофен');
      expect(row['half_life_unit'], 'hours');
    },
  );

  test('findById returns null for an unknown id', () async {
    expect(await repository.findById(fixtureIdFor(99)), isNull);
  });

  test('findIdByNameKey finds the id holding a key, or null', () async {
    await seedMedicines(db, [ibuprofen]);

    expect(await repository.findIdByNameKey('ibuprofen'), ibuprofen.id);
    expect(await repository.findIdByNameKey('paracetamol'), isNull);
  });

  test('AC-04: a second insert with the same name key, bypassing the domain '
      'check, is reported as DuplicateName and does not throw', () async {
    await seedMedicines(db, [ibuprofen]);

    final result = await repository.insert(
      medicine(id: fixtureIdFor(5), name: 'ibuprofen '),
    );

    expect(result, const DuplicateName());
    expect(await rawRows(), hasLength(1));
  });

  test('AC-08: the name-key index allows an own case change and blocks '
      "another Medicine's name", () async {
    final paracetamolCap = medicine(id: fixtureIdFor(1), name: 'Paracetamol');
    await seedMedicines(db, [ibuprofen, paracetamolCap]);

    expect(
      await repository.update(medicine(id: ibuprofen.id, name: 'IBUPROFEN')),
      isNull,
    );
    expect(
      await repository.update(
        medicine(id: paracetamolCap.id, name: 'Ibuprofen'),
      ),
      const DuplicateName(),
    );

    final rows = await rawRows();
    expect(rows.map((r) => r['name']), ['IBUPROFEN', 'Paracetamol']);
  });

  test(
    'AC-09: a rename and a Half-life change update the same row in place',
    () async {
      await seedMedicines(db, [ibuprofen]);

      await repository.update(
        medicine(id: ibuprofen.id, name: 'Ibuprofen Forte', amount: 4),
      );

      final rows = await rawRows();
      expect(rows, hasLength(1));
      expect(rows.single['id'], ibuprofen.id);
      expect(rows.single['name'], 'Ibuprofen Forte');
      expect(rows.single['name_key'], 'ibuprofen forte');
      expect(rows.single['half_life_amount'], 4.0);
      expect(await repository.findIdByNameKey('ibuprofen'), isNull);
    },
  );

  test('update of an unknown id is an error, never a silent insert', () {
    expect(
      repository.update(medicine(id: fixtureIdFor(42))),
      throwsA(isA<StateError>()),
    );
  });

  test('watchAll re-emits after an insert and after an update', () async {
    final emissions = <List<String>>[];
    final sub = repository.watchAll().listen(
      (list) => emissions.add([
        for (final m in list) '${m.name.value} ${m.halfLife.amount}',
      ]),
    );
    addTearDown(sub.cancel);

    await pumpEventQueue();
    await repository.insert(ibuprofen);
    await pumpEventQueue();
    await repository.update(medicine(id: ibuprofen.id, amount: 4));
    await pumpEventQueue();

    expect(emissions, [
      <String>[],
      ['Ibuprofen 2.0'],
      ['Ibuprofen 4.0'],
    ]);
  });

  test('an unexpected storage failure is rethrown, not mapped', () async {
    await db.customStatement('DROP TABLE medicines');

    expect(repository.insert(ibuprofen), throwsA(isA<SqliteException>()));
  });

  test('on a background-isolate database (as in the app), a duplicate name '
      'key is still reported as DuplicateName', () async {
    final dir = Directory.systemTemp.createTempSync('medicine_isolate_test');
    final isolateDb = AppDatabase(
      NativeDatabase.createInBackground(File('${dir.path}/app.sqlite')),
    );
    addTearDown(() async {
      await isolateDb.close();
      dir.deleteSync(recursive: true);
    });
    final isolateRepository = DriftMedicineRepository(isolateDb);

    await isolateRepository.insert(ibuprofen);

    expect(
      await isolateRepository.insert(
        medicine(id: fixtureIdFor(5), name: 'IBUPROFEN'),
      ),
      const DuplicateName(),
    );
  });

  group('delete (dose-log ADR-0001/ADR-0002)', () {
    Future<void> seedDose(String id, String medicineId, int hour) => db
        .into(db.doses)
        .insert(
          DosesCompanion.insert(
            id: id,
            medicineId: medicineId,
            amountMg: 250,
            takenAt: DateTime.utc(2026, 3, 1, hour),
          ),
        );

    Future<List<String>> doseIds() async => [
      for (final row
          in await db.customSelect('SELECT id FROM doses ORDER BY id').get())
        row.read<String>('id'),
    ];

    test('AC-12/AC-13: deleting a Medicine with 3 Doses removes them and '
        'leaves other Medicines\' Doses unchanged', () async {
      await seedMedicines(db, [ibuprofen, paracetamol]);
      await seedDose('i1', ibuprofen.id, 8);
      await seedDose('i2', ibuprofen.id, 9);
      await seedDose('i3', ibuprofen.id, 10);
      await seedDose('p1', paracetamol.id, 8);

      await repository.delete(ibuprofen.id);

      expect(await repository.findById(ibuprofen.id), isNull);
      expect(await repository.findById(paracetamol.id), paracetamol);
      expect(await doseIds(), ['p1']);
    });

    test(
      'a watch of the deleted Medicine\'s Doses emits an empty list',
      () async {
        await seedMedicines(db, [ibuprofen]);
        await seedDose('i1', ibuprofen.id, 8);
        final watched = (db.select(
          db.doses,
        )..where((d) => d.medicineId.equals(ibuprofen.id))).watch();
        expect(await watched.first, hasLength(1));

        await repository.delete(ibuprofen.id);

        expect(await watched.first, isEmpty);
      },
    );

    test('AC-13: a Medicine registered later with the same name has none of '
        'the old Doses', () async {
      await seedMedicines(db, [ibuprofen]);
      await seedDose('i1', ibuprofen.id, 8);
      await repository.delete(ibuprofen.id);

      final again = medicine(id: fixtureIdFor(9), name: 'Ibuprofen');
      await seedMedicines(db, [again]);

      expect(await doseIds(), isEmpty);
    });

    test('deleting an unknown id is a no-op', () async {
      await seedMedicines(db, [ibuprofen]);

      await repository.delete(fixtureIdFor(99));

      expect(await repository.watchAll().first, [ibuprofen]);
    });
  });
}
