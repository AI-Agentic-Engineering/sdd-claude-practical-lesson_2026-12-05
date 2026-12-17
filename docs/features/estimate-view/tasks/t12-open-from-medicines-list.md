---
id: T12
title: "Offer the estimate on the Medicines list once a Medicine is registered"
layer: "ui"
deps: ["T7"]
blocks: ["T13", "T14"]
acs: ["AC-05"]
files_hint: ["lib/features/medicines/presentation/medicines_list_screen.dart", "test/features/medicines/presentation/medicines_list_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T12 — Offer the estimate on the Medicines list once a Medicine is registered

## Place in the sequence

- **Blocked by:** T7 — Build the SCR-07 estimate view with its rows, notice, loading and error states, and its route · **Blocks:** T13 — Add end-to-end tests of the estimate flows through the real app, T14 — Add a profile-mode entry point seeded with 20 Medicines and 10,000 Doses · **Wave:** 5 (after its last dependency).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to open the estimate and see right away the Remaining amount of each Medicine at the current moment
> **So that** I know roughly how much of each medicine is in my body right now
>
> — `spec.md §4, US-01, verbatim` · full text: [spec.md](../spec.md)

This task is the one-tap way in.

## Inlined context

> The only change is one `IconButton` in the app bar: icon `Icons.hourglass_bottom`, tooltip "Remaining amounts", placed left of "Log a Dose". It pushes `AppPaths.estimate`. Everything else on the screen stays as shipped, including the iCloud backup warning.
>
> — `screens.md §SCR-01, verbatim` · full text: [screens.md](../screens.md)

**States (SCR-01):** default shows the action; loading, empty and error do not.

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

## Checklist

- [ ] Extend the list tests, with a stand-in `/estimate` route — `medicines_list_screen_test.dart`
- [ ] Add the action — `medicines_list_screen.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| loading, error or no Medicine | no action; "Log a Dose" stays |
| the last Medicine is deleted | the action disappears |
| the first Medicine is added | the action appears |

## Definition of Done

- [ ] `flutter test test/features/medicines/presentation/medicines_list_screen_test.dart` passes with the action absent when loading, empty or failed and opening `/estimate` otherwise
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
