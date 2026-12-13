---
id: T17
title: "Extract the shared EmptyStateMessage into lib/core/widgets/ and use it on SCR-01, SCR-03 and SCR-04"
layer: "ui"
deps: ["T16"]
blocks: []
acs: ["AC-05", "AC-07"]
files_hint: ["lib/core/widgets/empty_state_message.dart", "test/core/widgets/empty_state_message_test.dart", "lib/features/doses/presentation/dose_history_screen.dart", "lib/features/doses/presentation/dose_form_screen.dart", "lib/features/medicines/presentation/medicines_list_screen.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-13.md R9"
---

# T17 — Extract the shared EmptyStateMessage into lib/core/widgets/ and use it on SCR-01, SCR-03 and SCR-04

Follow-up task for review finding **R9** (verdict *Fix now*) in
[`_review/review-2026-12-13.md`](../_review/review-2026-12-13.md). The finding is the source; this file is a pointer.

## What to do

Replace `_EmptyState` (doses), `_NoMedicine` and the medicines `_EmptyState` with one `EmptyStateMessage({message, actionLabel, onAction})` in `lib/core/widgets/`. Existing screen tests stay green unchanged.

## Definition of Done

- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
