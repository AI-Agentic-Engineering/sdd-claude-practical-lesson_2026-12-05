---
id: T18
title: "Let the Medicines list try again after a failed read"
layer: "ui"
deps: ["T12"]
blocks: []
acs: ["AC-06"]
files_hint: ["lib/features/medicines/presentation/medicines_list_screen.dart", "lib/features/estimate/presentation/estimate_screen.dart", "lib/core/widgets/load_failure_message.dart", "test/features/medicines/presentation/medicines_list_screen_test.dart", "docs/features/estimate-view/screens.md"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-17.md R-4"
---

# T18 — Let the Medicines list try again after a failed read

Follow-up task for review finding **R-4** (verdict *Fix now*) in
[`_review/review-2026-12-17.md`](../_review/review-2026-12-17.md). The finding is the source; this file is a pointer.

## What to do

- Add "Try again" to the error state of SCR-01. It invalidates `medicinesProvider`.
- Share the message and button with the estimate's error state in `lib/core/widgets/` instead of copying them.
- Update the SCR-01 error row in `screens.md`.

## Definition of Done

- After a failed read SCR-01 offers "Try again", which shows the list once the Medicines can be read.
- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
