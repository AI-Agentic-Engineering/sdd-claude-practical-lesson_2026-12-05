# Tracker — dose-log

> Status of every task in the epic. `implement` updates **Status** and **Step** after every
> subagent it runs (and commits them with the task), so this table shows where the run is right now.
> Status: `todo` · `in_progress` · `blocked` · `review` · `done`.
> Step: `SELECT` · `RED` · `GREEN` · `REFACTOR` · `GATE` · `REVIEW` · `COMMIT` (`—` before the task starts).
> A `blocked` row carries its reason in Step, e.g. `GATE — lint red after 3 retries`.

| # | Task | Layer | Owner | Estimate | Blocked by | Status | Step |
|---|---|---|---|---|---|---|---|
| T1 | Move the decimal parser and the trailing-zero formatter to lib/core/text/ and reuse them in HalfLife | domain | MykhailoYarushevskyi | S | — | done | COMMIT |
| T2 | Add the local-minute helper: local date and time to a UTC minute and back, with the AC-02 clock-change rules | domain | MykhailoYarushevskyi | M | — | done | COMMIT |
| T3 | Add the Dose entity, the DoseAmount value object and the sealed DoseFailure | domain | MykhailoYarushevskyi | S | T1 | done | COMMIT |
| T4 | Create the doses table (schemaVersion 2 → 3) with the cascade foreign key and the history index | migration | MykhailoYarushevskyi | M | — | done | COMMIT |
| T5 | Add the DoseRepository interface and the SaveDose use case (log, correct in place, failures collected) | app | MykhailoYarushevskyi | M | T3 | done | COMMIT |
| T6 | Add MedicineRepository.delete and the DeleteMedicineWithDoses use case | app | MykhailoYarushevskyi | S | T4, T5 | done | COMMIT |
| T7 | Implement DriftDoseRepository and its mapper, with in-memory, ordering and restart tests | infra | MykhailoYarushevskyi | M | T4, T5 | done | COMMIT |
| T8 | Wire the doses Riverpod providers: repository, history stream, save and delete use cases, form notifier | wiring | MykhailoYarushevskyi | S | T6, T7 | done | COMMIT |
| T9 | Build SCR-03 Dose history, route it, and open it by tapping a Medicine on SCR-01 | ui | MykhailoYarushevskyi | M | T1, T2, T8 | done | COMMIT |
| T10 | Build SCR-04 Dose form in log mode, its route, and the Log a Dose actions on SCR-01 and SCR-03 | ui | MykhailoYarushevskyi | M | T9 | done | COMMIT |
| T11 | Add the SCR-04 no-Medicine state and return from Add a Medicine with the new Medicine chosen | ui | MykhailoYarushevskyi | S | T10 | done | COMMIT |
| T12 | Add SCR-04 correct mode with Delete Dose and its SCR-05 confirmation | ui | MykhailoYarushevskyi | M | T10 | done | COMMIT |
| T13 | Add Delete Medicine with its SCR-06 warning to the Dose history | ui | MykhailoYarushevskyi | S | T9 | done | COMMIT |
| T14 | Add end-to-end widget tests through the real app for the dose flows, and the no-network-package guard | tests | MykhailoYarushevskyi | M | T11, T12, T13 | done | COMMIT |
| T15 | Record the dose-log changes in CLAUDE.md and the step-2 docs, and write the dose-log release checks | docs | MykhailoYarushevskyi | S | T14 | done | COMMIT |
| T16 | Move the Dose display formatters to dose_format.dart so the two doses screens stop importing each other | ui | MykhailoYarushevskyi | S | T15 | done | COMMIT |
| T17 | Extract the shared EmptyStateMessage into lib/core/widgets/ and use it on SCR-01, SCR-03 and SCR-04 | ui | MykhailoYarushevskyi | S | T16 | done | COMMIT |
| T18 | Give Delete Medicine an error path: a storage failure shows a message, not a silent uncaught error | ui | MykhailoYarushevskyi | S | T17 | done | COMMIT |
| T19 | SCR-04 log mode: a failed Medicines load shows "Couldn't load your Medicines." instead of an empty picker | ui | MykhailoYarushevskyi | S | T18 | done | COMMIT |
| T20 | Clear the SCR-04 failure messages on each new save or delete, and widget-test the Delete Dose failure | ui | MykhailoYarushevskyi | S | T19 | done | COMMIT |
| T21 | End-to-end AC-02b: two 250 mg Doses at 08:00 through SCR-04, no warning, the one logged last on top | tests | MykhailoYarushevskyi | S | T20 | done | COMMIT |
| T22 | Pin the AC-06b Kyiv-to-Warsaw outcome with a literal expected time, and add the TZ run to DL-5 | tests | MykhailoYarushevskyi | S | T21 | done | COMMIT |
| T23 | End-to-end AC-08: changing the Medicine's Half-life keeps the same Dose history | tests | MykhailoYarushevskyi | S | T22 | done | COMMIT |
| T24 | Delete Medicine: test the failed Doses count (no warning, a message, nothing deleted) | ui | MykhailoYarushevskyi | S | T23 | done | COMMIT |
| T25 | Delete Medicine: disable the button while a count or delete is running | ui | MykhailoYarushevskyi | S | T24 | done | COMMIT |
| T26 | SCR-04: limit the Medicines load-error state to log mode so a Dose can still be corrected or deleted | ui | MykhailoYarushevskyi | S | T25 | done | COMMIT |
| T27 | SCR-04 correct mode: show "Medicine unavailable" when the Medicine name cannot be loaded | ui | MykhailoYarushevskyi | S | T26 | done | COMMIT |
| T28 | SCR-04 correct mode: keep "Medicine unavailable" for a failed load, not a load still in progress | ui | MykhailoYarushevskyi | S | T27 | done | COMMIT |

T16–T23 are follow-up tasks for the review-2026-12-13 *Fix now* findings (R8, R9, R5, R6, R7, R1, R2, R3).
T24–T26 are follow-up tasks for the review-2026-12-13-r2 *Fix now* findings (N1, N2, N3).
T27 is the follow-up task for the review-2026-12-13-r3 *Fix now* finding (F1).
T28 is the follow-up task for the review-2026-12-13-r4 *Fix now* finding (G1).

**Total:** 28 tasks, ~18 person-days (S ≈ ½ day, M ≈ 1 day).
