---
status: Draft
owner: "MykhailoYarushevskyi"
reviewers: []
updated_at: "2026-12-17"
feature_size: "S"
---

# Data model — estimate-view

> **Spec:** [spec.md](./spec.md) (§5, §6.1) · **SAD:** [sad.md](./sad.md) (§4 choices 1, 2, 4; §5; §6; §8 Persistence) · **ADRs:** [ADR-0001](./adr/0001-read-all-doses-in-one-stream-and-estimate-in-memory.md) (one stream of all Doses), [ADR-0002](./adr/0002-compute-remaining-amounts-in-double-precision-hours.md) (double-precision hours), project [P-0003](../../adr/0003-persist-locally-in-sqlite-via-drift.md) (drift on SQLite, UUID v7, UTC)
> **Builds on:** [`medicines-register/data-model.md`](../medicines-register/data-model.md) (`medicines`) and [`dose-log/data-model.md`](../dose-log/data-model.md) (`doses`), which stay the canonical description of both tables.
> **Engine:** SQLite through drift 2.34.0, schemaVersion 3.

**No schema change.** The slice adds no table, column, constraint or index, and stages no migration. `schemaVersion` stays at 3. The estimate only reads the two shipped tables, and Remaining amounts are calculated each time and never stored (spec §6.1, SAD §4 choice 4).

## ER diagram

The existing schema, unchanged. It shows what the estimate reads.

```mermaid
erDiagram
    medicines ||--o{ doses : "has (ON DELETE CASCADE)"
    medicines {
        text id PK "UUID v7"
        text name
        text name_key UK "list order"
        real half_life_amount "above 0, as entered"
        text half_life_unit "hours or days"
    }
    doses {
        text id PK "UUID v7"
        text medicine_id FK "medicines(id)"
        real amount_mg "above 0, as entered"
        integer taken_at "UTC unix seconds, whole minute"
    }
```

## Entities

Constraints and design choices are in the two data models linked above. This section covers only how the estimate uses each column.

### `medicines` (read only)

| Column | Used by the estimate for |
|---|---|
| `id` | Matching Doses to their Medicine, and opening the Dose history from a row (AC-10). A new Medicine with a reused name has a new id, so it has no old Doses (AC-14) |
| `name` | The row's name (AC-01, AC-13) |
| `name_key` | Row order, the same as the Medicines list (AC-01) |
| `half_life_amount`, `half_life_unit` | Shown as entered (AC-10), and converted by the new `HalfLife.hours` getter for the calculation (ADR-0002). The hours value is derived, not a column |

**Aggregate root:** `medicines` is its own root.
**Access patterns:** watch every Medicine ordered by name key (SAD §6 flows 1, 3, 5, 6, 8) → index `medicines_name_key`, through the shipped `MedicineRepository.watchAll()`.

### `doses` (read only)

| Column | Used by the estimate for |
|---|---|
| `id` | Not used by the calculation |
| `medicine_id` | Grouping the Doses by Medicine in memory (ADR-0001) |
| `amount_mg` | The starting amount in the half-life formula (AC-01, AC-02) |
| `taken_at` | Counting only Doses at or before the Chosen moment (AC-08), and the elapsed hours between two UTC instants (AC-02b) |

**Aggregate root:** `doses` is its own root, and its lifetime is bound to its Medicine by the cascade (dose-log ADR-0001).
**Access patterns:** watch every Dose, with no filter (SAD §6 flows 1, 3, 5, 6, 8) → full table scan, no index, through the new `DoseRepository.watchAll()`. Whether any Dose exists (AC-05b) comes from the same list, not from a second query.

**Not stored:** the Chosen moment, the Remaining amounts and the number of Doses counted. They exist only in memory (spec §6.1, SAD §4 choices 3 and 4).

## Indexes

No new index. These are the slice's only two queries:

| Index | Columns | Query it serves |
|---|---|---|
| `medicines_name_key` (existing, UNIQUE) | `name_key` | `SELECT * FROM medicines ORDER BY name_key`: an index scan with no sort step |
| none | — | `SELECT * FROM doses`: every row is needed, so an index would not be used and would only slow down writes. The ADR-0001 fallback, which selects only `medicine_id`, `amount_mg` and `taken_at`, is also a full scan |

The Chosen moment is applied in memory, so there is no query on `taken_at` alone and no index for one (ADR-0001, option 2 rejected). The foreign key `doses.medicine_id` is already covered by `doses_medicine_id_taken_at_id`.

## Test fixtures

Not in migrations. The shipped fixtures cover this slice, with no new builder needed for domain, repository or widget tests:

- `test/features/medicines/medicine_fixtures.dart` → `medicine(...)`, `fixtureIdFor(n)`, `seedMedicines(db, ...)`.
- `test/features/doses/dose_fixtures.dart` → `dose(...)`, `doseIdFor(n)`, `seedDoses(db, ...)`.
- For the NFR of 20 Medicines and 10,000 Doses (QG-2), `seedDoses` inserts one row at a time, so the performance seed should use a drift batch instead. `tasks` decides where that helper lives.
- Fixtures use drug names and amounts only. They contain no person's name, e-mail or phone number.
