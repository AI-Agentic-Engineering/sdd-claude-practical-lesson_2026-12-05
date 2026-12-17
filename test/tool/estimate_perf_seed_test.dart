import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/features/doses/data/drift_dose_repository.dart';
import 'package:medicine_level_tracker/features/medicines/data/drift_medicine_repository.dart';

import '../../tool/estimate_perf_seed.dart';

void main() {
  late AppDatabase db;
  final now = DateTime.utc(2026, 3, 14, 16, 0, 30);

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('seeds exactly 20 Medicines and 10,000 Doses, all in the past and '
      'spread over every Medicine', () async {
    await seedEstimatePerf(db, now: now);

    final medicines = await DriftMedicineRepository(db).watchAll().first;
    // Reading them as entities also proves whole-minute UTC times.
    final doses = await DriftDoseRepository(db).watchAll().first;
    expect(medicines, hasLength(20));
    expect(doses, hasLength(10000));
    expect(doses.every((d) => !d.takenAt.isAfter(now)), isTrue);
    expect(doses.map((d) => d.medicineId).toSet(), {
      for (final m in medicines) m.id,
    });
  });

  test('a second call adds nothing', () async {
    await seedEstimatePerf(db, now: now);
    await seedEstimatePerf(db, now: now.add(const Duration(days: 1)));

    expect(await DriftMedicineRepository(db).watchAll().first, hasLength(20));
    expect(await DriftDoseRepository(db).watchAll().first, hasLength(10000));
  });

  test('the entry point never opens the owner\'s real database', () {
    final source = File('tool/estimate_perf_main.dart').readAsStringSync();

    expect(source, contains("name: 'estimate_perf'"));
    expect(source, isNot(contains('medicine_level_tracker\'')));
    expect(source, isNot(contains('AppDatabase()')));
    expect(source, contains('appDatabaseProvider.overrideWith'));
  });
}
