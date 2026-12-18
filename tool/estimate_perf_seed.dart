import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/core/ids/id_generator.dart';
import 'package:medicine_level_tracker/core/time/clock.dart';
import 'package:medicine_level_tracker/core/time/local_minute.dart';
import 'package:medicine_level_tracker/features/doses/data/dose_mapper.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_amount.dart';
import 'package:medicine_level_tracker/features/medicines/data/medicine_mapper.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_failure.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_name.dart';

const _medicineCount = 20;
const _doseCount = 10000;

/// Fills an empty [db] with the data of the estimate's time target (spec §6):
/// 20 Medicines with invented names and 10,000 Doses, one per hour going back
/// from [now]. Does nothing when a Medicine is already there.
Future<void> seedEstimatePerf(AppDatabase db, {required DateTime now}) async {
  final existing = await (db.select(db.medicines)..limit(1)).get();
  if (existing.isNotEmpty) return;

  final ids = IdGenerator(FixedClock(now));
  final medicines = [
    for (var i = 1; i <= _medicineCount; i++)
      Medicine(
        id: ids.next(),
        name: switch (MedicineName.parse(
          'Test medicine ${'$i'.padLeft(2, '0')}',
        )) {
          Valid(:final value) => value,
          Invalid(:final failure) => throw StateError(failure.message),
        },
        halfLife: i.isEven
            ? HalfLife(i / 2, HalfLifeUnit.days)
            : HalfLife(i.toDouble(), HalfLifeUnit.hours),
      ),
  ];
  final newest = truncateToMinute(now);
  final doses = [
    for (var i = 0; i < _doseCount; i++)
      Dose(
        id: ids.next(),
        medicineId: medicines[i % _medicineCount].id,
        amount: DoseAmount(50.0 + i % 10 * 25),
        takenAt: newest.subtract(Duration(hours: i)),
      ),
  ];
  // One batch is one transaction: all of it is seeded, or nothing is.
  await db.batch((batch) {
    batch
      ..insertAll(db.medicines, [for (final m in medicines) m.toCompanion()])
      ..insertAll(db.doses, [for (final d in doses) d.toCompanion()]);
  });
}
