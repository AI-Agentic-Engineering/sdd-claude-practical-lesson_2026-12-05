import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift/isolate.dart' show DriftRemoteException;

import '../../../core/db/app_database.dart';
import '../domain/medicine.dart';
import '../domain/medicine_failure.dart';
import '../domain/medicine_repository.dart';
import 'medicine_mapper.dart';

/// [MedicineRepository] over the drift `medicines` table.
class DriftMedicineRepository implements MedicineRepository {
  DriftMedicineRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Medicine>> watchAll() {
    final query = _db.select(_db.medicines)
      ..orderBy([(m) => OrderingTerm.asc(m.nameKey)]);
    return query.watch().map(
      (rows) => [for (final row in rows) row.toDomain()],
    );
  }

  @override
  Future<Medicine?> findById(String id) async {
    final query = _db.select(_db.medicines)..where((m) => m.id.equals(id));
    return (await query.getSingleOrNull())?.toDomain();
  }

  @override
  Future<String?> findIdByNameKey(String key) {
    final query = _db.selectOnly(_db.medicines)
      ..addColumns([_db.medicines.id])
      ..where(_db.medicines.nameKey.equals(key));
    return query.map((row) => row.read(_db.medicines.id)).getSingleOrNull();
  }

  @override
  Future<DuplicateName?> insert(Medicine medicine) => _guardDuplicate(
    () => _db.into(_db.medicines).insert(medicine.toCompanion()),
  );

  @override
  Future<DuplicateName?> update(Medicine medicine) => _guardDuplicate(() async {
    final updated = await (_db.update(
      _db.medicines,
    )..where((m) => m.id.equals(medicine.id))).write(medicine.toCompanion());
    if (updated != 1) {
      throw StateError('No Medicine with id ${medicine.id} to update');
    }
  });

  @override
  Future<void> delete(String id) =>
      (_db.delete(_db.medicines)..where((m) => m.id.equals(id))).go();

  /// Maps a UNIQUE violation of `medicines_name_key` to [DuplicateName];
  /// every other error is rethrown (it surfaces as `AsyncValue.error`).
  Future<DuplicateName?> _guardDuplicate(Future<void> Function() write) async {
    try {
      await write();
      return null;
    } on Object catch (error) {
      if (_isNameKeyViolation(error)) return const DuplicateName();
      rethrow;
    }
  }

  static const _sqliteConstraintUnique = 2067;

  static bool _isNameKeyViolation(Object error) {
    // drift_flutter runs the database on a background isolate, which wraps
    // the SqliteException in a DriftRemoteException.
    final cause = error is DriftRemoteException ? error.remoteCause : error;
    return cause is SqliteException &&
        cause.extendedResultCode == _sqliteConstraintUnique &&
        cause.message.contains('medicines.name_key');
  }
}
