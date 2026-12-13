---
id: T18
title: "Give Delete Medicine an error path: a storage failure shows a message, not a silent uncaught error"
layer: "ui"
deps: ["T17"]
blocks: []
acs: ["AC-12"]
files_hint: ["lib/features/doses/presentation/dose_providers.dart", "lib/features/doses/presentation/dose_history_screen.dart", "test/features/doses/presentation/dose_history_screen_test.dart", "test/features/doses/presentation/dose_providers_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-13.md R5"
---

# T18 — Give Delete Medicine an error path: a storage failure shows a message, not a silent uncaught error

Follow-up task for review finding **R5** (verdict *Fix now*) in
[`_review/review-2026-12-13.md`](../_review/review-2026-12-13.md). The finding is the source; this file is a pointer.

## What to do

Route `countDoses` and `deleteMedicine(medicineId)` through a notifier using `AsyncValue.guard`. On failure show "Couldn't delete the Medicine. Try again." and stay on SCR-03. Widget test with `FakeMedicineRepository.failWith` set.

## Definition of Done

- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
