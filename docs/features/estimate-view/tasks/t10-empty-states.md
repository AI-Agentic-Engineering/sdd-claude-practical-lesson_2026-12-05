---
id: T10
title: "Add the no-Medicine and no-Dose states of SCR-07 with their shortcuts"
layer: "ui"
deps: ["T7"]
blocks: ["T11"]
acs: ["AC-05", "AC-05b", "AC-10"]
files_hint: ["lib/features/estimate/presentation/estimate_screen.dart", "test/features/estimate/presentation/estimate_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T10 — Add the no-Medicine and no-Dose states of SCR-07 with their shortcuts

## Place in the sequence

- **Blocked by:** T7 — Build the SCR-07 estimate view with its rows, notice, loading and error states, and its route · **Blocks:** T11 — Add the two-pane wide layout and test the notice in every state that shows an amount · **Wave:** 5 (after its last dependency).
- **Lane:** shares `lib/features/estimate/presentation/estimate_screen.dart` (+1 more) with T7; `lib/features/estimate/presentation/estimate_screen.dart` with T8; `lib/features/estimate/presentation/estimate_screen.dart` (+1 more) with T9; `lib/features/estimate/presentation/estimate_screen.dart` with T11 — serialized.

## Why (user story)

> **As a** Medicine taker
> **I want** to open the estimate and see right away the Remaining amount of each Medicine at the current moment
> **So that** I know roughly how much of each medicine is in my body right now
>
> — `spec.md §4, US-01, verbatim` · full text: [spec.md](../spec.md)

This task tells the Medicine taker what is missing and takes them straight to it.

## Inlined context

> At least one Medicine, and no Dose logged for **any** Medicine (AC-05b). Every row shows "0 mg" and "0 Doses counted". This does not depend on the Chosen moment, so it combines with now, picked and future […] `EmptyStateMessage` ("No Dose logged yet", "Log the first Dose") above the rows
>
> — `screens.md §SCR-07, States, abridged` · full text: [screens.md](../screens.md)

> The last Medicine is gone while the estimate is open (AC-05). No moment, rows or notice […] `EmptyStateMessage` ("Nothing to estimate until you register a Medicine.", "Add a Medicine")
>
> — `screens.md §SCR-07, States, abridged` · full text: [screens.md](../screens.md)

> "Add a Medicine" opens SCR-02. After a save, SCR-07 shows the "Medicine saved" snackbar, as SCR-01 does. […] "Log the first Dose" opens SCR-04. After a save, "Dose saved" is shown and that Medicine's SCR-03 opens. Back returns to SCR-07.
>
> — `screens.md §SCR-07, Round trips, abridged` · full text: [screens.md](../screens.md)

> Its test has to empty the Medicines stream while SCR-07 is shown.
>
> — `sad.md §6, Notes from sequences, abridged` · full text: [sad.md](../sad.md)

**States built here (SCR-07):** no-Dose and no-Medicine. Precedent: `_openForm` and `_logDose` in `medicines_list_screen.dart` (a popped id means it saved). Navigate with `AppPaths.addMedicine`, `AppPaths.logDose()` and `AppPaths.doseHistory(id)`.

> **Hard rule:** `estimate` may import `medicines/domain`, `doses/domain`, their Riverpod providers and the pure `formatHalfLife` helper, never their widgets. `medicines` and `doses` never import `estimate`. SCR-01 opens SCR-07 by `AppPaths.estimate` only
>
> — `sad.md §8, «Cross-feature dependencies», verbatim` · full text: [sad.md](../sad.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [screens.md](../screens.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-05 (US-01) — cross-context (no Medicine registered)

> **Given** the Medicine taker has not registered any Medicine
> **When** they look at the Medicines list
> **Then** the list does not offer to open the estimate, and it already invites them to add their first Medicine. If the estimate is open when the last Medicine is deleted, it shows no amounts and no empty list. It tells them there is nothing to estimate until they register a Medicine, and lets them go straight to adding one
>
> — `spec.md §5, AC-05, verbatim` · full text: [spec.md](../spec.md)

### AC-05b (US-01) — cross-context (no Dose logged yet)

> **Given** the Medicine taker has registered "Ibuprofen" and "Paracetamol" and has not logged any Dose
> **When** they open the estimate
> **Then** each Medicine shows 0 mg with 0 Doses counted, and the app tells them to log their first Dose and lets them go straight to the Dose form. This prompt depends only on whether any Dose has been logged for any Medicine, not on the Chosen moment: once one Medicine has a Dose, the prompt is gone, even at a moment before that Dose (AC-08) and even if other Medicines have no Dose
>
> — `spec.md §5, AC-05b, verbatim` · full text: [spec.md](../spec.md)

### AC-10 (US-03) — happy path (checking a value)

> **Given** "Ibuprofen" has a Half-life of 4 hours and "Amiodarone" a Half-life of 58 days, both with Doses
> **When** the Medicine taker looks at their rows and then taps "Ibuprofen"
> **Then** each row shows its Half-life as it was entered in the Medicines register ("4 hours", "58 days") and the number of Doses counted. The tap opens the Dose history of "Ibuprofen". Coming back shows the estimate for the same Chosen moment: a picked moment is kept, and "now" is still now. A picked moment is also kept when they go from an empty state to the Medicine or Dose form and come back, and while the app is in the background. It goes back to now when they leave the estimate for the Medicines list or the app is started afresh
>
> — `spec.md §5, AC-10, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write the widget tests, including emptying the fake Medicines while the screen is shown — `estimate_screen_test.dart`
- [ ] Add both states; the no-Dose prompt is the first item of the list — `estimate_screen.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| one Medicine has a Dose, after the Chosen moment | no prompt, 0 mg with 0 Doses counted |
| the form is left without saving | the same state, with no snackbar |
| a picked moment before the visit to a form | the same picked moment after it |
| no-Medicine | no moment, row, notice or empty list |

## Definition of Done

- [ ] `flutter test test/features/estimate/presentation/estimate_screen_test.dart` passes for both empty states and both round trips
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
