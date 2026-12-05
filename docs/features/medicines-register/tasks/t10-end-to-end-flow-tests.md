---
id: T10
title: "Add end-to-end widget tests through the real app (add, correct, leave) and the 50-Medicine list check"
layer: "tests"
deps: ["T4", "T9"]
blocks: []
acs: ["AC-01", "AC-07", "AC-09", "AC-10"]
files_hint: ["test/features/medicines/medicines_flow_test.dart", "docs/features/medicines-register/release-checks.md"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-05; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T10 — End-to-end widget tests through the real app

## Place in the sequence

- **Blocked by:** T4 — backup exclusion (boot path in `main.dart`), T9 — SCR-02 · **Blocks:** — · **Wave:** 8 (last).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to change the name or Half-life of a Medicine I already registered
> **So that** a typing mistake doesn't distort my later estimates
>
> — `spec.md §4, US-03, verbatim` · full text: [spec.md](../spec.md)

This task proves the whole slice works together: list → form → list, through the real router and an in-memory database.

## Inlined context

> Flow 3 postcondition: exactly one entry for this Medicine, same id, no leftover under the old name or Half-life. Flow 4: back or cancel discards the draft with no prompt and makes no save call; the data-store is unchanged, the list shows what it showed before.
>
> — `sad.md §6, flows 3 and 4, abridged` · full text: [sad.md](../sad.md)

> QG-3: time to show the list ≤ 200 ms for 50 Medicines […] a performance test on the reference phone, measured in profile mode with 50 seeded Medicines; manual timing of 5 cold starts; manual timing of 5 registration attempts. QG-2b: a test pass with the phone in airplane mode; a manual check on iOS confirms that the database directory carries the excluded-from-backup flag.
>
> — `sad.md §10, QG-2b + QG-3, abridged` · full text: [sad.md](../sad.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([sad.md](../sad.md) · [spec.md](../spec.md)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-01 — happy path

> **Given** the Medicine taker has no Medicine named "Ibuprofen"
> **When** they add a Medicine named "Ibuprofen" with a Half-life of 2 hours
> **Then** the app confirms it is saved, and "Ibuprofen" appears in their list of Medicines with a Half-life of 2 hours
>
> — `spec.md §5, AC-01, verbatim` · full text: [spec.md](../spec.md)

### AC-07 — happy path

> **Given** "Ibuprofen" is registered with a Half-life of 2 hours
> **When** the Medicine taker changes its Half-life to 4 hours and saves
> **Then** the list shows "Ibuprofen" once, with a Half-life of 4 hours
>
> — `spec.md §5, AC-07, verbatim` · full text: [spec.md](../spec.md)

### AC-09 — cross-context

> **Given** "Ibuprofen" is registered, and the rest of the app (the Dose log and the estimate) will refer to a Medicine as the one the Medicine taker registered
> **When** the Medicine taker renames "Ibuprofen" to "Ibuprofen Forte" or changes its Half-life
> **Then** the change applies to that same Medicine instead of creating a new one: the list holds exactly one entry for it with the new values, no entry under the old name or old Half-life is left behind, and no second Medicine appears
>
> — `spec.md §5, AC-09, verbatim` · full text: [spec.md](../spec.md)

### AC-10 — happy path (leaving without saving)

> **Given** the Medicine taker has started adding a Medicine or changing "Ibuprofen"
> **When** they leave the form without saving
> **Then** nothing is added and "Ibuprofen" keeps its previous values
>
> — `spec.md §5, AC-10, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] `test/features/medicines/medicines_flow_test.dart` — pump `ProviderScope(overrides: [appDatabaseProvider → in-memory])` + `App`; drive: add Ibuprofen 2 h → "saved" + listed (AC-01); edit to 4 h → listed once (AC-07); rename to "Ibuprofen Forte" → one row, same id, no "Ibuprofen" left (AC-09); open add / edit then back → DB unchanged (AC-10); seed 50 Medicines → all render without error
- [ ] `docs/features/medicines-register/release-checks.md` — the manual pre-release checklist: 50-Medicine list ≤ 200 ms (profile mode, reference phone), 5 cold starts ≤ 2 s, 5 registrations median ≤ 30 s, airplane-mode pass, force-quit check, iOS excluded-from-backup flag

## Edge cases

| Case | Behaviour |
|---|---|
| rename then reopen the edit form | shows the new name and Half-life |
| back from the edit form after typing | list unchanged, no snackbar |

## Definition of Done

- [ ] `medicines_flow_test.dart` passes for AC-01, AC-07, AC-09, AC-10 through the real router and the drift repository
- [ ] `release-checks.md` lists every spec §6 measurement that is manual
- [ ] full local check suite clean: `flutter analyze`, `dart format --set-exit-if-changed .`, `flutter test`, `flutter build apk --debug`
