---
status: Draft
owner: "MykhailoYarushevskyi"
reviewers: []
updated_at: "2026-12-05"
feature_size: "S"
---

# Data model — dose-log

> **Spec:** [spec.md](./spec.md) · **SAD:** [sad.md](./sad.md) (§4 choices 1, 4, 5; §6 persist notes; §7; §8) · **ADRs:** [ADR-0001](./adr/0001-delete-doses-with-their-medicine-by-a-foreign-key-cascade.md) (FK `ON DELETE CASCADE`), [ADR-0002](./adr/0002-own-medicine-deletion-in-the-doses-feature.md) (only `doses/data` touches `doses`), project [P-0003](../../adr/0003-persist-locally-in-sqlite-via-drift.md) (drift on SQLite, UUID v7, UTC)
> **Builds on:** [`medicines-register/data-model.md`](../medicines-register/data-model.md) (`medicines`, schemaVersion 2), whose conventions this file follows.
> **Engine:** SQLite through drift 2.34.0. Types below are SQLite storage classes (`TEXT`, `REAL`, `INTEGER`). The source of truth for the schema is the drift table class. The staged `.sql` files under [`migrations/`](./migrations/) are the reference DDL that drift should generate, and `implement` checks the generated schema against them (see the audit report).

## ER diagram

The slice adds one table, `doses`, and one relationship: every Dose belongs to exactly one Medicine, and a Medicine has zero or more Doses. Deleting the Medicine deletes its Doses (ADR-0001).

```mermaid
erDiagram
    medicines ||--o{ doses : "has (ON DELETE CASCADE)"
    medicines {
        text id PK "UUID v7 (step 2)"
        text name
        text name_key UK
        real half_life_amount
        text half_life_unit
    }
    doses {
        text id PK "UUID v7, generated in Dart"
        text medicine_id FK "medicines(id), never changed by a correction"
        real amount_mg "above 0, as entered"
        integer taken_at "UTC unix seconds, whole minute"
    }
```

## Entities

### `doses`

| Column | Type | Constraints | Notes |
|---|---|---|---|
| `id` | TEXT | PRIMARY KEY, NOT NULL | UUID v7 from `IdGenerator.next()`, set before the insert and never changed. A correction updates this row (AC-09). Also the same-minute tie-break: newer v7 ids sort later, so `id DESC` lists the Dose logged last first (AC-02b, SAD §8) |
| `medicine_id` | TEXT | NOT NULL, FK → `medicines(id)` ON DELETE CASCADE | The Medicine's identity only (SAD §4 choice 3 of step 2). Written on insert, never on update: the repository's update writes only `amount_mg` and `taken_at` (SAD §8, spec §3 non-goal). The cascade removes the Dose with its Medicine (ADR-0001, AC-12, AC-13). An unknown id is refused by SQLite (`PRAGMA foreign_keys = ON` in `beforeOpen`). Leading column of `doses_medicine_id_taken_at_id` |
| `amount_mg` | REAL | NOT NULL, CHECK `amount_mg > 0` | The number as entered, after `,` → `.` parsing (AC-03), no upper limit (2500 is valid). Finiteness and "a number at all" are checked in the domain (`DoseAmount`). Shown without trailing zeros, which is a display concern |
| `taken_at` | INTEGER | NOT NULL, CHECK `taken_at % 60 = 0` | drift `dateTime()` with the default storage (no `build.yaml`, so not text): seconds since the Unix epoch, which is a UTC instant by definition. Truncated to the minute in Dart before the write (AC-02); the CHECK is the backstop. "Not in the future" (AC-04) stays in the domain only, because it depends on the clock reading at save time. The mapper must return `takenAt.toUtc()` (drift reads integer dates back as local `DateTime`s) |

**Aggregate root:** `doses` is its own root for logging, correcting and deleting one Dose (own repository, `DoseRepository`). It refers to the Medicine aggregate by `id` only, and its lifetime is bound to that Medicine through the cascade (ADR-0001). Only `doses/data` reads and writes this table (ADR-0002); `medicines/data` deletes the parent row and SQLite does the rest.

