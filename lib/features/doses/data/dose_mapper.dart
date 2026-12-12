import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../domain/dose.dart';
import '../domain/dose_amount.dart';

/// Turns `doses` rows into [Dose] entities and back.
extension DoseRowMapper on DoseRow {
  /// drift reads integer dates back as local `DateTime`s, so `takenAt` is
  /// converted to UTC here (ADR-0003, data-model.md).
  Dose toDomain() => Dose(
    id: id,
    medicineId: medicineId,
    amount: DoseAmount(amountMg),
    takenAt: takenAt.toUtc(),
  );
}

extension DoseCompanionMapper on Dose {
  /// Every column, for an insert.
  DosesCompanion toCompanion() => DosesCompanion(
    id: Value(id),
    medicineId: Value(medicineId),
    amountMg: Value(amount.mg),
    takenAt: Value(takenAt),
  );

  /// Only what a correction may change: the Medicine is never written
  /// (AC-09, data-model.md).
  DosesCompanion toCorrectionCompanion() =>
      DosesCompanion(amountMg: Value(amount.mg), takenAt: Value(takenAt));
}
