import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/features/medicines/data/drift_medicine_repository.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_failure.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_name.dart';

/// A fixed UUID v7 for fixtures; vary the last digits per Medicine.
const fixtureId = '01938f6e-0000-7000-8000-000000000001';

String fixtureIdFor(int n) =>
    '01938f6e-0000-7000-8000-${n.toString().padLeft(12, '0')}';

/// A domain Medicine for tests (data-model.md §Test fixtures).
Medicine medicine({
  String? id,
  String name = 'Ibuprofen',
  double amount = 2,
  HalfLifeUnit unit = HalfLifeUnit.hours,
}) => Medicine(
  id: id ?? fixtureId,
  name: switch (MedicineName.parse(name)) {
    Valid(:final value) => value,
    Invalid() => throw ArgumentError.value(name, 'name', 'invalid fixture'),
  },
  halfLife: HalfLife(amount, unit),
);

/// Inserts through the real drift repository, so `name_key` is always
/// written by the real mapper.
Future<void> seedMedicines(AppDatabase db, List<Medicine> medicines) async {
  final repository = DriftMedicineRepository(db);
  for (final m in medicines) {
    final duplicate = await repository.insert(m);
    if (duplicate != null) throw StateError('duplicate fixture ${m.name}');
  }
}
