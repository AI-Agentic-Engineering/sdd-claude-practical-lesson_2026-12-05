---
id: T6
title: "Wire the estimate providers: all Doses, the current minute, the Chosen moment and one combined result"
layer: "wiring"
deps: ["T3", "T4"]
blocks: ["T7"]
acs: ["AC-04", "AC-05b", "AC-06", "AC-07"]
files_hint: ["lib/features/estimate/presentation/estimate_providers.dart", "lib/features/medicines/presentation/medicine_providers.dart", "test/features/estimate/presentation/estimate_providers_test.dart", "test/core/time/movable_clock.dart", "test/features/doses/fake_dose_repository.dart", "test/features/medicines/fake_medicine_repository.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T6 — Wire the estimate providers: all Doses, the current minute, the Chosen moment and one combined result

## Place in the sequence

- **Blocked by:** T3 — Add DoseRepository.watchAll, one watched stream of every Dose, T4 — Calculate the estimate: Chosen moment, rows and the half-life sum in pure Dart · **Blocks:** T7 — Build the SCR-07 estimate view with its rows, notice, loading and error states, and its route · **Wave:** 3 (after its last dependency).
- **Lane:** shares `test/features/doses/fake_dose_repository.dart` with T3 — serialized.

## Why (user story)

> **As a** Medicine taker
> **I want** the Remaining amounts to reflect every Dose I log, correct or delete and every Medicine I rename, change or delete, without restarting anything
> **So that** a correction fixes my estimate at once
>
> — `spec.md §4, US-04, verbatim` · full text: [spec.md](../spec.md)

This task connects the records, the clock and the Chosen moment, so the result changes by itself whenever one of them does.

## Inlined context

> allDosesProvider (StreamProvider over watchAll), currentMinuteProvider […] (minute tick + resume), chosenMomentProvider (autoDispose Notifier), […] estimateProvider (combines all of them into one AsyncValue)
>
> — `sad.md §5, Internal decomposition, abridged` · full text: [sad.md](../sad.md)

> *Now* is `truncateToMinute(clock.now())`. The current minute is re-read at each minute boundary for as long as SCR-07 is on the stack, whether now or a picked moment is selected, by a timer scheduled from the clock reading, and again on app resume (timers may not run in the background), so it is never more than 60 s behind (AC-04).
>
> — `sad.md §8, «Time», abridged` · full text: [sad.md](../sad.md)

> could not load your records, with Try again, and no earlier amounts, zeros or partial rows […] the estimate for the same Chosen moment
>
> — `sad.md §6, Critical flow 8, abridged` · full text: [sad.md](../sad.md)

> "Try again" invalidates the two source streams.
>
> — `sad.md §8, «State and errors», abridged` · full text: [sad.md](../sad.md)

> **Finding from this breakdown:** Riverpod 3.3.2 retries a failed provider up to 10 times, with growing delays, when the error is an `Exception` (as a SQLite error is; an `Error` such as `StateError` is not retried). In a throwaway test the provider was still `AsyncLoading(hasError: true, retrying: true)`, with any earlier value kept, more than 10 s after the failure, so "error first" on the subtype alone would show a spinner instead of the AC-06 message. With `retry: (_, _) => null` it was `AsyncError` at once. After `ref.invalidate` the state is still an `AsyncError`, now with `isLoading: true`.
>
> — `tasks breakdown, probe of 2026-12-17, abridged` · background: `riverpod` 3.3.2 `element.dart` `triggerRetry`, `provider_container.dart` `defaultRetry`; the test was not kept

**So:** set `retry: (_, _) => null` on `allDosesProvider` and on the shipped `medicinesProvider` (one argument; it also makes SCR-01 show its own error at once). Build the combined value fresh, never from a previous one: if either source is an `AsyncError` that is not loading → a new `AsyncError`; else if either source is loading (this includes the state after "Try again") → `const AsyncLoading()`; else `AsyncData(calculateEstimate(...))`.

Shapes: `allDosesProvider` is an autoDispose `StreamProvider`; `currentMinuteProvider` an autoDispose `Notifier<DateTime>` with a `Timer` and an `AppLifecycleListener`, both released in `ref.onDispose`, and `updateShouldNotify` returning true so a resume also refreshes the local time shown after a time-zone change; `chosenMomentProvider` an autoDispose `Notifier<ChosenMoment>` with `pick(DateTime utc)` and `backToNow()`; `estimateProvider` an autoDispose `Provider<AsyncValue<Estimate>>`.

> **Hard rule:** Domain code never calls `DateTime.now()` — it reads `clockProvider`; tests use `FixedClock`.
>
> — `CLAUDE.md §IDs and time, abridged` · full text: [CLAUDE.md](../../../../CLAUDE.md)

> **Hard rule:** `estimate` may import `medicines/domain`, `doses/domain`, their Riverpod providers and the pure `formatHalfLife` helper, never their widgets. `medicines` and `doses` never import `estimate`. SCR-01 opens SCR-07 by `AppPaths.estimate` only
>
> — `sad.md §8, «Cross-feature dependencies», verbatim` · full text: [sad.md](../sad.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [screens.md](../screens.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-04 (US-01) — happy path ("now" follows the clock)

> **Given** the Medicine taker opened the estimate at 09:00 and has not picked another moment
> **When** they log a 100 mg Dose of "Ibuprofen" for 09:05 and come back to the estimate at 09:06, or they keep the estimate open until 10:00
> **Then** the estimate is for the current minute: the 09:05 Dose is counted as soon as they come back, and at 10:00 the amounts are those for 10:00. While "now" is selected, the moment shown and used is never more than one minute behind the phone's clock
>
> — `spec.md §5, AC-04, verbatim` · full text: [spec.md](../spec.md)

### AC-05b (US-01) — cross-context (no Dose logged yet)

> **Given** the Medicine taker has registered "Ibuprofen" and "Paracetamol" and has not logged any Dose
> **When** they open the estimate
> **Then** each Medicine shows 0 mg with 0 Doses counted, and the app tells them to log their first Dose and lets them go straight to the Dose form. This prompt depends only on whether any Dose has been logged for any Medicine, not on the Chosen moment: once one Medicine has a Dose, the prompt is gone, even at a moment before that Dose (AC-08) and even if other Medicines have no Dose
>
> — `spec.md §5, AC-05b, verbatim` · full text: [spec.md](../spec.md)

### AC-06 (US-01) — error (records cannot be read)

> **Given** the app cannot read the Medicine taker's Medicines or Doses, for example because the phone's storage fails
> **When** they open the estimate, or the records stop loading while the estimate is shown
> **Then** the app shows no Remaining amounts at all, neither partial amounts, nor zeros, nor amounts it showed earlier. It says it couldn't load their records and lets them try again. This holds even if the records of only one Medicine cannot be read
>
> — `spec.md §5, AC-06, verbatim` · full text: [spec.md](../spec.md)

### AC-07 (US-02) — happy path (choosing the moment)

> **Given** the Medicine taker opened the estimate at 10:30 on 14 March
> **When** they pick 1 March without changing the time
> **Then** the Chosen moment becomes 10:30 on 1 March and every amount is shown for that moment. They can also set the time to the minute. Any date from 1 January 1900 to 31 December 2100 can be picked, in the past or the future. Confirming a pick always fixes the moment, even if it is today and the current minute, and a time left unchanged is the time of the Chosen moment shown just before the pick. A picked moment stays fixed (it does not follow the clock) and is shown above the amounts, and one tap brings the estimate back to now. A local time that happens twice when the clocks go back is taken as its first occurrence, and a local time skipped when the clocks go forward is moved one hour later, as for Doses (dose-log AC-02). If the phone's time zone changes while a picked moment is selected, it stays the same real moment: the local time shown for it changes, and the amounts do not
>
> — `spec.md §5, AC-07, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Add a `MovableClock` test helper (as the private one in `doses_flow_test.dart`) and `failLists(Object error)` on both fakes, which makes open watch streams emit an error — `test/core/time/movable_clock.dart`, the two fake repositories
- [ ] Write the provider tests for every row of the edge-case table; run timer tests under `testWidgets` so `tester.pump(duration)` moves the timers, and move the clock with them — `estimate_providers_test.dart`
- [ ] Add the four providers — `estimate_providers.dart`
- [ ] Set `retry` on `medicinesProvider` — `medicine_providers.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| opened at 09:00:40, then 20 s pass | the minute becomes 09:01 |
| the timer fires slightly before the boundary | the minute is unchanged and a new timer is scheduled, with no busy loop |
| the app resumes after 10 minutes | the minute is current at once |
| picking the current minute | `Picked`, and it stays fixed when the minute changes |
| either source fails with an `Exception`, on opening or after data | `AsyncError` with `hasValue` false at once, with no retry delay (an `Error` in the test would hide the retry problem) |
| "Try again" after a failure | loading, then data for the same Chosen moment |
| nobody listens any more | the Chosen moment is `Now` again at the next opening |

## Definition of Done

- [ ] `flutter test test/features/estimate/presentation/estimate_providers_test.dart` passes with a test for each row of the edge-case table
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
