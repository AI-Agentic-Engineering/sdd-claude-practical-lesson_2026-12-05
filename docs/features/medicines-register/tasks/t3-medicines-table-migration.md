---
id: T3
title: "Create the medicines table (schemaVersion 1 → 2) and open the database from Application Support"
layer: "migration"
deps: ["T1"]
blocks: ["T4", "T6"]
acs: ["AC-11"]
files_hint: ["docs/features/medicines-register/migrations/01_create_medicines.up.sql", "docs/features/medicines-register/migrations/01_create_medicines.down.sql", "lib/core/db/medicines_table.dart", "lib/core/db/app_database.dart", "lib/core/db/app_database.g.dart", "drift_schemas/", "test/core/db/", "pubspec.yaml", "pubspec.lock"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-05; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T3 — Create the medicines table and open the database from Application Support

## Place in the sequence

- **Blocked by:** T1 — `HalfLifeUnit` (used by `textEnum`) · **Blocks:** T4 — backup exclusion, T6 — drift repository · **Wave:** 2.
- **Lane:** `layer: migration` — always serialized; also shares `pubspec.yaml` with T2 and T8.

## Why (user story)

> **As a** Medicine taker
> **I want** my Medicines to remain in the app after I close it or restart my phone
> **So that** I never have to enter them again
>
> — `spec.md §4, US-04, verbatim` · full text: [spec.md](../spec.md)

This task gives Medicines a durable table in the on-phone database, in the backup-excluded location.

## Inlined context

> Promotion follows the five-step drift recipe: 1. `Medicines` table class in `lib/core/db/medicines_table.dart`: `text()` id with `primaryKey => {id}`, `text().check(...)` name and nameKey, `real().check(...)` halfLifeAmount, `textEnum<HalfLifeUnit>().check(...)` halfLifeUnit, and `@TableIndex(name: 'medicines_name_key', columns: {#nameKey}, unique: true)`. Register it in `@DriftDatabase(tables: [Medicines])`. 2. `schemaVersion => 2` and `onUpgrade`: `if (from < 2) { await m.createTable(medicines); await m.createIndex(medicinesNameKey); }`. 3. `build_runner`. 4. `drift_dev schema dump` → `drift_schema_v2.json`. 5. A migration test under `test/core/db/` that upgrades v1 → v2 and checks the table, the index and one CHECK rejection against this DDL. […] `implement` must compare `drift_schema_v2.json` (or `sqlite_master` in the migration test) with the `.up.sql` and resolve any difference in favour of this data model.
>
> — `_audit/data-model-2026-12-05.md, «Promote-time hint» + «Convention deviations», abridged` · full text: [audit](../_audit/data-model-2026-12-05.md)

> **iOS:** open the database from `getApplicationSupportDirectory()` (via `DriftNativeOptions.databaseDirectory`) instead of Documents […]. Mechanics (implemented in this slice, before any Medicine is stored, so no existing file has to move).
>
> — `adr/0003-keep-medicine-data-in-the-os-sandbox-excluded-from-backups.md, Decision outcome, abridged` · full text: [ADR-0003](../adr/0003-keep-medicine-data-in-the-os-sandbox-excluded-from-backups.md)

> **Hard rule:** The scaffold opens the database in Documents. If any build that stores Medicines ships before the move to Application Support, the file must be migrated → Implement the ADR-0003 location change in the same task that adds the Medicines table.
>
> — `sad.md §11, risk row 8, abridged` · full text: [sad.md](../sad.md)

> **Hard rule:** A schema change is always these steps, together: table class · bump `schemaVersion` + `onUpgrade` step · `build_runner` (generated `*.g.dart` committed) · schema dump `drift_schemas/drift_schema_vN.json` · migration test under `test/core/db/`. `drift` and `drift_dev` are pinned to 2.34.0.
>
> — `CLAUDE.md, «drift migrations», abridged` · full text: [CLAUDE.md](../../../../CLAUDE.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([data-model.md](../data-model.md) · [sad.md](../sad.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

| Column | Type | Constraints | Change |
|---|---|---|---|
| `id` | TEXT | PRIMARY KEY, NOT NULL | added |
| `name` | TEXT | NOT NULL, CHECK `length(name) > 0` | added |
| `name_key` | TEXT | NOT NULL, CHECK `length(name_key) > 0`, UNIQUE index `medicines_name_key` | added |
| `half_life_amount` | REAL | NOT NULL, CHECK `half_life_amount > 0` | added |
| `half_life_unit` | TEXT | NOT NULL, CHECK `half_life_unit IN ('hours', 'days')` (drift `textEnum<HalfLifeUnit>()`) | added |

— `data-model.md §Entities, medicines, abridged` · full text: [data-model.md](../data-model.md)

Staged pair (reference DDL — drift owns the live migration): `docs/features/medicines-register/migrations/01_create_medicines.up.sql` / `01_create_medicines.down.sql`. The repo has no SQL `migrations/` tree; "promotion" = the five drift steps above plus the schema-vs-DDL comparison. If another feature has already taken schemaVersion 2, take the next free version.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-11 — happy path

> **Given** the Medicine taker has saved Medicines
> **When** they close the app completely (or the phone restarts) and open it again
> **Then** all their Medicines are still in the list, with the same names and Half-lives
>
> — `spec.md §5, AC-11, verbatim` · full text: [spec.md](../spec.md)

This task owns the storage half (a v1 file upgrades to v2 with nothing lost, the table persists); the round-trip through the repository is T6.

## Checklist

- [ ] `lib/core/db/medicines_table.dart` — the `Medicines` table class per the data delta
- [ ] `lib/core/db/app_database.dart` — `tables: [Medicines]`, `schemaVersion => 2`, `onUpgrade` step `from < 2`; default executor `driftDatabase(name: …, native: DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory))`; add `path_provider` to `pubspec.yaml`
- [ ] `dart run build_runner build --delete-conflicting-outputs` (commit `app_database.g.dart`)
- [ ] `dart run drift_dev schema dump lib/core/db/app_database.dart drift_schemas/` → `drift_schema_v2.json`
- [ ] `test/core/db/` — update the v1 assertions in `app_database_test.dart` to v2; add a migration test: a v1 file upgrades to v2, `sqlite_master` holds `medicines` + `medicines_name_key`, an amount of 0 and a duplicate `name_key` are rejected
- [ ] Compare the generated schema with `01_create_medicines.up.sql`; resolve differences in favour of data-model.md

## Edge cases

| Case | Behaviour |
|---|---|
| fresh install (no file) | `onCreate` → `createAll()` creates v2 directly |
| existing v1 file | `onUpgrade` creates table + index, `user_version` = 2 |
| insert `half_life_unit = 'weeks'` / amount `0` / empty name | rejected by CHECK (a bug if it ever reaches the DB) |

## Definition of Done

- [ ] staged DDL promoted: drift schema v2 matches `01_create_medicines.up.sql`; migration test (v1 → v2, index, CHECK rejection) passes
- [ ] `drift_schemas/drift_schema_v2.json` + regenerated `app_database.g.dart` committed
- [ ] the default database file lives under Application Support, not Documents
- [ ] `flutter analyze`, `dart format --set-exit-if-changed .`, `flutter test`, `flutter build apk --debug` all clean
