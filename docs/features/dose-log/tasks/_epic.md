# Epic — dose-log

> **Spec:** [spec.md](../spec.md) · **Design:** [sad.md](../sad.md) · **UX flows:** [ux-flows.md](../ux-flows.md) · **Data model:** [data-model.md](../data-model.md) · **API:** none (offline app, no interface between participants) · **ADRs:** [adr/](../adr/)

## Goal

Roadmap step 3. The Medicine taker logs every Dose quickly enough to record each one, keeps a correct Dose history per Medicine that they can fix in place, and deletes a Medicine together with its Doses only after a warning. Everything stays on the phone and survives restarts (spec §2).

## Scope

- **In:** `lib/features/doses/` (domain, data, presentation); the `doses` table (drift schemaVersion 2 → 3); new shared homes `lib/core/text/` (decimal input) and `lib/core/routing/` (paths) plus `lib/core/time/local_minute.dart`; step-2 changes from ADR-0002 and ADR-0003 (`MedicineRepository.delete`, tapping a Medicine opens its Dose history, "Log a Dose" on the list, the add form pops the new id).
- **Out:** any Remaining amount (step 4), reminders or planned Doses, units other than mg, moving a Dose to another Medicine, import, export, sync or backup (spec §3).

## Task map

Waves (from the DAG): 1 = T1, T2, T4 · 2 = T3 · 3 = T5 · 4 = T6, T7 · 5 = T8 · 6 = T9 · 7 = T10, T13 · 8 = T11, T12 · 9 = T14 · 10 = T15. T1, T2 and T4 can start in parallel, as can T6 and T7, and T10 and T13. T10, T11 and T12 share `dose_form_screen.dart`, and T9, T10, T12 and T13 share `dose_history_screen.dart`, so `implement` serializes them.

```mermaid
flowchart LR
    T1["T1 decimal input"]
    T2["T2 local minute"]
    T3["T3 Dose + amount"]
    T4["T4 doses table v3"]
    T5["T5 SaveDose"]
    T6["T6 delete Medicine"]
    T7["T7 drift repo"]
    T8["T8 providers"]
    T9["T9 SCR-03 history"]
    T10["T10 SCR-04 log"]
    T11["T11 no-Medicine"]
    T12["T12 correct + delete"]
    T13["T13 SCR-06 delete Medicine"]
    T14["T14 e2e tests"]
    T15["T15 docs + release checks"]
    T1 --> T3
    T3 --> T5
    T4 --> T6
    T5 --> T6
    T4 --> T7
    T5 --> T7
    T6 --> T8
    T7 --> T8
    T1 --> T9
    T2 --> T9
    T8 --> T9
    T9 --> T10
    T10 --> T11
    T10 --> T12
    T9 --> T13
    T11 --> T14
    T12 --> T14
    T13 --> T14
    T14 --> T15
```

## Tasks

See [tracker.md](./tracker.md) for status. Machine contract: [tasks.json](../tasks.json).

| # | Task | Layer | Blocked by | DoD (short) |
|---|---|---|---|---|
| [T1](./t1-shared-decimal-input.md) | Move the decimal parser and the trailing-zero formatter to lib/core/text/ and reuse them in HalfLife | domain | — | `test/core/text/decimal_input_test.dart` passes |
| [T2](./t2-local-minute-helper.md) | Add the local-minute helper: local date and time to a UTC minute and back, with the AC-02 clock-change rules | domain | — | `flutter test test/core/time/` passes on any host |
| [T3](./t3-dose-entity-and-amount.md) | Add the Dose entity, the DoseAmount value object and the sealed DoseFailure | domain | T1 | `flutter test test/features/doses/domain/` passes |
| [T4](./t4-doses-table-migration.md) | Create the doses table (schemaVersion 2 → 3) with the cascade foreign key and the history index | migration | — | `test/core/db/doses_migration_test.dart` and the existing `medicines_migration_test.dart` pass |
| [T5](./t5-dose-repository-and-save-dose.md) | Add the DoseRepository interface and the SaveDose use case (log, correct in place, failures collected) | app | T3 | `flutter test test/features/doses/domain/` passes, one test per edge case above |
| [T6](./t6-delete-medicine-with-doses.md) | Add MedicineRepository.delete and the DeleteMedicineWithDoses use case | app | T4, T5 | the cascade repository test and the use-case test pass |
| [T7](./t7-drift-dose-repository.md) | Implement DriftDoseRepository and its mapper, with in-memory, ordering and restart tests | infra | T4, T5 | `flutter test test/features/doses/data/` passes, including the restart test and the query-plan check |
| [T8](./t8-dose-providers.md) | Wire the doses Riverpod providers: repository, history stream, save and delete use cases, form notifier | wiring | T6, T7 | `flutter test test/features/doses/presentation/dose_providers_test.dart` passes |
| [T9](./t9-dose-history-screen.md) | Build SCR-03 Dose history, route it, and open it by tapping a Medicine on SCR-01 | ui | T1, T2, T8 | `flutter test` passes, including the updated step-2 list and flow tests |
| [T10](./t10-dose-form-log-mode.md) | Build SCR-04 Dose form in log mode, its route, and the Log a Dose actions on SCR-01 and SCR-03 | ui | T9 | `flutter test test/features/doses/presentation/dose_form_screen_test.dart` passes |
| [T11](./t11-no-medicine-state.md) | Add the SCR-04 no-Medicine state and return from Add a Medicine with the new Medicine chosen | ui | T10 | `flutter test test/features/` passes, including the updated step-2 widget tests |
| [T12](./t12-correct-and-delete-dose.md) | Add SCR-04 correct mode with Delete Dose and its SCR-05 confirmation | ui | T10 | `flutter test test/features/doses/presentation/` passes |
| [T13](./t13-delete-medicine-warning.md) | Add Delete Medicine with its SCR-06 warning to the Dose history | ui | T9 | `flutter test test/features/doses/presentation/dose_history_screen_test.dart` passes |
| [T14](./t14-end-to-end-and-privacy-tests.md) | Add end-to-end widget tests through the real app for the dose flows, and the no-network-package guard | tests | T11, T12, T13 | `flutter test` passes in full |
| [T15](./t15-docs-and-release-checks.md) | Record the dose-log changes in CLAUDE.md and the step-2 docs, and write the dose-log release checks | docs | T14 | every link added resolves |

## Risks / Hard rules

- `domain/` is pure Dart: no Flutter, drift or Riverpod imports. The clock and id generator are injected as functions (`CLAUDE.md`, step-2 `SaveMedicine` precedent).
- Every instant is stored as UTC to the minute. Local time appears only in `presentation/`, through `lib/core/time/local_minute.dart` (sad §8).
- Dependencies are one-way: `doses` → `medicines` (domain and providers only). `medicines` reaches `doses` screens by path only (ADR-0002, ADR-0003).
- A correction never writes `medicine_id`. A Medicine deletion relies on the FK cascade (ADR-0001), so `PRAGMA foreign_keys = ON` must stay set.
- No network package, no `INTERNET` permission, and no logging of Dose amounts, times or Medicine names (sad §8, AC-15).
- NFRs measured by hand before release: log a Dose ≤ 15 s median from a cold start; history ≤ 200 ms for 2,000 of 10,000 Doses; airplane mode; force-quit (T15's `release-checks.md`).
- There is no CI, so run the CLAUDE.md local checks before every commit.
