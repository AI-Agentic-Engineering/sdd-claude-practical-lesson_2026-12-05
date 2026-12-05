# Data-model audit — medicines-register (2026-12-05)

**Migrations are staged, not yet in the live migration path.** This repo has no `migrations/` SQL tree: drift owns the schema through `schemaVersion` and `MigrationStrategy.onUpgrade` in `lib/core/db/app_database.dart` (architecture map § Migrations, CLAUDE.md § drift migrations). `implement` promotes the staged pair when it runs the migration task.

## Staged files

| File | Change |
|---|---|
| `docs/features/medicines-register/migrations/01_create_medicines.up.sql` | Create `medicines` (5 columns, 4 CHECKs) and the UNIQUE index `medicines_name_key` |
| `docs/features/medicines-register/migrations/01_create_medicines.down.sql` | Drop the index, then the table |

## Promote-time hint

The current schema is `schemaVersion` 1 with no tables (`drift_schemas/drift_schema_v1.json`, empty `entities`), so this change becomes **schemaVersion 2**. If another feature promotes first, take the next free version. Promotion follows the five-step drift recipe in CLAUDE.md:

1. Add the `Medicines` table class in `lib/core/db/medicines_table.dart` (SAD §5): `text()` id with `primaryKey => {id}`, `text().check(...)` name and nameKey, `real().check(...)` halfLifeAmount, `textEnum<HalfLifeUnit>().check(...)` halfLifeUnit, and `@TableIndex(name: 'medicines_name_key', columns: {#nameKey}, unique: true)`. Register it in `@DriftDatabase(tables: [Medicines])`.
2. `schemaVersion => 2` and `onUpgrade`: `if (from < 2) { await m.createTable(medicines); await m.createIndex(medicinesNameKey); }`.
3. `dart run build_runner build --delete-conflicting-outputs`.
4. `dart run drift_dev schema dump lib/core/db/app_database.dart drift_schemas/` → `drift_schema_v2.json`.
5. A migration test under `test/core/db/` that upgrades v1 → v2 and checks the table, the index and one CHECK rejection against this DDL.

## Convention deviations

- **SQL files vs drift (tool divergence, by design).** The skill stages `.up.sql` / `.down.sql`, but the repo's migration tool is drift's Dart `MigrationStrategy`. The SQL is the reference DDL, and the drift table class is the source of truth. `implement` must compare `drift_schema_v2.json` (or `sqlite_master` in the migration test) with the `.up.sql` and resolve any difference in favour of this data model.
- **No down migration in drift.** The app never lowers `schemaVersion`, so `.down.sql` is only a manual rollback for a development database.
- None against the architecture: UUID v7 text PK (P-0003), amount + unit (ADR-0001), `name_key` + UNIQUE index (ADR-0002), drift's `snake_case` naming.

## Decisions (owner-confirmed 2026-12-05)

- No audit columns.
- CHECK constraints as a backstop: amount > 0, unit in (hours, days), non-empty name and name key. The 100-character name limit stays in the domain only (grapheme clusters vs SQLite code points).

## Verification

- The `.up.sql` ran twice on an in-memory SQLite database (idempotent). It rejected a duplicate name key, an empty name, an amount of 0 and the unit `weeks`. `EXPLAIN QUERY PLAN` shows both the name-key lookup (`SEARCH … USING INDEX medicines_name_key`) and `ORDER BY name_key` (`SCAN … USING INDEX medicines_name_key`) use the index.
- The `.down.sql` left an empty `sqlite_master`.

## Drift detection

No domain layer yet (`lib/features/medicines/{domain,data}/` hold only `.gitkeep`), so there are no fields to map. Drift detection is N/A until `implement`, which runs it against `Medicine`, `HalfLife` and `MedicineName`.

## Breaking changes

None. This is a new table on a schema that has none.

## TBD

None.

## Next stage

`/sdd:api medicines-register`
