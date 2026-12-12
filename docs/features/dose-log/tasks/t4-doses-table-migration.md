---
id: T4
title: "Create the doses table (schemaVersion 2 → 3) with the cascade foreign key and the history index"
layer: "migration"
deps: []
blocks: ["T6", "T7"]
acs: ["AC-12", "AC-13", "AC-14"]
files_hint: ["lib/core/db/doses_table.dart", "lib/core/db/app_database.dart", "lib/core/db/app_database.g.dart", "drift_schemas/drift_schema_v3.json", "test/core/db/doses_migration_test.dart", "docs/features/dose-log/migrations/01_create_doses.up.sql", "docs/features/dose-log/migrations/01_create_doses.down.sql"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T4 — Create the doses table (schemaVersion 2 → 3) with the cascade foreign key and the history index

## Place in the sequence

- **Blocked by:** nothing · **Blocks:** T6 — Add MedicineRepository.delete and the DeleteMedicineWithDoses use case, T7 — Implement DriftDoseRepository and its mapper, with in-memory, ordering and restart tests · **Wave:** 1 (can start immediately).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to delete a Medicine I no longer track, after being warned that its Doses go with it
> **So that** my list stays tidy without leaving Doses that belong to nothing
>
> — `spec.md §4, US-04, verbatim` · full text: [spec.md](../spec.md)

This task makes the database itself delete a Medicine's Doses with it and keep every saved Dose across restarts.

## Inlined context

> **Chosen:** option 1, `ON DELETE CASCADE`. The database itself guarantees the invariant: no code path, including a future bug, can leave a Dose without its Medicine.
> drift column: `TextColumn get medicineId => text().references(Medicines, #id, onDelete: KeyAction.cascade)();`, NOT NULL.
>
> — `adr/0001, Decision outcome, abridged` · full text: [ADR-0001](../adr/0001-delete-doses-with-their-medicine-by-a-foreign-key-cascade.md)

> A schema change is always these steps, together:
> 1. Add/alter the table class (tables are registered in `@DriftDatabase` in `lib/core/db/app_database.dart`).
> 2. Bump `schemaVersion` and add an `onUpgrade` step for `from < new`.
> 3. `dart run build_runner build --delete-conflicting-outputs` (generated `*.g.dart` files are committed).
> 4. `dart run drift_dev schema dump lib/core/db/app_database.dart drift_schemas/` → `drift_schema_vN.json`.
> 5. Add a migration test under `test/core/db/`.
>
> — `CLAUDE.md, «drift migrations», verbatim` · full text: [CLAUDE.md](../../../../CLAUDE.md)

> `taken_at`: drift `dateTime()` with the default storage (no `build.yaml`, so not text): seconds since the Unix epoch. The mapper must return `takenAt.toUtc()` (drift reads integer dates back as local `DateTime`s).
>
> — `data-model.md §Entities, doses.taken_at, abridged` · full text: [data-model.md](../data-model.md)

> Precondition already met: `PRAGMA foreign_keys = ON` in `AppDatabase.beforeOpen`; step 2's `medicines` table is schemaVersion 2 and live.
>
> — `lib/core/db/app_database.dart, current code, abridged` · full text: [app_database.dart](../../../../lib/core/db/app_database.dart)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

| Column | Type | Constraints | Change |
|---|---|---|---|
| `id` | TEXT | PRIMARY KEY, NOT NULL — UUID v7, never changed; `id DESC` is the same-minute tie-break | added |
| `medicine_id` | TEXT | NOT NULL, FK → `medicines(id)` ON DELETE CASCADE — written on insert, never on update | added |
| `amount_mg` | REAL | NOT NULL, CHECK `amount_mg > 0` | added |
| `taken_at` | INTEGER | NOT NULL, CHECK `taken_at % 60 = 0` — UTC unix seconds, whole minute | added |

— `data-model.md §Entities, table doses, abridged` · full text: [data-model.md](../data-model.md)

Index `doses_medicine_id_taken_at_id` on (`medicine_id`, `taken_at`, `id`) — added. Staged pair (reference DDL; drift owns the live migration):
`docs/features/dose-log/migrations/01_create_doses.up.sql` / `01_create_doses.down.sql`, with the drift step:

```dart
if (from < 3) {
  await m.createTable(doses);
  await m.createIndex(dosesMedicineIdTakenAtId);
}
```

— `migrations/01_create_doses.up.sql, header + DDL, abridged` · full text: [01_create_doses.up.sql](../migrations/01_create_doses.up.sql)

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-12 (US-04) — domain invariant

> **Given** "Ibuprofen" has three logged Doses
> **When** the Medicine taker deletes "Ibuprofen"
> **Then** the app first warns that its 3 Doses will also be deleted, because every Dose belongs to a registered Medicine. It removes "Ibuprofen" and its Doses only after they confirm; if they cancel, nothing changes. A Medicine with no Doses is also deleted only after they confirm
>
> — `spec.md §5, AC-12, verbatim` · full text: [spec.md](../spec.md)

### AC-13 (US-04) — cross-context

> **Given** the Medicine taker has deleted "Ibuprofen" with its Doses, and "Paracetamol" has Doses of its own
> **When** they register a new Medicine named "Ibuprofen" and open its Dose history
> **Then** the history is empty, because the old Doses were deleted with the old Medicine and do not come back. The Doses of "Paracetamol" are unchanged
>
> — `spec.md §5, AC-13, verbatim` · full text: [spec.md](../spec.md)

### AC-14 (US-05) — happy path

> **Given** the Medicine taker has logged, corrected and deleted Doses
> **When** they close the app completely (or the phone restarts) and open it again
> **Then** every Dose is still there exactly as it was last saved, with the same Medicine, amount, date and time, and no deleted Dose comes back
>
> — `spec.md §5, AC-14, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write `test/core/db/doses_migration_test.dart` first, modelled on `medicines_migration_test.dart`: the v3 `doses` table and index match the staged `01_create_doses.up.sql` (PRAGMA table_info / index_list); a v2 database with Medicines upgrades to v3 keeping them; an unknown `medicine_id` is refused; deleting a Medicine removes its Doses only; `amount_mg = 0` and a `taken_at` that is not a whole minute are refused by the CHECKs
- [ ] Add the `Doses` table class with the FK, both CHECKs and the `@TableIndex` — `lib/core/db/doses_table.dart` (use `customConstraint` only if drift cannot express a CHECK, and keep the DDL equal to the staged file)
- [ ] Register `Doses` in `@DriftDatabase`, bump `schemaVersion` to 3, add the `from < 3` step — `lib/core/db/app_database.dart`
- [ ] Run `dart run build_runner build --delete-conflicting-outputs` and commit `app_database.g.dart`
- [ ] Run `dart run drift_dev schema dump lib/core/db/app_database.dart drift_schemas/` → `drift_schema_v3.json`

## Edge cases

| Case | Behaviour |
|---|---|
| A Dose with an unknown Medicine id | refused by SQLite (foreign key) |
| A Medicine with 3 Doses is deleted | its 3 Doses go in the same statement; other Medicines' Doses stay |
| Upgrade from a v2 database with Medicines | Medicines kept, empty `doses` table created |
| Fresh install | `onCreate` creates both tables and both indexes |

## Definition of Done

- [ ] `test/core/db/doses_migration_test.dart` and the existing `medicines_migration_test.dart` pass
- [ ] the staged migration's DDL is what drift generates (schema test), and `drift_schemas/drift_schema_v3.json` is committed
- [ ] `dart run build_runner build --delete-conflicting-outputs` leaves no diff
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed
