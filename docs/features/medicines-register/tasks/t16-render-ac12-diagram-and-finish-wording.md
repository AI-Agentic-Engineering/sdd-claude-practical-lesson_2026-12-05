---
id: T16
title: "Make the AC-12 diagram render and finish the backup-path wording and epic (review R4-1, R4-2, R4-4)"
layer: "docs"
deps: ["T15"]
blocks: []
acs: ["AC-12"]
files_hint: ["docs/features/medicines-register/sad.md", "docs/features/medicines-register/adr/0003-keep-medicine-data-in-the-os-sandbox-excluded-from-backups.md", "docs/features/medicines-register/tasks/_epic.md"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

# T16: Make the AC-12 diagram render, and finish the backup-path wording and the epic (review R4-1, R4-2, R4-4)

Follow-up to R4-1, R4-2 and R4-4 in [`_review/review-2026-12-05-r4.md`](../_review/review-2026-12-05-r4.md). All three were resolved as **Fix now**.

## Acceptance criteria

- **AC-12**: the app never sends the Medicines anywhere (`spec.md` §5).

## Checklist

- [x] R4-1: in the `sad.md` §6 cross-cutting `alt` label, replace the `;` with a `,`, and check that every `sad.md` sequence diagram parses.
- [x] R4-2: in `sad.md` assumption 19, add "unless the iOS exclusion failed at launch, in which case SCR-01 warns".
- [x] R4-2: in ADR-0003 Consequences, qualify the iOS case and cite RC-6 and the failure policy.
- [x] R4-4: in `tasks/_epic.md`, add T11–T16 to the task map and the table.

## Definition of Done

- [x] No code change.
- [x] `flutter analyze`, `dart format --set-exit-if-changed .` and `flutter test` are clean.

## TDD note

This task is docs only, so there is no failing test to write first. The Mermaid parse check stands in for the test on R4-1.
