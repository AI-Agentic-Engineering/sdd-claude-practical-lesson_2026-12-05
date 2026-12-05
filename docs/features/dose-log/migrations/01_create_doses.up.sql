-- dose-log: create the doses table (schemaVersion 2 -> 3).
-- STAGED reference DDL, not a live migration. drift owns the real migration:
-- `implement` adds the `Doses` table class in lib/core/db/doses_table.dart,
-- registers it in @DriftDatabase, bumps schemaVersion to 3 and adds:
--   if (from < 3) {
--     await m.createTable(doses);
--     await m.createIndex(dosesMedicineIdTakenAtId);
--   }
-- then checks the generated schema (drift_schemas/drift_schema_v3.json)
-- against this file. Requires medicines-register's 01_create_medicines
-- (schemaVersion 2) first. See data-model.md and _audit/data-model-2026-12-05.md.

CREATE TABLE IF NOT EXISTS "doses" (
  "id" TEXT NOT NULL,
  -- ADR-0001: deleting the Medicine deletes its Doses in the same statement.
  "medicine_id" TEXT NOT NULL REFERENCES "medicines" ("id") ON DELETE CASCADE,
  "amount_mg" REAL NOT NULL CHECK ("amount_mg" > 0),
  -- UTC unix seconds (drift dateTime() default storage), whole minutes (AC-02).
  "taken_at" INTEGER NOT NULL CHECK ("taken_at" % 60 = 0),
  PRIMARY KEY ("id")
);

-- Dose history (newest first, same-minute tie by id), the warning count,
-- and the FK / cascade lookup on medicine_id.
CREATE INDEX IF NOT EXISTS "doses_medicine_id_taken_at_id"
  ON "doses" ("medicine_id", "taken_at", "id");
