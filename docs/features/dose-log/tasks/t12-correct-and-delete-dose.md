---
id: T12
title: "Add SCR-04 correct mode with Delete Dose and its SCR-05 confirmation"
layer: "ui"
deps: ["T10"]
blocks: ["T14"]
acs: ["AC-09", "AC-10", "AC-11", "AC-16"]
files_hint: ["lib/features/doses/presentation/dose_form_screen.dart", "lib/features/doses/presentation/doses_routes.dart", "lib/features/doses/presentation/dose_history_screen.dart", "test/features/doses/presentation/dose_form_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T12 — Add SCR-04 correct mode with Delete Dose and its SCR-05 confirmation

## Place in the sequence

- **Blocked by:** T10 — Build SCR-04 Dose form in log mode, its route, and the Log a Dose actions on SCR-01 and SCR-03 · **Blocks:** T14 — Add end-to-end widget tests through the real app for the dose flows, and the no-network-package guard · **Wave:** 8 (after its last dependency).
- **Lane:** shares `lib/features/doses/presentation/dose_history_screen.dart` with T9; shares `lib/features/doses/presentation/dose_form_screen.dart` with T10; shares `lib/features/doses/presentation/dose_form_screen.dart` with T11; shares `lib/features/doses/presentation/dose_history_screen.dart` with T13 — serialized.

## Why (user story)

> **As a** Medicine taker
> **I want** to change the amount or time of a Dose, or delete a Dose I logged by mistake
> **So that** a typing mistake doesn't distort my record or my later estimates
>
> — `spec.md §4, US-03, verbatim` · full text: [spec.md](../spec.md)

This task lets the Medicine taker fix or remove a Dose they got wrong.

## Inlined context

> Flow US-03: SCR-03 taps a Dose → SCR-04 correct mode, filled with its amount and time, Medicine fixed → save → a check fails: same explanation as when logging, edit kept, stored Dose unchanged → both pass: SCR-03 saved confirmation, the same Dose listed once with its new values. Leaves without saving → SCR-03, the Dose keeps its previous amount and time. Delete Dose → SCR-05 confirmation → confirms: SCR-03 without that Dose → cancels: back to SCR-04, the Dose unchanged.
>
> — `ux-flows.md §Flows, Flow US-03, abridged` · full text: [ux-flows.md](../ux-flows.md)

> `/doses/:doseId/edit` is the Dose form in correct mode, with "Delete Dose" and its confirmation (AC-09 – AC-11).
>
> — `adr/0003, Decision outcome «Mechanics», verbatim` · full text: [ADR-0003](../adr/0003-open-a-medicines-dose-history-from-the-medicines-list.md)

> A correction ... changes only the amount and the taken-at: the Medicine is shown read-only, and the repository's update never writes `medicine_id` (spec §3 non-goal).
>
> — `sad.md §8, «Validation and errors», abridged` · full text: [sad.md](../sad.md)

Reuse T10's form (one form, two modes — ux-flows ledger item 2) and `doseFormProvider.save(id: …)` / `delete(doseId)` from T8. Prefill with `formatDecimal` and `utcToLocal`. If the Dose no longer exists when the form loads, return to the history.

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface. Route `/doses/:doseId/edit`.

## Acceptance criteria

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

### AC-11 (US-03) — happy path (delete a Dose)

> **Given** "Ibuprofen" has Doses at 08:00 and 14:00 today
> **When** the Medicine taker deletes the 14:00 Dose and confirms
> **Then** the Dose history shows only the 08:00 Dose. If they cancel instead, both Doses stay
>
> — `spec.md §5, AC-11, verbatim` · full text: [spec.md](../spec.md)

### AC-16 (US-01, US-03) — happy path (leaving without saving)

> **Given** the Medicine taker has started logging a Dose, or changing the 08:00 Dose of "Ibuprofen"
> **When** they leave the form without saving
> **Then** the app does not ask "discard changes?" first (as in the Medicines register), no Dose is added, and the 08:00 Dose keeps its previous amount and time
>
> — `spec.md §5, AC-16, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Extend `dose_form_screen_test.dart`: correct mode prefilled (2500 mg 08:00); change to 250 mg 07:30 and save → history shows one Dose 250 mg 07:30; invalid amount / future time → explanation, stored Dose unchanged; Delete Dose → confirm removes it, cancel keeps it and stays on the form; back → unchanged
- [ ] Add correct mode and Delete Dose with the SCR-05 dialog — `dose_form_screen.dart`; route — `doses_routes.dart`
- [ ] Make tapping a Dose on SCR-03 open it — `dose_history_screen.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| 2500 mg corrected to 250 mg and 08:00 to 07:30 | one Dose, re-sorted by time, no second Dose |
| Correction to a future time | refused with the logging explanation; Dose keeps 250 mg 08:00 |
| Delete Dose cancelled | back on the form, Dose unchanged |
| Medicine field in correct mode | shown read-only |

## Definition of Done

- [ ] `flutter test test/features/doses/presentation/` passes
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed
