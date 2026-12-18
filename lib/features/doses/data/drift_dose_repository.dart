import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../../core/db/app_database.dart';
import '../domain/dose.dart';
import '../domain/dose_repository.dart';
import 'dose_mapper.dart';

/// [DoseRepository] over the drift `doses` table.
class DriftDoseRepository implements DoseRepository {
  DriftDoseRepository(this._db);

  final AppDatabase _db;

  /// The Dose history of one Medicine: newest `taken_at` first, then the
  /// later-logged (greater v7 `id`) first. Served by the
  /// `doses_medicine_id_taken_at_id` index without a sort step.
  @visibleForTesting
  SimpleSelectStatement<$DosesTable, DoseRow> historyQuery(String medicineId) =>
      _db.select(_db.doses)
        ..where((d) => d.medicineId.equals(medicineId))
        ..orderBy([
          (d) => OrderingTerm.desc(d.takenAt),
          (d) => OrderingTerm.desc(d.id),
        ]);

  @override
  Stream<List<Dose>> watchForMedicine(String medicineId) => historyQuery(
    medicineId,
  ).watch().map((rows) => [for (final row in rows) row.toDomain()]);

  @override
  Stream<List<Dose>> watchAll() => _db
      .select(_db.doses)
      .watch()
      .map((rows) => [for (final row in rows) row.toDomain()]);

  @override
  Future<Dose?> findById(String id) async {
    final query = _db.select(_db.doses)..where((d) => d.id.equals(id));
    return (await query.getSingleOrNull())?.toDomain();
  }

  @override
  Future<int> countForMedicine(String medicineId) {
    final count = _db.doses.id.count();
    final query = _db.selectOnly(_db.doses)
      ..addColumns([count])
      ..where(_db.doses.medicineId.equals(medicineId));
    return query.map((row) => row.read(count)!).getSingle();
  }

  @override
  Future<void> insert(Dose dose) =>
      _db.into(_db.doses).insert(dose.toCompanion());

  @override
  Future<void> update(Dose dose) async {
    final updated = await (_db.update(
      _db.doses,
    )..where((d) => d.id.equals(dose.id))).write(dose.toCorrectionCompanion());
    if (updated != 1) {
      throw StateError('No Dose with id ${dose.id} to update');
    }
  }

  @override
  Future<void> delete(String id) =>
      (_db.delete(_db.doses)..where((d) => d.id.equals(id))).go();
}
