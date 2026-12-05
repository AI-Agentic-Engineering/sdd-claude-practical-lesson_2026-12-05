---
status: Accepted
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead"]
updated_at: "2026-12-05"
feature_size: "S"
ticket: "roadmap step 3 — dose-log"
---

# 0001 — Delete a Medicine's Doses with it through a foreign-key cascade

- **Status:** Accepted
- **Date:** 2026-12-05
- **Deciders:** MykhailoYarushevskyi (owner) with Claude during the `design` pass

## Context

Every Dose belongs to exactly one registered Medicine, so deleting a Medicine deletes its Doses too (CONTEXT invariant). The Medicine taker deletes a Medicine only after a warning that names how many Doses go with it (AC-12), and the old Doses must never come back, even under a new Medicine with the same name (AC-13). This slice adds the `doses` table, which refers to `medicines(id)` (the Medicine's identity, medicines-register §4 choice 3). The decision fixes the shape of that reference. SQLite cannot change a foreign key's action without rebuilding the table, so this choice is costly to reverse, and it is seen by both the `medicines` and the `doses` features (sad.md §4, choice 1).

## Decision drivers

- Spec §6 NFR **Deletion completeness**: 0 Doses left without their Medicine after a Medicine is deleted (AC-12, AC-13), checked by the automated test suite.
- Spec §6 NFR **Durability**: 0 deleted Doses restored. The Medicine and its Doses must disappear together or not at all.
- The scaffold already sets `PRAGMA foreign_keys = ON` in `AppDatabase.beforeOpen`, so SQLite enforces foreign keys today at no extra cost.
- Features talk through domain interfaces, and only a feature's `data/` touches its own tables (CLAUDE.md, P-0002). A deletion that spans two features' tables should not need a shared transaction object across them.

## Considered options

1. **Foreign key with `ON DELETE CASCADE`.** `doses.medicine_id` references `medicines(id)` with `ON DELETE CASCADE`. Deleting the Medicine row is one statement, and SQLite removes its Doses inside that statement.
2. **Foreign key with `ON DELETE RESTRICT`, plus an explicit transaction.** The database refuses to delete a Medicine that still has Doses. A use case opens one drift transaction that deletes the Doses and then the Medicine, which needs a unit-of-work shared by the `medicines` and `doses` repositories.

## Decision outcome

**Chosen:** option 1, `ON DELETE CASCADE`. The database itself guarantees the invariant: no code path, including a future bug, can leave a Dose without its Medicine. The deletion is a single atomic statement, and no transaction object has to cross the feature boundary.

Mechanics:
- drift column: `TextColumn get medicineId => text().references(Medicines, #id, onDelete: KeyAction.cascade)();`, NOT NULL. `data-model` fixes the exact DDL, and the index on `medicine_id` that the Dose history needs anyway (sad.md §7) also serves the cascade lookup.
- `MedicineRepository.delete(id)` (a new method on the step-2 interface) issues one `DELETE FROM medicines WHERE id = ?`. The Doses go with it.
- The warning count comes from `DoseRepository.countForMedicine(id)` and is read when the confirmation opens (ADR-0002). There is one Medicine taker and no background writer, so the count cannot change between the warning and the confirmation.
- drift generates write-propagation rules from the `KeyAction.cascade` reference, so `watch` streams on `doses` re-emit when a Medicine is deleted. Step 4's Estimate view, which reads Doses through the same streams, recalculates without extra wiring.
- Repository tests on `AppDatabase(NativeDatabase.memory())`, which runs `beforeOpen` and so turns foreign keys on: (a) deleting a Medicine with 3 Doses leaves 0 Doses for it and leaves another Medicine's Doses untouched (AC-12, AC-13); (b) inserting a Dose with an unknown `medicine_id` fails; (c) a `watch` on the deleted Medicine's Doses emits an empty list.

## Consequences

**Positive**
- The spec §6 "0 Doses left without their Medicine" is guaranteed by the storage engine, not only by application code.
- Deletion is one statement, atomic by construction, with no cross-feature transaction.
- Step 4 gets stream re-emission for Medicine deletions through drift's generated rules.

**Negative**
- The deletion of Doses is implicit: it does not appear in Dart code, so a reader must know the schema. The `DeleteMedicineWithDoses` use case (ADR-0002) documents it in its doc comment.
- If `PRAGMA foreign_keys` were ever switched off, the cascade would silently stop working. Test (a) above fails in that case.

**Neutral**
- Switching to `RESTRICT` later needs a table rebuild (drift `TableMigration`) and a schema-version bump. It is small at this data scale but not a one-line change.

## Links

- Spec: [[../spec.md]] US-04, AC-12, AC-13; §6 Deletion completeness, Durability
- SAD: [[../sad.md]] §4 (choice 1), §6, §10 QG-1
- Related ADR: [[0002-own-medicine-deletion-in-the-doses-feature]] (who calls the deletion), project [P-0003](../../../adr/0003-persist-locally-in-sqlite-via-drift.md) (drift on SQLite)
