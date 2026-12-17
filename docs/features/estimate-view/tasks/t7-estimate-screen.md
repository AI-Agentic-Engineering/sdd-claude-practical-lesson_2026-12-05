---
id: T7
title: "Build the SCR-07 estimate view with its rows, notice, loading and error states, and its route"
layer: "ui"
deps: ["T2", "T5", "T6"]
blocks: ["T8", "T9", "T10", "T12"]
acs: ["AC-01", "AC-03", "AC-06", "AC-10", "AC-15"]
files_hint: ["lib/core/routing/app_paths.dart", "lib/app.dart", "lib/features/estimate/presentation/estimate_routes.dart", "lib/features/estimate/presentation/estimate_screen.dart", "lib/features/estimate/presentation/approximation_notice.dart", "test/features/estimate/presentation/estimate_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-17; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T7 — Build the SCR-07 estimate view with its rows, notice, loading and error states, and its route

## Place in the sequence

- **Blocked by:** T2 — Move the local date-and-time formatter from doses to lib/core/time/, T5 — Format a Remaining amount with the rounding, "less than" and "more than" rules, T6 — Wire the estimate providers: all Doses, the current minute, the Chosen moment and one combined result · **Blocks:** T8 — Keep the estimate current while another screen covers it, so the first frame back is right, T9 — Add the SCR-08 moment picker and the picked and future states of SCR-07, T10 — Add the no-Medicine and no-Dose states of SCR-07 with their shortcuts, T12 — Offer the estimate on the Medicines list once a Medicine is registered · **Wave:** 4 (after its last dependency).
- **Lane:** shares `lib/features/estimate/presentation/estimate_screen.dart` with T8; `lib/features/estimate/presentation/estimate_screen.dart` (+1 more) with T9; `lib/features/estimate/presentation/estimate_screen.dart` (+1 more) with T10; `lib/features/estimate/presentation/estimate_screen.dart` with T11 — serialized.

## Why (user story)

> **As a** Medicine taker
> **I want** to open the estimate and see right away the Remaining amount of each Medicine at the current moment
> **So that** I know roughly how much of each medicine is in my body right now
>
> — `spec.md §4, US-01, verbatim` · full text: [spec.md](../spec.md)

This task puts the amounts on the screen: one row per Medicine, at now, with the notice always in view.

## Inlined context

> With now selected: title "Now", subtitle the current date and minute.
>
> — `screens.md §SCR-07, Parts of the screen, abridged` · full text: [screens.md](../screens.md)

> Title: the Medicine's name as plain text. Below it the amount in larger text, then "Half-life 4 hours · 1 Dose counted" ("0 Doses counted", "2 Doses counted"). A tap opens SCR-03 for that Medicine (AC-10) […] `ListTile` with trailing `Icon(Icons.chevron_right)`
>
> — `screens.md §SCR-07, Parts of the screen, abridged` · full text: [screens.md](../screens.md)

> "These amounts are approximations from a simple half-life model, not measured values and not medical advice." There is no close control (AC-15)
>
> — `screens.md §SCR-07, Parts of the screen, abridged` · full text: [screens.md](../screens.md)

> It is a small `Material` + `ListTile` (leading `Icon(Icons.info_outline)`, `surfaceContainer` colour) in `estimate/presentation`
>
> — `screens.md §New components, ApproximationNotice, abridged` · full text: [screens.md](../screens.md)

**States built here (SCR-07):** loading, default (amounts, now) and error, in the narrow layout. The picked and future states are T9, no-Dose and no-Medicine T10, the wide layout T11.

> The first read of the Medicines and Doses, or the read after "Try again". No moment, rows or notice. […] No moment, rows or notice, and never an earlier amount. "Try again" re-reads both […] `Text` ("Couldn't load your records."), `FilledButton` "Try again"
>
> — `screens.md §SCR-07, States, abridged` · full text: [screens.md](../screens.md)

> **The notice sits in the `Scaffold.bottomNavigationBar` slot at every width**, across the full width and inside the safe area. […] The amount is below the name, not in the `ListTile` trailing slot.
>
> — `screens.md §SCR-07, Layout rules, abridged` · full text: [screens.md](../screens.md)

> **Hard rule:** SCR-07 switches on its subtype **error first** and never reads `.value` / `valueOrNull`
>
> — `sad.md §8, «State and errors», abridged` · full text: [sad.md](../sad.md)

Reuse: `formatLocalDateTime` (T2), `formatRemainingAmount` (T5), the shipped `formatHalfLife`, and `medicines_list_screen.dart` as the list precedent. App-bar title: "Remaining amounts". The header has `Icon(Icons.edit_calendar)` and no tap action until T9.

> **Hard rule:** `estimate` may import `medicines/domain`, `doses/domain`, their Riverpod providers and the pure `formatHalfLife` helper, never their widgets. `medicines` and `doses` never import `estimate`. SCR-01 opens SCR-07 by `AppPaths.estimate` only
>
> — `sad.md §8, «Cross-feature dependencies», verbatim` · full text: [sad.md](../sad.md)

> **Hard rule:** Nothing is stored and nothing is sent. There is no share or export action on SCR-07. Medicine names, amounts and moments are never written to logs (`debugPrint` / `print`)
>
> — `sad.md §8, «Privacy and transmission», verbatim` · full text: [sad.md](../sad.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [screens.md](../screens.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface. New route: `/estimate` (`AppPaths.estimate`), exported as `estimateRoutes` and pushed over SCR-01.

## Acceptance criteria

### AC-01 (US-01) — happy path (one Dose)

> **Given** "Ibuprofen" has a Half-life of 4 hours and a single 100 mg Dose logged at 08:00 today, and "Paracetamol" is registered with no Doses
> **When** the Medicine taker opens the estimate from the Medicines list at 16:00 today
> **Then** the Chosen moment is shown as now (today, 16:00). "Ibuprofen" shows 25 mg, its Half-life of 4 hours and 1 Dose counted. "Paracetamol" shows 0 mg and 0 Doses counted. Every registered Medicine has exactly one row, in the same order as the Medicines list (by name, ignoring letter case)
>
> — `spec.md §5, AC-01, verbatim` · full text: [spec.md](../spec.md)

### AC-03 (US-01) — happy path (how amounts are shown)

> **Given** at the Chosen moment the Medicine taker's Medicines have exact Remaining amounts of 12.5 mg, 0.374 mg and 0.004 mg, one more has Doses counted that have all but disappeared, and one has no Dose counted
> **When** they look at the estimate
> **Then** amounts are rounded to two decimals and shown without trailing zeros: "12.5 mg" and "0.37 mg". An amount above zero but under 0.01 mg is shown as "less than 0.01 mg", and so is the amount of any Medicine with at least one Dose counted, however little of it is left. "0 mg" is shown only for a Medicine with no Dose counted at the Chosen moment. An amount above 1,000,000 mg is shown as "more than 1,000,000 mg" (AC-11)
>
> — `spec.md §5, AC-03, verbatim` · full text: [spec.md](../spec.md)

### AC-06 (US-01) — error (records cannot be read)

> **Given** the app cannot read the Medicine taker's Medicines or Doses, for example because the phone's storage fails
> **When** they open the estimate, or the records stop loading while the estimate is shown
> **Then** the app shows no Remaining amounts at all, neither partial amounts, nor zeros, nor amounts it showed earlier. It says it couldn't load their records and lets them try again. This holds even if the records of only one Medicine cannot be read
>
> — `spec.md §5, AC-06, verbatim` · full text: [spec.md](../spec.md)

### AC-10 (US-03) — happy path (checking a value)

> **Given** "Ibuprofen" has a Half-life of 4 hours and "Amiodarone" a Half-life of 58 days, both with Doses
> **When** the Medicine taker looks at their rows and then taps "Ibuprofen"
> **Then** each row shows its Half-life as it was entered in the Medicines register ("4 hours", "58 days") and the number of Doses counted. The tap opens the Dose history of "Ibuprofen". Coming back shows the estimate for the same Chosen moment: a picked moment is kept, and "now" is still now. A picked moment is also kept when they go from an empty state to the Medicine or Dose form and come back, and while the app is in the background. It goes back to now when they leave the estimate for the Medicines list or the app is started afresh
>
> — `spec.md §5, AC-10, verbatim` · full text: [spec.md](../spec.md)

### AC-15 (US-05) — happy path (the approximation notice)

> **Given** the estimate shows at least one Remaining amount
> **When** the Medicine taker looks at it, including while scrolling a list of 20 Medicines
> **Then** a notice stays visible on screen the whole time, saying that the amounts are approximations from a simple half-life model, not measured values and not medical advice. The notice cannot be dismissed or hidden
>
> — `spec.md §5, AC-15, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write the widget tests with `FakeMedicineRepository`, `FakeDoseRepository` and a fixed clock — `estimate_screen_test.dart`
- [ ] Add `AppPaths.estimate = '/estimate'`, `estimateRoutes`, and assemble them — `app_paths.dart`, `estimate_routes.dart`, `lib/app.dart`
- [ ] Build `ApproximationNotice` — `approximation_notice.dart`
- [ ] Build the screen and its three states; "Try again" invalidates `medicinesProvider` and `allDosesProvider` — `estimate_screen.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| the records fail after amounts were shown | only the message and "Try again": no amount, row, moment or notice |
| only the Doses, or only the Medicines, fail | the same whole-screen error |
| "more than 1,000,000 mg" at text scale 2 | no layout exception |
| a name with markup or 100 characters | shown as plain text, with no overflow |
| 20 Medicines scrolled to the end | the notice is still visible and has no button |
| 1 Dose / 0 or 2 Doses | "1 Dose counted" / "0 Doses counted", "2 Doses counted" |

## Definition of Done

- [ ] `flutter test test/features/estimate/presentation/estimate_screen_test.dart` passes for the loading, default and error states, including amounts followed by a failure
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed, `flutter test` green
