---
status: draft            # draft | approved
feature_size: "S"
updated_at: "2026-12-12"
---

# UX flows — dose-log

> User flows for every UI-touching §4 user story, produced by `ux-flows` (after `clarify`, before
> `design`) and read by `design` (evidence for the target-surface + UI-architecture decisions),
> `sequences` (UI-driven flows align on SCR ids), `screens` (details every inventory row) and
> `plan-tests` (the e2e-through-UI paths). **Always markdown + mermaid `flowchart`**, whatever the
> design tool — this artifact is flow-altitude, not visual design.
>
> **Source:** [spec.md](./spec.md) §4 (US-01…US-06), §5 (AC-01…AC-16). **Glossary:** [CONTEXT](../../../CONTEXT.md).
> Interview depth: easy (from `.claude/sdd.local.md`; decisions made by default are listed in the assumptions ledger at the end).
> **Order note:** this pass ran after `design`, so the flows follow its accepted navigation decision, [ADR-0003](./adr/0003-open-a-medicines-dose-history-from-the-medicines-list.md), and the deletion ownership in [ADR-0002](./adr/0002-own-medicine-deletion-in-the-doses-feature.md). They decide nothing new about architecture.

## Platform decisions

- **Posture:** mobile-first. This follows step 2 (the owner confirmed it on 2026-12-05 in [`medicines-register/ux-flows.md`](../medicines-register/ux-flows.md)). There is no `docs/design-system.md` yet. The target is Android and iOS phones with Material 3 (ADR-0001).
- **Navigation shape (ADR-0003):** a Medicine-centric drill-down with no tabs. SCR-01 (Medicines list) stays the home screen. Tapping a Medicine now opens its Dose history (SCR-03) instead of the edit form. SCR-01 also gets a "Log a Dose" action, the shortest path from a cold start (§6 *Time to log a Dose*). The Dose history holds "Log a Dose", "Edit Medicine" (step-2 SCR-02) and "Delete Medicine".
- **One Dose form, two modes:** log mode starts with the time the form was opened (to the minute) and with the Medicine chosen when it was opened from a Dose history or when only one Medicine is registered (AC-02, AC-05). Correct mode starts filled with the Dose's amount and time and holds "Delete Dose". The Medicine of a Dose cannot be changed (spec §3). Both modes run the same checks and give the same explanations (AC-10).
- **Modality:** the Medicine form and the Dose form are full-screen forms. The two deletions ask for confirmation in a dialog over the current screen (SCR-05, SCR-06).
- **Leaving without saving:** back or cancel leaves the form, discards what was typed, and asks nothing first (AC-16, the same as the Medicines register).
- **Errors stay on the form:** a rejected save never leaves SCR-04. Every failure (no Medicine, invalid amount, future time) is explained at once, and the input stays (AC-03, AC-04, AC-10).
- **After a successful save** of a Dose, the app shows that Medicine's Dose history (SCR-03) with a short "saved" confirmation and the Dose in its place by time (AC-01, AC-09).
- **Out of this slice's flows:** any Remaining amount (step 4), and where the Estimate view goes in navigation (step 4's decision, ADR-0003).

## Screen inventory

| ID | Screen | Purpose | Entry | Exit |
|---|---|---|---|---|
| SCR-01 | Medicines list (step 2, changed) | The app's home: every registered Medicine sorted by name, the empty state, the backup warning (step 2, unchanged). **New in this slice:** tapping a Medicine opens its Dose history, and a "Log a Dose" action is always available. | App launch: the first launch, a reopen, or after a force-quit or phone restart. Return after deleting a Medicine. Back from SCR-03. | To SCR-03 (taps a Medicine). To SCR-04 in log mode ("Log a Dose"). To SCR-02 in add mode (add action, step 2). |
| SCR-02 | Medicine form (step 2, changed) | Add or edit a Medicine (step 2). **New in this slice:** reached in edit mode from SCR-03, and in add mode from the SCR-04 no-Medicine state. When it was opened from SCR-04, it hands the new Medicine back so the Dose form opens with it chosen (AC-05). | From SCR-01 (add). From SCR-03 ("Edit Medicine"). From SCR-04 no-Medicine state ("Add a Medicine"). | Back to the screen it was opened from: SCR-01, SCR-03, or SCR-04 with the new Medicine chosen. Leaving without saving returns there too, with nothing changed. |
| SCR-03 | Dose history | The Doses of one Medicine, newest first, each with its amount in mg as entered (no trailing zeros) and its date and time in the phone's current local time. Shows an empty state with "Log the first Dose" when there are none. Holds "Log a Dose", "Edit Medicine" and "Delete Medicine". | From SCR-01 (taps a Medicine). Return from SCR-04 after a save, a deletion or leaving. Return from SCR-02 after editing the Medicine. Cancel on SCR-06. | To SCR-04 in log mode with this Medicine chosen. To SCR-04 in correct mode (taps a Dose). To SCR-02 in edit mode. To SCR-06 ("Delete Medicine"). Back to SCR-01. |
| SCR-04 | Dose form | Log a Dose (log mode) or correct one (correct mode): the Medicine (log mode only), the amount in mg, the date and time. Explains a rejected save and keeps the input. **No-Medicine state:** when no Medicine is registered, the form is not shown. A message says to register a Medicine first and offers "Add a Medicine" (AC-05). Correct mode holds "Delete Dose". | From SCR-01 ("Log a Dose"). From SCR-03 ("Log a Dose", "Log the first Dose", or taps a Dose). Return from SCR-02 with a new Medicine chosen. Cancel on SCR-05. | To SCR-03 of the Dose's Medicine after a save or a deletion. Back to where it was opened from after leaving without saving. To SCR-02 in add mode (no-Medicine state). To SCR-05 ("Delete Dose"). |
| SCR-05 | Delete Dose confirmation | A dialog asking to confirm deleting this one Dose. | From SCR-04 in correct mode ("Delete Dose"). | Confirm → SCR-03 without the Dose. Cancel → SCR-04, the Dose unchanged. |
| SCR-06 | Delete Medicine warning | A dialog warning that the Medicine and its Doses will be deleted, naming how many ("its 3 Doses will also be deleted"). With no Doses it still asks to confirm deleting the Medicine (AC-12). | From SCR-03 ("Delete Medicine"). | Confirm → SCR-01 without the Medicine. Cancel → SCR-03, nothing changed. |

## Flows

### Flow: US-01 — Log a dose

```mermaid
flowchart TD
    logList["SCR-01 Medicines list"] -->|"taps Log a Dose"| logAny{"Any Medicine registered?"}
    logHist["SCR-03 Dose history of a Medicine"] -->|"taps Log a Dose, or Log the first Dose on the empty history"| logFormChosen["SCR-04 Dose form - log mode, this Medicine chosen, time = when the form opened"]
    logAny -->|no| logNoMed["SCR-04 no-Medicine state - register a Medicine first"]
    logNoMed -->|"taps Add a Medicine"| logAddMed["SCR-02 Medicine form - add mode, continues as in step 2"]
    logAddMed -->|"saves the new Medicine"| logFormChosen
    logAddMed -->|leaves without saving| logNoMed
    logAny -->|"exactly one"| logFormChosen
    logAny -->|"two or more"| logFormPick["SCR-04 Dose form - log mode, no Medicine chosen yet, time = when the form opened"]
    logFormPick -->|"chooses a Medicine"| logFormChosen
    logFormPick -->|"taps save without choosing"| logValid
    logFormChosen -->|"enters the amount, keeps or picks an earlier date and time, taps save"| logValid{"Medicine chosen, amount a positive number of mg, time not after now?"}
    logValid -->|"a check fails"| logErr["SCR-04 stays open - explains every failed check at once, input kept"]
    logErr -->|"corrects and taps save again"| logValid
    logValid -->|"all pass"| logSaved["SCR-03 Dose history of that Medicine - saved confirmation, the Dose in its place by time"]
    logFormChosen -->|leaves without saving| logBack["Back where the form was opened - no Dose added"]
    logFormPick -->|leaves without saving| logBack
    logErr -->|leaves without saving| logBack
```

