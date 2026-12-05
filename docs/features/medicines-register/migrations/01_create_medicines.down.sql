-- medicines-register: reverse 01_create_medicines.up.sql.
-- drift has no down migrations: the app never downgrades schemaVersion.
-- This file is the manual rollback for a development database, and the
-- reference for the migration test's "back to v1" expectation.

DROP INDEX IF EXISTS "medicines_name_key";
DROP TABLE IF EXISTS "medicines";
