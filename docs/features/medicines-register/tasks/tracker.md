# Tracker — medicines-register

> Status of every task in the epic. `implement` updates **Status** and **Step** after every
> subagent it runs (and commits them with the task), so this table shows where the run is right now.
> Status: `todo` · `in_progress` · `blocked` · `review` · `done`.
> Step: `SELECT` · `RED` · `GREEN` · `REFACTOR` · `GATE` · `REVIEW` · `COMMIT` (`—` before the task starts).
> A `blocked` row carries its reason in Step, e.g. `GATE — lint red after 3 retries`.

| # | Task | Layer | Owner | Estimate | Blocked by | Status | Step |
|---|---|---|---|---|---|---|---|
| T1 | Add the HalfLife value object, HalfLifeUnit and the sealed MedicineFailure | domain | MykhailoYarushevskyi | S | — | done | COMMIT |
| T2 | Add the MedicineName value object and the Medicine entity | domain | MykhailoYarushevskyi | S | T1 | done | COMMIT |
| T3 | Create the medicines table (schemaVersion 1 → 2) and open the database from Application Support | migration | MykhailoYarushevskyi | M | T1 | done | COMMIT |
| T4 | Exclude the database from Android and iOS backups | infra | MykhailoYarushevskyi | M | T3 | done | COMMIT |
| T5 | Add the MedicineRepository interface and the SaveMedicine use case | app | MykhailoYarushevskyi | M | T2 | done | COMMIT |
| T6 | Implement DriftMedicineRepository and its mapper | infra | MykhailoYarushevskyi | M | T3, T5 | done | COMMIT |
| T7 | Wire the medicines Riverpod providers | wiring | MykhailoYarushevskyi | S | T5, T6 | done | COMMIT |
| T8 | Route the app with go_router and build SCR-01 Medicines list | ui | MykhailoYarushevskyi | M | T7 | done | COMMIT |
| T9 | Build SCR-02 Medicine form (add and edit modes) and its routes | ui | MykhailoYarushevskyi | M | T7, T8 | done | COMMIT |
| T10 | Add end-to-end widget tests and the release checklist | tests | MykhailoYarushevskyi | S | T4, T9 | done | COMMIT |
| T11 | Format extreme Half-life amounts (review R-3) | ui | MykhailoYarushevskyi | S | T9 | done | COMMIT |
| T12 | Surface a failed iOS backup exclusion (review R-1) | infra | MykhailoYarushevskyi | S | T4, T8 | done | COMMIT |
| T13 | Check the built release manifest (review R-2) | tests | MykhailoYarushevskyi | S | T4, T10 | done | COMMIT |
| T14 | Record the iOS backup-exclusion fallback in the docs (review R2-1) | docs | MykhailoYarushevskyi | S | T12, T13 | done | COMMIT |
| T15 | Fix the AC-12 drift in the SAD flow and the spec test plan (review R3-1, R3-2) | docs | MykhailoYarushevskyi | S | T14 | done | COMMIT |
| T16 | Make the AC-12 diagram render, finish the backup-path wording and the epic (review R4-1, R4-2, R4-4) | docs | MykhailoYarushevskyi | S | T15 | done | COMMIT |
| T17 | Pin the backup warning above the list and the empty state (review R4-3) | tests | MykhailoYarushevskyi | S | T12 | in_progress | RED |

**Total:** 17 tasks (T11–T17 are review follow-ups), ~7.5 person-days (S ≈ 0.25–0.5 d, M ≈ 0.5–1 d).
