---
status: Accepted
owner: "MykhailoYarushevskyi"
reviewers: []
updated_at: "2026-12-05"
feature_size: "S"
ticket: "docs/idea-brief.md"
---

# 0002 — Organise code feature-first, with domain / data / presentation layers per feature

- **Status:** Accepted
- **Date:** 2026-12-05
- **Deciders:** MykhailoYarushevskyi (owner), with Claude in the `survey` foundation session

## Context

The code layout decides where every future file goes and how the half-life calculation is isolated from the UI and from storage. It has to be fixed before scaffold creates the skeleton.

## Decision drivers

- The Remaining-amount maths must be unit-testable as pure code (spec §6: matches the formula within 0.01 mg).
- Three clear domain areas: medicines, doses, estimate (CONTEXT.md glossary).
- Storage must stay replaceable behind an interface (it is the only data path, and it stays on the phone).

## Considered options

1. **Feature-first, layered** — `lib/features/<f>/{domain,data,presentation}` plus `lib/core`.
2. **Layer-first** — `lib/{ui,domain,data}/…`, with each feature spread across folders.
3. **Flat** — screens, models and services directly in `lib/`.

## Decision outcome

**Chosen:** **Feature-first, layered.** Each glossary area gets one folder. `domain/` stays pure Dart (no Flutter or drift imports), so the estimate maths and validation can be tested in isolation, and dependencies point inward only.

## Consequences

**Positive**
- Each feature is self-contained, and its tests mirror its folder.
- Pure domain code keeps the accuracy suite fast and independent of any device.

**Negative**
- More folders and small files than a flat layout for a small app.
- Logic shared across features (for example the clock) needs a deliberate home in `lib/core/`.
