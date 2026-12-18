---
id: T5
title: "Format a Remaining amount with the rounding, \"less than\" and \"more than\" rules"
layer: "ui"
deps: []
blocks: ["T7"]
acs: ["AC-03"]
files_hint: ["lib/features/estimate/presentation/remaining_amount_format.dart", "test/features/estimate/presentation/remaining_amount_format_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T5 — Format a Remaining amount with the rounding, "less than" and "more than" rules

## Place in the sequence

- **Blocked by:** nothing · **Blocks:** T7 — Build the SCR-07 estimate view with its rows, notice, loading and error states, and its route · **Wave:** 1 (no dependencies).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to open the estimate and see right away the Remaining amount of each Medicine at the current moment
> **So that** I know roughly how much of each medicine is in my body right now
>
> — `spec.md §4, US-01, verbatim` · full text: [spec.md](../spec.md)

This task turns the exact sum into the text the Medicine taker reads.

## Inlined context

> The AC-03 / AC-11 rules, applied in this order: no Dose counted → "0 mg". Exact sum above 1,000,000 (including +∞) → "more than 1,000,000 mg". Exact sum under 0.01 (including an exact 0 with a Dose counted) → "less than 0.01 mg". Otherwise rounded to two decimals and shown through the shared `formatDecimal`, with no trailing zeros ("12.5 mg", "0.37 mg", "120.71 mg").
>
> — `sad.md §8, «Display formatting», abridged` · full text: [sad.md](../sad.md)

> No thousands separator, as in steps 2–3.
>
> — `sad.md Assumptions ledger, 7, abridged` · full text: [sad.md](../sad.md)

Signature: `String formatRemainingAmount(double mg, {required int dosesCounted})`, so this task does not wait for T4. `formatDecimal` is in `lib/core/text/decimal_input.dart` and does not round: round first, with `double.parse(mg.toStringAsFixed(2))`.

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [screens.md](../screens.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-03 (US-01) — happy path (how amounts are shown)

> **Given** at the Chosen moment the Medicine taker's Medicines have exact Remaining amounts of 12.5 mg, 0.374 mg and 0.004 mg, one more has Doses counted that have all but disappeared, and one has no Dose counted
> **When** they look at the estimate
> **Then** amounts are rounded to two decimals and shown without trailing zeros: "12.5 mg" and "0.37 mg". An amount above zero but under 0.01 mg is shown as "less than 0.01 mg", and so is the amount of any Medicine with at least one Dose counted, however little of it is left. "0 mg" is shown only for a Medicine with no Dose counted at the Chosen moment. An amount above 1,000,000 mg is shown as "more than 1,000,000 mg" (AC-11)
>
> — `spec.md §5, AC-03, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write a table test of (mg, dosesCounted, text) covering every row below — `remaining_amount_format_test.dart`
- [ ] Add the formatter — `remaining_amount_format.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| 12.5 · 0.374 · 120.7107 (counted) | "12.5 mg" · "0.37 mg" · "120.71 mg" |
| 0.004, or exactly 0, with 1 Dose counted | "less than 0.01 mg" |
| 0 with 0 Doses counted | "0 mg" |
| exactly 0.01 | "0.01 mg" |
| exactly 1,000,000 | "1000000 mg" |
| above 1,000,000, or +∞ | "more than 1,000,000 mg" |

## Definition of Done

- [ ] `flutter test test/features/estimate/presentation/remaining_amount_format_test.dart` passes with a case for each row of the edge-case table
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
