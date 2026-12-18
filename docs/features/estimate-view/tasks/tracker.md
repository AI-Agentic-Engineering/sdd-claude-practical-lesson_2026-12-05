# Tracker — estimate-view

> Status of every task in the epic. `implement` updates **Status** and **Step** after every
> subagent it runs (and commits them with the task), so this table shows where the run is right now.
> Status: `todo` · `in_progress` · `blocked` · `review` · `done`.
> Step: `SELECT` · `RED` · `GREEN` · `REFACTOR` · `GATE` · `REVIEW` · `COMMIT` (`—` before the task starts).
> A `blocked` row carries its reason in Step, e.g. `GATE — lint red after 3 retries`.

| # | Task | Layer | Owner | Estimate | Blocked by | Status | Step |
|---|---|---|---|---|---|---|---|
| T1 | Replace HalfLife.elapsed with a double-precision hours getter | domain | MykhailoYarushevskyi | S | — | done | COMMIT |
| T2 | Move the local date-and-time formatter from doses to lib/core/time/ | ui | MykhailoYarushevskyi | S | — | done | COMMIT |
| T3 | Add DoseRepository.watchAll, one watched stream of every Dose | infra | MykhailoYarushevskyi | S | — | done | COMMIT |
| T4 | Calculate the estimate: Chosen moment, rows and the half-life sum in pure Dart | domain | MykhailoYarushevskyi | M | T1 | done | COMMIT |
| T5 | Format a Remaining amount with the rounding, "less than" and "more than" rules | ui | MykhailoYarushevskyi | S | — | done | COMMIT |
| T6 | Wire the estimate providers: all Doses, the current minute, the Chosen moment and one combined result | wiring | MykhailoYarushevskyi | M | T3, T4 | done | COMMIT |
| T7 | Build the SCR-07 estimate view with its rows, notice, loading and error states, and its route | ui | MykhailoYarushevskyi | M | T2, T5, T6 | done | COMMIT |
| T8 | Keep the estimate current while another screen covers it, so the first frame back is right | ui | MykhailoYarushevskyi | S | T7 | done | COMMIT |
| T9 | Add the SCR-08 moment picker and the picked and future states of SCR-07 | ui | MykhailoYarushevskyi | M | T7 | done | COMMIT |
| T10 | Add the no-Medicine and no-Dose states of SCR-07 with their shortcuts | ui | MykhailoYarushevskyi | S | T7 | done | COMMIT |
| T11 | Add the two-pane wide layout and test the notice in every state that shows an amount | ui | MykhailoYarushevskyi | S | T9, T10 | done | COMMIT |
| T12 | Offer the estimate on the Medicines list once a Medicine is registered | ui | MykhailoYarushevskyi | S | T7 | done | COMMIT |
| T13 | Add end-to-end tests of the estimate flows through the real app | tests | MykhailoYarushevskyi | M | T8, T11, T12 | done | COMMIT |
| T14 | Add a profile-mode entry point seeded with 20 Medicines and 10,000 Doses | tests | MykhailoYarushevskyi | S | T9, T12 | done | COMMIT |
| T15 | Write the estimate release checks and update the docs the slice changes | docs | MykhailoYarushevskyi | S | T13, T14 | done | COMMIT |
| T16 | Keep the future-Dose statement, the notice and the rows usable at enlarged text sizes | ui | MykhailoYarushevskyi | S | T11 | done | COMMIT |
| T17 | Make the AC-14 first-frame test able to fail | tests | MykhailoYarushevskyi | S | T8 | done | COMMIT |
| T18 | Let the Medicines list try again after a failed read | ui | MykhailoYarushevskyi | S | T12 | done | COMMIT |
| T19 | Make release check EV-3 possible to carry out | docs | MykhailoYarushevskyi | S | T15 | done | COMMIT |
| T20 | Put the notice's safety clause first at enlarged text sizes | ui | MykhailoYarushevskyi | S | T16 | done | COMMIT |
| T21 | Drag the notice from its visible part in the large-text test, and test text scale 3.2 | tests | MykhailoYarushevskyi | S | T20 | done | COMMIT |
| T22 | Describe the SCR-01 Try again and LoadFailureMessage in sad.md | docs | MykhailoYarushevskyi | S | T18 | done | COMMIT |
| T23 | Give LoadFailureMessage's per-screen messages in sad.md | docs | MykhailoYarushevskyi | S | T22 | todo | SELECT |

**Total:** 23 tasks (T16 to T19 from the review of 2026-12-17, T20 to T23 from the reviews of 2026-12-18), ~14 person-days of size (S ≈ ½ day, M ≈ 1 day for one developer).
