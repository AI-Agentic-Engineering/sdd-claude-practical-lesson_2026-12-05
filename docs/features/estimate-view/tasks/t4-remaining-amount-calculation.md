---
id: T4
title: "Calculate the estimate: Chosen moment, rows and the half-life sum in pure Dart"
layer: "domain"
deps: ["T1"]
blocks: ["T6"]
acs: ["AC-01", "AC-02", "AC-02b", "AC-08", "AC-09", "AC-11", "AC-13"]
files_hint: ["lib/features/estimate/domain/chosen_moment.dart", "lib/features/estimate/domain/estimate.dart", "lib/features/estimate/domain/remaining_amount.dart", "test/features/estimate/domain/remaining_amount_test.dart", "test/features/estimate/domain/chosen_moment_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T4 — Calculate the estimate: Chosen moment, rows and the half-life sum in pure Dart

## Place in the sequence

- **Blocked by:** T1 — Replace HalfLife.elapsed with a double-precision hours getter · **Blocks:** T6 — Wire the estimate providers: all Doses, the current minute, the Chosen moment and one combined result · **Wave:** 2 (after its last dependency).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to open the estimate and see right away the Remaining amount of each Medicine at the current moment
> **So that** I know roughly how much of each medicine is in my body right now
>
> — `spec.md §4, US-01, verbatim` · full text: [spec.md](../spec.md)

This task is the calculation itself: every Remaining amount and number of Doses counted comes from this one function.

## Inlined context

> One pure function in `estimate/domain`. For each Medicine, the counted Doses are those with `takenAt` ≤ the Chosen moment, a Dose exactly at the moment counting in full (AC-08). Each contributes `amount × 2^(−elapsedHours ÷ halfLife.hours)` in doubles (ADR-0002). `elapsedHours` comes from the difference between two UTC instants, so it is real elapsed time and a time-zone change does not affect it (AC-02b). […] The result per row is the exact sum as a double (possibly 0 or +∞) and the number of Doses counted
>
> — `sad.md §8, «Calculation», abridged` · full text: [sad.md](../sad.md)

> sealed: Now | Picked(UTC minute) […] EstimateRow (Medicine, remaining mg as a double, Doses counted); […] the calculation: Medicines + Doses + moment → Estimate (ADR-0002)
>
> — `sad.md §5, Internal decomposition, abridged` · full text: [sad.md](../sad.md)

> A tiny Half-life makes the ratio overflow to +∞, so the contribution is exactly 0 […] A huge Half-life (even one whose hours overflow to +∞) makes the ratio 0, so the contribution is the full amount. […] ∞ ÷ ∞, 0 × ∞ and NaN cannot occur.
>
> — `adr/0002 §Decision outcome, abridged` · full text: [ADR-0002](../adr/0002-compute-remaining-amounts-in-double-precision-hours.md)

> **Hard rule:** Within 0.01 mg of the half-life formula on 100% of the hand-calculated reference cases (AC-01, AC-02, AC-02b, AC-08, AC-09, AC-11, AC-13)
>
> — `spec.md §6, «Accuracy of the Remaining amount», abridged` · full text: [spec.md](../spec.md)

The function takes a resolved UTC instant; turning `Now` into the current minute is T6. `Estimate` keeps the Medicines in the order it receives them (the list is already sorted by name key) and says whether any Dose exists at all (`anyDoseLogged`, for AC-05b), which does not depend on the moment. Group the Doses by `medicineId` once, so the work is a single pass over at most 10,000 Doses.

> **Hard rule:** `domain/` is pure Dart — no Flutter, no drift imports.
>
> — `CLAUDE.md §Layout and layering, «Dependencies point inward», abridged` · full text: [CLAUDE.md](../../../../CLAUDE.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [screens.md](../screens.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-01 (US-01) — happy path (one Dose)

> **Given** "Ibuprofen" has a Half-life of 4 hours and a single 100 mg Dose logged at 08:00 today, and "Paracetamol" is registered with no Doses
> **When** the Medicine taker opens the estimate from the Medicines list at 16:00 today
> **Then** the Chosen moment is shown as now (today, 16:00). "Ibuprofen" shows 25 mg, its Half-life of 4 hours and 1 Dose counted. "Paracetamol" shows 0 mg and 0 Doses counted. Every registered Medicine has exactly one row, in the same order as the Medicines list (by name, ignoring letter case)
>
> — `spec.md §5, AC-01, verbatim` · full text: [spec.md](../spec.md)

### AC-02 (US-01) — happy path (repeated Doses add up)

> **Given** "Ibuprofen" has a Half-life of 4 hours, with 100 mg Doses logged at 08:00 and at 12:00 on 1 March
> **When** the Medicine taker views the Remaining amount at 16:00 on 1 March
> **Then** "Ibuprofen" shows 75 mg (25 mg left from the first Dose plus 50 mg from the second) and 2 Doses counted
>
> — `spec.md §5, AC-02, verbatim` · full text: [spec.md](../spec.md)

### AC-02b (US-01) — happy path (the phone's time zone changes)

> **Given** "Ibuprofen" has a Half-life of 4 hours and a single 100 mg Dose logged at 08:00 on 1 March while the phone was set to Kyiv time
> **When** the Medicine taker travels, their phone switches to Warsaw time (one hour behind), and at 15:00 Warsaw time on 1 March they open the estimate at now
> **Then** "Ibuprofen" shows 25 mg, because 8 hours have really passed since the Dose. The amount depends on the real time elapsed, not on the clock times shown, and the Dose is neither counted twice nor left out. A picked moment is read in the phone's current local time
>
> — `spec.md §5, AC-02b, verbatim` · full text: [spec.md](../spec.md)

### AC-08 (US-02) — domain invariant (only Doses at or before the moment count)

> **Given** "Ibuprofen" has Doses logged at 08:00 and 20:00 on 1 March, and no other Doses
> **When** the Medicine taker picks 12:00 on 1 March, or any moment before 08:00 on 1 March
> **Then** at 12:00 only the 08:00 Dose is counted (1 Dose counted). A Dose taken exactly at the Chosen moment counts in full. Before 08:00 the Remaining amount is shown as 0 mg with 0 Doses counted
>
> — `spec.md §5, AC-08, verbatim` · full text: [spec.md](../spec.md)

### AC-09 (US-02) — happy path (future moment)

> **Given** "Ibuprofen" has a Half-life of 4 hours and a single 100 mg Dose logged at 08:00 today, and it is now 10:00
> **When** the Medicine taker picks 16:00 today
> **Then** "Ibuprofen" shows 25 mg, and the app states that no future Doses are assumed: only Doses already logged are counted. This statement is shown for as long as the Chosen moment is later than the phone's clock, and disappears once it no longer is
>
> — `spec.md §5, AC-09, verbatim` · full text: [spec.md](../spec.md)

### AC-11 (US-03) — domain invariant (any positive Half-life gives a finite amount)

> **Given** "Fast" has a Half-life of 0.000001 hours, "Faster" 10^-300 hours, "Slow" 10,000,000,000 days and "Slower" 10^300 days, each with a single 100 mg Dose taken at 08:00 yesterday, "Huge" has a Half-life of 4 hours and two Doses of 10^308 mg each taken at 08:00 yesterday, and "Ibuprofen" is as in AC-01
> **When** the Medicine taker opens the estimate
> **Then** "Fast" and "Faster" show "less than 0.01 mg", "Slow" and "Slower" show 100 mg, "Huge" shows "more than 1,000,000 mg", and "Ibuprofen" shows its normal amount. No row ever shows an error, a value that is not a number or an infinite value for any Half-life the Medicines register accepts and any Doses the Dose log accepts, because a Half-life is always a positive duration and a Dose amount a positive number of mg. Any Remaining amount above 1,000,000 mg is shown as "more than 1,000,000 mg". So no row has an error state of its own: records that cannot be read are covered by AC-06
>
> — `spec.md §5, AC-11, verbatim` · full text: [spec.md](../spec.md)

### AC-13 (US-04) — cross-context (a Medicine is renamed or its Half-life changes)

> **Given** "Ibuprofen" has a Half-life of 4 hours and 100 mg Doses at 08:00 and 12:00 on 1 March, and the estimate for 16:00 on 1 March shows 75 mg
> **When** the Medicine taker renames it to "Ibuprofen Forte" in the Medicines register, and then changes its Half-life to 8 hours
> **Then** after the rename the estimate shows one row, "Ibuprofen Forte", with 75 mg and 2 Doses counted, and no row under the old name. After the Half-life change it shows 120.71 mg (50 mg plus 70.71 mg), recalculated with the new Half-life for both Doses, including those logged before the change
>
> — `spec.md §5, AC-13, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write one test per reference case, asserting the sum within 0.01 mg and the Doses counted; build Medicines and Doses with the shipped `medicine(...)` and `dose(...)` fixtures — `remaining_amount_test.dart`
- [ ] Add the sealed `ChosenMoment` (`Now`, `Picked(DateTime utc)`) with value equality and a UTC assert — `chosen_moment.dart`
- [ ] Add `EstimateRow` and `Estimate` — `estimate.dart`
- [ ] Add `calculateEstimate({medicines, doses, moment})` with `dart:math` `pow` — `remaining_amount.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| a Dose exactly at the moment | counts in full, even with a Half-life of 1e-300 hours (0 ÷ x = 0) |
| a Dose one minute after the moment | not counted |
| a Dose counted but decayed to exactly 0 | sum 0 with 1 Dose counted; the display (T5) tells it from no Dose |
| two 1e308 mg Doses | sum above 1,000,000 and not NaN (it may be +∞) |
| a Medicine with no Doses | a row with 0 and 0 Doses counted |
| a moment in 1900 in a zone whose old offset had seconds | accepted: do not assert a whole UTC minute on `Picked` |

## Definition of Done

- [ ] `flutter test test/features/estimate/domain/` passes with one test per reference case (AC-01, AC-02, AC-02b, AC-08, AC-09, AC-11, AC-13)
- [ ] nothing in `lib/features/estimate/domain/` imports Flutter, drift or Riverpod
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
