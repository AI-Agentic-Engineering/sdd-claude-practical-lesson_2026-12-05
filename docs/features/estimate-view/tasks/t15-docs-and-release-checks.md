---
id: T15
title: "Write the estimate release checks and update the docs the slice changes"
layer: "docs"
deps: ["T13", "T14"]
blocks: []
acs: ["AC-11"]
files_hint: ["docs/features/estimate-view/release-checks.md", "docs/features/medicines-register/spec.md", "docs/features/medicines-register/adr/0001-store-half-life-as-entered-amount-and-unit.md", "CLAUDE.md"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T15 — Write the estimate release checks and update the docs the slice changes

## Place in the sequence

- **Blocked by:** T13 — Add end-to-end tests of the estimate flows through the real app, T14 — Add a profile-mode entry point seeded with 20 Medicines and 10,000 Doses · **Blocks:** nothing · **Wave:** 8 (after its last dependency).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** every Remaining amount to be clearly labelled as an approximation, not advice
> **So that** I don't mistake it for a measured value or a medical recommendation
>
> — `spec.md §4, US-05, verbatim` · full text: [spec.md](../spec.md)

This task records how the estimate is checked on the phone before release, so the numbers it shows can be trusted.

## Inlined context

> When this SAD is committed, mark Q-1 resolved in `medicines-register/spec.md` §8, pointing to ADR-0002. `tasks` can carry it as a doc task
>
> — `sad.md §11, abridged` · full text: [sad.md](../sad.md)

> performance test in profile mode on the reference phone (the owner's own phone), its model and OS version recorded with the results, with 20 Medicines and 10,000 seeded Doses, timing both the opening tap and a pick.
>
> — `sad.md §10, QG-2, abridged` · full text: [sad.md](../sad.md)

> If the profile-mode test misses 200 ms, the first fallback is to select only `medicine_id`, `amount_mg` and `taken_at` for the estimate and skip the entity mapping.
>
> — `sad.md §7, abridged` · full text: [sad.md](../sad.md)

> during the first 30 days after release the owner checks 10 shown values by hand, using the formula with the Half-life and Doses the app shows.
>
> — `spec.md §7, abridged` · full text: [spec.md](../spec.md)

Precedent: [`dose-log/release-checks.md`](../../dose-log/release-checks.md) (setup, checks table, empty results table). Running the checks on the phone is the owner's, not part of this task.

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [screens.md](../screens.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-11 (US-03) — domain invariant (any positive Half-life gives a finite amount)

> **Given** "Fast" has a Half-life of 0.000001 hours, "Faster" 10^-300 hours, "Slow" 10,000,000,000 days and "Slower" 10^300 days, each with a single 100 mg Dose taken at 08:00 yesterday, "Huge" has a Half-life of 4 hours and two Doses of 10^308 mg each taken at 08:00 yesterday, and "Ibuprofen" is as in AC-01
> **When** the Medicine taker opens the estimate
> **Then** "Fast" and "Faster" show "less than 0.01 mg", "Slow" and "Slower" show 100 mg, "Huge" shows "more than 1,000,000 mg", and "Ibuprofen" shows its normal amount. No row ever shows an error, a value that is not a number or an infinite value for any Half-life the Medicines register accepts and any Doses the Dose log accepts, because a Half-life is always a positive duration and a Dose amount a positive number of mg. Any Remaining amount above 1,000,000 mg is shown as "more than 1,000,000 mg". So no row has an error state of its own: records that cannot be read are covered by AC-06
>
> — `spec.md §5, AC-11, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write the checks: EV-1 opening ≤ 200 ms, EV-2 a pick ≤ 200 ms (both with T14's entry point), EV-3 airplane mode, EV-4 "now" after 10 minutes in the background, EV-5 `TZ=Europe/Kyiv flutter test test/features/estimate/` with nothing skipped, and EV-6 a phone time-zone change with a picked moment — `release-checks.md`
- [ ] Mark Q-1 resolved with a link to this feature's ADR-0002 — `medicines-register/spec.md` §8
- [ ] Add a dated note that `hours` replaced `elapsed`, leaving the decision text as it is — `medicines-register/adr/0001-…md`
- [ ] Record in `CLAUDE.md`: `formatLocalDateTime` in `core/time/`, `retry: (_, _) => null` on the estimate's two record streams, and `listenManual` for a screen that must be current on its first frame back

## Edge cases

| Case | Behaviour |
|---|---|
| EV-1 or EV-2 misses 200 ms | the document names the sad §7 fallback as the next step |
| results not measured yet | the results table stays empty; no number is invented |

## Definition of Done

- [ ] `docs/features/estimate-view/release-checks.md` has EV-1 to EV-6 with a pass condition each, `medicines-register` Q-1 is marked resolved, and every added link resolves
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
