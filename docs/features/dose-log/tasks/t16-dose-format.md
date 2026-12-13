---
id: T16
title: "Move the Dose display formatters to dose_format.dart so the two doses screens stop importing each other"
layer: "ui"
deps: ["T15"]
blocks: []
acs: []
files_hint: ["lib/features/doses/presentation/dose_format.dart", "lib/features/doses/presentation/dose_history_screen.dart", "lib/features/doses/presentation/dose_form_screen.dart", "test/features/doses/presentation/dose_format_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-13.md R8"
---

# T16 — Move the Dose display formatters to dose_format.dart so the two doses screens stop importing each other

Follow-up task for review finding **R8** (verdict *Fix now*) in
[`_review/review-2026-12-13.md`](../_review/review-2026-12-13.md). The finding is the source; this file is a pointer.

## What to do

Move `formatDoseAmount` / `formatDoseTime` from `dose_history_screen.dart` to `dose_format.dart` (following the medicines `half_life_format.dart` pattern). `dose_form_screen.dart` then imports `dose_format.dart` and no longer imports the history screen. Add unit/widget tests for the formatters in their new home.

## Definition of Done

- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
