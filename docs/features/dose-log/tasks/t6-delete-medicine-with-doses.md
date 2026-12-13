---
id: T6
title: "Add MedicineRepository.delete and the DeleteMedicineWithDoses use case"
layer: "app"
deps: ["T4", "T5"]
blocks: ["T8"]
acs: ["AC-12", "AC-13"]
files_hint: ["lib/features/medicines/domain/medicine_repository.dart", "lib/features/medicines/data/drift_medicine_repository.dart", "test/features/medicines/fake_medicine_repository.dart", "test/features/medicines/data/drift_medicine_repository_test.dart", "lib/features/doses/domain/delete_medicine_with_doses.dart", "test/features/doses/domain/delete_medicine_with_doses_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T6 — Add MedicineRepository.delete and the DeleteMedicineWithDoses use case

## Place in the sequence

- **Blocked by:** T4 — Create the doses table (schemaVersion 2 → 3) with the cascade foreign key and the history index, T5 — Add the DoseRepository interface and the SaveDose use case (log, correct in place, failures collected) · **Blocks:** T8 — Wire the doses Riverpod providers: repository, history stream, save and delete use cases, form notifier · **Wave:** 4 (after its last dependency).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to delete a Medicine I no longer track, after being warned that its Doses go with it
> **So that** my list stays tidy without leaving Doses that belong to nothing
>
> — `spec.md §4, US-04, verbatim` · full text: [spec.md](../spec.md)

This task deletes a Medicine with its Doses and gives the warning its count, owned by the doses feature.

## Inlined context

> **Chosen:** option 1, `doses` owns Medicine deletion. The dependency stays one-way (`doses` → `medicines`).
> - `lib/features/medicines/domain/medicine_repository.dart` gains `Future<void> delete(String id)`. Its drift implementation is one `DELETE` (ADR-0001 cascades the Doses). `medicines` has no delete UI.
> - `lib/features/doses/domain/delete_medicine_with_doses.dart` has two calls: `countDoses(medicineId)` for the warning text ("3 Doses will also be deleted"), and `call(medicineId)` after the confirmation. A Medicine with no Doses is also deleted only after a confirmation (AC-12).
> - The `delete` method's doc comment points to `DeleteMedicineWithDoses`.
>
> — `adr/0002, Decision outcome + Consequences, abridged` · full text: [ADR-0002](../adr/0002-own-medicine-deletion-in-the-doses-feature.md)

> Repository tests on `AppDatabase(NativeDatabase.memory())`, which runs `beforeOpen` and so turns foreign keys on: (a) deleting a Medicine with 3 Doses leaves 0 Doses for it and leaves another Medicine's Doses untouched (AC-12, AC-13); (c) a `watch` on the deleted Medicine's Doses emits an empty list.
>
> — `adr/0001, Decision outcome «Mechanics», abridged` · full text: [ADR-0001](../adr/0001-delete-doses-with-their-medicine-by-a-foreign-key-cascade.md)

Compile-coupled: adding `delete` to the `MedicineRepository` interface breaks `DriftMedicineRepository` and `FakeMedicineRepository` until both implement it, so all three change in this task. T7 (`DriftDoseRepository`) does not exist yet: seed Doses in the cascade test with drift companions (`db.into(db.doses).insert(...)`).

> **Hard rule:** `doses` may import `medicines/domain` and the Riverpod providers in `medicines/presentation` (the repository `Provider` and the Medicines `StreamProvider`, which CLAUDE.md places there), never its widgets. It routes to `medicines` screens by path. `medicines` never imports `doses`.
>
> — `adr/0002, Decision outcome «Mechanics», abridged` · full text: [ADR-0002](../adr/0002-own-medicine-deletion-in-the-doses-feature.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

| Column | Type | Constraints | Change |
|---|---|---|---|
| `id` | TEXT | PRIMARY KEY, NOT NULL — UUID v7, never changed; `id DESC` is the same-minute tie-break | read-only |
| `medicine_id` | TEXT | NOT NULL, FK → `medicines(id)` ON DELETE CASCADE — written on insert, never on update | read-only |
| `amount_mg` | REAL | NOT NULL, CHECK `amount_mg > 0` | read-only |
| `taken_at` | INTEGER | NOT NULL, CHECK `taken_at % 60 = 0` — UTC unix seconds, whole minute | read-only |

— `data-model.md §Entities, table doses, abridged` · full text: [data-model.md](../data-model.md)

`medicines` row: deleted by `id` (one statement); the cascade deletes its `doses` rows.

## API contract

Internal — no API surface. `MedicineRepository.delete(String id)` · `DeleteMedicineWithDoses(MedicineRepository, DoseRepository)` with `Future<int> countDoses(String medicineId)` and `Future<void> call(String medicineId)`.

## Acceptance criteria

### AC-12 (US-04) — domain invariant

> **Given** "Ibuprofen" has three logged Doses
> **When** the Medicine taker deletes "Ibuprofen"
> **Then** the app first warns that its 3 Doses will also be deleted, because every Dose belongs to a registered Medicine. It removes "Ibuprofen" and its Doses only after they confirm; if they cancel, nothing changes. A Medicine with no Doses is also deleted only after they confirm
>
> — `spec.md §5, AC-12, verbatim` · full text: [spec.md](../spec.md)

### AC-13 (US-04) — cross-context

> **Given** the Medicine taker has deleted "Ibuprofen" with its Doses, and "Paracetamol" has Doses of its own
> **When** they register a new Medicine named "Ibuprofen" and open its Dose history
> **Then** the history is empty, because the old Doses were deleted with the old Medicine and do not come back. The Doses of "Paracetamol" are unchanged
>
> — `spec.md §5, AC-13, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Add `delete(String id)` to the interface with a doc comment pointing to `DeleteMedicineWithDoses` — `lib/features/medicines/domain/medicine_repository.dart`
- [ ] Implement it in `DriftMedicineRepository` (one `DELETE`) and in `FakeMedicineRepository`
- [ ] Extend `drift_medicine_repository_test.dart`: deleting Ibuprofen with 3 Doses leaves 0 of its Doses and Paracetamol's Doses unchanged; deleting an unknown id is a no-op
- [ ] Write `delete_medicine_with_doses_test.dart` with the fakes: `countDoses` returns 3 / 0; `call` deletes through `MedicineRepository.delete` — `test/features/doses/domain/`
- [ ] Implement the use case — `lib/features/doses/domain/delete_medicine_with_doses.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| Medicine with no Doses | count 0; still deleted only through `call` after the confirmation (T13) |
| Other Medicines' Doses | unchanged |
| A new Medicine registered later with the same name | has a new id, so none of the old Doses belong to it |

## Definition of Done

- [ ] the cascade repository test and the use-case test pass
- [ ] `lib/features/medicines/` still imports nothing from `lib/features/doses/`
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed
