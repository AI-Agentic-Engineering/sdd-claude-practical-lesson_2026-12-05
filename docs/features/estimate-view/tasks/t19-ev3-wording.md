---
id: T19
title: "Make release check EV-3 possible to carry out"
layer: "docs"
deps: ["T15"]
blocks: []
acs: ["AC-05", "AC-16"]
files_hint: ["docs/features/estimate-view/release-checks.md", "docs/features/estimate-view/spec.md"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-17.md R-3"
---

# T19 — Make release check EV-3 possible to carry out

Follow-up task for review finding **R-3** (verdict *Fix now*) in
[`_review/review-2026-12-17.md`](../_review/review-2026-12-17.md). The finding is the source; this file is a pointer.

## What to do

- Limit EV-3 and the "Airplane mode" edge case of the spec's test plan to opening the estimate, picking a moment, "Log the first Dose", and adding a Medicine from the Medicines list.
- Say that the estimate's own "Add a Medicine" shortcut is covered by widget tests.

## Definition of Done

- Every step of EV-3 can be done in the app, and the spec edge case says the same.
- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
