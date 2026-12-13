---
id: T28
title: "SCR-04 correct mode: keep \"Medicine unavailable\" for a failed load, not a load still in progress"
layer: "ui"
deps: ["T27"]
blocks: []
acs: ["AC-09"]
files_hint: ["lib/features/doses/presentation/dose_form_screen.dart", "test/features/doses/presentation/dose_form_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-13-r4.md G1"
---

# T28 — SCR-04 correct mode: keep "Medicine unavailable" for a failed load, not a load still in progress

Follow-up task for review finding **G1** (verdict *Fix now*) in
[`_review/review-2026-12-13-r4.md`](../_review/review-2026-12-13-r4.md). The finding is the source; this file is a pointer.

## What to do

In correct mode, choose the read-only Medicine field's text by the state of the Medicines:

- still loading with no value: show an empty field or a small progress indicator, never "Medicine unavailable";
- the load failed, or no Medicine matches: show "Medicine unavailable".

Add a widget test with a held Medicines stream. It checks that the field doesn't show "Medicine unavailable" while loading, and shows the name once the stream emits.

## Definition of Done

- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
