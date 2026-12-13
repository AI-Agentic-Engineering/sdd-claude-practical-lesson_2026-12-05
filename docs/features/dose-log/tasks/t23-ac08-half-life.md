---
id: T23
title: "End-to-end AC-08: changing the Medicine's Half-life keeps the same Dose history"
layer: "tests"
deps: ["T22"]
blocks: []
acs: ["AC-08"]
files_hint: ["test/features/doses/doses_flow_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-13.md R3"
---

# T23 — End-to-end AC-08: changing the Medicine's Half-life keeps the same Dose history

Follow-up task for review finding **R3** (verdict *Fix now*) in
[`_review/review-2026-12-13.md`](../_review/review-2026-12-13.md). The finding is the source; this file is a pointer.

## What to do

In the e2e flow, after the rename, edit the Medicine's Half-life through SCR-02. Then re-assert the Dose history and that the `doses` row count has not changed.

## Definition of Done

- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
