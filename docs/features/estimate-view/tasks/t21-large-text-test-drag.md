---
id: T21
title: "Drag the notice from its visible part in the large-text test, and test text scale 3.2"
layer: "tests"
deps: ["T20"]
blocks: []
acs: ["AC-15"]
files_hint: ["test/features/estimate/presentation/estimate_large_text_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-18.md R-6"
---

# T21 — Drag the notice from its visible part in the large-text test, and test text scale 3.2

Follow-up task for review finding **R-6** (verdict *Fix now*) in
[`_review/review-2026-12-18.md`](../_review/review-2026-12-18.md). The finding is the source; this file is a pointer.

## What to do

- Add text scale 3.2 (the largest iOS size) to the cases; it fails while the drag starts from the centre of the whole text.
- Drag from the centre of the visible notice (`tester.dragFrom(tester.getRect(notice).center, …)`). Test change only.

## Definition of Done

- The large-text test passes at 3.0 and 3.2 on both phones, and its drag cannot miss silently.
- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
