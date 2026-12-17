---
id: T11
title: "Add the two-pane wide layout and test the notice in every state that shows an amount"
layer: "ui"
deps: ["T9", "T10"]
blocks: ["T13"]
acs: ["AC-15"]
files_hint: ["lib/features/estimate/presentation/estimate_screen.dart", "test/features/estimate/presentation/estimate_layout_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T11 — Add the two-pane wide layout and test the notice in every state that shows an amount

## Place in the sequence

- **Blocked by:** T9 — Add the SCR-08 moment picker and the picked and future states of SCR-07, T10 — Add the no-Medicine and no-Dose states of SCR-07 with their shortcuts · **Blocks:** T13 — Add end-to-end tests of the estimate flows through the real app · **Wave:** 6 (after its last dependency).
- **Lane:** shares `lib/features/estimate/presentation/estimate_screen.dart` with T7; `lib/features/estimate/presentation/estimate_screen.dart` with T8; `lib/features/estimate/presentation/estimate_screen.dart` with T9; `lib/features/estimate/presentation/estimate_screen.dart` with T10 — serialized.

## Why (user story)

> **As a** Medicine taker
> **I want** every Remaining amount to be clearly labelled as an approximation, not advice
> **So that** I don't mistake it for a measured value or a medical recommendation
>
> — `spec.md §4, US-05, verbatim` · full text: [spec.md](../spec.md)

This task keeps the notice in view in every state and at every width.

## Inlined context

> **Wide (body at least 600 dp wide, after the safe area):** two panes. The left pane is 280 dp wide and holds the moment header, the future statement and the no-Dose prompt. It scrolls on its own if its content is too tall. The rows scroll in the right pane. […] The loading, no-Medicine and error states are centred at every width.
>
> — `screens.md §SCR-07, Layout rules, abridged` · full text: [screens.md](../screens.md)

> In the 280 dp left pane, "Back to now" goes on its own line below the moment, because the pane is too narrow for both side by side.
>
> — `screens.md §SCR-07, wide wireframe, abridged` · full text: [screens.md](../screens.md)

**States covered (SCR-07):** default, picked, future and no-Dose, each narrow and wide.

> **Hard rule:** The approximation notice is in view in 100% of the states that show an amount, including a list of 20 Medicines scrolled to its end (AC-15)
>
> — `spec.md §6, «Notice visibility», abridged` · full text: [spec.md](../spec.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [screens.md](../screens.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-15 (US-05) — happy path (the approximation notice)

> **Given** the estimate shows at least one Remaining amount
> **When** the Medicine taker looks at it, including while scrolling a list of 20 Medicines
> **Then** a notice stays visible on screen the whole time, saying that the amounts are approximations from a simple half-life model, not measured values and not medical advice. The notice cannot be dismissed or hidden
>
> — `spec.md §5, AC-15, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write the tests for the four amount states at a phone size (390 × 844) and a wide size (844 × 390), with 20 Medicines scrolled to the end — `estimate_layout_test.dart`
- [ ] Choose the layout with a `LayoutBuilder` on the body — `estimate_screen.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| 599 dp / 600 dp wide body | one column / two panes |
| 844 × 390 with a future moment at text scale 2 | the left pane scrolls, with no overflow |
| a snackbar appears | above the notice, not over it |
| the phone is turned | the Chosen moment is kept |

## Definition of Done

- [ ] `flutter test test/features/estimate/presentation/estimate_layout_test.dart` passes: the notice is inside the screen, with no dismiss control, in all 8 combinations of state and size
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
