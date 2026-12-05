# Data-model audit — dose-log (2026-12-05)

**Migrations are staged, not yet in the live migration path.** This repo has no `migrations/` SQL tree: drift owns the schema through `schemaVersion` and `MigrationStrategy.onUpgrade` in `lib/core/db/app_database.dart` (architecture map § Migrations, CLAUDE.md § drift migrations). `implement` promotes the staged pair when it runs the migration task.

## Staged files

| File | Change |
|---|---|
| `docs/features/dose-log/migrations/01_create_doses.up.sql` | Create `doses` (4 columns, FK → `medicines(id)` ON DELETE CASCADE, 2 CHECKs) and the index `doses_medicine_id_taken_at_id` |
| `docs/features/dose-log/migrations/01_create_doses.down.sql` | Drop the index, then the table. `medicines` is untouched |

## Promote-time hint

The live schema is still `schemaVersion` 1 with no tables (`drift_schemas/drift_schema_v1.json`). `medicines-register` is staged as **schemaVersion 2**, so this change becomes **schemaVersion 3**. It must be promoted after `medicines-register`'s `01_create_medicines` (the FK needs `medicines`; SAD §11 build-order risk). If another feature promotes first, take the next free version. Promotion follows the five-step drift recipe in CLAUDE.md:

1. Add the `Doses` table class in `lib/core/db/doses_table.dart` (SAD §5): `text()` id with `primaryKey => {id}`; `text().named('medicine_id').references(Medicines, #id, onDelete: KeyAction.cascade)()` (ADR-0001); `real().check(amountMg.isBiggerThanValue(0))()` amountMg; `dateTime()` takenAt with a whole-minute check (a `customConstraint` or `check` expressing `taken_at % 60 = 0`); and `@TableIndex(name: 'doses_medicine_id_taken_at_id', columns: {#medicineId, #takenAt, #id})`. Register it in `@DriftDatabase(tables: [Medicines, Doses])`.
2. `schemaVersion => 3` and `onUpgrade`: `if (from < 3) { await m.createTable(doses); await m.createIndex(dosesMedicineIdTakenAtId); }`.
3. `dart run build_runner build --delete-conflicting-outputs`.
4. `dart run drift_dev schema dump lib/core/db/app_database.dart drift_schemas/` → `drift_schema_v3.json`.
5. A migration test under `test/core/db/` that upgrades v2 → v3 and checks the table, the index, the cascade, the FK refusal and one CHECK rejection against this DDL.

## Convention deviations

- **SQL files vs drift (tool divergence, by design, same as step 2).** The skill stages `.up.sql` / `.down.sql`, but the repo's migration tool is drift's Dart `MigrationStrategy`. The SQL is the reference DDL, and the drift table class is the source of truth. `implement` compares `drift_schema_v3.json` (or `sqlite_master` in the migration test) with the `.up.sql` and resolves any difference in favour of this data model.
- **No down migration in drift.** The app never lowers `schemaVersion`, so `.down.sql` is only a manual rollback for a development database.
- **`taken_at` storage follows drift's default** (INTEGER unix seconds), because the repo has no `build.yaml` setting `store_date_time_values_as_text`. If one is ever added, `taken_at` becomes TEXT and the whole-minute CHECK must change; that would be its own migration.
- None against the architecture: UUID v7 text PK and UTC instants (P-0003), FK cascade (ADR-0001), single-feature table ownership (ADR-0002), drift's `snake_case` naming, step 2's "no audit columns" and "cheap CHECK backstop" choices.

## Decisions (following the step-2 conventions, owner-confirmed 2026-12-05; no new question asked at easy depth)

- No audit columns, including no `logged_at`: the same-minute order uses the v7 id (SAD §8, §11).
- CHECK constraints as a backstop: `amount_mg > 0` and `taken_at % 60 = 0`. "Not in the future" (AC-04) and finiteness of the amount stay in the domain only.
- One composite index `(medicine_id, taken_at, id)` serves the history, the count and the FK / cascade lookup. No separate single-column FK index.

## Verification

- The `.up.sql` ran twice on an in-memory SQLite database (after step 2's `01_create_medicines.up.sql`, with `PRAGMA foreign_keys = ON`): idempotent.
- It rejected an amount of 0 (CHECK `amount_mg`), a `taken_at` that is not a whole minute (CHECK `taken_at`) and a Dose with an unknown `medicine_id` (FOREIGN KEY).
- Two Doses of the same Medicine at the same minute were both kept and listed latest id first (`d5, d3, d2, d1`; AC-02b).
- `EXPLAIN QUERY PLAN`: the history query is `SEARCH doses USING INDEX doses_medicine_id_taken_at_id (medicine_id=?)` with no temp B-tree sort, and the count is `SEARCH … USING COVERING INDEX …`.
- `DELETE FROM medicines WHERE id = 'm1'` removed all four of its Doses and left the other Medicine's Dose (AC-12, AC-13).
- The `.down.sql` left only the `medicines` objects in `sqlite_master`.
- ER diagram: `mmdc` is not installed, so the structural lint from `mermaid-check.md` was applied (valid `||--o{` glyph, `type name KEY "comment"` attribute lines, PK / FK / UK keys only, no placeholders). Installing `mmdc` would allow a real render check.

## Drift detection

No domain layer yet (`lib/features/doses/{domain,data}/` and `lib/features/medicines/{domain,data}/` hold only `.gitkeep`), so there are no fields to map. Drift detection is N/A until `implement`, which runs it against `Dose` (`id`, `medicineId`, `DoseAmount`, `takenAt`). Expected mapping: `id` ↔ `id`, `medicineId` ↔ `medicine_id`, `DoseAmount.mg` ↔ `amount_mg`, `takenAt` (UTC) ↔ `taken_at`.

## Breaking changes

None. This is a new table. The existing `medicines` table is not altered: the FK lives on the child, so no expand → backfill → contract sequence is needed.

## TBD

None.

## Next stage

`/sdd:screens dose-log` (route `quick`: `api` auto-skipped, because there is no contract change: no endpoint, event or public API, since the app is a single mobile surface with no backend).
