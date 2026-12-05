---
id: T15
title: "Fix the AC-12 drift in the SAD cross-cutting flow and the spec test plan (review R3-1, R3-2)"
layer: "docs"
deps: ["T14"]
blocks: []
acs: ["AC-12"]
files_hint: ["docs/features/medicines-register/sad.md", "docs/features/medicines-register/spec.md"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

# T15: Fix the AC-12 drift in the SAD cross-cutting flow and the spec test plan (review R3-1, R3-2)

Follow-up to R3-1 and R3-2 in [`_review/review-2026-12-05-r3.md`](../_review/review-2026-12-05-r3.md), both resolved as **Fix now**.

## Problem

- **R3-1:** in the `sad.md` §6 cross-cutting flow, the new failure branch sends the iCloud warning to `O` ("someone outside the phone") instead of the Medicine taker. The flow's intro and its precondition still say the backup path is always closed.
- **R3-2:** the spec's AC-12 test-plan row still treats `android_manifest_test` as the release-manifest check. Since R-2 it only guards the source manifest, and RC-8 checks the built APK. The row also leaves out the backup-exclusion failure tests and the SCR-01 warning tests, and the iOS edge case still says the exclusion is checked only by hand.

## Acceptance criteria

- **AC-12**: the app never sends the Medicines anywhere (`spec.md` §5).

## Checklist

- [x] `sad.md` §6: add `actor U as Medicine taker` and send the warning to `U`.
- [x] `sad.md` §6: make the intro and the precondition conditional on the exclusion succeeding.
- [x] `spec.md` Test plan: reword the AC-12 row as a source-manifest guard backed by RC-8.
- [x] `spec.md` Test plan: add a unit row for the backup-exclusion failure cases and a component row for the SCR-01 warning tests.
- [x] `spec.md` Test plan: narrow the manual iOS edge case to the flag itself (RC-6).

## Definition of Done

- [x] No code change.
- [x] `flutter analyze`, `dart format --set-exit-if-changed .` and `flutter test` are clean.

## TDD note

This is a documentation-only task, so there is no failing test to write first. The behaviour is already pinned by T12 and T13: `test/core/db/backup_exclusion_test.dart`, `medicines_list_screen_test.dart` and release check RC-8.
