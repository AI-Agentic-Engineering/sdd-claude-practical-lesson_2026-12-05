---
id: T20
title: "Clear the SCR-04 failure messages on each new save or delete, and widget-test the Delete Dose failure"
layer: "ui"
deps: ["T19"]
blocks: []
acs: ["AC-11"]
files_hint: ["lib/features/doses/presentation/dose_form_screen.dart", "test/features/doses/presentation/dose_form_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-13.md R7"
---

# T20 — Clear the SCR-04 failure messages on each new save or delete, and widget-test the Delete Dose failure

Follow-up task for review finding **R7** (verdict *Fix now*) in
[`_review/review-2026-12-13.md`](../_review/review-2026-12-13.md). The finding is the source; this file is a pointer.

## What to do

Reset `_couldNotSave` and `_couldNotDelete` at the start of `_save` and `_delete`. Widget test: `doses.failWith` set before Delete Dose is confirmed shows "Couldn't delete the Dose. Try again."; a later failed save shows only the save error.

## Definition of Done

- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
