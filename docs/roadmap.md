---
status: living
updated_at: "2026-12-19"
---

# Roadmap — sdd-claude-practical-lesson (medicine-level-tracker)

> **A decomposition, not a promise.** The overall idea broken into incremental steps: what each
> step is, where it comes from, how big it is — or that nobody has looked at it yet — and in which
> order, and parallel lanes, we walk them. **No dates** (except shipped history), **no scores** —
> order is the prioritization. The *solution* for any step lives in its `docs/features/<slug>/`
> spec, not here.

## Destination

The single Medicine taker can register their Medicines, log every Dose, and pick any date to see — offline, on their own phone — an estimated Remaining amount in mg for each Medicine, clearly labelled as an approximation.

## Steps

| # | Step | Source | Size | Status |
|---|---|---|:---:|---|
| 1 | Project skeleton — an empty Flutter app (Android + iOS) with the feature-first layout, test harness, drift database at schemaVersion 1, UTC Clock and UUID v7 utilities, and CLAUDE.md | `docs/architecture-map.md` §Module inventory · `docs/features/_scaffold/tasks.json` | S | shipped → [`_scaffold`](./features/_scaffold/) |
| 2 | Medicines register — add a Medicine with name and Half-life, edit it and see the list; records survive a restart | `docs/features/medicines-register/spec.md` US-01 – US-05 (AC-01 – AC-12), refined from `medicine-level-tracker/spec.md` US-01, US-04, US-06 | S | shipped → [`medicines-register`](./features/medicines-register/) |
| 3 | Dose log — log any number of Doses per Medicine, correct or delete a Dose, and delete a Medicine together with its Doses after a warning | `docs/features/dose-log/spec.md` US-01 – US-06 (AC-01 – AC-16), refined from `medicine-level-tracker/spec.md` US-02, US-04, US-06 (AC-04 – AC-07, AC-14, AC-15) | S | shipped → [`dose-log`](./features/dose-log/) |
| 4 | Estimate view — pick a date (optionally a time) and see one Remaining amount in mg per Medicine, with the approximation notice | `docs/features/estimate-view/spec.md` US-01 – US-06 (AC-01 – AC-16, AC-02b, AC-05b), refined from `medicine-level-tracker/spec.md` US-03, US-04, US-05, US-06 (AC-08 – AC-14, AC-16, AC-17) plus the `dose-log/spec.md` and `medicines-register/spec.md` §1 handovers and `medicines-register` §8 Q-1 | S | shipped → [`estimate-view`](./features/estimate-view/) |

Privacy (AC-17: no account, nothing leaves the phone) is not its own step: every slice stores locally only, per ADR-0003, and each slice's review checks it.

## Not yet specified

Nothing. Every step above is formulated well enough to size.

| Area | What we'd have to learn | Blocks | How it gets sharpened |
|---|---|:---:|---|

## Out of scope

- Dosing advice or warnings — the value is for understanding only (idea brief §5, spec §3).
- Reminders and sharing with a doctor — excluded by the owner (idea brief §5).
- More than one user, accounts, public distribution — one Medicine taker on one phone (idea brief §3, §5).
- A built-in drug database — the Medicine taker types each Half-life (idea brief §5, §7).
- Detailed pharmacology (absorption, dose form, metabolism, interactions) — a simple half-life decay is enough (idea brief §5).
- A curve or chart over time — a single value for the Chosen moment (idea brief §5).

## Open decisions

None open.

## Decisions so far

- One whole-product spec (US-01 – US-06, AC-01 – AC-18), size S, route quick, is the parent spec each step refines → [`docs/features/medicine-level-tracker/spec.md`](./features/medicine-level-tracker/spec.md)
- D1 decided (owner, 2026-12-05): re-cut per step — each roadmap step gets its own feature folder with its own spec, design and tasks; step 2 → [`medicines-register`](./features/medicines-register/spec.md), step 3 → [`dose-log`](./features/dose-log/spec.md), step 4 → [`estimate-view`](./features/estimate-view/spec.md) (specified 2026-12-14)
- Flutter mobile app with Riverpod for state and DI → [`ADR-0001`](./adr/0001-build-a-flutter-app-with-riverpod.md)
- Feature-first code layout with domain / data / presentation layers → [`ADR-0002`](./adr/0002-organise-code-feature-first-with-layers.md)
- Local persistence in SQLite via drift; UTC instants, UUID v7 IDs → [`ADR-0003`](./adr/0003-persist-locally-in-sqlite-via-drift.md)
- The product is split into three vertical slices on the roadmap (medicines → doses → estimate) → this file, `## Steps`

## Dependency graph

```mermaid
flowchart LR
  s1["1 · Project skeleton"] -->|"module layout, drift DB, Clock + ID utils"| s2["2 · Medicines register"]
  s2 -->|"a Dose belongs to a Medicine (FK); AC-07 needs one"| s3["3 · Dose log"]
  s3 -->|"the estimate sums logged Doses"| s4["4 · Estimate view"]
```

## Execution path

| Wave | Steps | Zone per step (why parallel-safe) | Unlocks |
|:---:|---|---|---|
| 1 | 1 | repo root + `lib/core/` (new) | 2 |
| 2 | 2 | `lib/features/medicines/` (new) + medicines table in `lib/core/db/` (new) | 3 |
| 3 | 3 | `lib/features/doses/` (new) + doses table in `lib/core/db/` (new) | 4 |
| 4 | 4 | `lib/features/estimate/` (new) | — |

No wave has two steps: the slices form a chain. Parallelism lives inside each step's `tasks.json`.

## Shipped

| Step | Shipped | Link |
|---|---|---|
| 1 · Project skeleton | 2026-12-05 | [`_scaffold/tasks.json`](./features/_scaffold/tasks.json) · commit `f335c7b` (no PR) |
| 2 · Medicines register | 2026-12-05 | [changelog](./features/medicines-register/_ship/changelog.md) · PR: done |
| 3 · Dose log | 2026-12-13 | [changelog](./features/dose-log/_ship/changelog.md) · [PR #1](https://github.com/AI-Agentic-Engineering/sdd-claude-practical-lesson_2026-12-05/pull/1) |
| 4 · Estimate view | 2026-12-18 | [changelog](./features/estimate-view/_ship/changelog.md) · [PR #2](https://github.com/AI-Agentic-Engineering/sdd-claude-practical-lesson_2026-12-05/pull/2) |
