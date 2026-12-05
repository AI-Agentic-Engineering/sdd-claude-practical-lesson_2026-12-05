// drift's `check()` refers to the column being declared, by design.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import '../../features/medicines/domain/half_life.dart';

/// The Medicines register (data-model.md, ADR-0001, ADR-0002).
///
/// `name_key` is `name.trim().toLowerCase()`, written by the repository
/// mapper; its UNIQUE index backstops the duplicate-name rule and is the
/// list's sort key. CHECKs are a backstop behind the domain's validation.
// Rows are `MedicineRow`; the domain entity is `Medicine` (mapped in data/).
@DataClassName('MedicineRow')
@TableIndex(name: 'medicines_name_key', columns: {#nameKey}, unique: true)
class Medicines extends Table {
  TextColumn get id => text()();

  TextColumn get name => text().check(name.length.isBiggerThanValue(0))();

  TextColumn get nameKey => text().check(nameKey.length.isBiggerThanValue(0))();

  RealColumn get halfLifeAmount =>
      real().check(halfLifeAmount.isBiggerThanValue(0))();

  TextColumn get halfLifeUnit => textEnum<HalfLifeUnit>().check(
    halfLifeUnit.isIn(HalfLifeUnit.values.map((u) => u.name)),
  )();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
