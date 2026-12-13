---
id: T22
title: "Pin the AC-06b Kyiv-to-Warsaw outcome with a literal expected time, and add the TZ run to DL-5"
layer: "tests"
deps: ["T21"]
blocks: []
acs: ["AC-06b"]
files_hint: ["test/features/doses/presentation/dose_history_screen_test.dart", "docs/features/dose-log/release-checks.md"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-13.md R2"
---

# T22 — Pin the AC-06b Kyiv-to-Warsaw outcome with a literal expected time, and add the TZ run to DL-5

Follow-up task for review finding **R2** (verdict *Fix now*) in
[`_review/review-2026-12-13.md`](../_review/review-2026-12-13.md). The finding is the source; this file is a pointer.

## What to do

Add a Dose history test storing `DateTime.utc(2026,3,1,6)` and expecting the literal `'Mar 1, 2026 · 7:00 AM'`, skipped unless the host's offset on that date is +1h. Add `TZ=Europe/Warsaw flutter test test/features/doses/presentation/dose_history_screen_test.dart` to DL-5.

## Definition of Done

- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
