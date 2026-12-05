---
id: T6
title: "Implement DriftMedicineRepository and its mapper, with in-memory and restart tests"
layer: "infra"
deps: ["T3", "T5"]
blocks: ["T7"]
acs: ["AC-04", "AC-05", "AC-09", "AC-11"]
files_hint: ["lib/features/medicines/data/medicine_mapper.dart", "lib/features/medicines/data/drift_medicine_repository.dart", "test/features/medicines/data/", "test/features/medicines/medicine_fixtures.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-05; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T6 — Implement DriftMedicineRepository and its mapper

## Place in the sequence

- **Blocked by:** T3 — medicines table, T5 — repository interface · **Blocks:** T7 — providers · **Wave:** 4.
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to see all the Medicines I registered, each with its Half-life, in one list
> **So that** I can check at a glance what I track and that every Half-life is right
>
> — `spec.md §4, US-02, verbatim` · full text: [spec.md](../spec.md)

This task persists Medicines and serves the sorted, live list the screens read (also US-04 durability).

## Inlined context

> `data/` implements that interface with drift, and dependencies only point inward. […] `medicine_mapper.dart` row to entity and back (writes name_key with name)
>
> — `sad.md §5, building block view + internal decomposition, abridged` · full text: [sad.md](../sad.md)

> Access patterns: watch every Medicine ordered by name key (flow 2: AC-05, AC-06, AC-11) → index `medicines_name_key`; find the id that holds a name key (flows 1 and 3: AC-04, AC-08) → index `medicines_name_key`; read one Medicine by id (flow 3) and update it by id (AC-07, AC-09) → primary key.
>
> — `data-model.md §Entities, medicines «Access patterns», verbatim` · full text: [data-model.md](../data-model.md)

> The domain's check returns a typed `sealed` failure (`duplicateName`). If the index still rejects a write, the repository maps the UNIQUE violation to the same failure instead of throwing. […] `name_key` is derived from `name` and must be rewritten on every name change. This happens in one place, the `data/` repository mapper, and a repository test covers it.
>
> — `adr/0002-enforce-unique-names-with-a-normalised-name-key.md, Mechanics + Consequences, abridged` · full text: [ADR-0002](../adr/0002-enforce-unique-names-with-a-normalised-name-key.md)

> Repository tests on an in-memory drift database (`NativeDatabase.memory()`) check the unique name-key index, the mapping of a UNIQUE violation to the duplicate failure, and the in-place update (the row count and the id are unchanged after a rename). […] The automated [restart] test saves Medicines into a file-backed drift database in a temporary directory, closes it, reopens a new `AppDatabase` on the same file, and asserts that every name and Half-life is unchanged.
>
> — `sad.md §10, QG-1 + QG-2a «How verify», abridged` · full text: [sad.md](../sad.md)

> Fixtures: `test/features/medicines/medicine_fixtures.dart` → `Medicine medicine({String? id, String name = 'Ibuprofen', double amount = 2, HalfLifeUnit unit = HalfLifeUnit.hours})`, `id` defaulting to a fixed UUID v7 such as `'01938f6e-0000-7000-8000-000000000001'`; `Future<void> seedMedicines(AppDatabase db, List<Medicine> medicines)` inserts through the drift repository, so `name_key` is always written by the real mapper.
>
> — `data-model.md §Test fixtures, abridged` · full text: [data-model.md](../data-model.md)

> **Hard rule:** Only `data/` repositories touch drift; mappers turn rows into entities. A CHECK violation reaching the database is a bug and surfaces as `AsyncValue.error`, never as a user-facing validation message.
>
> — `CLAUDE.md «Layout and layering» + data-model.md «Choices taken», abridged` · full text: [CLAUDE.md](../../../../CLAUDE.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([data-model.md](../data-model.md) · [sad.md](../sad.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

| Column | Type | Constraints | Change |
|---|---|---|---|
| `id`, `name`, `half_life_amount`, `half_life_unit` | TEXT / TEXT / REAL / TEXT | as created in T3 | read + written |
| `name_key` | TEXT | UNIQUE `medicines_name_key` | written by the mapper from `name` on every insert and update; read for lookup + `ORDER BY` |

— `data-model.md §Entities, medicines, abridged` · full text: [data-model.md](../data-model.md)

## API contract

Internal — no API surface. Implements T5's `MedicineRepository`.

## Acceptance criteria

### AC-04 — domain invariant

> **Given** the Medicine taker already has a Medicine named "Ibuprofen"
> **When** they try to add another Medicine named "ibuprofen " (the same name in a different letter case, with a trailing space)
> **Then** the app does not save it and tells them a Medicine with that name already exists, because each Medicine name is unique regardless of letter case
>
> — `spec.md §5, AC-04, verbatim` · full text: [spec.md](../spec.md)

### AC-05 — happy path

> **Given** the Medicine taker has registered "paracetamol" (Half-life 2 hours), "Ibuprofen" (Half-life 2 hours) and "Amiodarone" (Half-life 58 days)
> **When** they open their list of Medicines
> **Then** they see all three, each with its Half-life in the unit they entered, sorted by name regardless of letter case: "Amiodarone", "Ibuprofen", "paracetamol"
>
> — `spec.md §5, AC-05, verbatim` · full text: [spec.md](../spec.md)

### AC-09 — cross-context

> **Given** "Ibuprofen" is registered, and the rest of the app (the Dose log and the estimate) will refer to a Medicine as the one the Medicine taker registered
> **When** the Medicine taker renames "Ibuprofen" to "Ibuprofen Forte" or changes its Half-life
> **Then** the change applies to that same Medicine instead of creating a new one: the list holds exactly one entry for it with the new values, no entry under the old name or old Half-life is left behind, and no second Medicine appears
>
> — `spec.md §5, AC-09, verbatim` · full text: [spec.md](../spec.md)

### AC-11 — happy path

> **Given** the Medicine taker has saved Medicines
> **When** they close the app completely (or the phone restarts) and open it again
> **Then** all their Medicines are still in the list, with the same names and Half-lives
>
> — `spec.md §5, AC-11, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] `lib/features/medicines/data/medicine_mapper.dart` — row ↔ `Medicine`; companion writes `name_key` from `MedicineName.key`
- [ ] `lib/features/medicines/data/drift_medicine_repository.dart` — `watchAll` (`ORDER BY name_key`), `findById`, `findIdByNameKey`, `insert`, `update` (by id; affects exactly 1 row); a UNIQUE violation on `medicines_name_key` → `DuplicateName` (typed result or a domain exception agreed with T5's interface — never a raw `SqliteException`)
- [ ] `test/features/medicines/medicine_fixtures.dart` — `medicine(...)`, `seedMedicines(...)`
- [ ] `test/features/medicines/data/drift_medicine_repository_test.dart` — in-memory: AC-05 order, AC-09 rename keeps id + row count 1, `name_key` rewritten, UNIQUE → duplicate, stream re-emits after a save
- [ ] `test/features/medicines/data/medicine_restart_test.dart` — file-backed DB in a temp dir: save, close, reopen, all names + Half-lives equal (AC-11)

## Edge cases

| Case | Behaviour |
|---|---|
| direct insert bypassing the domain with an existing `name_key` | mapped to the duplicate failure, not thrown raw |
| `findById` with an unknown id | `null` |
| rename `Ibuprofen` → `Ibuprofen Forte` | same id, 1 row, `name_key` = `ibuprofen forte`, nothing under `ibuprofen` |
| Half-life `58 days` | read back as `HalfLife(58, days)` — unit not converted |

## Definition of Done

- [ ] repository + restart tests pass on `NativeDatabase.memory()` / a temp-file `NativeDatabase` (AC-04 backstop, AC-05, AC-09, AC-11)
- [ ] only `data/` imports drift; no Medicine name is logged
- [ ] `flutter analyze`, `dart format --set-exit-if-changed .`, `flutter test` clean
