---
id: T10
title: "Build SCR-04 Dose form in log mode, its route, and the Log a Dose actions on SCR-01 and SCR-03"
layer: "ui"
deps: ["T9"]
blocks: ["T11", "T12"]
acs: ["AC-01", "AC-02", "AC-02b", "AC-03", "AC-04", "AC-05", "AC-16"]
files_hint: ["lib/features/doses/presentation/dose_form_screen.dart", "lib/features/doses/presentation/doses_routes.dart", "lib/features/doses/presentation/dose_history_screen.dart", "lib/features/medicines/presentation/medicines_list_screen.dart", "test/features/doses/presentation/dose_form_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T10 — Build SCR-04 Dose form in log mode, its route, and the Log a Dose actions on SCR-01 and SCR-03

## Place in the sequence

- **Blocked by:** T9 — Build SCR-03 Dose history, route it, and open it by tapping a Medicine on SCR-01 · **Blocks:** T11 — Add the SCR-04 no-Medicine state and return from Add a Medicine with the new Medicine chosen, T12 — Add SCR-04 correct mode with Delete Dose and its SCR-05 confirmation · **Wave:** 7 (after its last dependency).
- **Lane:** shares `lib/features/doses/presentation/dose_history_screen.dart` with T9; shares `lib/features/doses/presentation/dose_form_screen.dart` with T11; shares `lib/features/doses/presentation/dose_form_screen.dart` with T12; shares `lib/features/doses/presentation/dose_history_screen.dart` with T13 — serialized.

## Why (user story)

> **As a** Medicine taker
> **I want** to record each Dose I take (which Medicine, the amount in mg, the date and time), as many times as I take it
> **So that** every intake counts towards my later estimates
>
> — `spec.md §4, US-01, verbatim` · full text: [spec.md](../spec.md)

This task is the Dose logging screen itself and the two quick paths into it.

## Inlined context

> SCR-04 Dose form: Log a Dose (log mode): the Medicine, the amount in mg, the date and time. Explains a rejected save and keeps the input. Exit: to SCR-03 of the Dose's Medicine after a save. Back to where it was opened from after leaving without saving.
>
> — `ux-flows.md §Screen inventory, SCR-04, abridged` · full text: [ux-flows.md](../ux-flows.md)

> Flow US-01: SCR-01 Log a Dose → exactly one Medicine: form with it chosen; two or more: no Medicine chosen yet. SCR-03 Log a Dose / Log the first Dose → form with this Medicine chosen. Time = when the form opened. Save → checks fail: form stays, explains every failed check at once, input kept → all pass: SCR-03 of that Medicine, saved confirmation, the Dose in its place by time. Leaves without saving → back where the form was opened, no Dose added.
>
> — `ux-flows.md §Flows, Flow US-01, abridged` · full text: [ux-flows.md](../ux-flows.md)

> 1. After a Dose is saved, the app shows that Medicine's Dose history, even when logging started from the Medicines list.
> 7. With two or more Medicines, log mode opened from the Medicines list starts with no Medicine chosen, not the last-used one.
>
> — `ux-flows.md §Assumptions ledger, items 1 and 7, abridged` · full text: [ux-flows.md](../ux-flows.md)

> `/doses/new` is the Dose form in log mode. With exactly one Medicine registered, it is chosen. SCR-01 also gets a "Log a Dose" action that goes to `/doses/new`. "Log a Dose" (to `/doses/new?medicine=:id`, Medicine chosen).
>
> — `adr/0003, Decision outcome «Mechanics», abridged` · full text: [ADR-0003](../adr/0003-open-a-medicines-dose-history-from-the-medicines-list.md)

Mechanics hint: the form pops the saved Dose's Medicine id; SCR-03 shows a "Dose saved" snackbar on it, and SCR-01 pushes that Medicine's history and shows the snackbar there. Default time: `truncateToMinute(ref.read(clockProvider).now())` read once in `initState`. Date and time pickers: Material `showDatePicker` (`lastDate` today, `firstDate` far in the past — no earliest limit) and `showTimePicker`; convert with `localMinuteToUtc` (T2). The no-Medicine state is T11.

> **Hard rule:** Every instant is stored as **UTC**; convert to local time only at the UI boundary (display, input).
> Domain code never calls `DateTime.now()` — it reads `clockProvider`; tests use `FixedClock`.
>
> — `CLAUDE.md, «IDs and time», verbatim` · full text: [CLAUDE.md](../../../../CLAUDE.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface. Route `/doses/new` with optional query `medicine`.

## Acceptance criteria

### AC-01 (US-01) — happy path

> **Given** the Medicine taker has registered "Ibuprofen"
> **When** they log a 250 mg Dose of "Ibuprofen" at 08:00 today, and later another 250 mg Dose at 14:00 today
> **Then** the app confirms each Dose is saved, and both appear in the Dose history of "Ibuprofen"
>
> — `spec.md §5, AC-01, verbatim` · full text: [spec.md](../spec.md)

### AC-02 (US-01) — happy path (when the Dose was taken)

> **Given** the Medicine taker starts logging a Dose of "Ibuprofen" at 09:41
> **When** they enter the amount and save without changing the date or time
> **Then** the Dose is logged for 09:41 today, even if they save at 09:44: the default is the time the form was opened. Before saving they can instead pick any earlier date and time, to the minute, with no earliest limit, and the Dose is logged for that moment. Every Dose time is kept to the minute, without seconds. A local time that happens twice when the clocks go back is taken as its first occurrence, and a local time skipped when the clocks go forward is moved one hour later (03:30 becomes 04:30), as the phone itself does
>
> — `spec.md §5, AC-02, verbatim` · full text: [spec.md](../spec.md)

### AC-02b (US-01) — happy path (two Doses in the same minute)

> **Given** the Medicine taker has already logged a 250 mg Dose of "Ibuprofen" at 08:00 today
> **When** they log another 250 mg Dose of "Ibuprofen" for 08:00 today
> **Then** the app saves it without a warning, and the Dose history of "Ibuprofen" shows two separate 250 mg Doses at 08:00, the one logged last listed first
>
> — `spec.md §5, AC-02b, verbatim` · full text: [spec.md](../spec.md)

### AC-03 (US-01) — error

> **Given** the Medicine taker is logging a Dose
> **When** they choose no Medicine, or enter an amount that is empty, zero, negative or not a number, and try to save
> **Then** the Dose is not saved, the app explains that a Medicine must be chosen and that the amount must be a positive number of mg (a decimal such as 0.5 or 0,5 is accepted, with either "." or "," as the separator and any number of decimal places; there is no upper limit, so 2500 is accepted), and what they typed stays in the form
>
> — `spec.md §5, AC-03, verbatim` · full text: [spec.md](../spec.md)

### AC-04 (US-01) — domain invariant

> **Given** the current time is 10:00 today
> **When** the Medicine taker tries to log a Dose for 18:00 today, or for any later date
> **Then** the Dose is not saved, the app explains that a Dose can only be logged for a time that has already passed, and what they typed stays in the form
>
> — `spec.md §5, AC-04, verbatim` · full text: [spec.md](../spec.md)

### AC-05 (US-01) — cross-context

> **Given** the Medicine taker has not registered any Medicine
> **When** they try to log a Dose
> **Then** the app does not offer an empty Dose form. It tells them to register a Medicine first and lets them go straight to adding one. Once it is saved they return to the Dose form with that Medicine already chosen. The Dose form also opens with the Medicine already chosen when it is opened from that Medicine's Dose history, or when only one Medicine is registered
>
> — `spec.md §5, AC-05, verbatim` · full text: [spec.md](../spec.md)

### AC-16 (US-01, US-03) — happy path (leaving without saving)

> **Given** the Medicine taker has started logging a Dose, or changing the 08:00 Dose of "Ibuprofen"
> **When** they leave the form without saving
> **Then** the app does not ask "discard changes?" first (as in the Medicines register), no Dose is added, and the 08:00 Dose keeps its previous amount and time
>
> — `spec.md §5, AC-16, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write `dose_form_screen_test.dart` with a `FixedClock` and overrides: opens at the clock minute; one Medicine → chosen; from history → chosen; two Medicines from SCR-01 → none chosen; empty amount + no Medicine → both explanations, input kept; future time → its explanation; `0,5` saves; save pops back to the history with "Dose saved"; back adds nothing and shows no prompt
- [ ] Build log mode — `lib/features/doses/presentation/dose_form_screen.dart`
- [ ] Add the route — `doses_routes.dart`; wire "Log a Dose" / "Log the first Dose" on SCR-03 — `dose_history_screen.dart`
- [ ] Add the always-visible "Log a Dose" action on SCR-01 — `lib/features/medicines/presentation/medicines_list_screen.dart` (by `AppPaths`, no `doses` import)

## Edge cases

| Case | Behaviour |
|---|---|
| No Medicine chosen, empty amount | both explanations at once; input kept |
| Time later than now (18:00 at 10:00) | "A Dose can only be logged for a time that has already passed"; input kept |
| Form opened 09:41, saved 09:44 without changing the time | logged for 09:41 |
| Second Dose in the same minute | saved without warning, listed first |
| Back or cancel with typed input | nothing saved, no "discard changes?" prompt |
| Unexpected save error | generic "couldn't save" message, input kept |

## Definition of Done

- [ ] `flutter test test/features/doses/presentation/dose_form_screen_test.dart` passes
- [ ] the medicines feature still does not import doses
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed
