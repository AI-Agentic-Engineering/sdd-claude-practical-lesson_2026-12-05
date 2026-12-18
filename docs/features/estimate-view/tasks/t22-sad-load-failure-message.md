---
id: T22
title: "Describe the SCR-01 Try again and LoadFailureMessage in sad.md"
layer: "docs"
deps: ["T18"]
blocks: []
acs: ["AC-06"]
files_hint: ["docs/features/estimate-view/sad.md"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-18.md R-7"
---

# T22 — Describe the SCR-01 Try again and LoadFailureMessage in sad.md

Follow-up task for review finding **R-7** (verdict *Fix now*) in
[`_review/review-2026-12-18.md`](../_review/review-2026-12-18.md). The finding is the source; this file is a pointer.

## What to do

- In `sad.md` §5, name the SCR-01 error state's "Try again" and the new shared `lib/core/widgets/load_failure_message.dart`.
- Add `LoadFailureMessage` to the lines that list the reused `lib/core/widgets/` (§2 and §4).

## Definition of Done

- `sad.md` matches the code and `screens.md` for SCR-01's error state and the shared widgets. Docs only.
