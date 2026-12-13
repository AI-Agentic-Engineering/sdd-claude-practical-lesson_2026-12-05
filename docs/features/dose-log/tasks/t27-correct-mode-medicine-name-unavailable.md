---
id: T27
title: "SCR-04 correct mode: show \"Medicine unavailable\" when the Medicine name cannot be loaded"
layer: "ui"
deps: ["T26"]
blocks: []
acs: ["AC-09"]
files_hint: ["lib/features/doses/presentation/dose_form_screen.dart", "test/features/doses/presentation/dose_form_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-13-r3.md F1"
---

# T27 — SCR-04 correct mode: show "Medicine unavailable" when the Medicine name cannot be loaded

Follow-up task for review finding **F1** (verdict *Fix now*) in
[`_review/review-2026-12-13-r3.md`](../_review/review-2026-12-13-r3.md). The finding is the source; this file is a pointer.

## What to do

When correct mode cannot resolve the Medicine's name, for example because the Medicines stream failed, the read-only Medicine field shows the neutral placeholder "Medicine unavailable" instead of an empty string. Add an expectation on `DoseFormScreen.medicineFieldKey` to the N3 Correct-mode group (Medicines stream failing).

## Definition of Done

- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
