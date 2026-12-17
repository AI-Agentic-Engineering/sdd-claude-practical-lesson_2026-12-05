---
id: T13
title: "Add end-to-end tests of the estimate flows through the real app"
layer: "tests"
deps: ["T8", "T11", "T12"]
blocks: ["T15"]
acs: ["AC-01", "AC-04", "AC-10", "AC-12", "AC-14", "AC-16"]
files_hint: ["test/features/estimate/estimate_flow_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T13 — Add end-to-end tests of the estimate flows through the real app

## Place in the sequence

- **Blocked by:** T8 — Keep the estimate current while another screen covers it, so the first frame back is right, T11 — Add the two-pane wide layout and test the notice in every state that shows an amount, T12 — Offer the estimate on the Medicines list once a Medicine is registered · **Blocks:** T15 — Write the estimate release checks and update the docs the slice changes · **Wave:** 7 (after its last dependency).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** my estimates to be calculated on my phone and never sent anywhere
> **So that** nobody else learns which medicines I take or how much is in my body
>
> — `spec.md §4, US-06, verbatim` · full text: [spec.md](../spec.md)

This task proves the whole slice from the Medicines list to the amounts, and that it still sends nothing anywhere.

## Inlined context

> the app has no account, no sign-in, no network endpoint, no share or export, and logs no names, amounts or moments
>
> — `sad.md §6, Cross-cutting, abridged` · full text: [sad.md](../sad.md)

> The privacy property (AC-16) stays covered by the step 2–3 no-network guard tests, and `review` confirms that the slice adds no network package (spec §6.1).
>
> — `sad.md §10, QG-3, abridged` · full text: [sad.md](../sad.md)

Precedent: `test/features/doses/doses_flow_test.dart` (the real `App`, an in-memory drift database, `tearDownApp`, `pickTime`). Use the `MovableClock` from T6. The AC-16 guards are `test/core/platform/no_network_packages_test.dart` and `android_manifest_test.dart`; they must pass unchanged.

> **Hard rule:** The slice adds no package, permission or logging of names, amounts or times.
>
> — `sad.md §2, Regulatory / external, abridged` · full text: [sad.md](../sad.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [screens.md](../screens.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-01 (US-01) — happy path (one Dose)

> **Given** "Ibuprofen" has a Half-life of 4 hours and a single 100 mg Dose logged at 08:00 today, and "Paracetamol" is registered with no Doses
> **When** the Medicine taker opens the estimate from the Medicines list at 16:00 today
> **Then** the Chosen moment is shown as now (today, 16:00). "Ibuprofen" shows 25 mg, its Half-life of 4 hours and 1 Dose counted. "Paracetamol" shows 0 mg and 0 Doses counted. Every registered Medicine has exactly one row, in the same order as the Medicines list (by name, ignoring letter case)
>
> — `spec.md §5, AC-01, verbatim` · full text: [spec.md](../spec.md)

### AC-04 (US-01) — happy path ("now" follows the clock)

> **Given** the Medicine taker opened the estimate at 09:00 and has not picked another moment
> **When** they log a 100 mg Dose of "Ibuprofen" for 09:05 and come back to the estimate at 09:06, or they keep the estimate open until 10:00
> **Then** the estimate is for the current minute: the 09:05 Dose is counted as soon as they come back, and at 10:00 the amounts are those for 10:00. While "now" is selected, the moment shown and used is never more than one minute behind the phone's clock
>
> — `spec.md §5, AC-04, verbatim` · full text: [spec.md](../spec.md)

### AC-10 (US-03) — happy path (checking a value)

> **Given** "Ibuprofen" has a Half-life of 4 hours and "Amiodarone" a Half-life of 58 days, both with Doses
> **When** the Medicine taker looks at their rows and then taps "Ibuprofen"
> **Then** each row shows its Half-life as it was entered in the Medicines register ("4 hours", "58 days") and the number of Doses counted. The tap opens the Dose history of "Ibuprofen". Coming back shows the estimate for the same Chosen moment: a picked moment is kept, and "now" is still now. A picked moment is also kept when they go from an empty state to the Medicine or Dose form and come back, and while the app is in the background. It goes back to now when they leave the estimate for the Medicines list or the app is started afresh
>
> — `spec.md §5, AC-10, verbatim` · full text: [spec.md](../spec.md)

### AC-12 (US-04) — cross-context (a Dose is corrected or deleted)

> **Given** "Ibuprofen" has a Half-life of 4 hours, a Dose mistyped as 2500 mg at 08:00 today and a 100 mg Dose at 12:00 today, and at 16:00 the estimate shows 675 mg with 2 Doses counted
> **When** the Medicine taker corrects the mistyped Dose to 100 mg in the Dose log and comes back, and then deletes the 12:00 Dose and comes back again
> **Then** after the correction "Ibuprofen" shows 75 mg with 2 Doses counted, and after the deletion 25 mg with 1 Dose counted, without restarting the app
>
> — `spec.md §5, AC-12, verbatim` · full text: [spec.md](../spec.md)

### AC-14 (US-04) — cross-context (a Medicine is deleted with its Doses)

> **Given** the estimate shows "Ibuprofen" and "Paracetamol", each with Doses
> **When** the Medicine taker deletes "Ibuprofen" together with its Doses (after the Dose log's warning) and comes back to the estimate
> **Then** "Ibuprofen" no longer has a row and the amount of "Paracetamol" is unchanged. If they later register a new Medicine named "Ibuprofen", its row shows 0 mg with 0 Doses counted
>
> — `spec.md §5, AC-14, verbatim` · full text: [spec.md](../spec.md)

### AC-16 (US-06) — authorization

> **Given** the Medicine taker has Medicines and Doses on their phone
> **When** anyone tries to reach their estimates from outside the phone (another device, a computer, a web page)
> **Then** nothing is available to them: there is no account to sign in to, and the app never sends Medicines, Doses or estimates anywhere
>
> — `spec.md §5, AC-16, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] One test per flow, through taps only: open at now with the AC-01 values; log a Dose and come back a minute later (AC-04); pick, visit the Dose history, come back, then leave and reopen (AC-10); correct then delete a Dose (AC-12); delete a Medicine and register its name again (AC-14) — `estimate_flow_test.dart`
- [ ] Assert that the Medicines and Doses tables are unchanged after looking at and picking moments (nothing is stored)
- [ ] Check that `pubspec.yaml` and the Android manifests have no change in this branch

## Edge cases

| Case | Behaviour |
|---|---|
| the app goes to the background and resumes with a picked moment | the same picked moment |
| the app starts afresh | the estimate opens at now |
| a bug appears in an earlier task's file | fix it there with its own unit or widget test, then re-run this file |

## Definition of Done

- [ ] `flutter test test/features/estimate/estimate_flow_test.dart test/core/platform/` passes, one test per listed AC
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
