---
id: T24
title: "Delete Medicine: test the failed Doses count (no warning, a message, nothing deleted)"
layer: "ui"
deps: ["T23"]
blocks: []
acs: ["AC-12"]
files_hint: ["test/features/doses/fake_dose_repository.dart", "test/features/doses/presentation/dose_history_screen_test.dart", "test/features/doses/presentation/dose_providers_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
source: "_review/review-2026-12-13-r2.md N1"
---

# T24 — Delete Medicine: test the failed Doses count (no warning, a message, nothing deleted)

Follow-up task for review finding **N1** (verdict *Fix now*) in
[`_review/review-2026-12-13-r2.md`](../_review/review-2026-12-13-r2.md). The finding is the source; this file is a pointer.

## What to do

Make `FakeDoseRepository.countForMedicine` honour `failWith`. Add a history widget test: tap Delete Medicine with the count failing; no warning dialog, the "Couldn't delete the Medicine. Try again." snackbar shows, and the Medicine and its Doses stay. Add a notifier test: `countDoses` returns `null` with `AsyncError`, and a later successful count resets the state to `AsyncData`.

## Definition of Done

- `flutter test` passes in full; `flutter analyze` and `dart format --set-exit-if-changed .` clean.
- The finding's follow-up is met as written in the review record.
