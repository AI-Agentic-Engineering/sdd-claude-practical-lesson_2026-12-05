import '../../medicines/domain/medicine_repository.dart';
import 'dose_repository.dart';

/// Deletes a Medicine together with its Doses, after a warning
/// (dose-log ADR-0002, AC-12, AC-13).
///
/// The doses feature owns this so the dependency stays one-way
/// (doses → medicines). The database cascade removes the Doses in the same
/// statement as the Medicine (dose-log ADR-0001).
class DeleteMedicineWithDoses {
  DeleteMedicineWithDoses(this._medicines, this._doses);

  final MedicineRepository _medicines;
  final DoseRepository _doses;

  /// How many Doses the warning says will also be deleted.
  Future<int> countDoses(String medicineId) =>
      _doses.countForMedicine(medicineId);

  /// Deletes the Medicine and its Doses. Call only after the Medicine taker
  /// confirmed the warning, also when it has no Doses.
  Future<void> call(String medicineId) => _medicines.delete(medicineId);
}
