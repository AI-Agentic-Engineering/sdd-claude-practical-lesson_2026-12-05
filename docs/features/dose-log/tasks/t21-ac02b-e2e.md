---
id: T21
title: "End-to-end AC-02b: two 250 mg Doses at 08:00 through SCR-04, no warning, the one logged last on top"
layer: "tests"
deps: ["T20"]
blocks: []
acs: ["AC-02b"]
files_hint: ["test/features/doses/doses_flow_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-13.md R1"
---

# T21 — End-to-end AC-02b: two 250 mg Doses at 08:00 through SCR-04, no warning, the one logged last on top

Follow-up task for review finding **R1** (verdict *Fix now*) in
[`_review/review-2026-12-13.md`](../_review/review-2026-12-13.md). The finding is the source; this file is a pointer.

## What to do

In `doses_flow_test.dart`, use a clock that moves a few seconds between the two saves (real UUID v7 ids). Log 250 mg at 08:00 twice through the form. Assert there is no `AlertDialog`, there are two `250 mg` rows at 08:00, and the top row is the Dose logged last.

## Definition of Done

- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
