-- dose-log: reverse 01_create_doses.up.sql.
-- drift has no down migrations: the app never downgrades schemaVersion.
-- This file is the manual rollback for a development database, and the
-- reference for the migration test's "back to v2" expectation.
-- The medicines table (step 2) is left untouched.

DROP INDEX IF EXISTS "doses_medicine_id_taken_at_id";
DROP TABLE IF EXISTS "doses";
