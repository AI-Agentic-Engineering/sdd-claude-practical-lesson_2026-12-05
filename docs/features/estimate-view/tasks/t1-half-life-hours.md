---
id: T1
title: "Replace HalfLife.elapsed with a double-precision hours getter"
layer: "domain"
deps: []
blocks: ["T4"]
acs: ["AC-11"]
files_hint: ["lib/features/medicines/domain/half_life.dart", "test/features/medicines/domain/half_life_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T1 — Replace HalfLife.elapsed with a double-precision hours getter

## Place in the sequence

- **Blocked by:** nothing · **Blocks:** T4 — Calculate the estimate: Chosen moment, rows and the half-life sum in pure Dart · **Wave:** 1 (no dependencies).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to see the Half-life and the number of Doses behind each Remaining amount, and open that Medicine's Dose history
> **So that** I can spot a mistyped Half-life or a missing Dose
>
> — `spec.md §4, US-03, verbatim` · full text: [spec.md](../spec.md)

This task gives the estimate a Half-life in hours that is right for every value the register accepts, which is what keeps every amount finite.

## Inlined context

> Add `double get hours` to `HalfLife` (the amount × 1 or × 24, never rounded) and remove `elapsed`.
>
> — `adr/0002 §Decision outcome, abridged` · full text: [ADR-0002](../adr/0002-compute-remaining-amounts-in-double-precision-hours.md)

> The shipped `HalfLife.elapsed` (`lib/features/medicines/domain/half_life.dart`) converts the Half-life to a `Duration` rounded to microseconds. That breaks exactly here: 10^-300 hours becomes `Duration.zero` (a division by zero), 10^10 days saturates and 10^300 days throws.
>
> — `adr/0002 §Context, abridged` · full text: [ADR-0002](../adr/0002-compute-remaining-amounts-in-double-precision-hours.md)

In the code: `HalfLifeUnit` already carries `hoursPerUnit` (1 or 24). Nothing in `lib/` calls `elapsed`; only the group "HalfLife.elapsed is the only conversion to elapsed time" in `half_life_test.dart` does. The class doc comment also names `[elapsed]`.

> **Hard rule:** `domain/` is pure Dart — no Flutter, no drift imports.
>
> — `CLAUDE.md §Layout and layering, «Dependencies point inward», abridged` · full text: [CLAUDE.md](../../../../CLAUDE.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [screens.md](../screens.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-11 (US-03) — domain invariant (any positive Half-life gives a finite amount)

> **Given** "Fast" has a Half-life of 0.000001 hours, "Faster" 10^-300 hours, "Slow" 10,000,000,000 days and "Slower" 10^300 days, each with a single 100 mg Dose taken at 08:00 yesterday, "Huge" has a Half-life of 4 hours and two Doses of 10^308 mg each taken at 08:00 yesterday, and "Ibuprofen" is as in AC-01
> **When** the Medicine taker opens the estimate
> **Then** "Fast" and "Faster" show "less than 0.01 mg", "Slow" and "Slower" show 100 mg, "Huge" shows "more than 1,000,000 mg", and "Ibuprofen" shows its normal amount. No row ever shows an error, a value that is not a number or an infinite value for any Half-life the Medicines register accepts and any Doses the Dose log accepts, because a Half-life is always a positive duration and a Dose amount a positive number of mg. Any Remaining amount above 1,000,000 mg is shown as "more than 1,000,000 mg". So no row has an error state of its own: records that cannot be read are covered by AC-06
>
> — `spec.md §5, AC-11, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] In `half_life_test.dart`, replace the `elapsed` group with `hours` tests: 58 days → 1392, 2 hours → 2, 1.5 hours → 1.5, and the AC-11 values 0.000001 hours, 1e-300 hours, 1e10 days and 1e300 days — `test/features/medicines/domain/half_life_test.dart`
- [ ] Add `double get hours => amount * unit.hoursPerUnit;`, remove `elapsed`, and update the class doc comment — `lib/features/medicines/domain/half_life.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| 1e-300 hours | `hours` is 1e-300, above 0, not rounded to 0 |
| 1e300 days | `hours` is 2.4e301, no exception |
| the largest double, in days | `hours` is +∞; allowed, the calculation (T4) then keeps the full amount |

## Definition of Done

- [ ] `flutter test test/features/medicines/domain/half_life_test.dart` passes with the AC-11 reference Half-lives
- [ ] `grep -rn "elapsed" lib/features/medicines` finds nothing
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
