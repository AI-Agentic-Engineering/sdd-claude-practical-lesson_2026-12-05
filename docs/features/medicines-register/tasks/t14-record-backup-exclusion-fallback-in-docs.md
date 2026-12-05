---
id: T14
title: "Record the iOS backup-exclusion fallback in spec, SAD and UX flows (review R2-1)"
layer: "docs"
deps: ["T12", "T13"]
blocks: []
acs: ["AC-12"]
files_hint: ["docs/features/medicines-register/ux-flows.md", "docs/features/medicines-register/sad.md", "docs/features/medicines-register/spec.md"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

# T14: Record the iOS backup-exclusion fallback in the docs (review R2-1)

Follow-up to R2-1 in [`_review/review-2026-12-05-r2.md`](../_review/review-2026-12-05-r2.md), resolved as **Fix now**.

## Problem

T12 (review R-1) made two behaviour changes, and the owner approved the policy in ADR-0003:
- If the iOS backup exclusion fails, the app still starts.
- When it has failed, SCR-01 shows "Your Medicines may be included in iCloud backups."

Three documents still describe the old behaviour:
- `spec.md` §6.1 says leaks through backup are "hidden by design".
- `sad.md` §6 ends with "no copy of the Medicines exists outside the phone".
- `ux-flows.md` treats AC-12 and US-05 as having no UI.

## Acceptance criteria

- **AC-12**: the app never sends the Medicines anywhere (`spec.md` §5).

## Checklist

- [x] `ux-flows.md`: add the backup warning as an SCR-01 state; update the US-05 note and the AC-12 coverage row.
- [x] `sad.md` §6: add an `alt` branch for a failed iOS exclusion to the cross-cutting flow.
- [x] `sad.md`: mention RC-8 and the warning in the QG-2b privacy check and in §11 risk 2.
- [x] `spec.md` §6.1: add a note, marked added-by-fix (R-1), on the degraded mode.

## Definition of Done

- [x] No code change.
- [x] `flutter analyze`, `dart format --set-exit-if-changed .` and `flutter test` are clean.

## TDD note

This is a documentation-only task, so there is no failing test to write first. The behaviour is already pinned by T12's tests: `test/core/db/backup_exclusion_test.dart` and `medicines_list_screen_test.dart`.
