import 'medicine.dart';
import 'medicine_failure.dart';

/// Where Medicines are kept. The drift implementation lives in `data/`.
abstract interface class MedicineRepository {
  /// Every Medicine, ordered by name key (AC-05), re-emitted on each change.
  Stream<List<Medicine>> watchAll();

  Future<Medicine?> findById(String id);

  /// The id of the Medicine whose name key is [key], if any (ADR-0002).
  Future<String?> findIdByNameKey(String key);

  /// Adds a new Medicine. Returns [DuplicateName] instead of throwing when
  /// the unique name-key index rejects it; `null` when it was written.
  Future<DuplicateName?> insert(Medicine medicine);

  /// Updates the Medicine with the same id in place (AC-09). Returns
  /// [DuplicateName] when the name key belongs to another Medicine.
  Future<DuplicateName?> update(Medicine medicine);

  /// Deletes the Medicine with [id]; the database deletes its Doses in the
  /// same statement (dose-log ADR-0001). An unknown id is a no-op.
  ///
  /// Called only by the doses feature's `DeleteMedicineWithDoses`, after the
  /// Medicine taker confirmed the warning (dose-log ADR-0002, AC-12).
  Future<void> delete(String id);
}
