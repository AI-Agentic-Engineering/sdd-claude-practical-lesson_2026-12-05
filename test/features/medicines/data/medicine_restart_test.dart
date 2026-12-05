import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/features/medicines/data/drift_medicine_repository.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';

import '../medicine_fixtures.dart';

void main() {
  test('AC-11: saved Medicines come back unchanged after the database is '
      'closed and reopened from the same file', () async {
    final dir = Directory.systemTemp.createTempSync('medicine_restart_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    final saved = [
      medicine(
        id: fixtureIdFor(1),
        name: 'Amiodarone',
        amount: 58,
        unit: HalfLifeUnit.days,
      ),
      medicine(id: fixtureIdFor(2), name: 'Ibuprofen', amount: 1.5),
      medicine(id: fixtureIdFor(3), name: 'paracetamol'),
    ];

    final first = AppDatabase(NativeDatabase(file));
    await seedMedicines(first, saved);
    await first.close();

    final reopened = AppDatabase(NativeDatabase(file));
    addTearDown(reopened.close);
    expect(await DriftMedicineRepository(reopened).watchAll().first, saved);
  });
}
