---
id: T9
title: "Build SCR-03 Dose history, route it, and open it by tapping a Medicine on SCR-01"
layer: "ui"
deps: ["T1", "T2", "T8"]
blocks: ["T10", "T13"]
acs: ["AC-06", "AC-06b", "AC-07", "AC-08", "AC-14"]
files_hint: ["lib/core/routing/app_paths.dart", "lib/features/doses/presentation/doses_routes.dart", "lib/features/doses/presentation/dose_history_screen.dart", "lib/app.dart", "lib/features/medicines/presentation/medicines_list_screen.dart", "lib/features/medicines/presentation/medicines_routes.dart", "test/features/doses/presentation/dose_history_screen_test.dart", "test/features/medicines/presentation/medicines_list_screen_test.dart", "test/features/medicines/medicines_flow_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T9 — Build SCR-03 Dose history, route it, and open it by tapping a Medicine on SCR-01

## Place in the sequence

- **Blocked by:** T1 — Move the decimal parser and the trailing-zero formatter to lib/core/text/ and reuse them in HalfLife, T2 — Add the local-minute helper: local date and time to a UTC minute and back, with the AC-02 clock-change rules, T8 — Wire the doses Riverpod providers: repository, history stream, save and delete use cases, form notifier · **Blocks:** T10 — Build SCR-04 Dose form in log mode, its route, and the Log a Dose actions on SCR-01 and SCR-03, T13 — Add Delete Medicine with its SCR-06 warning to the Dose history · **Wave:** 6 (after its last dependency).
- **Lane:** shares `lib/features/doses/presentation/dose_history_screen.dart` with T10; shares `lib/features/medicines/presentation/medicines_list_screen.dart` with T11; shares `lib/features/doses/presentation/dose_history_screen.dart` with T12; shares `lib/features/doses/presentation/dose_history_screen.dart` with T13 — serialized.

## Why (user story)

> **As a** Medicine taker
> **I want** to see every Dose I logged for a Medicine, newest first
> **So that** I can check that my record is complete and spot a mistake
>
> — `spec.md §4, US-02, verbatim` · full text: [spec.md](../spec.md)

This task shows a Medicine's Dose history and makes it the place a Medicine opens to.

## Inlined context

> SCR-03 Dose history: The Doses of one Medicine, newest first, each with its amount in mg as entered (no trailing zeros) and its date and time in the phone's current local time. Shows an empty state with "Log the first Dose" when there are none. Holds "Log a Dose", "Edit Medicine" and "Delete Medicine". Entry: from SCR-01 (taps a Medicine). Exit: to SCR-04 (log / correct), to SCR-02 in edit mode, to SCR-06, back to SCR-01.
>
> — `ux-flows.md §Screen inventory, SCR-03, abridged` · full text: [ux-flows.md](../ux-flows.md)

> Flow US-02: SCR-01 taps a Medicine → SCR-03 → no Dose: empty state, Log the first Dose → SCR-04 with this Medicine chosen; yes: this Medicine's Doses newest first. Edit Medicine → SCR-02 edit mode → saves or leaves → back to SCR-03 (same Doses under the new name). Back → SCR-01.
>
> — `ux-flows.md §Flows, Flow US-02, abridged` · full text: [ux-flows.md](../ux-flows.md)

> `/` is SCR-01 Medicines list (step 2). Tapping a Medicine now goes to `/medicines/:id/doses`, its Dose history (`doses` feature). `medicines` navigates to `doses` screens **by path only** (path constants in `lib/core/routing/`), never by importing `doses` code.
>
> — `adr/0003, Decision outcome «Mechanics», abridged` · full text: [ADR-0003](../adr/0003-open-a-medicines-dose-history-from-the-medicines-list.md)

> Display formatting: The amount is shown in mg as entered, without trailing zeros (`250`, `0.5`). Dates and times use the phone's current local time zone and Flutter's `MaterialLocalizations`, with no new formatting dependency. Medicine names are rendered as plain `Text`
>
> — `sad.md §8, «Display formatting», verbatim` · full text: [sad.md](../sad.md)

Reuse: Material 3 `Scaffold`/`ListView`/`ListTile` as in `medicines_list_screen.dart`, `formatDecimal` (T1), `utcToLocal` (T2). Step 2 pushes forms with `context.push`, so back returns to the caller; keep that for the history. The "Log a Dose" buttons are wired in T10, "Delete Medicine" in T13; this task lays out the actions and wires "Edit Medicine" (`/medicines/:id/edit`, already routed).

> **Hard rule:** `doses` may import `medicines/domain` and the Riverpod providers in `medicines/presentation` (the repository `Provider` and the Medicines `StreamProvider`, which CLAUDE.md places there), never its widgets. It routes to `medicines` screens by path. `medicines` never imports `doses`.
>
> — `adr/0002, Decision outcome «Mechanics», abridged` · full text: [ADR-0002](../adr/0002-own-medicine-deletion-in-the-doses-feature.md)

> **Hard rule:** There is no network code and no release `INTERNET` permission. Dose amounts, times and Medicine names are never written to logs (`debugPrint`/`print`).
>
> — `sad.md §8, «Privacy and transmission», abridged` · full text: [sad.md](../sad.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface. Routes: `/medicines/:id/doses` (SCR-03). `AppPaths` in `lib/core/routing/app_paths.dart` holds every path (move `MedicinesRoutes`' constants there or make them delegate).

## Acceptance criteria

### AC-06 (US-02) — happy path

> **Given** "Ibuprofen" has Doses of 250 mg at 08:00 on 1 March, 150 mg at 14:00 on 1 March and 250 mg at 08:00 on 2 March, and "Paracetamol" has one Dose
> **When** the Medicine taker opens the Dose history of "Ibuprofen"
> **Then** they see exactly those three Doses, each with its amount in mg as entered, without trailing zeros (250, 0.5), and its date and time in the phone's local time, newest first: 2 March 08:00, 1 March 14:00, 1 March 08:00. The "Paracetamol" Dose is not listed
>
> — `spec.md §5, AC-06, verbatim` · full text: [spec.md](../spec.md)

### AC-06b (US-02) — happy path (the phone's time zone changes)

> **Given** the Medicine taker logged a Dose of "Ibuprofen" at 08:00 on 1 March while their phone was set to Kyiv time
> **When** they travel, their phone switches to Warsaw time (one hour behind), and they open the Dose history of "Ibuprofen"
> **Then** the Dose is shown at 07:00 on 1 March, because it keeps the real moment it was taken and is shown in the phone's current local time. It is neither moved to 08:00 Warsaw time nor duplicated
>
> — `spec.md §5, AC-06b, verbatim` · full text: [spec.md](../spec.md)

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

### AC-14 (US-05) — happy path

> **Given** the Medicine taker has logged, corrected and deleted Doses
> **When** they close the app completely (or the phone restarts) and open it again
> **Then** every Dose is still there exactly as it was last saved, with the same Medicine, amount, date and time, and no deleted Dose comes back
>
> — `spec.md §5, AC-14, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Add `AppPaths` (list, addMedicine, editMedicine(id), doseHistory(id), logDose({medicineId}), correctDose(doseId)) — `lib/core/routing/app_paths.dart`
- [ ] Write `dose_history_screen_test.dart` with provider overrides: three Doses newest first with `250 mg`, `150 mg`; Paracetamol's Dose absent; empty state text names the Medicine; under `TZ`-independent setup a UTC 06:00 Dose renders in local time via `utcToLocal`; title follows a rename
- [ ] Build the screen — `lib/features/doses/presentation/dose_history_screen.dart`; if the Medicine no longer exists, go to `/`
- [ ] Export `dosesRoutes` and assemble them in `lib/app.dart`
- [ ] Change SCR-01's tap from edit to `AppPaths.doseHistory(id)`; update `medicines_list_screen_test.dart` and `medicines_flow_test.dart` (correcting a Medicine now goes list → history → Edit Medicine)

## Edge cases

| Case | Behaviour |
|---|---|
| Medicine has no Doses | empty state: no Dose logged yet for that Medicine, with "Log the first Dose" |
| Amount 0.5 / 250.0 | shown `0.5 mg` / `250 mg` |
| Phone time zone changed since logging | shown in the current zone, same instant |
| Medicine deleted or renamed while open | deleted → back to `/`; renamed → title updates, same Doses |
| History stream errors | an error message on the screen (`AsyncValue.error`) |

## Definition of Done

- [ ] `flutter test` passes, including the updated step-2 list and flow tests
- [ ] `lib/features/medicines/` imports nothing from `lib/features/doses/`
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed
