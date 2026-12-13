---
id: T19
title: "SCR-04 log mode: a failed Medicines load shows 'Couldn't load your Medicines.' instead of an empty picker"
layer: "ui"
deps: ["T18"]
blocks: []
acs: ["AC-03", "AC-05"]
files_hint: ["lib/features/doses/presentation/dose_form_screen.dart", "test/features/doses/presentation/dose_form_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-13.md R6"
---

# T19 — SCR-04 log mode: a failed Medicines load shows "Couldn't load your Medicines." instead of an empty picker

Follow-up task for review finding **R6** (verdict *Fix now*) in
[`_review/review-2026-12-13.md`](../_review/review-2026-12-13.md). The finding is the source; this file is a pointer.

## What to do

Add an `AsyncError` branch for `medicinesProvider` in `dose_form_screen.dart` showing "Couldn't load your Medicines." (the SCR-01 wording), plus a widget test with `FakeMedicineRepository.listError` set.

## Definition of Done

- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
