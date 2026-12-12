import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/features/doses/data/drift_dose_repository.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_amount.dart';

/// A fixed UUID v7 for Dose fixtures; vary the last digits per Dose.
const doseFixtureId = '01938f6e-0000-7000-8000-000000000101';

/// Fixture ids in v7 order: `doseIdFor(1)` sorts before `doseIdFor(2)`.
String doseIdFor(int n) =>
    '01938f6e-0000-7000-8000-${(100 + n).toString().padLeft(12, '0')}';

/// A domain Dose for tests (data-model.md §Test fixtures).
Dose dose({
  String? id,
  required String medicineId,
  double amountMg = 250,
  DateTime? takenAt,
}) => Dose(
  id: id ?? doseFixtureId,
  medicineId: medicineId,
  amount: DoseAmount(amountMg),
  takenAt: takenAt ?? DateTime.utc(2026, 3, 1, 8),
);

/// Inserts through the real drift repository. Seed the parent Medicines
/// first with `seedMedicines`.
Future<void> seedDoses(AppDatabase db, List<Dose> doses) async {
  final repository = DriftDoseRepository(db);
  for (final d in doses) {
    await repository.insert(d);
  }
}
