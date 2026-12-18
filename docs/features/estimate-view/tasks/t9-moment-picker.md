---
id: T9
title: "Add the SCR-08 moment picker and the picked and future states of SCR-07"
layer: "ui"
deps: ["T7"]
blocks: ["T11", "T14"]
acs: ["AC-07", "AC-08", "AC-09", "AC-10"]
files_hint: ["lib/features/estimate/presentation/moment_picker.dart", "lib/features/estimate/presentation/estimate_screen.dart", "test/features/estimate/presentation/moment_picker_test.dart", "test/features/estimate/presentation/estimate_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T9 — Add the SCR-08 moment picker and the picked and future states of SCR-07

## Place in the sequence

- **Blocked by:** T7 — Build the SCR-07 estimate view with its rows, notice, loading and error states, and its route · **Blocks:** T11 — Add the two-pane wide layout and test the notice in every state that shows an amount, T14 — Add a profile-mode entry point seeded with 20 Medicines and 10,000 Doses · **Wave:** 5 (after its last dependency).
- **Lane:** shares `lib/features/estimate/presentation/estimate_screen.dart` (+1 more) with T7; `lib/features/estimate/presentation/estimate_screen.dart` with T8; `lib/features/estimate/presentation/estimate_screen.dart` (+1 more) with T10; `lib/features/estimate/presentation/estimate_screen.dart` with T11 — serialized.

## Why (user story)

> **As a** Medicine taker
> **I want** to pick a date, and optionally a time, in the past or the future
> **So that** I can see how much was left at a past moment or will be left later
>
> — `spec.md §4, US-02, verbatim` · full text: [spec.md](../spec.md)

This task lets the Medicine taker choose the moment and return to now with one tap.

## Inlined context

> Two standard Material dialogs over SCR-07, one after the other. OK on the date always opens the time picker, which starts at the time of the moment shown before the pick. Keeping the time is therefore one OK (owner decision).
>
> — `screens.md §SCR-08, abridged` · full text: [screens.md](../screens.md)

> Cancel, back or a tap outside, on either dialog. SCR-07 is unchanged, even if a date had been chosen (flow US-02 `momUnchanged`)
>
> — `screens.md §SCR-08, States, abridged` · full text: [screens.md](../screens.md)

> **Start date:** limited to the allowed range before the picker opens. A moment picked at the edge of the range can fall on the day outside it after a time-zone change, and `showDatePicker` fails on a start date outside its range.
>
> — `screens.md §SCR-08, abridged` · full text: [screens.md](../screens.md)

**States built here:** SCR-08 default (date), time, validation (built in) and cancelled; SCR-07 picked moment and future moment.

> With a picked moment: title that date and minute, subtitle "Picked moment", and a "Back to now" button. […] "No future Doses are assumed. Only Doses already logged are counted." (AC-09) […] `ListTile` with leading `Icon(Icons.update)`
>
> — `screens.md §SCR-07, Parts of the screen, abridged` · full text: [screens.md](../screens.md)

> A moment is picked and is later than the current minute (AC-09). It becomes "picked moment" when the clock reaches the picked minute, with no tap
>
> — `screens.md §SCR-07, States, abridged` · full text: [screens.md](../screens.md)

> A picked moment is converted from the local date and time with the shipped `localMinuteToUtc`, using the dose-log rules: first occurrence of a repeated time, one hour later for a skipped time (AC-07).
>
> — `sad.md §8, «Time», abridged` · full text: [sad.md](../sad.md)

Shape: `Future<DateTime?> pickMoment(BuildContext context, DateTime shownUtc)` returns UTC, or `null` when cancelled; the screen then calls `pick` or does nothing. Check `context.mounted` between the two dialogs. The header watches `currentMinuteProvider` directly. `dose_form_screen.dart` is the precedent for both dialogs, and `doses_flow_test.dart` `pickTime` for driving the time picker in a test.

> **Hard rule:** Nothing is stored and nothing is sent. There is no share or export action on SCR-07. Medicine names, amounts and moments are never written to logs (`debugPrint` / `print`)
>
> — `sad.md §8, «Privacy and transmission», verbatim` · full text: [sad.md](../sad.md)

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

### AC-08 (US-02) — domain invariant (only Doses at or before the moment count)

> **Given** "Ibuprofen" has Doses logged at 08:00 and 20:00 on 1 March, and no other Doses
> **When** the Medicine taker picks 12:00 on 1 March, or any moment before 08:00 on 1 March
> **Then** at 12:00 only the 08:00 Dose is counted (1 Dose counted). A Dose taken exactly at the Chosen moment counts in full. Before 08:00 the Remaining amount is shown as 0 mg with 0 Doses counted
>
> — `spec.md §5, AC-08, verbatim` · full text: [spec.md](../spec.md)

### AC-09 (US-02) — happy path (future moment)

> **Given** "Ibuprofen" has a Half-life of 4 hours and a single 100 mg Dose logged at 08:00 today, and it is now 10:00
> **When** the Medicine taker picks 16:00 today
> **Then** "Ibuprofen" shows 25 mg, and the app states that no future Doses are assumed: only Doses already logged are counted. This statement is shown for as long as the Chosen moment is later than the phone's clock, and disappears once it no longer is
>
> — `spec.md §5, AC-09, verbatim` · full text: [spec.md](../spec.md)

### AC-10 (US-03) — happy path (checking a value)

> **Given** "Ibuprofen" has a Half-life of 4 hours and "Amiodarone" a Half-life of 58 days, both with Doses
> **When** the Medicine taker looks at their rows and then taps "Ibuprofen"
> **Then** each row shows its Half-life as it was entered in the Medicines register ("4 hours", "58 days") and the number of Doses counted. The tap opens the Dose history of "Ibuprofen". Coming back shows the estimate for the same Chosen moment: a picked moment is kept, and "now" is still now. A picked moment is also kept when they go from an empty state to the Medicine or Dose form and come back, and while the app is in the background. It goes back to now when they leave the estimate for the Medicines list or the app is started afresh
>
> — `spec.md §5, AC-10, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write the picker tests, then the picked and future tests with a movable clock — `moment_picker_test.dart`, `estimate_screen_test.dart`
- [ ] Build `pickMoment` with the range 1 January 1900 to 31 December 2100 and the limited start date — `moment_picker.dart`
- [ ] Make the header open it, and add "Back to now" and the future statement, both fixed above the list — `estimate_screen.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| only the date is changed at 10:30 | 10:30 on the new date |
| nothing is changed, OK twice | the moment is picked and stays fixed |
| Cancel on the date or on the time | nothing changes |
| 29 March 2026 03:30 in Kyiv (skipped) | 04:30; 25 October 2026 03:30 (repeated) is its first occurrence. These tests skip themselves in other host zones |
| the clock reaches a picked future moment | the statement disappears and the amounts stay |
| a moment before every Dose | 0 mg, 0 Doses counted, and no no-Dose prompt |

## Definition of Done

- [ ] `flutter test test/features/estimate/presentation/` passes, and `TZ=Europe/Kyiv flutter test test/features/estimate/presentation/moment_picker_test.dart` passes with the clock-change cases not skipped
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
