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

**Total:** 15 tasks, ~11.5 person-days (S ≈ ½ day, M ≈ 1 day).
