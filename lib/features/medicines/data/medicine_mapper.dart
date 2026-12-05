import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../domain/half_life.dart';
import '../domain/medicine.dart';
import '../domain/medicine_failure.dart';
import '../domain/medicine_name.dart';

/// Turns `medicines` rows into [Medicine] entities and back.
///
/// The only place `name_key` is written: from [MedicineName.key], on every
/// insert and update (ADR-0002).
extension MedicineRowMapper on MedicineRow {
  Medicine toDomain() => Medicine(
    id: id,
    name: switch (MedicineName.parse(name)) {
      Valid(:final value) => value,
      // The CHECKs and the domain keep invalid names out of the table.
      Invalid() => throw StateError('Stored Medicine $id has an invalid name'),
    },
    halfLife: HalfLife(halfLifeAmount, halfLifeUnit),
  );
}

extension MedicineCompanionMapper on Medicine {
  MedicinesCompanion toCompanion() => MedicinesCompanion(
    id: Value(id),
    name: Value(name.value),
    nameKey: Value(name.key),
    halfLifeAmount: Value(halfLife.amount),
    halfLifeUnit: Value(halfLife.unit),
  );
}
