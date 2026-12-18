---
id: T20
title: "Put the notice's safety clause first at enlarged text sizes"
layer: "ui"
deps: ["T16"]
blocks: ["T21"]
acs: ["AC-15"]
files_hint: ["lib/features/estimate/presentation/approximation_notice.dart", "test/features/estimate/presentation/estimate_large_text_test.dart", "test/features/estimate/presentation/estimate_harness.dart", "docs/features/estimate-view/screens.md"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-18.md R-5"
---

# T20 — Put the notice's safety clause first at enlarged text sizes

Follow-up task for review finding **R-5** (verdict *Fix now*) in
[`_review/review-2026-12-18.md`](../_review/review-2026-12-18.md). The finding is the source; this file is a pointer.

## What to do

- Start with a failing widget test: at text scales 2.5, 3.0 and 3.2 on 360x640 and 390x844, the "Not medical advice." clause is inside the visible part of the notice.
- When the text is enlarged, the notice says "Not medical advice. These amounts are approximations from a simple half-life model, not measured values." At normal size it keeps today's sentence.
- Record the enlarged wording in `screens.md` SCR-07.
- If the whole notice still cannot fit at 3.0 to 3.2, report it to the owner; do not change the spec.

## Definition of Done

- At text scales 2.5 to 3.2 on both phones the safety clause is in view without scrolling.
- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
