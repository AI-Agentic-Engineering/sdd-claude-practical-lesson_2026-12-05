---
id: T26
title: "SCR-04: limit the Medicines load-error state to log mode so a Dose can still be corrected or deleted"
layer: "ui"
deps: ["T25"]
blocks: []
acs: ["AC-09", "AC-11"]
files_hint: ["lib/features/doses/presentation/dose_form_screen.dart", "test/features/doses/presentation/dose_form_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-13-r2.md N3"
---

# T26 — SCR-04: limit the Medicines load-error state to log mode so a Dose can still be corrected or deleted

Follow-up task for review finding **N3** (verdict *Fix now*) in
[`_review/review-2026-12-13-r2.md`](../_review/review-2026-12-13-r2.md). The finding is the source; this file is a pointer.

## What to do

Limit the `AsyncError` branch to log mode (`if (!_isCorrect && medicines case AsyncError())`). Add a Correct-mode widget test with the Medicines stream failing: the Dose's fields show, and Save and Delete Dose still work.

## Definition of Done

- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
