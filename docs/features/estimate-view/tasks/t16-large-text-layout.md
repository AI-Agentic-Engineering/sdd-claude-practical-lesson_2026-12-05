---
id: T16
title: "Keep the future-Dose statement, the notice and the rows usable at enlarged text sizes"
layer: "ui"
deps: ["T11"]
blocks: []
acs: ["AC-09", "AC-15"]
files_hint: ["lib/features/estimate/presentation/estimate_screen.dart", "lib/features/estimate/presentation/approximation_notice.dart", "test/features/estimate/presentation/estimate_large_text_test.dart", "docs/features/estimate-view/screens.md"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-17.md R-1"
---

# T16 — Keep the future-Dose statement, the notice and the rows usable at enlarged text sizes

Follow-up task for review finding **R-1** (verdict *Fix now*) in
[`_review/review-2026-12-17.md`](../_review/review-2026-12-17.md). The finding is the source; this file is a pointer.

## What to do

- Start with a failing widget test, with the real Roboto font (the default test font is much wider), for both screens and the text scales of the finding.
- Text at normal size keeps today's layout. Enlarged text, or a very short body, puts the moment and the rows in one scroll view with the statement first, instead of a header that scrolls inside half the body.
- The notice keeps its full text but may not take over the screen: its height is limited, and it scrolls with a visible scrollbar if it ever needs more.
- Record the changed layout rules in `screens.md`.

## Definition of Done

- At text scales 1 to 3 on 360x640 and 390x844 the whole future statement is in view on opening, the notice stays in view and the last row can be reached.
- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
