---
id: T8
title: "Keep the estimate current while another screen covers it, so the first frame back is right"
layer: "ui"
deps: ["T7"]
blocks: ["T13"]
acs: ["AC-04", "AC-12", "AC-13", "AC-14"]
files_hint: ["lib/features/estimate/presentation/estimate_screen.dart", "test/features/estimate/presentation/estimate_freshness_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T8 — Keep the estimate current while another screen covers it, so the first frame back is right

## Place in the sequence

- **Blocked by:** T7 — Build the SCR-07 estimate view with its rows, notice, loading and error states, and its route · **Blocks:** T13 — Add end-to-end tests of the estimate flows through the real app · **Wave:** 5 (after its last dependency).
- **Lane:** shares `lib/features/estimate/presentation/estimate_screen.dart` with T7; `lib/features/estimate/presentation/estimate_screen.dart` with T9; `lib/features/estimate/presentation/estimate_screen.dart` with T10; `lib/features/estimate/presentation/estimate_screen.dart` with T11 — serialized.

## Why (user story)

> **As a** Medicine taker
> **I want** the Remaining amounts to reflect every Dose I log, correct or delete and every Medicine I rename, change or delete, without restarting anything
> **So that** a correction fixes my estimate at once
>
> — `spec.md §4, US-04, verbatim` · full text: [spec.md](../spec.md)

This task makes a correction show at once on the way back, not one frame late with the old amount first.

## Inlined context

> Riverpod 3 pauses the providers of a screen that another screen covers. […] `tasks` should plan the first-frame widget test of QG-2 early, with a real pushed route over SCR-07. If it fails, the all-Doses stream has to stay active while SCR-07 is covered.
>
> — `sad.md §6, Notes from sequences, abridged` · full text: [sad.md](../sad.md)

> **Finding from this breakdown:** a throwaway widget test on a real pushed `go_router` route, with an in-memory drift database and this repo's pinned versions, changed a Dose while the screen was covered and then popped back. With `ref.watch` alone, the first frame showed the **old** value and the next frame the new one. With `ref.listenManual(provider, (_, _) {})` added in `initState`, the first frame was already current.
>
> — `tasks breakdown, probe of 2026-12-17, abridged` · background: `flutter_riverpod` 3.3.2 `consumer.dart` (`_updateTickerMode` pauses only `ref.watch` dependencies); the test was not kept

> **Hard rule:** A Dose or Medicine change made elsewhere shows on the first frame after coming back to the estimate (AC-04, AC-12 – AC-14)
>
> — `spec.md §6, «Freshness», abridged` · full text: [spec.md](../spec.md)

**So:** make `EstimateScreen` a `ConsumerStatefulWidget` and call `ref.listenManual(estimateProvider, (_, _) {})` in `initState`. It closes itself when the screen is disposed, so the Chosen moment still resets on leaving. Add a comment saying why, because it looks unused.

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [screens.md](../screens.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-04 (US-01) — happy path ("now" follows the clock)

> **Given** the Medicine taker opened the estimate at 09:00 and has not picked another moment
> **When** they log a 100 mg Dose of "Ibuprofen" for 09:05 and come back to the estimate at 09:06, or they keep the estimate open until 10:00
> **Then** the estimate is for the current minute: the 09:05 Dose is counted as soon as they come back, and at 10:00 the amounts are those for 10:00. While "now" is selected, the moment shown and used is never more than one minute behind the phone's clock
>
> — `spec.md §5, AC-04, verbatim` · full text: [spec.md](../spec.md)

### AC-12 (US-04) — cross-context (a Dose is corrected or deleted)

> **Given** "Ibuprofen" has a Half-life of 4 hours, a Dose mistyped as 2500 mg at 08:00 today and a 100 mg Dose at 12:00 today, and at 16:00 the estimate shows 675 mg with 2 Doses counted
> **When** the Medicine taker corrects the mistyped Dose to 100 mg in the Dose log and comes back, and then deletes the 12:00 Dose and comes back again
> **Then** after the correction "Ibuprofen" shows 75 mg with 2 Doses counted, and after the deletion 25 mg with 1 Dose counted, without restarting the app
>
> — `spec.md §5, AC-12, verbatim` · full text: [spec.md](../spec.md)

### AC-13 (US-04) — cross-context (a Medicine is renamed or its Half-life changes)

> **Given** "Ibuprofen" has a Half-life of 4 hours and 100 mg Doses at 08:00 and 12:00 on 1 March, and the estimate for 16:00 on 1 March shows 75 mg
> **When** the Medicine taker renames it to "Ibuprofen Forte" in the Medicines register, and then changes its Half-life to 8 hours
> **Then** after the rename the estimate shows one row, "Ibuprofen Forte", with 75 mg and 2 Doses counted, and no row under the old name. After the Half-life change it shows 120.71 mg (50 mg plus 70.71 mg), recalculated with the new Half-life for both Doses, including those logged before the change
>
> — `spec.md §5, AC-13, verbatim` · full text: [spec.md](../spec.md)

### AC-14 (US-04) — cross-context (a Medicine is deleted with its Doses)

> **Given** the estimate shows "Ibuprofen" and "Paracetamol", each with Doses
> **When** the Medicine taker deletes "Ibuprofen" together with its Doses (after the Dose log's warning) and comes back to the estimate
> **Then** "Ibuprofen" no longer has a row and the amount of "Paracetamol" is unchanged. If they later register a new Medicine named "Ibuprofen", its row shows 0 mg with 0 Doses counted
>
> — `spec.md §5, AC-14, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write the test with the real app router and an in-memory drift database: open `/estimate`, push `AppPaths.doseHistory(id)`, settle, write through the repositories, settle, pop, then pump **once** with `tester.pump()` and assert. `pumpAndSettle` after the pop would hide the bug — `estimate_freshness_test.dart`
- [ ] See it fail, then add the `listenManual` — `estimate_screen.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| a Dose corrected, deleted or logged while covered | the new amount and count on the first frame |
| a rename, then a new Half-life, while covered | one row with the new name, then 120.71 mg |
| now selected, and minutes passed while covered | the current minute on the first frame |
| the Medicine is deleted from its Dose history | SCR-01; the estimate opened again has no such row, and a new Medicine of the same name shows 0 mg |

## Definition of Done

- [ ] `flutter test test/features/estimate/presentation/estimate_freshness_test.dart` passes, asserting after exactly one `pump()` following the pop
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
