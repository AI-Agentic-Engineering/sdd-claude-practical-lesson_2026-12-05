---
status: Draft
owner: "MykhailoYarushevskyi"
reviewers: []
updated_at: "2026-12-05"
feature_size: "S"
---

# Data model — medicines-register

> **Spec:** [spec.md](./spec.md) · **SAD:** [sad.md](./sad.md) (§4 choices 1–4, §6 persist notes, §8) · **ADRs:** [ADR-0001](./adr/0001-store-half-life-as-entered-amount-and-unit.md) (Half-life as amount + unit), [ADR-0002](./adr/0002-enforce-unique-names-with-a-normalised-name-key.md) (normalised name key + UNIQUE index), project [P-0003](../../adr/0003-persist-locally-in-sqlite-via-drift.md) (drift on SQLite, UUID v7, UTC)
> **Engine:** SQLite through drift 2.34.0. Types below are SQLite storage classes (`TEXT`, `REAL`). The source of truth for the schema is the drift table class. The staged `.sql` files under [`migrations/`](./migrations/) are the reference DDL that drift should generate, and `implement` checks the generated schema against them (see the audit report).

## ER diagram

The slice adds one table and no relationships. Step 3 (Dose log) will add `doses` with a foreign key to `medicines(id)`.

```mermaid
erDiagram
    medicines {
        text id PK "UUID v7, generated in Dart"
        text name "trimmed, as typed"
        text name_key UK "trim + Dart toLowerCase"
        real half_life_amount "above 0, as typed"
        text half_life_unit "hours or days"
    }
```

## Entities

### `medicines`

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | TEXT | PRIMARY KEY, NOT NULL | UUID v7 from `IdGenerator.next()`, set before the insert and never changed. An edit updates this row (AC-07, AC-09) |
| `name` | TEXT | NOT NULL, CHECK `length(name) > 0` | The trimmed name with inner spaces as typed (ADR-0002). The limit of 100 user-perceived characters (AC-03) is enforced only in the domain (`MedicineName`), because SQLite's `length()` counts code points and would reject a valid name with multi-code-point emoji |
| `name_key` | TEXT | NOT NULL, CHECK `length(name_key) > 0`, UNIQUE (index `medicines_name_key`) | `name.trim().toLowerCase()` computed in Dart. Written by the mapper together with `name` on every insert and update. Backstop for AC-04 and AC-08 and the sort key for AC-05 |
| `half_life_amount` | REAL | NOT NULL, CHECK `half_life_amount > 0` | The number as typed, after `,` → `.` parsing (ADR-0001, SAD §8). Finiteness is checked in the domain |
| `half_life_unit` | TEXT | NOT NULL, CHECK `half_life_unit IN ('hours', 'days')` | drift `textEnum<HalfLifeUnit>()`, stored as the enum's name. Text rather than an int index, so reordering the enum can never change stored data |

**Aggregate root:** `medicines` is its own root. In step 3, Doses refer to it only by `id` (SAD §4 choice 3) and belong to the Medicine aggregate for deletion (parent AC-15, cascade).
**Access patterns:**
- watch every Medicine ordered by name key (flow 2: AC-05, AC-06, AC-11) → index `medicines_name_key`;
- find the id that holds a name key (flows 1 and 3: AC-04, AC-08) → index `medicines_name_key`;
- read one Medicine by id (flow 3) and update it by id (AC-07, AC-09) → primary key.
**Constraints:** PRIMARY KEY on `id`; UNIQUE index on `name_key`; NOT NULL on every column; the four CHECKs above. No foreign keys.

**Choices taken (owner-confirmed 2026-12-05 unless marked inherited):**
- **No audit columns** (`created_at` / `updated_at`). No AC, sort or screen reads them, and the slice stores no instants (SAD §8). Adding them later is one migration step. Later tables follow the same "only what an AC reads" rule unless their own spec needs a time.
- **Cheap CHECK constraints as a backstop** behind the domain's typed failures. A CHECK violation reaching the database is a bug and surfaces as `AsyncValue.error`, never as a user-facing validation message.
- **Hard delete** (inherited, not in this slice). Deleting a Medicine is step 3 and removes its Doses with it (parent AC-15), so there is no soft-delete flag.
- **UUID v7 text primary key** (inherited from P-0003).
- **Naming:** drift's defaults, `snake_case` columns and the table named `medicines` after the Dart class `Medicines`. Index names are `<table>_<column>`.

## Indexes

| Index | Columns | Query it serves |
|---|---|---|
| `medicines` primary key (SQLite's automatic index) | `id` | Flow 3: load the Medicine by id into SCR-02 and update the same row by id (AC-07, AC-09) |
| `medicines_name_key` (UNIQUE) | `name_key` | Flows 1 and 3: "which id holds this name key?" for the duplicate check (AC-04, AC-08), plus the uniqueness backstop (ADR-0002). Flow 2: `ORDER BY name_key` for the list (AC-05), served by the same index scan |

No other index: the slice has no other query.

## Test fixtures

Not in migrations. The repo has no fixtures yet, so this follows the test conventions in `CLAUDE.md` (in-memory drift, provider overrides):

- `test/features/medicines/medicine_fixtures.dart` → `Medicine medicine({String? id, String name = 'Ibuprofen', double amount = 2, HalfLifeUnit unit = HalfLifeUnit.hours})` builds a domain entity, with `id` defaulting to a fixed UUID v7 such as `'01938f6e-0000-7000-8000-000000000001'`.
- `Future<void> seedMedicines(AppDatabase db, List<Medicine> medicines)` inserts through the drift repository, so `name_key` is always written by the real mapper.
- The spec's reference names (`Ibuprofen`, `paracetamol`, `Amiodarone`, `Paracetamol`, `Ibuprofen Forte`) are drug names, not personal data. No person's name, e-mail or phone number appears in any fixture.

There is no bootstrap or lookup seed: the table starts empty (AC-06).