The Medicine taker starts logging from two places. From the Medicines list they tap "Log a Dose". If no Medicine is registered yet, the app does not show an empty form: it says to register a Medicine first and offers "Add a Medicine". Once that Medicine is saved, the Dose form opens with it already chosen. If they leave the Medicine form instead, they are back at the message. With exactly one Medicine registered, the form opens with it chosen. With two or more, they choose one on the form. From a Medicine's Dose history, "Log a Dose" (or "Log the first Dose" on an empty history) opens the form with that Medicine chosen. The time starts at the moment the form opened, to the minute. They can keep it or pick any earlier date and time. When they tap save, the app checks three things together: a Medicine is chosen, the amount is a positive number of mg ("0,5" and "2500" are accepted), and the time is not after now. If any check fails, the form stays open, explains every failure at once and keeps the input. If all pass, the app shows that Medicine's Dose history with a saved confirmation and the new Dose in its place. A second Dose in the same minute is saved without a warning and listed above the first. Leaving the form at any point adds nothing and asks nothing first.

### Flow: US-02 — See a medicine's dose history

```mermaid
flowchart TD
    seeOpen(["Opens the app - first launch, reopen, or after a force-quit or phone restart"]) --> seeList["SCR-01 Medicines list"]
    seeList -->|"taps a Medicine"| seeHist["SCR-03 Dose history"]
    seeHist --> seeAny{"Any Dose logged for this Medicine?"}
    seeAny -->|no| seeEmpty["SCR-03 empty state - no Dose logged yet for this Medicine, Log the first Dose"]
    seeAny -->|yes| seeFilled["SCR-03 only this Medicine's Doses, newest first, amount in mg as entered, date and time in the phone's current local time"]
    seeEmpty -->|"taps Log the first Dose"| seeLog["SCR-04 Dose form - log mode, this Medicine chosen, continues in Flow US-01"]
    seeFilled -->|"taps Log a Dose"| seeLog
    seeFilled -->|"taps a Dose"| seeCorrect["SCR-04 Dose form - correct mode, continues in Flow US-03"]
    seeHist -->|"taps Edit Medicine"| seeEditMed["SCR-02 Medicine form - edit mode"]
    seeEditMed -->|"saves a new name or Half-life, or leaves"| seeHist
    seeHist -->|"taps Delete Medicine"| seeDelete["SCR-06 Delete Medicine warning, continues in Flow US-04"]
    seeHist -->|back| seeList
```

From the Medicines list, which is where the app opens (also after a force-quit or a phone restart), the Medicine taker taps a Medicine and sees its Dose history. If it has no Dose yet, the history says so and offers "Log the first Dose" with that Medicine already chosen. Otherwise it lists only that Medicine's Doses, newest first, each with its amount in mg as entered (250, 0.5) and its date and time in the phone's current local time. A Dose logged at 08:00 Kyiv time therefore shows at 07:00 after the phone switches to Warsaw time. From the history they can log another Dose (Flow US-01) or tap a Dose to correct or delete it (Flow US-03). "Edit Medicine" opens the step-2 Medicine form. After a rename or a new Half-life they come back to the same history with the same Doses under the new name. "Delete Medicine" starts Flow US-04. Back returns to the Medicines list.

### Flow: US-03 — Correct or delete a dose

```mermaid
flowchart TD
    corHist["SCR-03 Dose history"] -->|"taps a Dose"| corForm["SCR-04 Dose form - correct mode, filled with its amount and time, Medicine fixed"]
    corForm -->|"changes the amount or time, taps save"| corValid{"Amount a positive number of mg, time not after now?"}
    corValid -->|"a check fails"| corErr["SCR-04 stays open - same explanation as when logging, edit kept, stored Dose unchanged"]
    corErr -->|"corrects and taps save again"| corValid
    corValid -->|"both pass"| corSaved["SCR-03 saved confirmation - the same Dose listed once with its new values, in its place by time"]
    corForm -->|leaves without saving| corKeep["SCR-03 Dose history - the Dose keeps its previous amount and time"]
    corErr -->|leaves without saving| corKeep
    corForm -->|"taps Delete Dose"| corConfirm["SCR-05 Delete Dose confirmation"]
    corConfirm -->|confirms| corDeleted["SCR-03 Dose history - that Dose is gone, the others unchanged"]
    corConfirm -->|cancels| corForm
```

