import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/features/doses/data/drift_dose_repository.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_amount.dart';

import '../../medicines/medicine_fixtures.dart';
import '../dose_fixtures.dart';

void main() {
  test('AC-14: logged, corrected and deleted Doses come back exactly as last '
      'saved after the database is closed and reopened', () async {
    final dir = Directory.systemTemp.createTempSync('dose_restart_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    final ibuprofen = medicine(id: fixtureIdFor(1), name: 'Ibuprofen');
    final paracetamol = medicine(id: fixtureIdFor(2), name: 'Paracetamol');
    final kept = dose(
      id: doseIdFor(1),
      medicineId: ibuprofen.id,
      takenAt: DateTime.utc(2026, 3, 1, 8),
    );
    final corrected = dose(
      id: doseIdFor(2),
      medicineId: ibuprofen.id,
      amountMg: 2500,
      takenAt: DateTime.utc(2026, 3, 1, 14),
    );
    final deleted = dose(id: doseIdFor(3), medicineId: ibuprofen.id);
    final other = dose(
      id: doseIdFor(4),
      medicineId: paracetamol.id,
      amountMg: 0.5,
      takenAt: DateTime.utc(2026, 3, 2, 21, 15),
    );

    final first = AppDatabase(NativeDatabase(file));
    await seedMedicines(first, [ibuprofen, paracetamol]);
    await seedDoses(first, [kept, corrected, deleted, other]);
    final firstRepository = DriftDoseRepository(first);
    final afterCorrection = corrected.copyWith(
      amount: DoseAmount(250),
      takenAt: DateTime.utc(2026, 3, 1, 13, 30),
    );
    await firstRepository.update(afterCorrection);
    await firstRepository.delete(deleted.id);
    await first.close();

    final reopened = AppDatabase(NativeDatabase(file));
    addTearDown(reopened.close);
    final repository = DriftDoseRepository(reopened);

    expect(await repository.watchForMedicine(ibuprofen.id).first, [
      afterCorrection,
      kept,
    ]);
    expect(await repository.watchForMedicine(paracetamol.id).first, [other]);
    expect(await repository.findById(deleted.id), isNull);
  });
}
