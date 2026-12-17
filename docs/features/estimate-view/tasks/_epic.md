# Epic — estimate-view

> **Spec:** [spec.md](../spec.md) · **Design:** [sad.md](../sad.md) · **UX flows:** [ux-flows.md](../ux-flows.md) · **Screens:** [screens.md](../screens.md) · **Data model:** [data-model.md](../data-model.md) (no schema change) · **API:** none (offline app, no external interface) · **ADRs:** [adr/](../adr/)

## Goal

Roadmap step 4, the last one. For any Chosen moment the Medicine taker sees an estimated Remaining amount in mg for each registered Medicine in one place. Every value can be checked and is always current, and the approximation notice is always visible next to the amounts (spec §2).

## Scope

- **In:** `lib/features/estimate/` (domain, presentation); the changes to shipped step-2/3 code in sad §5 (`HalfLife.hours`, `DoseRepository.watchAll()`, the SCR-01 action, `AppPaths`, `lib/app.dart`); the shared date-and-time formatter in `lib/core/time/`; a seeded profile-mode entry point in `tool/`.
- **Also in, not listed in sad §5:** one argument on the shipped `medicinesProvider` that turns off Riverpod's automatic retry (T6, see Findings).
- **Out:** a curve, chart or table over time; dosing advice; planned Doses; changing records from the estimate; amounts on the Medicines list (spec §3). No schema change, so there is no `migration` task.

## Task map

Waves (from the DAG): 1 = T1, T2, T3, T5 · 2 = T4 · 3 = T6 · 4 = T7 · 5 = T8, T9, T10, T12 · 6 = T11, T14 · 7 = T13 · 8 = T15. T1, T2, T3 and T5 can start in parallel. T7 to T11 all edit `estimate_screen.dart`, so `implement` serializes them.

```mermaid
flowchart LR
    T1["T1 HalfLife.hours"]
    T2["T2 date-time format"]
    T3["T3 watchAll Doses"]
    T4["T4 calculation"]
    T5["T5 amount text"]
    T6["T6 providers"]
    T7["T7 SCR-07 core"]
    T8["T8 first-frame freshness"]
    T9["T9 SCR-08 picker"]
    T10["T10 empty states"]
    T11["T11 wide layout + notice"]
    T12["T12 SCR-01 action"]
    T13["T13 e2e tests"]
    T14["T14 perf entry point"]
    T15["T15 docs + release checks"]
    T1 --> T4
    T3 --> T6
    T4 --> T6
    T2 --> T7
    T5 --> T7
    T6 --> T7
    T7 --> T8
    T7 --> T9
    T7 --> T10
    T9 --> T11
    T10 --> T11
    T7 --> T12
    T8 --> T13
    T11 --> T13
    T12 --> T13
    T9 --> T14
    T12 --> T14
    T13 --> T15
    T14 --> T15
```

## Tasks

See [tracker.md](./tracker.md) for status. Machine contract: [tasks.json](../tasks.json).

| # | Task | Layer | Blocked by | DoD (short) |
|---|---|---|---|---|
| [T1](./t1-half-life-hours.md) | Replace HalfLife.elapsed with a double-precision hours getter | domain | — | `half_life_test.dart` passes with the extreme values; no `elapsed` left |
| [T2](./t2-shared-date-time-format.md) | Move the local date-and-time formatter from doses to lib/core/time/ | ui | — | `local_date_time_format_test.dart` passes; the doses tests stay green |
| [T3](./t3-watch-all-doses.md) | Add DoseRepository.watchAll, one watched stream of every Dose | infra | — | repository test: re-emits after insert, correction, deletion and cascade |
| [T4](./t4-remaining-amount-calculation.md) | Calculate the estimate: Chosen moment, rows and the half-life sum in pure Dart | domain | T1 | one unit test per hand-calculated reference case passes |
| [T5](./t5-remaining-amount-text.md) | Format a Remaining amount with the rounding, "less than" and "more than" rules | ui | — | the amount-text test passes for every rule and boundary |
| [T6](./t6-estimate-providers.md) | Wire the estimate providers: all Doses, the current minute, the Chosen moment and one combined result | wiring | T3, T4 | provider tests pass for the tick, resume, pick, failure and retry |
| [T7](./t7-estimate-screen.md) | Build the SCR-07 estimate view with its rows, notice, loading and error states, and its route | ui | T2, T5, T6 | SCR-07 widget tests pass for default, loading and error |
| [T8](./t8-first-frame-freshness.md) | Keep the estimate current while another screen covers it, so the first frame back is right | ui | T7 | first frame after popping back shows the new records |
| [T9](./t9-moment-picker.md) | Add the SCR-08 moment picker and the picked and future states of SCR-07 | ui | T7 | picker and picked/future widget tests pass, also under TZ=Europe/Kyiv |
| [T10](./t10-empty-states.md) | Add the no-Medicine and no-Dose states of SCR-07 with their shortcuts | ui | T7 | both empty states and their round trips pass |
| [T11](./t11-wide-layout-and-notice.md) | Add the two-pane wide layout and test the notice in every state that shows an amount | ui | T9, T10 | the notice is in view in 4 states × 2 sizes |
| [T12](./t12-open-from-medicines-list.md) | Offer the estimate on the Medicines list once a Medicine is registered | ui | T7 | the action shows only with ≥ 1 Medicine and opens `/estimate` |
| [T13](./t13-end-to-end-tests.md) | Add end-to-end tests of the estimate flows through the real app | tests | T8, T11, T12 | `estimate_flow_test.dart` and the no-network guards pass |
| [T14](./t14-performance-entry-point.md) | Add a profile-mode entry point seeded with 20 Medicines and 10,000 Doses | tests | T9, T12 | the seed test passes; the entry point starts on a phone |
| [T15](./t15-docs-and-release-checks.md) | Write the estimate release checks and update the docs the slice changes | docs | T13, T14 | release checks exist, Q-1 is marked resolved, every link resolves |

## Pull requests

`.size` is S, and sad §2 asks to re-classify above 5 pull requests. Each task is one commit, and the 15 tasks group into 5 pull requests at most: T1–T5 (foundations) · T6–T8 (providers and SCR-07) · T9–T11 (picker, empty states, wide layout) · T12–T13 (way in, end-to-end tests) · T14–T15 (performance entry point, docs). The dose-log slice shipped the same way as a single pull request.

## Findings

Two throwaway tests during this breakdown (2026-12-17, the repo's pinned versions, not kept) settled points the design had left open or had not covered:

1. **The first frame back is stale without extra code.** This confirms the risk in sad §6 «Notes from `sequences`». `ref.listenManual` in the screen's `initState` fixes it. Task T8.
2. **Riverpod hides a database error behind its automatic retry.** A failed read stays "loading" for more than 10 seconds, so the sad §8 rule "error first" is not enough for AC-06. Turning the retry off on the two record streams fixes it. Task T6. The shipped `doseHistoryProvider` (SCR-03) has the same delay, which is outside this slice.

## Risks / Hard rules

- `domain/` is pure Dart: no Flutter, drift or Riverpod imports (`CLAUDE.md`).
- Dependencies are one-way: `estimate` → `medicines`, `doses`, through their domain, providers and `formatHalfLife` only. Neither imports `estimate` (sad §8).
- On an error no amount is shown, not even an earlier one (AC-06). The notice is in view whenever an amount is (AC-15).
- Nothing is stored or sent, no package or permission is added, and no name, amount or moment is logged (sad §2, §8, AC-16).
- The performance entry point never opens the owner's real database (T14).
- Measured by hand on the reference phone before release: ≤ 200 ms to open and to pick with 20 Medicines and 10,000 Doses, and airplane mode (T15's `release-checks.md`).
- There is no CI, so run the `CLAUDE.md` local checks before every commit.