**Access patterns (from SAD §6 "Persist steps for `data-model`"):**
- watch the Doses of one Medicine, newest `taken_at` first, then latest `id` first (flows 2, 4, 8: AC-01, AC-02b, AC-06, AC-06b, AC-07, AC-08, AC-14) → index `doses_medicine_id_taken_at_id`;
- count the Doses of one Medicine for the deletion warning (flow 3: AC-12) → index `doses_medicine_id_taken_at_id` (covering);
- the cascade's lookup of child rows when a Medicine is deleted (flow 3: AC-12, AC-13) → index `doses_medicine_id_taken_at_id` (leading column);
- insert a Dose (flows 1, 4), read one Dose by id, update it in place by id (flow 5: AC-09, AC-10), delete one Dose by id (flow 6: AC-11) → primary key.

**Constraints:** PRIMARY KEY on `id`; FOREIGN KEY `medicine_id` → `medicines(id)` ON DELETE CASCADE; NOT NULL on every column; the two CHECKs above. No UNIQUE beyond the primary key: two Doses of the same Medicine, amount and minute are both kept (AC-02b).

**Choices taken (following the step-2 conventions owner-confirmed on 2026-12-05, or inherited):**
- **No audit columns** (`created_at` / `updated_at` / `logged_at`). No AC, sort or screen reads them; the same-minute order comes from the time-ordered v7 id (SAD §8, §11). Adding one later is one migration step.
- **Cheap CHECK constraints as a backstop** behind the domain's typed failures (`amount_mg > 0`, whole-minute `taken_at`). A CHECK violation reaching the database is a bug and surfaces as `AsyncValue.error`, never as a user-facing validation message.
- **Hard delete** of a Dose (AC-11) and of a Medicine with its Doses (ADR-0001). No soft-delete flag: a deleted Dose must never come back (AC-13, AC-14).
- **UUID v7 text primary key** and **UTC instants** (P-0003).
- **Naming:** drift's defaults, `snake_case` columns and the table named `doses` after the Dart class `Doses`. Index names are `<table>_<columns>`. The amount column carries its unit (`amount_mg`) because the spec has a single fixed unit and step 4's maths reads it.

## Indexes

| Index | Columns | Query it serves |
|---|---|---|
| `doses` primary key (SQLite's automatic index) | `id` | Flows 1, 4: insert with a new id; flow 5: read and update the same row by id (AC-09, AC-10); flow 6: delete one Dose by id (AC-11) |
| `doses_medicine_id_taken_at_id` | `medicine_id`, `taken_at`, `id` | Flows 2, 4, 8: `WHERE medicine_id = ? ORDER BY taken_at DESC, id DESC` for the Dose history, as a backward index scan with no sort step (AC-06, AC-02b; NFR ≤ 200 ms for 2,000 of 10,000 Doses). Flow 3: `SELECT count(*) WHERE medicine_id = ?` for the warning (AC-12), covered by the index. Flow 3: the `ON DELETE CASCADE` lookup of a deleted Medicine's Doses (AC-12, AC-13), which is also the FK index |

No other index: the slice has no other query. Step 4 (Estimate view) adds its own index if its query needs one.

## Test fixtures

Not in migrations. Same form as step 2's `test/features/medicines/medicine_fixtures.dart` (in-memory drift, provider overrides, `CLAUDE.md`):

- `test/features/doses/dose_fixtures.dart` → `Dose dose({String? id, required String medicineId, double amountMg = 250, DateTime? takenAt})` builds a domain entity, with `id` defaulting to a fixed UUID v7 such as `'01938f6e-0000-7000-8000-000000000101'` and `takenAt` defaulting to a fixed UTC minute such as `DateTime.utc(2026, 3, 1, 8)`.
- `Future<void> seedDoses(AppDatabase db, List<Dose> doses)` inserts through the drift repository, so `taken_at` always goes through the real mapper. Tests seed the parent Medicine first with step 2's `seedMedicines`, because the foreign key refuses an orphan Dose.
- For AC-02b, two fixture ids ordered by their v7 timestamp (`…0101` before `…0102`) at the same `takenAt`.
- The spec's reference values (`Ibuprofen`, `Paracetamol`, 250 mg, 0.5 mg, 2500 mg) are drug names and amounts, not personal data. No person's name, e-mail or phone number appears in any fixture.

There is no bootstrap or lookup seed: the table starts empty (AC-07).
