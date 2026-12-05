---
status: Accepted
owner: "MykhailoYarushevskyi"
reviewers: []
updated_at: "2026-12-05"
feature_size: "S"
ticket: "docs/idea-brief.md"
---

# 0003 — Persist locally in SQLite via drift, with UUID v7 IDs and UTC instants

- **Status:** Accepted
- **Date:** 2026-12-05
- **Deciders:** MykhailoYarushevskyi (owner), with Claude in the `survey` foundation session

## Context

All Medicines and Doses live only on the phone (spec §6.1). They must survive restarts (spec AC-18, NFR durability), and the Remaining amount for 10,000 Doses must be shown within 200 ms (spec §6). The ID and time formats are fixed here too, because changing them later requires a data migration.

## Decision drivers

- Durability: 0 confirmed records lost across a close, a force-quit or a restart (spec §6).
- Query "all Doses of a Medicine at or before a moment" over 10,000 rows quickly (spec §6, AC-10).
- Elapsed-time maths must be correct across time-zone and daylight-saving changes (spec AC-08/AC-09 rely on exact elapsed hours).
- Versioned schema changes as features are added.

## Considered options

Storage:
1. **drift (SQLite)** — typed queries, versioned migrations, reactive streams, in-memory database for tests.
2. **sqflite** — raw SQL with hand-written mapping and migrations.
3. **Hive CE** — key-value store with no SQL and no real migrations.
4. **JSON file** — rewritten whole on each change, weak durability.

IDs: **UUID v7, app-generated** vs **SQLite auto-increment integer**.
Time: **store UTC, show local** vs **store local wall-clock**.

## Decision outcome

**Chosen:** **drift on SQLite**, **UUID v7** IDs generated in Dart, and **UTC instants** converted to the phone's local time zone only for display and input. drift gives transactional durability, indexed time-range queries and built-in migrations. UUID v7 is time-sortable and survives any future export or merge. UTC keeps the elapsed time between doses exact.

## Consequences

**Positive**
- Atomic writes and migrations come from a mature engine, and repository tests can run against an in-memory database.
- Correct half-life maths across travel and daylight saving.

**Negative**
- Code generation (`build_runner`) is part of the workflow.
- UUID strings take more space than integers (negligible at this scale).
- Every time value needs explicit UTC ↔ local conversion at the UI boundary.
