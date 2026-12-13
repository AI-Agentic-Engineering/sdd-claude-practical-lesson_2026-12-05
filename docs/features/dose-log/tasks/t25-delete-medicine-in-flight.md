---
id: T25
title: "Delete Medicine: disable the button while a count or delete is running"
layer: "ui"
deps: ["T24"]
blocks: []
acs: ["AC-12"]
files_hint: ["lib/features/doses/presentation/dose_providers.dart", "lib/features/doses/presentation/dose_history_screen.dart", "test/features/doses/presentation/dose_history_screen_test.dart", "test/features/doses/presentation/dose_providers_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-13-r2.md N2"
---

# T25 — Delete Medicine: disable the button while a count or delete is running

Follow-up task for review finding **N2** (verdict *Fix now*) in
[`_review/review-2026-12-13-r2.md`](../_review/review-2026-12-13-r2.md). The finding is the source; this file is a pointer.

## What to do

Set `AsyncLoading` at the start of `DeleteMedicineNotifier.countDoses`, and disable the Delete Medicine button while `deleteMedicineProvider` is loading. Widget test with the repository call held open: the button is disabled and a second tap opens no second dialog.

## Definition of Done

- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
