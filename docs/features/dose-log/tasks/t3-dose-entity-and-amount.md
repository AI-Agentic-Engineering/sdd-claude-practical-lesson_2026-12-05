---
id: T3
title: "Add the Dose entity, the DoseAmount value object and the sealed DoseFailure"
layer: "domain"
deps: ["T1"]
blocks: ["T5"]
acs: ["AC-03", "AC-04"]
files_hint: ["lib/features/doses/domain/dose.dart", "lib/features/doses/domain/dose_amount.dart", "lib/features/doses/domain/dose_failure.dart", "test/features/doses/domain/dose_amount_test.dart", "test/features/doses/domain/dose_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T3 — Add the Dose entity, the DoseAmount value object and the sealed DoseFailure

## Place in the sequence

- **Blocked by:** T1 — Move the decimal parser and the trailing-zero formatter to lib/core/text/ and reuse them in HalfLife · **Blocks:** T5 — Add the DoseRepository interface and the SaveDose use case (log, correct in place, failures collected) · **Wave:** 2 (after its last dependency).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to record each Dose I take (which Medicine, the amount in mg, the date and time), as many times as I take it
> **So that** every intake counts towards my later estimates
>
> — `spec.md §4, US-01, verbatim` · full text: [spec.md](../spec.md)

This task defines what a valid Dose is and the explanations the form shows when it is not.

## Inlined context

> `dose.dart` entity: id (UUID v7), medicineId, DoseAmount, takenAt (UTC, to the minute) · `dose_amount.dart` value object: positive finite mg, no upper limit, shown without trailing zeros · `dose_failure.dart` sealed failures: no Medicine chosen, invalid amount, time in the future
>
> — `sad.md §5, internal decomposition (doses/domain), verbatim` · full text: [sad.md](../sad.md)

> A Dose is a positive amount in mg plus a UTC instant to the minute, identified by a UUID v7 id that a correction never changes. The amount is kept as entered (a double, no upper limit).
>
> — `sad.md §4, choice 4, abridged` · full text: [sad.md](../sad.md)

> Step 2's `Validated<T>` / `Invalid` in `medicines/domain/medicine_failure.dart` carries a `MedicineFailure`, so it does not fit Dose failures. Use a small typed result of the doses feature's own (or `DoseAmount?` plus the failure from the use case); do not make `doses` depend on `MedicineFailure`.
>
> — `lib/features/medicines/domain/medicine_failure.dart, current code, abridged` · full text: [medicine_failure.dart](../../../../lib/features/medicines/domain/medicine_failure.dart)

> **Hard rule:** **Dependencies point inward:** presentation → domain ← data. `domain/` is pure Dart — no Flutter,
> no drift imports. Only `data/` repositories touch drift; mappers turn rows into entities.
> Validation returns a typed result (a `sealed` failure with a human-readable message) — never
> throws for user-input errors. Unexpected exceptions surface as `AsyncValue.error`.
>
> — `CLAUDE.md, «Layout and layering», verbatim` · full text: [CLAUDE.md](../../../../CLAUDE.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface. `final class Dose {id, medicineId, amount, takenAt}` with value equality; `takenAt` must be UTC and a whole minute. `DoseAmount.parse(String)` → typed result; `DoseAmount.mg` (double). `sealed class DoseFailure { String get message; }` with `NoMedicineChosen` («Choose a Medicine.»), `InvalidAmount` («The amount must be a positive number of mg.»), `FutureTime` («A Dose can only be logged for a time that has already passed.»).

## Acceptance criteria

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

## Checklist

- [ ] Write `dose_amount_test.dart`: `"250"`, `"0.5"`, `"0,5"`, `"2500"` valid; `""`, `"0"`, `"-1"`, `"abc"` → `InvalidAmount` — `test/features/doses/domain/`
- [ ] Write `dose_test.dart`: equality; a non-UTC or non-whole-minute `takenAt` is rejected by an assert
- [ ] Implement `DoseAmount` on `parseDecimal` (T1) with the `> 0` check — `lib/features/doses/domain/dose_amount.dart`
- [ ] Implement `DoseFailure` and its three subclasses with value equality, as `MedicineFailure` does — `dose_failure.dart`
- [ ] Implement `Dose` — `dose.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| Amount `0`, negative, empty or text | `InvalidAmount` with its message |
| Amount `2500` | valid — no upper limit |
| Amount `0,5` | valid, 0.5 mg |

## Definition of Done

- [ ] `flutter test test/features/doses/domain/` passes
- [ ] `lib/features/doses/domain/` imports neither Flutter nor drift
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed
