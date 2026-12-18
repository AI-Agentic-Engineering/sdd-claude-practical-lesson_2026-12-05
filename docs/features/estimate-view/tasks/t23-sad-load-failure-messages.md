---
id: T23
title: "Give LoadFailureMessage's per-screen messages in sad.md"
layer: "docs"
deps: ["T22"]
blocks: []
acs: ["AC-06"]
files_hint: ["docs/features/estimate-view/sad.md"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-18-r3.md R-9"
---

# T23 — Give LoadFailureMessage's per-screen messages in sad.md

Follow-up task for review finding **R-9** (verdict *Fix now*) in
[`_review/review-2026-12-18-r3.md`](../_review/review-2026-12-18-r3.md). The finding is the source; this file is a pointer.

## What to do

- In the `sad.md` §5 tree, describe `LoadFailureMessage` as a failed-read message passed in by the
  caller, with Try again: SCR-01 "Couldn't load your Medicines.", SCR-07 "Couldn't load your records."

## Definition of Done

- `sad.md` §5 matches `lib/core/widgets/load_failure_message.dart`, both callers and `screens.md`. Docs only.
