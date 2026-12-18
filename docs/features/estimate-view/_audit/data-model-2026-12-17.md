# Data-model audit — estimate-view (2026-12-17)

**Result: no schema change, so no migrations are staged.** There is no `docs/features/estimate-view/migrations/` folder, and `implement` has nothing to promote. `schemaVersion` stays at 3.

## Staged files

None.

## Promote-time hint

None needed. If a later decision does add a schema change, it would be schemaVersion 4 and follow the five-step drift recipe in `CLAUDE.md`.

## Verification

- **Live schema matches the snapshot.** A fresh `drift_dev schema dump` of `lib/core/db/app_database.dart` is identical to `drift_schemas/drift_schema_v3.json`.
- **Existing tests pass.** The 54 tests in `test/core/db`, `test/features/doses/data` and `test/features/medicines/data` pass.
- **Query plans**, on an in-memory SQLite database built from the step-2 and step-3 reference DDL with 20 Medicines and 10,000 Doses:
  - Medicines by name: `SCAN medicines USING INDEX medicines_name_key`, no sort step.
  - All Doses: `SCAN doses`. The three-column fallback of ADR-0001 has the same plan.
- **Extreme values survive storage (AC-11).** Half-life amounts 10^-300 and 10^300 and Dose amounts of 10^308 mg come back unchanged from the `REAL` columns.
- **A Medicine deletion reaches a stream over `doses`.** The generated `streamUpdateRules` pass a delete on `medicines` on to `doses`, so `watchAll()` is notified when the cascade runs (AC-14).

The time to open the estimate (≤ 200 ms) was not measured here. It needs the profile-mode test on the reference phone (SAD §10, QG-2).

## Self-check

| Check | Result |
|---|---|
| Naming matches the repo | N/A, no new object |
| Down reversibility | N/A, no migration |
| Foreign keys indexed | Pass: `doses.medicine_id` leads `doses_medicine_id_taken_at_id` |
| Convention adherence | Pass: each table is read only through its own feature's repository, and estimates are not stored |

ER diagram: `mmdc` is not installed, so only the structural lint of `mermaid-check.md` was applied.

## Drift detection

No drift. Every domain field has its column, with matching types and nullability:

| Entity field | Column | Note |
|---|---|---|
| `Medicine.id` | `medicines.id` | |
| `Medicine.name` (`MedicineName.value`) | `medicines.name` | |
| `MedicineName.key` | `medicines.name_key` | Written by the mapper |
| `HalfLife.amount` | `medicines.half_life_amount` | |
| `HalfLife.unit` | `medicines.half_life_unit` | Stored as the enum's name |
| `Dose.id` | `doses.id` | |
| `Dose.medicineId` | `doses.medicine_id` | |
| `Dose.amount` (`DoseAmount.mg`) | `doses.amount_mg` | |
| `Dose.takenAt` | `doses.taken_at` | The mapper converts to UTC |

`HalfLife.elapsed` and its planned replacement `HalfLife.hours` (ADR-0002) are derived getters, so they have no column by design.

## Convention deviations

None.

## Breaking changes

None.

## Notes for `tasks`

- **The Medicines and the Doses are two separate queries, not one snapshot.** After a Medicine is deleted, one stream can emit before the other, so the Dose list can briefly hold Doses of a Medicine that is already gone. The calculation should build its rows from the Medicines and ignore Doses with no matching Medicine, rather than fail on them. A unit test should cover this.
- **`DoseRepository.watchAll()` needs no `ORDER BY`.** The calculation does not depend on order, and sorting 10,000 rows would use part of the 200 ms budget. Its repository test should compare the Doses without relying on their order.
- **The performance seed** for 10,000 Doses should insert in a batch (see `data-model.md`, Test fixtures).

## TBD

None.

## Next stage

`/sdd:api estimate-view`. It can be skipped: the slice has no endpoint, event or public signature, and `watchAll()` and `HalfLife.hours` are internal (SAD §2). `screens.md` already exists, so the skip leads to `/sdd:tasks estimate-view`.
