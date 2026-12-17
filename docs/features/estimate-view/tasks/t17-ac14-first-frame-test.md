---
id: T17
title: "Make the AC-14 first-frame test able to fail"
layer: "tests"
deps: ["T8"]
blocks: []
acs: ["AC-14"]
files_hint: ["test/features/estimate/presentation/estimate_freshness_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "in_progress"
step: "GATE"
source: "_review/review-2026-12-17.md R-2"
---

# T17 — Make the AC-14 first-frame test able to fail

Follow-up task for review finding **R-2** (verdict *Fix now*) in
[`_review/review-2026-12-17.md`](../_review/review-2026-12-17.md). The finding is the source; this file is a pointer.

## What to do

- On each frame of the reopened estimate before it settles, check that there is no "Ibuprofen" row and no "25 mg".
- The app is already correct, so there is no natural red. Prove the test with a temporary fault that shows the old estimate, and do not keep the fault.

## Definition of Done

- The AC-14 test checks every frame before settling, and fails when an old estimate is shown for one frame.
- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