In a Medicine's Dose history the Medicine taker taps a Dose. The form opens in correct mode, filled with that Dose's amount and time. The Medicine is shown but cannot be changed: a Dose logged under the wrong Medicine is deleted and logged again. When they save, the same checks as in logging apply. An invalid amount or a future time keeps the form open with the same explanation as when logging, and the stored Dose stays as it was. A valid save returns to the history with a saved confirmation. The same Dose is then listed once, with its new amount and time, in its new place by time, so 2500 mg at 08:00 becomes 250 mg at 07:30 with no second Dose. "Delete Dose" asks for confirmation. Confirming returns to the history without that Dose. Cancelling returns to the form with the Dose unchanged. Leaving the form without saving returns to the history with the Dose unchanged and asks nothing first.

### Flow: US-04 — Delete a medicine with its doses

```mermaid
flowchart TD
    delHist["SCR-03 Dose history of Ibuprofen"] -->|"taps Delete Medicine"| delWarn{"Doses logged for it?"}
    delWarn -->|"yes, for example 3"| delWarnCount["SCR-06 Delete Medicine warning - Ibuprofen and its 3 Doses will be deleted"]
    delWarn -->|none| delWarnEmpty["SCR-06 Delete Medicine warning - asks to confirm deleting Ibuprofen"]
    delWarnCount -->|cancels| delCancel["SCR-03 Dose history - nothing changed"]
    delWarnEmpty -->|cancels| delCancel
    delWarnCount -->|confirms| delDone["SCR-01 Medicines list - Ibuprofen gone with its Doses, other Medicines and their Doses unchanged"]
    delWarnEmpty -->|confirms| delDone
    delDone -->|"adds a new Medicine named Ibuprofen, as in step 2"| delReAdd["SCR-01 Medicines list - the new Ibuprofen listed"]
    delReAdd -->|"taps the new Ibuprofen"| delNewHist["SCR-03 empty state - no Dose logged yet, the old Doses do not come back"]
```

On a Medicine's Dose history the Medicine taker taps "Delete Medicine". The app first warns them. If the Medicine has Doses, the warning names how many will go with it ("its 3 Doses will also be deleted"). If it has none, the app still asks them to confirm deleting the Medicine. Cancelling returns to the history with nothing changed. Confirming deletes the Medicine and all of its Doses together and returns to the Medicines list, which no longer shows it. Every other Medicine and its Doses stay as they were. If they later register a new Medicine with the same name and open its history, it is empty: the old Doses were deleted and do not come back.

### Out of scope (no flow drawn)

- **US-05 — Keep my doses.** This is a durability property and has no screen of its own. What the Medicine taker sees is the history after reopening the app, and that is Flow US-02's app-open entry (`seeOpen` → `seeFilled`). Durability itself is tested in the data layer and with the restart test from spec §6.
- **US-06 — Keep my doses private.** This is a privacy property with no path to draw: there is no account, no sign-in, and nothing is sent off the phone. Doses sit in the same database as the Medicines, so step 2's backup exclusion and its SCR-01 backup warning cover them too. That warning is unchanged and is a state of SCR-01, not a flow.

## AC coverage

| AC | Shown by | Notes |
|---|---|---|
| AC-01 | Flow US-01 → `logValid` all pass → `logSaved` | Each save shows the confirmation. The Dose appears in its Medicine's history (SCR-03). |
| AC-02 | Flow US-01 → `logFormChosen`/`logFormPick` (time = when the form opened) → "keeps or picks an earlier date and time" | Minute precision and the clock-change rules (first occurrence; a skipped time moves one hour later) are input conversion with no branch of their own. `sequences` flow 4 and unit tests cover them. |
| AC-02b | Flow US-01 → `logValid` all pass → `logSaved` | No duplicate check, so there is no extra branch. The Dose logged last is listed first (prose of Flow US-01). |
| AC-03 | Flow US-01 → `logFormPick` "taps save without choosing" → `logValid` "a check fails" → `logErr`; an invalid amount takes the same branch | Every failure is explained at once and the input is kept. "0,5", "0.5" and "2500" pass. |
| AC-04 | Flow US-01 → `logValid` "a check fails" (time after now) → `logErr` | Same branch as AC-03, its own explanation. |
| AC-05 | Flow US-01 → `logAny` no → `logNoMed` → `logAddMed` → `logFormChosen`; `logAny` "exactly one" → `logFormChosen`; `logHist` → `logFormChosen` | All three "Medicine already chosen" cases are explicit. |
| AC-06 | Flow US-02 → `seeAny` yes → `seeFilled` | Only this Medicine's Doses, newest first, amounts without trailing zeros, local time. |
| AC-06b | Flow US-02 → `seeFilled` ("in the phone's current local time") | The time-zone change has no branch of its own. Widget and unit tests pin the display. |
| AC-07 | Flow US-02 → `seeAny` no → `seeEmpty` → `seeLog` | Empty state with a direct path to log the first Dose, Medicine chosen. |
| AC-08 | Flow US-02 → `seeEditMed` "saves a new name or Half-life" → `seeHist` → `seeFilled` | The same Doses under the new name. |
| AC-09 | Flow US-03 → `corValid` both pass → `corSaved` | Updated in place, listed once, re-sorted by time. |
| AC-10 | Flow US-03 → `corValid` "a check fails" → `corErr` | Same explanation as logging. The stored Dose stays unchanged. |
| AC-11 | Flow US-03 → `corConfirm` confirms → `corDeleted`; cancels → `corForm` | Both halves of the AC are explicit branches. |
| AC-12 | Flow US-04 → `delWarn` → `delWarnCount` / `delWarnEmpty` → confirms → `delDone`; cancels → `delCancel` | The count is named in the warning. A Medicine with no Doses also needs a confirmation. |
| AC-13 | Flow US-04 → `delDone` → `delReAdd` → `delNewHist` | Other Medicines' Doses are unchanged (`delDone`). |
| AC-14 | Flow US-02 → `seeOpen` (after a force-quit or phone restart) → `seeFilled` | The UI side only. Durability itself is tested in the data layer and with the spec §6 restart test. |
| AC-15 | N/A: a privacy property with no path (no account, no transmission). | Verified by `design` §6.1 security review and step 2's manifest test and release checks, which now cover the same database holding the Doses. |
| AC-16 | Flow US-01 → `logFormChosen`/`logFormPick`/`logErr` "leaves without saving" → `logBack`; Flow US-03 → `corForm`/`corErr` → `corKeep` | No "discard changes?" prompt. |

## Assumptions ledger (easy depth)

Defaults chosen instead of asked. They are open to the owner's review.

1. **After a Dose is saved, the app shows that Medicine's Dose history**, even when logging started from the Medicines list. The confirmation and the new Dose are then visible in one place (AC-01). Back from that history goes to the Medicines list.
2. **One Dose form for logging and correcting** (SCR-04 in two modes), because the checks and explanations are the same (AC-10). This mirrors step 2's single Medicine form.
3. **The no-Medicine message is a state of SCR-04, not a screen of its own**, because ADR-0003 routes it on the same path as the Dose form.
4. **"Delete Dose" lives on the Dose form in correct mode**, not as a swipe or long-press in the history. Then every Dose action starts with one tap on the Dose. Swipe-to-delete is `screens`' call to add.
5. **Cancelling the Delete Dose confirmation returns to the form**, not the history, so the Medicine taker can still correct the Dose instead.
6. **The step-2 Medicine form returns to the screen that opened it.** This means the Dose history after "Edit Medicine", and the Dose form with the new Medicine chosen after "Add a Medicine" (AC-05, ADR-0003's "return the new id" consequence).
7. **With two or more Medicines, log mode opened from the Medicines list starts with no Medicine chosen**, not the last-used one. AC-05 lists only the "chosen" cases, and preselecting a guess risks logging under the wrong Medicine.
