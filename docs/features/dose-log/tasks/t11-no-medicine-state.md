---
id: T11
title: "Add the SCR-04 no-Medicine state and return from Add a Medicine with the new Medicine chosen"
layer: "ui"
deps: ["T10"]
blocks: ["T14"]
acs: ["AC-05"]
files_hint: ["lib/features/doses/presentation/dose_form_screen.dart", "lib/features/medicines/presentation/medicine_form_screen.dart", "lib/features/medicines/presentation/medicines_list_screen.dart", "test/features/doses/presentation/dose_form_screen_test.dart", "test/features/medicines/presentation/medicine_form_screen_test.dart", "test/features/medicines/presentation/medicines_list_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T11 — Add the SCR-04 no-Medicine state and return from Add a Medicine with the new Medicine chosen

## Place in the sequence

- **Blocked by:** T10 — Build SCR-04 Dose form in log mode, its route, and the Log a Dose actions on SCR-01 and SCR-03 · **Blocks:** T14 — Add end-to-end widget tests through the real app for the dose flows, and the no-network-package guard · **Wave:** 8 (after its last dependency).
- **Lane:** shares `lib/features/medicines/presentation/medicines_list_screen.dart` with T9; shares `lib/features/doses/presentation/dose_form_screen.dart` with T10; shares `lib/features/doses/presentation/dose_form_screen.dart` with T12 — serialized.

## Why (user story)

> **As a** Medicine taker
> **I want** to record each Dose I take (which Medicine, the amount in mg, the date and time), as many times as I take it
> **So that** every intake counts towards my later estimates
>
> — `spec.md §4, US-01, verbatim` · full text: [spec.md](../spec.md)

This task sends a Medicine taker with no Medicine to add one, and brings them back to log the Dose with it chosen.

## Inlined context

> **No-Medicine state:** when no Medicine is registered, the form is not shown. A message says to register a Medicine first and offers "Add a Medicine" (AC-05).
> Flow US-01: no Medicine → SCR-04 no-Medicine state → taps Add a Medicine → SCR-02 add mode → saves the new Medicine → SCR-04 log mode with it chosen; leaves without saving → back to the no-Medicine state.
>
> — `ux-flows.md §Screen inventory SCR-04 + Flow US-01, abridged` · full text: [ux-flows.md](../ux-flows.md)

> With none, the form is not shown: a message offers "Add a Medicine", which pushes `/medicines/new` and waits for the new Medicine's id, then shows the Dose form with that Medicine chosen (AC-05).
> Negative consequence: The step-2 add form must return the new Medicine's id when it pops (today MR-0004 returns only a "saved" result) for the AC-05 return path.
>
> — `adr/0003, Decision outcome + Consequences, abridged` · full text: [ADR-0003](../adr/0003-open-a-medicines-dose-history-from-the-medicines-list.md)

Today `MedicineFormScreen._save` does `context.pop(true)` and `MedicinesListScreen._openForm` reads `push<bool>`. Change the pop result to the saved Medicine's id (`Saved.medicine.id`) and make SCR-01 treat any non-null result as saved.

> **Hard rule:** `doses` may import `medicines/domain` and the Riverpod providers in `medicines/presentation` (the repository `Provider` and the Medicines `StreamProvider`, which CLAUDE.md places there), never its widgets. It routes to `medicines` screens by path. `medicines` never imports `doses`.
>
> — `adr/0002, Decision outcome «Mechanics», abridged` · full text: [ADR-0002](../adr/0002-own-medicine-deletion-in-the-doses-feature.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-05 (US-01) — cross-context

> **Given** the Medicine taker has not registered any Medicine
> **When** they try to log a Dose
> **Then** the app does not offer an empty Dose form. It tells them to register a Medicine first and lets them go straight to adding one. Once it is saved they return to the Dose form with that Medicine already chosen. The Dose form also opens with the Medicine already chosen when it is opened from that Medicine's Dose history, or when only one Medicine is registered
>
> — `spec.md §5, AC-05, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Extend `dose_form_screen_test.dart`: with no Medicine the form fields are absent and the message plus "Add a Medicine" show; after the pushed add form pops an id, the form shows with that Medicine chosen; leaving the add form returns to the message
- [ ] Change the Medicine form to pop the saved id; update `medicine_form_screen_test.dart` and `medicines_list_screen_test.dart` (snackbar still shows)
- [ ] Build the no-Medicine state — `dose_form_screen.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| No Medicine, taps Add a Medicine, then leaves | back at the no-Medicine message, nothing added |
| Adds a Medicine from SCR-01 as before | still returns to the list with "Medicine saved" |

## Definition of Done

- [ ] `flutter test test/features/` passes, including the updated step-2 widget tests
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed
