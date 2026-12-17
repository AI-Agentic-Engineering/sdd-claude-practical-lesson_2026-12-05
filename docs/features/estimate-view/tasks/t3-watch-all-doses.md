---
id: T3
title: "Add DoseRepository.watchAll, one watched stream of every Dose"
layer: "infra"
deps: []
blocks: ["T6"]
acs: ["AC-12", "AC-14"]
files_hint: ["lib/features/doses/domain/dose_repository.dart", "lib/features/doses/data/drift_dose_repository.dart", "test/features/doses/data/drift_dose_repository_test.dart", "test/features/doses/fake_dose_repository.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T3 — Add DoseRepository.watchAll, one watched stream of every Dose

## Place in the sequence

- **Blocked by:** nothing · **Blocks:** T6 — Wire the estimate providers: all Doses, the current minute, the Chosen moment and one combined result · **Wave:** 1 (no dependencies).
- **Lane:** shares `test/features/doses/fake_dose_repository.dart` with T6 — serialized.

## Why (user story)

> **As a** Medicine taker
> **I want** the Remaining amounts to reflect every Dose I log, correct or delete and every Medicine I rename, change or delete, without restarting anything
> **So that** a correction fixes my estimate at once
>
> — `spec.md §4, US-04, verbatim` · full text: [spec.md](../spec.md)

This task delivers the one stream of records that makes the estimate follow every logged, corrected or deleted Dose.

## Inlined context

> Add `DoseRepository.watchAll()`, one drift `watch` query over the whole `doses` table.
>
> — `adr/0001 §Considered options, option 1 (chosen), abridged` · full text: [ADR-0001](../adr/0001-read-all-doses-in-one-stream-and-estimate-in-memory.md)

> drift re-emits the stream after every Dose insert, correction or deletion, and after a Medicine deletion through the cascade (DL-0001)
>
> — `adr/0001 §Consequences, abridged` · full text: [ADR-0001](../adr/0001-read-all-doses-in-one-stream-and-estimate-in-memory.md)

The interface change and all of its implementers are in this one task, because it would not compile otherwise: `DriftDoseRepository`, and the test `FakeDoseRepository` (which `_HeldCountDoseRepository` extends).

> **Hard rule:** Only `data/` repositories touch drift; mappers turn rows into entities.
>
> — `CLAUDE.md §Layout and layering, abridged` · full text: [CLAUDE.md](../../../../CLAUDE.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [screens.md](../screens.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

| Column | Type | Constraints | Change |
|---|---|---|---|
| `doses.medicine_id`, `doses.amount_mg`, `doses.taken_at`, `doses.id` | `text`, `real`, `integer` (UTC unix seconds), `text` | existing | read-only |

Full scan of `doses`, no filter, no new index, `schemaVersion` stays at 3.

— `data-model.md §Entities, table doses, abridged` · full text: [data-model.md](../data-model.md)

## API contract

Internal — no API surface. New method: `Stream<List<Dose>> watchAll()` on `DoseRepository`, in no promised order.

## Acceptance criteria

### AC-12 (US-04) — cross-context (a Dose is corrected or deleted)

> **Given** "Ibuprofen" has a Half-life of 4 hours, a Dose mistyped as 2500 mg at 08:00 today and a 100 mg Dose at 12:00 today, and at 16:00 the estimate shows 675 mg with 2 Doses counted
> **When** the Medicine taker corrects the mistyped Dose to 100 mg in the Dose log and comes back, and then deletes the 12:00 Dose and comes back again
> **Then** after the correction "Ibuprofen" shows 75 mg with 2 Doses counted, and after the deletion 25 mg with 1 Dose counted, without restarting the app
>
> — `spec.md §5, AC-12, verbatim` · full text: [spec.md](../spec.md)

### AC-14 (US-04) — cross-context (a Medicine is deleted with its Doses)

> **Given** the estimate shows "Ibuprofen" and "Paracetamol", each with Doses
> **When** the Medicine taker deletes "Ibuprofen" together with its Doses (after the Dose log's warning) and comes back to the estimate
> **Then** "Ibuprofen" no longer has a row and the amount of "Paracetamol" is unchanged. If they later register a new Medicine named "Ibuprofen", its row shows 0 mg with 0 Doses counted
>
> — `spec.md §5, AC-14, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write the repository tests on an in-memory database: Doses of two Medicines all arrive with UTC `takenAt`; an insert, an update and a delete each re-emit; deleting a Medicine through `DriftMedicineRepository` re-emits without its Doses; an empty table emits an empty list — `drift_dose_repository_test.dart`
- [ ] Add `watchAll()` with its doc comment — `lib/features/doses/domain/dose_repository.dart`
- [ ] Implement it with `_db.select(_db.doses).watch()` and `toDomain()` — `lib/features/doses/data/drift_dose_repository.dart`
- [ ] Implement it in the fake, honouring `listError` and `_changes` like `watchForMedicine` — `test/features/doses/fake_dose_repository.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| no Dose at all | emits `[]`, not nothing |
| a Medicine is deleted with its Doses | re-emits without them (foreign-key cascade) |
| the query fails | the stream emits the error, with no partial list |

## Definition of Done

- [ ] `flutter test test/features/doses/data/drift_dose_repository_test.dart` passes with a re-emission test for insert, correction, deletion and Medicine deletion
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
