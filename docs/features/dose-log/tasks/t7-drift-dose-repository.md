---
id: T7
title: "Implement DriftDoseRepository and its mapper, with in-memory, ordering and restart tests"
layer: "infra"
deps: ["T4", "T5"]
blocks: ["T8"]
acs: ["AC-01", "AC-02b", "AC-06", "AC-08", "AC-09", "AC-11", "AC-13", "AC-14"]
files_hint: ["lib/features/doses/data/dose_mapper.dart", "lib/features/doses/data/drift_dose_repository.dart", "test/features/doses/data/drift_dose_repository_test.dart", "test/features/doses/data/dose_restart_test.dart", "test/features/doses/dose_fixtures.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T7 — Implement DriftDoseRepository and its mapper, with in-memory, ordering and restart tests

## Place in the sequence

- **Blocked by:** T4 — Create the doses table (schemaVersion 2 → 3) with the cascade foreign key and the history index, T5 — Add the DoseRepository interface and the SaveDose use case (log, correct in place, failures collected) · **Blocks:** T8 — Wire the doses Riverpod providers: repository, history stream, save and delete use cases, form notifier · **Wave:** 4 (after its last dependency).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to see every Dose I logged for a Medicine, newest first
> **So that** I can check that my record is complete and spot a mistake
>
> — `spec.md §4, US-02, verbatim` · full text: [spec.md](../spec.md)

This task stores and reads the Doses: the newest-first history, in-place corrections, deletions, and durability across a restart.

## Inlined context

> Access patterns: watch the Doses of one Medicine, newest `taken_at` first, then latest `id` first → index `doses_medicine_id_taken_at_id`; count the Doses of one Medicine; insert a Dose, read one Dose by id, update it in place by id, delete one Dose by id → primary key.
> `medicine_id`: Written on insert, never on update: the repository's update writes only `amount_mg` and `taken_at`.
> The mapper must return `takenAt.toUtc()` (drift reads integer dates back as local `DateTime`s).
>
> — `data-model.md §Entities + access patterns, abridged` · full text: [data-model.md](../data-model.md)

> `test/features/doses/dose_fixtures.dart` → `Dose dose({String? id, required String medicineId, double amountMg = 250, DateTime? takenAt})`, `id` defaulting to a fixed UUID v7 such as `'01938f6e-0000-7000-8000-000000000101'` and `takenAt` to `DateTime.utc(2026, 3, 1, 8)`. `Future<void> seedDoses(AppDatabase db, List<Dose> doses)` inserts through the drift repository. Tests seed the parent Medicine first with step 2's `seedMedicines`. For AC-02b, two fixture ids ordered by their v7 timestamp (`…0101` before `…0102`) at the same `takenAt`.
>
> — `data-model.md §Test fixtures, abridged` · full text: [data-model.md](../data-model.md)

> The automated test writes, corrects and deletes Doses in a file-backed drift database in a temporary directory, closes it, reopens a new `AppDatabase` on the same file, and asserts every remaining Dose (Medicine, amount, UTC taken-at) and the absence of the deleted ones.
>
> — `sad.md §10, QG-2a «How verify», verbatim` · full text: [sad.md](../sad.md)

Note: `IdGenerator` takes its v7 timestamp from the clock, so under a `FixedClock` two ids share the millisecond and their order is random. Use the fixture ids for every ordering assertion.

> **Hard rule:** **Dependencies point inward:** presentation → domain ← data. `domain/` is pure Dart — no Flutter,
> no drift imports. Only `data/` repositories touch drift; mappers turn rows into entities.
> Validation returns a typed result (a `sealed` failure with a human-readable message) — never
> throws for user-input errors. Unexpected exceptions surface as `AsyncValue.error`.
>
> — `CLAUDE.md, «Layout and layering», verbatim` · full text: [CLAUDE.md](../../../../CLAUDE.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

| Column | Type | Constraints | Change |
|---|---|---|---|
| `id` | TEXT | PRIMARY KEY, NOT NULL — UUID v7, never changed; `id DESC` is the same-minute tie-break | read-only |
| `medicine_id` | TEXT | NOT NULL, FK → `medicines(id)` ON DELETE CASCADE — written on insert, never on update | read-only |
| `amount_mg` | REAL | NOT NULL, CHECK `amount_mg > 0` | read-only |
| `taken_at` | INTEGER | NOT NULL, CHECK `taken_at % 60 = 0` — UTC unix seconds, whole minute | read-only |

— `data-model.md §Entities, table doses, abridged` · full text: [data-model.md](../data-model.md)

Reads and writes all four columns on insert; `update` writes `amount_mg` and `taken_at` only.

## API contract

Internal — no API surface. Implements `DoseRepository` (T5) over `AppDatabase`.

## Acceptance criteria

### AC-01 (US-01) — happy path

> **Given** the Medicine taker has registered "Ibuprofen"
> **When** they log a 250 mg Dose of "Ibuprofen" at 08:00 today, and later another 250 mg Dose at 14:00 today
> **Then** the app confirms each Dose is saved, and both appear in the Dose history of "Ibuprofen"
>
> — `spec.md §5, AC-01, verbatim` · full text: [spec.md](../spec.md)

### AC-02b (US-01) — happy path (two Doses in the same minute)

> **Given** the Medicine taker has already logged a 250 mg Dose of "Ibuprofen" at 08:00 today
> **When** they log another 250 mg Dose of "Ibuprofen" for 08:00 today
> **Then** the app saves it without a warning, and the Dose history of "Ibuprofen" shows two separate 250 mg Doses at 08:00, the one logged last listed first
>
> — `spec.md §5, AC-02b, verbatim` · full text: [spec.md](../spec.md)

### AC-06 (US-02) — happy path

> **Given** "Ibuprofen" has Doses of 250 mg at 08:00 on 1 March, 150 mg at 14:00 on 1 March and 250 mg at 08:00 on 2 March, and "Paracetamol" has one Dose
> **When** the Medicine taker opens the Dose history of "Ibuprofen"
> **Then** they see exactly those three Doses, each with its amount in mg as entered, without trailing zeros (250, 0.5), and its date and time in the phone's local time, newest first: 2 March 08:00, 1 March 14:00, 1 March 08:00. The "Paracetamol" Dose is not listed
>
> — `spec.md §5, AC-06, verbatim` · full text: [spec.md](../spec.md)

### AC-08 (US-02) — cross-context

> **Given** "Ibuprofen" has two logged Doses
> **When** the Medicine taker renames it to "Ibuprofen Forte", or changes its Half-life, in the Medicines register
> **Then** the Dose history of "Ibuprofen Forte" shows the same two Doses with the same amounts and times. No Dose is lost, duplicated or left under the old name
>
> — `spec.md §5, AC-08, verbatim` · full text: [spec.md](../spec.md)

### AC-09 (US-03) — happy path (correct a Dose)

> **Given** "Ibuprofen" has a Dose of 2500 mg at 08:00 today that should have been 250 mg at 07:30
> **When** the Medicine taker corrects its amount to 250 mg and its time to 07:30, and saves
> **Then** the Dose history shows that Dose once, as 250 mg at 07:30, in its place by time. No second Dose appears
>
> — `spec.md §5, AC-09, verbatim` · full text: [spec.md](../spec.md)

### AC-11 (US-03) — happy path (delete a Dose)

> **Given** "Ibuprofen" has Doses at 08:00 and 14:00 today
> **When** the Medicine taker deletes the 14:00 Dose and confirms
> **Then** the Dose history shows only the 08:00 Dose. If they cancel instead, both Doses stay
>
> — `spec.md §5, AC-11, verbatim` · full text: [spec.md](../spec.md)

### AC-13 (US-04) — cross-context

> **Given** the Medicine taker has deleted "Ibuprofen" with its Doses, and "Paracetamol" has Doses of its own
> **When** they register a new Medicine named "Ibuprofen" and open its Dose history
> **Then** the history is empty, because the old Doses were deleted with the old Medicine and do not come back. The Doses of "Paracetamol" are unchanged
>
> — `spec.md §5, AC-13, verbatim` · full text: [spec.md](../spec.md)

### AC-14 (US-05) — happy path

> **Given** the Medicine taker has logged, corrected and deleted Doses
> **When** they close the app completely (or the phone restarts) and open it again
> **Then** every Dose is still there exactly as it was last saved, with the same Medicine, amount, date and time, and no deleted Dose comes back
>
> — `spec.md §5, AC-14, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write `dose_fixtures.dart` per the data model — `test/features/doses/`
- [ ] Write `drift_dose_repository_test.dart` on `AppDatabase(NativeDatabase.memory())`: history of Ibuprofen lists only its Doses, newest first (2 Mar 08:00, 1 Mar 14:00, 1 Mar 08:00); same-minute pair → `…0102` first; `update` keeps the id and row count and leaves `medicine_id`; `delete` removes one; `countForMedicine`; renaming the Medicine (step-2 repository `update`) leaves the stream's Doses unchanged; after deleting the Medicine the stream emits `[]`; `taken_at` reads back as UTC; `EXPLAIN QUERY PLAN` of the history query uses `doses_medicine_id_taken_at_id` with no temp B-tree for ORDER BY
- [ ] Write `dose_restart_test.dart` modelled on `test/features/medicines/data/medicine_restart_test.dart`
- [ ] Implement the mapper (`toUtc()` on read) — `lib/features/doses/data/dose_mapper.dart`
- [ ] Implement the repository — `lib/features/doses/data/drift_dose_repository.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| Two Doses at the same minute | the later-logged (greater v7 id) first |
| drift returns a local `DateTime` | mapper converts to UTC |
| Insert with an unknown Medicine id | SQLite refuses it; the exception propagates (a bug, not a user error) |
| Medicine deleted while its history is watched | the stream emits an empty list |
| App closed and reopened | every saved Dose back unchanged, no deleted Dose restored |

## Definition of Done

- [ ] `flutter test test/features/doses/data/` passes, including the restart test and the query-plan check
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed
