---
id: T5
title: "Add the DoseRepository interface and the SaveDose use case (log, correct in place, failures collected)"
layer: "app"
deps: ["T3"]
blocks: ["T6", "T7"]
acs: ["AC-01", "AC-02", "AC-02b", "AC-03", "AC-04", "AC-09", "AC-10"]
files_hint: ["lib/features/doses/domain/dose_repository.dart", "lib/features/doses/domain/save_dose.dart", "test/features/doses/domain/save_dose_test.dart", "test/features/doses/fake_dose_repository.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T5 — Add the DoseRepository interface and the SaveDose use case (log, correct in place, failures collected)

## Place in the sequence

- **Blocked by:** T3 — Add the Dose entity, the DoseAmount value object and the sealed DoseFailure · **Blocks:** T6 — Add MedicineRepository.delete and the DeleteMedicineWithDoses use case, T7 — Implement DriftDoseRepository and its mapper, with in-memory, ordering and restart tests · **Wave:** 3 (after its last dependency).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to change the amount or time of a Dose, or delete a Dose I logged by mistake
> **So that** a typing mistake doesn't distort my record or my later estimates
>
> — `spec.md §4, US-03, verbatim` · full text: [spec.md](../spec.md)

This task is the one save path for logging and correcting a Dose: every check, a new id on insert, and an in-place update that never moves the Dose to another Medicine.

## Inlined context

> `dose_repository.dart` interface: watch for a Medicine (newest first), find by id, count for a Medicine, insert, update, delete · `save_dose.dart` use case: validate (all failures at once), insert with a new id, or update the amount and taken-at in place (a correction never changes medicineId)
>
> — `sad.md §5, internal decomposition (doses/domain), verbatim` · full text: [sad.md](../sad.md)

> Failures are **collected, not fail-fast**: a missing Medicine, an invalid amount and a future time can show together. A correction uses the same rules and messages as logging (AC-10). It changes only the amount and the taken-at: the Medicine is shown read-only, and the repository's update never writes `medicine_id` (spec §3 non-goal).
>
> — `sad.md §8, «Validation and errors», abridged` · full text: [sad.md](../sad.md)

> Flow 1: save draft (Medicine id or none, amount text, taken-at converted from local time to a UTC minute) → validate the Medicine choice, the amount and that the time is not after now → a field is invalid: failures, all at once → else insert the Dose with a new UUID v7 id.
> Flow 4: validate the amount, and that taken-at is not after the clock reading at save (09:41 is accepted at 09:44) → insert, no check for another Dose in the same minute.
> Flow 5: invalid → nothing written, the Dose keeps its previous amount and time → valid → update in place by id; the store write fails unexpectedly → error surfaces.
>
> — `sad.md §6, flows 1, 4, 5, abridged` · full text: [sad.md](../sad.md)

Note: `lib/core/time/clock.dart` and `lib/core/ids/id_generator.dart` import `flutter_riverpod`, so `doses/domain` must not import them. Inject `DateTime Function() now` and `String Function() newId` instead (T8 passes `ref.read(clockProvider).now` and `ref.read(idGeneratorProvider).next`), the same way step 2's `SaveMedicine` does.

> **Hard rule:** **Dependencies point inward:** presentation → domain ← data. `domain/` is pure Dart — no Flutter,
> no drift imports. Only `data/` repositories touch drift; mappers turn rows into entities.
> Validation returns a typed result (a `sealed` failure with a human-readable message) — never
> throws for user-input errors. Unexpected exceptions surface as `AsyncValue.error`.
>
> — `CLAUDE.md, «Layout and layering», verbatim` · full text: [CLAUDE.md](../../../../CLAUDE.md)

> **Hard rule:** Every instant is stored as **UTC**; convert to local time only at the UI boundary (display, input).
> Domain code never calls `DateTime.now()` — it reads `clockProvider`; tests use `FixedClock`.
>
> — `CLAUDE.md, «IDs and time», verbatim` · full text: [CLAUDE.md](../../../../CLAUDE.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes. (T7 implements this interface over `doses`.)

## API contract

Internal — no API surface. `abstract interface class DoseRepository { Stream<List<Dose>> watchForMedicine(String medicineId); Future<Dose?> findById(String id); Future<int> countForMedicine(String medicineId); Future<void> insert(Dose dose); Future<void> update(Dose dose); Future<void> delete(String id); }` — `update` writes only `amount_mg` and `taken_at`. `SaveDose(repo, {newId, now}).call({String? id, String? medicineId, required String amountText, required DateTime takenAt})` → `DoseSaveResult`: `DoseSaved(Dose)` or `DoseRejected(List<DoseFailure>)`.

## Acceptance criteria

### AC-01 (US-01) — happy path

> **Given** the Medicine taker has registered "Ibuprofen"
> **When** they log a 250 mg Dose of "Ibuprofen" at 08:00 today, and later another 250 mg Dose at 14:00 today
> **Then** the app confirms each Dose is saved, and both appear in the Dose history of "Ibuprofen"
>
> — `spec.md §5, AC-01, verbatim` · full text: [spec.md](../spec.md)

### AC-02 (US-01) — happy path (when the Dose was taken)

> **Given** the Medicine taker starts logging a Dose of "Ibuprofen" at 09:41
> **When** they enter the amount and save without changing the date or time
> **Then** the Dose is logged for 09:41 today, even if they save at 09:44: the default is the time the form was opened. Before saving they can instead pick any earlier date and time, to the minute, with no earliest limit, and the Dose is logged for that moment. Every Dose time is kept to the minute, without seconds. A local time that happens twice when the clocks go back is taken as its first occurrence, and a local time skipped when the clocks go forward is moved one hour later (03:30 becomes 04:30), as the phone itself does
>
> — `spec.md §5, AC-02, verbatim` · full text: [spec.md](../spec.md)

### AC-02b (US-01) — happy path (two Doses in the same minute)

> **Given** the Medicine taker has already logged a 250 mg Dose of "Ibuprofen" at 08:00 today
> **When** they log another 250 mg Dose of "Ibuprofen" for 08:00 today
> **Then** the app saves it without a warning, and the Dose history of "Ibuprofen" shows two separate 250 mg Doses at 08:00, the one logged last listed first
>
> — `spec.md §5, AC-02b, verbatim` · full text: [spec.md](../spec.md)

### AC-03 (US-01) — error

> **Given** the Medicine taker is logging a Dose
> **When** they choose no Medicine, or enter an amount that is empty, zero, negative or not a number, and try to save
> **Then** the Dose is not saved, the app explains that a Medicine must be chosen and that the amount must be a positive number of mg (a decimal such as 0.5 or 0,5 is accepted, with either "." or "," as the separator and any number of decimal places; there is no upper limit, so 2500 is accepted), and what they typed stays in the form
>
> — `spec.md §5, AC-03, verbatim` · full text: [spec.md](../spec.md)

### AC-04 (US-01) — domain invariant

> **Given** the current time is 10:00 today
> **When** the Medicine taker tries to log a Dose for 18:00 today, or for any later date
> **Then** the Dose is not saved, the app explains that a Dose can only be logged for a time that has already passed, and what they typed stays in the form
>
> — `spec.md §5, AC-04, verbatim` · full text: [spec.md](../spec.md)

### AC-09 (US-03) — happy path (correct a Dose)

> **Given** "Ibuprofen" has a Dose of 2500 mg at 08:00 today that should have been 250 mg at 07:30
> **When** the Medicine taker corrects its amount to 250 mg and its time to 07:30, and saves
> **Then** the Dose history shows that Dose once, as 250 mg at 07:30, in its place by time. No second Dose appears
>
> — `spec.md §5, AC-09, verbatim` · full text: [spec.md](../spec.md)

### AC-10 (US-03) — error

> **Given** "Ibuprofen" has a Dose of 250 mg at 08:00 today
> **When** the Medicine taker edits it with an invalid amount (as in AC-03) or a future time (as in AC-04) and tries to save
> **Then** the change is not saved, the app gives the same explanation as when logging, and the Dose keeps 250 mg at 08:00
>
> — `spec.md §5, AC-10, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write `test/features/doses/fake_dose_repository.dart` (in-memory, ordered newest `takenAt` then `id` descending) and `save_dose_test.dart` first — `test/features/doses/`
- [ ] Cover: log valid → inserted with the injected id, `takenAt` truncated to the minute; no Medicine + empty amount + future time → three failures, nothing written; taken-at 09:41 accepted when `now` is 09:44; a time after `now` → `FutureTime`; two Doses in the same minute → both inserted; correct valid → same id, new amount and time, `medicineId` unchanged even if a different one is passed; correct invalid → nothing written
- [ ] Define the interface — `lib/features/doses/domain/dose_repository.dart`
- [ ] Implement `SaveDose` with injected `newId` and `now` — `lib/features/doses/domain/save_dose.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| No Medicine, invalid amount and future time together | all three failures returned at once; nothing written |
| taken-at equal to the current minute | accepted (not after now) |
| Same Medicine, amount and minute as an existing Dose | saved as a second Dose, no warning |
| Correcting a Dose id that no longer exists | treated as unexpected: the error propagates (surfaces as `AsyncValue.error`) |
| Correct mode given another `medicineId` | ignored — the Dose keeps its Medicine |

## Definition of Done

- [ ] `flutter test test/features/doses/domain/` passes, one test per edge case above
- [ ] `doses/domain` has no Flutter, drift or Riverpod import
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed
