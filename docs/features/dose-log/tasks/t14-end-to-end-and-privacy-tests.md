---
id: T14
title: "Add end-to-end widget tests through the real app for the dose flows, and the no-network-package guard"
layer: "tests"
deps: ["T11", "T12", "T13"]
blocks: ["T15"]
acs: ["AC-01", "AC-05", "AC-07", "AC-08", "AC-11", "AC-12", "AC-13", "AC-15", "AC-16"]
files_hint: ["test/features/doses/doses_flow_test.dart", "test/core/platform/no_network_packages_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T14 — Add end-to-end widget tests through the real app for the dose flows, and the no-network-package guard

## Place in the sequence

- **Blocked by:** T11 — Add the SCR-04 no-Medicine state and return from Add a Medicine with the new Medicine chosen, T12 — Add SCR-04 correct mode with Delete Dose and its SCR-05 confirmation, T13 — Add Delete Medicine with its SCR-06 warning to the Dose history · **Blocks:** T15 — Record the dose-log changes in CLAUDE.md and the step-2 docs, and write the dose-log release checks · **Wave:** 9 (after its last dependency).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** my Doses to stay on my phone only
> **So that** nobody else learns when and how much medicine I take
>
> — `spec.md §4, US-06, verbatim` · full text: [spec.md](../spec.md)

This task proves the slice end to end through the real router and database, and keeps it offline-only.

## Inlined context

> Step 2's automated manifest check (no `INTERNET` permission, `allowBackup="false"`, data-extraction rules present) keeps covering the shared database, and `review` confirms that this slice adds no network package to `pubspec.yaml`.
>
> — `sad.md §10, QG-2b «Privacy check», abridged` · full text: [sad.md](../sad.md)

> Flows US-01 to US-04: log from SCR-01 (no Medicine → Add a Medicine → back with it chosen), see the history, correct and delete a Dose, rename the Medicine, delete the Medicine with its Doses, re-add the same name → empty history.
>
> — `ux-flows.md §Flows, abridged` · full text: [ux-flows.md](../ux-flows.md)

Model on `test/features/medicines/medicines_flow_test.dart` (the real `App` with an in-memory `AppDatabase` and a `FixedClock` override). The guard reads `pubspec.yaml` and fails on `http`, `dio`, `web_socket_channel`, `firebase_*`, `sentry*` and analytics packages.

> **Hard rule:** There is no network code and no release `INTERNET` permission. Dose amounts, times and Medicine names are never written to logs (`debugPrint`/`print`).
>
> — `sad.md §8, «Privacy and transmission», abridged` · full text: [sad.md](../sad.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-01 (US-01) — happy path

> **Given** the Medicine taker has registered "Ibuprofen"
> **When** they log a 250 mg Dose of "Ibuprofen" at 08:00 today, and later another 250 mg Dose at 14:00 today
> **Then** the app confirms each Dose is saved, and both appear in the Dose history of "Ibuprofen"
>
> — `spec.md §5, AC-01, verbatim` · full text: [spec.md](../spec.md)

### AC-05 (US-01) — cross-context

> **Given** the Medicine taker has not registered any Medicine
> **When** they try to log a Dose
> **Then** the app does not offer an empty Dose form. It tells them to register a Medicine first and lets them go straight to adding one. Once it is saved they return to the Dose form with that Medicine already chosen. The Dose form also opens with the Medicine already chosen when it is opened from that Medicine's Dose history, or when only one Medicine is registered
>
> — `spec.md §5, AC-05, verbatim` · full text: [spec.md](../spec.md)

### AC-07 (US-02) — happy path (no Doses yet)

> **Given** "Ibuprofen" is registered and has no Doses
> **When** the Medicine taker opens its Dose history
> **Then** the app tells them no Dose is logged yet for "Ibuprofen" and lets them go straight to logging the first one, with "Ibuprofen" already chosen
>
> — `spec.md §5, AC-07, verbatim` · full text: [spec.md](../spec.md)

### AC-08 (US-02) — cross-context

> **Given** "Ibuprofen" has two logged Doses
> **When** the Medicine taker renames it to "Ibuprofen Forte", or changes its Half-life, in the Medicines register
> **Then** the Dose history of "Ibuprofen Forte" shows the same two Doses with the same amounts and times. No Dose is lost, duplicated or left under the old name
>
> — `spec.md §5, AC-08, verbatim` · full text: [spec.md](../spec.md)

### AC-11 (US-03) — happy path (delete a Dose)

> **Given** "Ibuprofen" has Doses at 08:00 and 14:00 today
> **When** the Medicine taker deletes the 14:00 Dose and confirms
> **Then** the Dose history shows only the 08:00 Dose. If they cancel instead, both Doses stay
>
> — `spec.md §5, AC-11, verbatim` · full text: [spec.md](../spec.md)

### AC-12 (US-04) — domain invariant

> **Given** "Ibuprofen" has three logged Doses
> **When** the Medicine taker deletes "Ibuprofen"
> **Then** the app first warns that its 3 Doses will also be deleted, because every Dose belongs to a registered Medicine. It removes "Ibuprofen" and its Doses only after they confirm; if they cancel, nothing changes. A Medicine with no Doses is also deleted only after they confirm
>
> — `spec.md §5, AC-12, verbatim` · full text: [spec.md](../spec.md)

### AC-13 (US-04) — cross-context

> **Given** the Medicine taker has deleted "Ibuprofen" with its Doses, and "Paracetamol" has Doses of its own
> **When** they register a new Medicine named "Ibuprofen" and open its Dose history
> **Then** the history is empty, because the old Doses were deleted with the old Medicine and do not come back. The Doses of "Paracetamol" are unchanged
>
> — `spec.md §5, AC-13, verbatim` · full text: [spec.md](../spec.md)

### AC-15 (US-06) — authorization

> **Given** the Medicine taker has logged Doses on their phone
> **When** anyone tries to reach them from outside the phone (another device, a computer, a web page)
> **Then** nothing is available to them: there is no account to sign in to, and the app never sends the Doses anywhere
>
> — `spec.md §5, AC-15, verbatim` · full text: [spec.md](../spec.md)

### AC-16 (US-01, US-03) — happy path (leaving without saving)

> **Given** the Medicine taker has started logging a Dose, or changing the 08:00 Dose of "Ibuprofen"
> **When** they leave the form without saving
> **Then** the app does not ask "discard changes?" first (as in the Medicines register), no Dose is added, and the 08:00 Dose keeps its previous amount and time
>
> — `spec.md §5, AC-16, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write `doses_flow_test.dart` covering each flow above through taps — `test/features/doses/`
- [ ] Write `no_network_packages_test.dart` — `test/core/platform/`
- [ ] Run the full local checks from CLAUDE.md

## Edge cases

| Case | Behaviour |
|---|---|
| Delete Medicine then re-add the same name | empty history |
| Leave the Dose form from SCR-01 | back on SCR-01, nothing added, no prompt |

## Definition of Done

- [ ] `flutter test` passes in full
- [ ] `flutter analyze` and `dart format --set-exit-if-changed .` clean
- [ ] `flutter build apk --debug` succeeds
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed
