---
id: T2
title: "Move the local date-and-time formatter from doses to lib/core/time/"
layer: "ui"
deps: []
blocks: ["T7"]
acs: ["AC-07"]
files_hint: ["lib/core/time/local_date_time_format.dart", "lib/features/doses/presentation/dose_format.dart", "lib/features/doses/presentation/dose_history_screen.dart", "lib/features/doses/presentation/dose_form_screen.dart", "test/core/time/local_date_time_format_test.dart", "test/features/doses/presentation/dose_format_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T2 — Move the local date-and-time formatter from doses to lib/core/time/

## Place in the sequence

- **Blocked by:** nothing · **Blocks:** T7 — Build the SCR-07 estimate view with its rows, notice, loading and error states, and its route · **Wave:** 1 (no dependencies).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to pick a date, and optionally a time, in the past or the future
> **So that** I can see how much was left at a past moment or will be left later
>
> — `spec.md §4, US-02, verbatim` · full text: [spec.md](../spec.md)

This task lets the estimate show the Chosen moment exactly as the Dose history shows a Dose time, from one shared helper. It changes no behaviour.

## Inlined context

> The header must show a date and time as `formatDoseTime` does, but that helper is in `doses/presentation`, and sad §8 allows `estimate` to import only `formatHalfLife` as a display helper. `tasks` should plan the shared home for it (for example `lib/core/time/`) rather than a copy.
>
> — `screens.md §Notes for tasks, verbatim` · full text: [screens.md](../screens.md)

> The Chosen moment is shown in the phone's current local time, using Flutter's `MaterialLocalizations`
>
> — `sad.md §8, «Display formatting», abridged` · full text: [sad.md](../sad.md)

In the code: `formatDoseTime(BuildContext, DateTime utc)` is in `dose_format.dart` and is called in `dose_history_screen.dart` (once) and `dose_form_screen.dart` (twice). `local_minute.dart` is documented as pure Dart, so the new helper, which needs a `BuildContext`, goes in its own file.

> **Hard rule:** `estimate` may import `medicines/domain`, `doses/domain`, their Riverpod providers and the pure `formatHalfLife` helper, never their widgets. `medicines` and `doses` never import `estimate`. SCR-01 opens SCR-07 by `AppPaths.estimate` only
>
> — `sad.md §8, «Cross-feature dependencies», verbatim` · full text: [sad.md](../sad.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [screens.md](../screens.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-07 (US-02) — happy path (choosing the moment)

> **Given** the Medicine taker opened the estimate at 10:30 on 14 March
> **When** they pick 1 March without changing the time
> **Then** the Chosen moment becomes 10:30 on 1 March and every amount is shown for that moment. They can also set the time to the minute. Any date from 1 January 1900 to 31 December 2100 can be picked, in the past or the future. Confirming a pick always fixes the moment, even if it is today and the current minute, and a time left unchanged is the time of the Chosen moment shown just before the pick. A picked moment stays fixed (it does not follow the clock) and is shown above the amounts, and one tap brings the estimate back to now. A local time that happens twice when the clocks go back is taken as its first occurrence, and a local time skipped when the clocks go forward is moved one hour later, as for Doses (dose-log AC-02). If the phone's time zone changes while a picked moment is selected, it stays the same real moment: the local time shown for it changes, and the amounts do not
>
> — `spec.md §5, AC-07, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Move the existing `formatDoseTime` widget test to `local_date_time_format_test.dart` under the new name — `test/core/time/`
- [ ] Create `formatLocalDateTime(BuildContext context, DateTime utc)` with the body of `formatDoseTime` — `lib/core/time/local_date_time_format.dart`
- [ ] Remove `formatDoseTime` from `dose_format.dart` (keep `formatDoseAmount`) and switch its three call sites — `lib/features/doses/presentation/`

## Edge cases

| Case | Behaviour |
|---|---|
| 24-hour phone setting | the time follows `MediaQuery.alwaysUse24HourFormatOf`, as before |
| a UTC instant and another phone time zone | shown in the phone's current zone, same instant |

## Definition of Done

- [ ] `flutter test test/core/time/ test/features/doses/` passes, including the moved formatter test ("Mar 2, 2026 · 8:00 AM")
- [ ] `grep -rn "formatDoseTime" lib test` finds nothing
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
