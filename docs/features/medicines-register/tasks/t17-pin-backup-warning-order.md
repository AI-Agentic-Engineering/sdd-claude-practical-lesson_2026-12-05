---
id: T17
title: "Pin the backup warning above the list and the empty state (review R4-3)"
layer: "tests"
deps: ["T12"]
blocks: []
acs: ["AC-12"]
files_hint: ["test/features/medicines/presentation/medicines_list_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "in_progress"
step: "RED"
---

# T17: Pin the backup warning above the list and the empty state (review R4-3)

Follow-up to R4-3 in [`_review/review-2026-12-05-r4.md`](../_review/review-2026-12-05-r4.md), resolved as **Fix now**.

## Problem

The spec test plan (`spec.md` AC-12 component row) promises that the warning appears "above both the filled list and the empty state". The tests only check that the warning is present. The code already puts the warning first in the `Column` (`medicines_list_screen.dart:36-41`), so nothing enforces that order.

## Acceptance criteria

- **AC-12**: the app never sends the Medicines anywhere (`spec.md` §5), together with the R-1 warning on SCR-01.

## Checklist

- [ ] Assert `getTopLeft(warning).dy < getTopLeft('Ibuprofen').dy` in the filled-list test.
- [ ] Assert `getTopLeft(warning).dy < getTopLeft('No Medicine registered yet').dy` in the empty-list test.

## Definition of Done

- [ ] Mutation check: with the warning moved below the body, both tests are red. With the code restored, both are green.
- [ ] `flutter analyze`, `dart format --set-exit-if-changed .` and `flutter test` are clean.

## TDD note

The production code is already correct, so a plain RED step would be a false pass. RED is shown instead by a temporary mutation of the screen, which is reverted before the commit.
