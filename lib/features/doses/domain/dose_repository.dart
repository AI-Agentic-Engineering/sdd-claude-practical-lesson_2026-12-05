import 'dose.dart';

/// Where Doses are kept. The drift implementation lives in `data/`.
abstract interface class DoseRepository {
  /// The Doses of one Medicine, newest `takenAt` first and, within one
  /// minute, the one logged last first (`id` descending) (AC-02b, AC-06).
  /// Re-emitted on each change.
  Stream<List<Dose>> watchForMedicine(String medicineId);

  /// Every Dose of every Medicine, in no promised order (estimate-view
  /// ADR-0001). Re-emitted after each insert, correction and deletion, and
  /// after a Medicine is deleted with its Doses.
  Stream<List<Dose>> watchAll();

  Future<Dose?> findById(String id);

  /// How many Doses [medicineId] has: the delete warning's count (AC-12).
  Future<int> countForMedicine(String medicineId);

  Future<void> insert(Dose dose);

  /// Writes only the amount and the taken-at of the Dose with the same id;
  /// the Medicine is never changed (AC-09).
  Future<void> update(Dose dose);

  Future<void> delete(String id);
}
