// drift's `check()` refers to the column being declared, by design.
// ignore_for_file: recursive_getters

import 'package:drift/drift.dart';

import 'medicines_table.dart';

/// The Dose log (dose-log data-model.md, ADR-0001 of dose-log).
///
/// Every Dose belongs to a registered Medicine: deleting the Medicine deletes
/// its Doses in the same statement (`ON DELETE CASCADE`). `taken_at` is drift's
/// default `dateTime()` storage, UTC unix seconds, always a whole minute. The
/// index serves the history (newest first, same-minute tie by id), the delete
/// warning's count and the cascade lookup. CHECKs back the domain validation.
// Rows are `DoseRow`; the domain entity is `Dose` (mapped in data/).
@DataClassName('DoseRow')
@TableIndex(
  name: 'doses_medicine_id_taken_at_id',
  columns: {#medicineId, #takenAt, #id},
)
class Doses extends Table {
  TextColumn get id => text()();

  TextColumn get medicineId =>
      text().references(Medicines, #id, onDelete: KeyAction.cascade)();

  RealColumn get amountMg => real().check(amountMg.isBiggerThanValue(0))();

  DateTimeColumn get takenAt =>
      dateTime().check(const CustomExpression<bool>('"taken_at" % 60 = 0'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
