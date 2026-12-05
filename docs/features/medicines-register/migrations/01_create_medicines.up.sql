-- medicines-register: create the medicines table (schemaVersion 1 -> 2).
-- STAGED reference DDL, not a live migration. drift owns the real migration:
-- `implement` adds the `Medicines` table class in lib/core/db/, bumps
-- schemaVersion to 2 and adds an onUpgrade step:
--   if (from < 2) {
--     await m.createTable(medicines);
--     await m.createIndex(medicinesNameKey);
--   }
-- then checks the generated schema (drift_schemas/drift_schema_v2.json)
-- against this file. See data-model.md and _audit/data-model-2026-12-05.md.

CREATE TABLE IF NOT EXISTS "medicines" (
  "id" TEXT NOT NULL,
  "name" TEXT NOT NULL CHECK (length("name") > 0),
  "name_key" TEXT NOT NULL CHECK (length("name_key") > 0),
  "half_life_amount" REAL NOT NULL CHECK ("half_life_amount" > 0),
  "half_life_unit" TEXT NOT NULL CHECK ("half_life_unit" IN ('hours', 'days')),
  PRIMARY KEY ("id")
);

-- ADR-0002: case-insensitive name uniqueness (any alphabet) + list order.
CREATE UNIQUE INDEX IF NOT EXISTS "medicines_name_key" ON "medicines" ("name_key");
