---
id: T11
title: "Format extreme Half-life amounts without capping or exponents so the edit form round-trips them (review R-3)"
layer: "ui"
deps: ["T9"]
blocks: []
acs: ["AC-05", "AC-07", "AC-09"]
files_hint: ["lib/features/medicines/presentation/half_life_format.dart", "test/features/medicines/presentation/half_life_format_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

# T11 — Format extreme Half-life amounts (review R-3)

Follow-up from [`_review/review-2026-12-05.md`](../_review/review-2026-12-05.md) R-3 (resolved **Fix now**).

## Problem

`formatAmount` sends whole amounts through `toInt()`, which caps at 2^63−1: `1e20` is shown as `9223372036854775807`. `0.0000001` is shown as `1e-7`. The edit form fills its amount field with the same text, so re-saving a Medicine whose Half-life is about 9.2e18 or more stores a different number. Spec §6 and SAD §8 set no upper bound, so these values are accepted.

## Acceptance criteria

- **AC-05** — the list shows the Half-life as entered (`spec.md §5`).
- **AC-07 / AC-09** — correcting a Medicine changes only what the user changed; re-saving an untouched edit form keeps the stored Half-life (`spec.md §5`).

## Checklist

- [ ] `formatAmount` prints plain decimal digits with no exponent and no cap, and drops a trailing `.0`.
- [ ] Tests: `1e20` → `100000000000000000000`, `1e-7` → `0.0000001`, and `HalfLife.parse(formatAmount(x))` gives back `x` for extreme values.

## Definition of Done

- [ ] `half_life_format_test.dart` passes, including the new cases.
- [ ] `flutter analyze`, `dart format --set-exit-if-changed .`, `flutter test` clean.
