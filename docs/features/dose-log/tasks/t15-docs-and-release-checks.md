---
id: T15
title: "Record the dose-log changes in CLAUDE.md and the step-2 docs, and write the dose-log release checks"
layer: "docs"
deps: ["T14"]
blocks: []
acs: ["AC-14", "AC-15"]
files_hint: ["CLAUDE.md", "docs/features/medicines-register/ux-flows.md", "docs/features/medicines-register/sad.md", "docs/features/dose-log/sad.md", "docs/features/dose-log/release-checks.md"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T15 — Record the dose-log changes in CLAUDE.md and the step-2 docs, and write the dose-log release checks

## Place in the sequence

- **Blocked by:** T14 — Add end-to-end widget tests through the real app for the dose flows, and the no-network-package guard · **Blocks:** nothing · **Wave:** 10 (after its last dependency).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** my Doses to remain in the app after I close it or restart my phone
> **So that** I never lose my history
>
> — `spec.md §4, US-05, verbatim` · full text: [spec.md](../spec.md)

This task leaves the docs telling the truth about the code and lists the manual checks the spec needs before release.

## Inlined context

> This slice changes step-2 code and design: ADR-0003 changes the navigation (tapping a Medicine opens its Dose history, not the edit form), the step-2 add form must return the new Medicine's id, `MedicineRepository` gains `delete(id)`, and the Half-life decimal parser moves to `lib/core/text/`. It also adds two `lib/core/` folders, `text/` and `routing/`, that CLAUDE.md's layout does not list yet. The step-2 SAD, ux-flows and MR-0004 still describe tap-to-edit and a parser inside `HalfLife`. Mitigation: ... update the CLAUDE.md layout line.
>
> — `sad.md §11, first risk row, abridged` · full text: [sad.md](../sad.md)

> | Time to log a Dose | ≤ 15 s median ... | manual timing of 10 attempts before release on the reference phone |
> | Time to show a Dose history | ≤ 200 ms for a Medicine with 2,000 Doses, among 10,000 Doses in total | performance test in profile mode on the reference phone |
> | Offline operation | 100% of this slice's features work with no network connection | test pass with the phone in airplane mode |
> | Durability | 0 saved Doses lost ... | automated restart test plus a manual force-quit check |
>
> — `spec.md §6, NFR table, abridged` · full text: [spec.md](../spec.md)

Model `release-checks.md` on `docs/features/medicines-register/release-checks.md`; add the pinned-zone DST run (`TZ=Europe/Kyiv flutter test test/core/time/`). The dose-log SAD header still says «UX flows: none» — link `ux-flows.md` now.

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-14 (US-05) — happy path

> **Given** the Medicine taker has logged, corrected and deleted Doses
> **When** they close the app completely (or the phone restarts) and open it again
> **Then** every Dose is still there exactly as it was last saved, with the same Medicine, amount, date and time, and no deleted Dose comes back
>
> — `spec.md §5, AC-14, verbatim` · full text: [spec.md](../spec.md)

### AC-15 (US-06) — authorization

> **Given** the Medicine taker has logged Doses on their phone
> **When** anyone tries to reach them from outside the phone (another device, a computer, a web page)
> **Then** nothing is available to them: there is no account to sign in to, and the app never sends the Doses anywhere
>
> — `spec.md §5, AC-15, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Add `routing/` and `text/` to the `lib/core/` line — `CLAUDE.md`
- [ ] Add a one-line note to the step-2 `ux-flows.md` and `sad.md` that tap-to-edit and the pop result were superseded by dose-log ADR-0003 (do not rewrite their history)
- [ ] Link `ux-flows.md` in the dose-log SAD header — `docs/features/dose-log/sad.md`
- [ ] Write `docs/features/dose-log/release-checks.md` with the four manual checks above plus the DST run, each with where to record the result

## Edge cases

| Case | Behaviour |
|---|---|
| Step-2 docs | annotated, not rewritten |

## Definition of Done

- [ ] every link added resolves
- [ ] `release-checks.md` lists one row per manual NFR measurement
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed
