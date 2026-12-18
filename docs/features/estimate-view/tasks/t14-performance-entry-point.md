---
id: T14
title: "Add a profile-mode entry point seeded with 20 Medicines and 10,000 Doses"
layer: "tests"
deps: ["T9", "T12"]
blocks: ["T15"]
acs: ["AC-01"]
files_hint: ["tool/estimate_perf_main.dart", "tool/estimate_perf_seed.dart", "test/tool/estimate_perf_seed_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T14 — Add a profile-mode entry point seeded with 20 Medicines and 10,000 Doses

## Place in the sequence

- **Blocked by:** T9 — Add the SCR-08 moment picker and the picked and future states of SCR-07, T12 — Offer the estimate on the Medicines list once a Medicine is registered · **Blocks:** T15 — Write the estimate release checks and update the docs the slice changes · **Wave:** 6 (after its last dependency).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to open the estimate and see right away the Remaining amount of each Medicine at the current moment
> **So that** I know roughly how much of each medicine is in my body right now
>
> — `spec.md §4, US-01, verbatim` · full text: [spec.md](../spec.md)

This task makes the 200 ms target measurable on the reference phone without touching the owner's real records.

## Inlined context

> ≤ 200 ms for 20 Medicines and 10,000 Doses in total, from the tap that opens the estimate or picks a new moment to the first frame showing every amount
>
> — `spec.md §6, «Time to show the estimate», abridged` · full text: [spec.md](../spec.md)

> `seedDoses` inserts one row at a time, so the performance seed should use a drift batch instead. `tasks` decides where that helper lives.
>
> — `data-model.md §Test fixtures, abridged` · full text: [data-model.md](../data-model.md)

**Decision:** it lives in `tool/`, outside `lib/`, so the released app cannot contain it. Start it with `flutter run --profile -t tool/estimate_perf_main.dart`. `AppDatabase` accepts an executor: pass `driftDatabase(name: 'estimate_perf', …)` and override `appDatabaseProvider`.

> **Hard rule:** the entry point never opens `medicine_level_tracker`, the database with the owner's real Medicines and Doses. It installs over the same app on the phone, so only the separate file name protects them.
>
> — `lib/core/db/app_database.dart, AppDatabase constructor (database name), abridged` · full text: [app_database.dart](../../../../lib/core/db/app_database.dart)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [screens.md](../screens.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes. The seed writes to a separate database file with the same schema (version 3).

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-01 (US-01) — happy path (one Dose)

> **Given** "Ibuprofen" has a Half-life of 4 hours and a single 100 mg Dose logged at 08:00 today, and "Paracetamol" is registered with no Doses
> **When** the Medicine taker opens the estimate from the Medicines list at 16:00 today
> **Then** the Chosen moment is shown as now (today, 16:00). "Ibuprofen" shows 25 mg, its Half-life of 4 hours and 1 Dose counted. "Paracetamol" shows 0 mg and 0 Doses counted. Every registered Medicine has exactly one row, in the same order as the Medicines list (by name, ignoring letter case)
>
> — `spec.md §5, AC-01, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Test the seed on an in-memory database: exactly 20 Medicines and 10,000 Doses, and a second call adds nothing — `estimate_perf_seed_test.dart`
- [ ] Write the seed with `db.batch`, invented names only, and whole-minute UTC times — `estimate_perf_seed.dart`
- [ ] Write the entry point: open the separate file, seed if empty, run `App` — `estimate_perf_main.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| started a second time | no second seeding |
| the normal app is started afterwards | the real records are unchanged and no seeded Medicine appears |

## Definition of Done

- [ ] `flutter test test/tool/estimate_perf_seed_test.dart` passes, with the counts and the second-call case
- [ ] `flutter build apk --debug -t tool/estimate_perf_main.dart` builds
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
