---
status: Accepted
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead"]
updated_at: "2026-12-16"
feature_size: "S"
ticket: "roadmap step 4 — estimate-view"
---

# 0002 — Compute Remaining amounts in double-precision hours and bound them only for display

- **Status:** Accepted
- **Date:** 2026-12-16
- **Deciders:** MykhailoYarushevskyi (owner) with Claude during the `design` pass

## Context

Each Dose taken at or before the Chosen moment contributes *amount × ½^(elapsed time ÷ Half-life)*, and the contributions are added up (spec §1). The Medicines register accepts any finite Half-life above 0 in hours or days, and the Dose log accepts any finite amount above 0 mg. AC-11 requires a finite amount with no error for all of them, including 0.000001 hours, 10^-300 hours, 10,000,000,000 days, 10^300 days and two Doses of 10^308 mg. The shipped `HalfLife.elapsed` (`lib/features/medicines/domain/half_life.dart`) converts the Half-life to a `Duration` rounded to microseconds. That breaks exactly here: 10^-300 hours becomes `Duration.zero` (a division by zero), 10^10 days saturates and 10^300 days throws. MR-0001 had expected step 4 to call `elapsed`. `medicines-register` §8 Q-1 left this to step 4, and spec §1 leaves it to `design`. The decision changes the `medicines` domain that `estimate` reads, so it is seen by two modules (sad.md §4, choice 2).

## Decision drivers

- Accuracy: within 0.01 mg of the half-life formula on 100% of the hand-calculated reference cases (AC-01, AC-02, AC-02b, AC-08, AC-09, AC-11, AC-13) (spec §6).
- Extreme Half-lives: 0 error or non-finite values across the range the Medicines register accepts, including the reference Half-lives and a total of two 10^308 mg Doses (spec §6, AC-11).
- Display: rounded to two decimals; "less than 0.01 mg" for any Medicine with a Dose counted whose amount is under 0.01 mg; "0 mg" only with no Dose counted; "more than 1,000,000 mg" above 1,000,000 mg (AC-03, AC-11).
- The owner's monthly hand check of 10 values must be easy to reproduce from the Half-life and Doses shown (spec §7).
- Domain code is pure Dart and testable without Flutter (P-0002).

## Considered options

1. **Double-precision hours, bounded only for display.** Add `double get hours` to `HalfLife` (the amount × 1 or × 24, never rounded) and remove `elapsed`. A pure function in `estimate/domain` computes `ratio = elapsedHours / halfLifeHours` and `amount × 2^(−ratio)` in IEEE doubles. The presentation formatter maps the result to the AC-03 text.
2. **Clamp the Half-life, then use `elapsed`.** Bound the Half-life to the range a `Duration` can hold before calling the shipped getter.
3. **Log-space arithmetic.** Compute each contribution as a logarithm (`ln amount − ratio · ln 2`) and add them with log-sum-exp, so a sum never overflows.

## Decision outcome

**Chosen:** option 1, double-precision hours bounded only for display. IEEE arithmetic gives the right limits with no special cases. A tiny Half-life makes the ratio overflow to +∞, so the contribution is exactly 0, and because a Dose is counted the amount shows "less than 0.01 mg". A huge Half-life (even one whose hours overflow to +∞) makes the ratio 0, so the contribution is the full amount. The elapsed time is always finite and the Half-life always positive, so ∞ ÷ ∞, 0 × ∞ and NaN cannot occur. A sum that overflows to +∞, such as two 10^308 mg Doses, is above 1,000,000 mg and shows as "more than 1,000,000 mg". The rule fits in one line, so the owner's hand check reproduces it exactly. Option 2 adds a second conversion point with arbitrary bounds that have to be justified and tested, and a clamped Half-life is no longer the one shown on the row, so the owner's hand check from the displayed Half-life would not match for clamped values. Option 3 would only make sums above 1,000,000 mg exact, and the display never shows them. It also makes the code harder to check by hand.

## Consequences

**Positive**
- AC-11 holds for every Half-life and amount the app accepts, with no error state per row.
- One formula in one pure function, unit-tested against the reference cases with a `FixedClock`.
- `medicines-register` §8 Q-1 is answered: the `hours` getter replaces `elapsed`.

**Negative**
- The shipped `medicines` domain changes (`elapsed` is removed and `hours` added), and MR-0001's note that step 4 calls `elapsed` no longer holds. Nothing else calls `elapsed` (Q-1).
- The display must handle +∞ and an exact 0 for a counted Dose. Both are explicit display rules with their own tests.

**Neutral**
- For sums up to 1,000,000 mg, double precision (about 15 significant digits) leaves several orders of magnitude to spare for the 0.01 mg target, and summation order does not matter. Above 1,000,000 mg the sum is neither exact nor needed (it may be +∞): accuracy and finiteness are measured on the displayed value, "more than 1,000,000 mg".
- If the display bound is ever raised, option 3 can be added inside the same function without touching callers.

## Links

- Spec: [[../spec.md]] §1, AC-03, AC-11, §6, §7
- SAD: [[../sad.md]] §4 (choice 2), §8, §10
- Related ADR: [[0001-read-all-doses-in-one-stream-and-estimate-in-memory]]; medicines-register [[../../medicines-register/adr/0001-store-half-life-as-entered-amount-and-unit]] (the stored Half-life this reads; its storage decision is unchanged)
- Answers: `medicines-register` spec §8 Q-1
