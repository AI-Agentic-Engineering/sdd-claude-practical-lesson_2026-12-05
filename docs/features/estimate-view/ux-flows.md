---
status: draft            # draft | approved
feature_size: "S"
updated_at: "2026-12-16"
---

# UX flows — estimate-view

> User flows for every UI-touching §4 user story, produced by `ux-flows` (after `clarify`, before
> `design`) and read by `design` (evidence for the target-surface + UI-architecture decisions),
> `sequences` (UI-driven flows align on SCR ids), `screens` (details every inventory row) and
> `plan-tests` (the e2e-through-UI paths). **Always markdown + mermaid `flowchart`**, whatever the
> design tool — this artifact is flow-altitude, not visual design.
>
> **Source:** [spec.md](./spec.md) §4 (US-01…US-06), §5 (AC-01…AC-16, as clarified on 2026-12-16). **Glossary:** [CONTEXT](../../../CONTEXT.md).
> Interview depth: medium (each flow confirmed by the owner in prose on 2026-12-16).
> **Reused screens:** SCR-01…SCR-06 keep the ids and behaviour given to them in [`medicines-register/ux-flows.md`](../medicines-register/ux-flows.md) and [`dose-log/ux-flows.md`](../dose-log/ux-flows.md) (and in `AppPaths`). This slice adds SCR-07 and SCR-08.

## Platform decisions

- **Posture:** responsive-both. This deviates from steps 2–3, which were mobile-first with a tablet showing the same flows, stretched. The owner chose it on 2026-12-16 for this slice. **Scope of the deviation:** the navigation is the same at every width, so the flows below hold for phones and wide screens alike. The estimate stays a separate screen (spec §3). Only the layout inside SCR-07 adapts to a wide screen (tablet, or a phone in landscape), and the approximation notice stays in view at every width (AC-15). The wide layout itself is `screens`' call. Steps 2–3 screens are not changed by this decision. The target is still Android and iOS with Material 3 (ADR-0001). There is no `docs/design-system.md` yet.
- **Way in:** SCR-01 (Medicines list) gets one action that opens the estimate. It is offered only while at least one Medicine is registered (AC-05). Nothing else changes on SCR-01, and it stays the home screen (spec §3).
- **The estimate is a drill-down from SCR-01, not a tab.** Back from SCR-07 returns to SCR-01, and leaving that way resets the Chosen moment to now (AC-10).
- **Choosing the moment is modal:** a date picker opens over the estimate, optionally followed by a time picker (SCR-08). Cancelling changes nothing. Dates run from 1 January 1900 to 31 December 2100 (AC-07).
- **The estimate leads out, never edits (spec §3):** a row opens that Medicine's Dose history (SCR-03). The empty states lead to the Medicine form (SCR-02, add mode) or the Dose form (SCR-04, log mode). Every change to a record happens on those step-2/3 screens, and coming back to SCR-07 shows amounts from the current records (AC-12 – AC-14).
- **The Chosen moment survives round trips:** a picked moment is kept when going to SCR-02, SCR-03 or SCR-04 and back, and while the app is in the background. It resets to now on back to SCR-01 or when the app starts afresh (AC-10).
- **Out of this slice's flows:** any edit to a Medicine or a Dose (steps 2–3 flows apply unchanged once the Medicine taker is on those screens).

## Screen inventory

| ID | Screen | Purpose | Entry | Exit |
|---|---|---|---|---|
| SCR-01 | Medicines list (steps 2–3, changed) | The app's home (unchanged). **New in this slice:** an action that opens the estimate, shown only while at least one Medicine is registered. With no Medicine it shows step 2's empty state inviting the first Medicine, and no estimate action (AC-05). | App launch. Back from SCR-07. After a Medicine is deleted from SCR-03 (step 3). | To SCR-07 (opens the estimate). To SCR-02 / SCR-03 / SCR-04 as in steps 2–3. |
| SCR-02 | Medicine form (step 2, unchanged) | Add a Medicine. Reached in add mode from SCR-07's no-Medicine state. | From SCR-07 no-Medicine state ("Add a Medicine"). Other entries as in steps 2–3. | Back to SCR-07 after saving or leaving. |
| SCR-03 | Dose history (step 3, unchanged) | The Doses of one Medicine. Reached from a row of the estimate, so the Medicine taker can check the Doses behind an amount and correct them (AC-10, AC-12). | From SCR-07 (taps a row). | Back to SCR-07, same Chosen moment, amounts from the current records. Other exits as in step 3 (SCR-04, SCR-02 edit mode, SCR-06 → SCR-01). |
| SCR-04 | Dose form (step 3, unchanged) | Log a Dose. Reached in log mode from SCR-07's no-Dose state. | From SCR-07 no-Dose state ("Log the first Dose"). | After a save, the Dose history of that Medicine (SCR-03, as in step 3); back from there returns to SCR-07. After leaving without saving, back to SCR-07. |
| SCR-07 | Estimate view (new) | One row per registered Medicine, in the Medicines list's order: name, Remaining amount in mg, Half-life as entered, number of Doses counted. The Chosen moment shown above the amounts ("now" or a picked moment, with "Back to now" when picked). The approximation notice always in view with the amounts. **States:** loading; amounts; no-Dose (every row 0 mg plus a prompt to log the first Dose, AC-05b); no-Medicine (no amounts, a message and "Add a Medicine", AC-05); future moment (adds "no future Doses are assumed", AC-09); error (no amounts, "couldn't load your records", "Try again", AC-06). | From SCR-01 (opens the estimate). Back from SCR-02, SCR-03, SCR-04. Confirm or cancel on SCR-08. | Back to SCR-01 (resets to now). To SCR-08 (taps the moment). To SCR-03 (taps a row). To SCR-02 add mode (no-Medicine state). To SCR-04 log mode (no-Dose state). |
| SCR-08 | Moment picker (new) | A date picker (1 January 1900 – 31 December 2100) over the estimate, then optionally a time picker to the minute. The date and time start at the Chosen moment shown before it opened (AC-07). | From SCR-07 (taps the Chosen moment). | Confirm → SCR-07 at the picked moment, fixed. Cancel → SCR-07 unchanged. |

## Flows

### Flow: US-01 — See remaining amounts now

```mermaid
flowchart TD
    nowList["SCR-01 Medicines list"] --> nowAnyMed{"Any Medicine registered?"}
    nowAnyMed -->|no| nowListEmpty["SCR-01 empty state - invites adding the first Medicine, no estimate action"]
    nowAnyMed -->|yes| nowOpen["SCR-01 taps the estimate action"]
    nowOpen --> nowLoad["SCR-07 Estimate view - loading, Chosen moment = now"]
    nowLoad --> nowRead{"Records read?"}
    nowRead -->|no| nowErr["SCR-07 error state - no amounts at all, couldn't load your records"]
    nowErr -->|"taps Try again"| nowLoad
    nowRead -->|yes| nowMedLeft{"Any Medicine still registered?"}
    nowMedLeft -->|"no - the last one was deleted"| nowNoMed["SCR-07 no-Medicine state - no amounts, nothing to estimate yet"]
    nowNoMed -->|"taps Add a Medicine"| nowAddMed["SCR-02 Medicine form - add mode"]
    nowAddMed -->|"saves or leaves"| nowLoad
    nowMedLeft -->|yes| nowAnyDose{"Any Dose logged for any Medicine?"}
    nowAnyDose -->|no| nowNoDose["SCR-07 no-Dose state - every row 0 mg, 0 Doses counted, prompt to log the first Dose, notice in view"]
    nowNoDose -->|"taps Log the first Dose"| nowLogDose["SCR-04 Dose form - log mode, continues as in step 3"]
    nowLogDose -->|"saves, then back from the Dose history, or leaves"| nowLoad
    nowAnyDose -->|yes| nowShow["SCR-07 amounts for now - one row per Medicine, name order, amount in mg, Half-life, Doses counted, notice in view"]
    nowShow -->|"a minute passes, or comes back from another screen"| nowShow
    nowShow -->|"records stop loading"| nowErr
    nowShow -->|back| nowList
```

The Medicines list offers the estimate only while at least one Medicine is registered. With none, it shows step 2's empty state inviting the first Medicine. The estimate opens at now and reads the records. If they cannot be read, it shows no amounts at all, says it couldn't load the records and offers "Try again". The same happens if the records stop loading while the estimate is open. If the last Medicine was deleted while the estimate was open, it shows that there is nothing to estimate and offers "Add a Medicine", which opens the Medicine form and comes back to the estimate. If no Dose has been logged for any Medicine, every row shows 0 mg with 0 Doses counted, and a prompt offers "Log the first Dose". That opens the Dose form. After a save the app shows the Dose history, as in step 3, and back returns to the estimate with the Dose counted. Otherwise there is one row per Medicine, in the Medicines list's order, with its name, Remaining amount in mg, Half-life and number of Doses counted, and the approximation notice is in view. While now is selected, the amounts move with the clock every minute and are recalculated on coming back from another screen. Back returns to the Medicines list. (Confirmed by the owner, 2026-12-16.)

### Flow: US-02 — Choose another moment

```mermaid
flowchart TD
    momNow["SCR-07 Estimate view - Chosen moment = now"] -->|"taps the Chosen moment"| momDate["SCR-08 Moment picker - date, starts at the moment shown, 1 Jan 1900 to 31 Dec 2100"]
    momPicked["SCR-07 Estimate view - a picked moment, fixed"] -->|"taps the Chosen moment"| momDate
    momDate -->|cancels| momUnchanged["SCR-07 unchanged - same Chosen moment"]
    momDate -->|"picks a date"| momTime{"Changes the time too?"}
    momTime -->|"no - keeps the time of the moment shown"| momConfirm["Confirms the pick"]
    momTime -->|"yes"| momTimePick["SCR-08 Moment picker - time, to the minute"]
    momTimePick -->|cancels| momUnchanged
    momTimePick -->|"picks a time"| momConfirm
    momConfirm --> momFuture{"Picked moment later than the phone's clock?"}
    momFuture -->|no| momPast["SCR-07 amounts for the picked moment - only Doses at or before it counted, fixed, Back to now offered"]
    momFuture -->|yes| momFut["SCR-07 amounts for the picked moment - plus the statement that no future Doses are assumed"]
    momFut -->|"the clock passes the picked moment"| momPast
    momPast -->|"taps Back to now"| momNow
    momFut -->|"taps Back to now"| momNow
```

Tapping the Chosen moment above the amounts opens a date picker over the estimate. It starts at the moment shown and runs from 1 January 1900 to 31 December 2100. Cancelling changes nothing. After picking a date, the Medicine taker either keeps the time of the moment shown or goes on to a time picker, to the minute, which can also be cancelled. A confirmed pick fixes the moment: only Doses at or before it are counted, and "Back to now" is offered. If the picked moment is later than the phone's clock, the estimate also states that no future Doses are assumed. That statement disappears as soon as the clock passes the picked moment. "Back to now" returns to now, which follows the clock again. (Confirmed by the owner, 2026-12-16.)

### Flow: US-03 — Check how a value was calculated

```mermaid
flowchart TD
    chkRows["SCR-07 rows - each with its Half-life as entered and the number of Doses counted"] -->|"taps a Medicine's row"| chkHist["SCR-03 Dose history of that Medicine"]
    chkHist -->|"checks the Doses, maybe corrects one or edits the Medicine as in step 3, then back"| chkBack{"Moment before leaving?"}
    chkBack -->|"a picked moment"| chkSame["SCR-07 same picked moment - amounts from the current records"]
    chkBack -->|now| chkNow["SCR-07 now, at the current minute - amounts from the current records"]
    chkHist -->|"deletes the Medicine, as in step 3"| chkList["SCR-01 Medicines list - the estimate is closed, reopening it starts at now"]
```

Every row shows its Half-life as it was entered ("4 hours", "58 days") and the number of Doses counted. Tapping a row opens that Medicine's Dose history (step 3), where the Medicine taker checks the Doses and, if needed, corrects a Dose or the Medicine. Back returns to the estimate. A picked moment is kept, now is still the current minute, and the amounts come from the current records. If they delete the Medicine itself from the Dose history, step 3 takes them to the Medicines list rather than to the estimate. The estimate is then closed, and opening it again starts at now. (Confirmed by the owner, 2026-12-16.)

### Flow: US-04 — Trust that values follow my records

```mermaid
flowchart TD
    trShow["SCR-07 amounts shown"] -->|"taps a row"| trHist["SCR-03 Dose history"]
    trHist -->|"taps a Dose"| trCorrect["SCR-04 Dose form - correct mode"]
    trCorrect -->|"saves a corrected amount or time"| trHistBack["SCR-03 Dose history"]
    trCorrect -->|"deletes the Dose after confirming"| trHistBack
    trHist -->|"Log a Dose, saves"| trHistBack
    trHist -->|"Edit Medicine - new name or Half-life, saves"| trHistBack
    trHistBack -->|back| trRecalc["SCR-07 recalculated - same Chosen moment, new name, Half-life, amount and Doses counted"]
    trHist -->|"Delete Medicine, confirms"| trList["SCR-01 Medicines list - without that Medicine"]
    trList -->|"opens the estimate again"| trNoRow["SCR-07 at now - that Medicine has no row, the others unchanged"]
    trList -->|"it was the last Medicine"| trNoAction["SCR-01 empty state - no estimate action"]
```

From the estimate, a tap on a row opens the Dose history. There the Medicine taker corrects or deletes a Dose (the Dose form in correct mode), logs a new one, or uses "Edit Medicine" to change the name or Half-life. These are step 2–3 screens, unchanged. Back on the estimate, the same Chosen moment shows recalculated amounts, with no restart: the new name, the new Half-life applied to every Dose, and the new number of Doses counted. If they delete the Medicine with its Doses, they land on the Medicines list. The estimate, opened again at now, has no row for it, and the other Medicines' amounts are unchanged. If it was the last Medicine, the list no longer offers the estimate. (Confirmed by the owner, 2026-12-16.)

### Out of scope (no flow drawn)

- **US-05 — Know it is an estimate.** The approximation notice has no path of its own: it is part of every SCR-07 state that shows an amount (the `nowShow`, `nowNoDose`, `momPast`, `momFut` and `trRecalc` nodes), cannot be dismissed, and stays in view while scrolling (AC-15). `screens` places it.
- **US-06 — Keep my estimates private.** A privacy property with no path to draw: no account, no sign-in, nothing sent off the phone, and the estimate is never stored (spec §6.1).

## AC coverage

| AC | Shown by | Notes |
|---|---|---|
| AC-01 | Flow US-01 → `nowOpen` → `nowLoad` → `nowAnyDose` yes → `nowShow` | Opened from SCR-01 at now. A Medicine with no Dose shows 0 mg in the same list; row order is the list's order. The amounts themselves are unit-tested. |
| AC-02 | Flow US-01 → `nowShow` | Doses add up; calculation only, no branch of its own. |
| AC-02b | Flow US-01 → `nowShow` | The amount depends on real elapsed time; a time-zone change has no branch of its own. |
| AC-03 | Flow US-01 → `nowShow` | Rounding and "less than 0.01 mg" / "more than 1,000,000 mg" are display rules inside a row; `screens` and widget tests. |
| AC-04 | Flow US-01 → `nowShow` "a minute passes, or comes back from another screen" → `nowShow`; `nowLogDose` → `nowLoad` | "Now" follows the clock and a Dose logged elsewhere counts on return. |
| AC-05 | Flow US-01 → `nowAnyMed` no → `nowListEmpty`; `nowMedLeft` no → `nowNoMed` → `nowAddMed`; Flow US-04 → `trNoAction` | No way in with no Medicine; the no-Medicine state when the last one is deleted while the estimate is open. |
| AC-05b | Flow US-01 → `nowAnyDose` no → `nowNoDose` → `nowLogDose` | The prompt depends only on whether any Dose exists, not on the Chosen moment. |
| AC-06 | Flow US-01 → `nowRead` no → `nowErr` → "Try again"; `nowShow` "records stop loading" → `nowErr` | No partial amounts, no zeros, no earlier amounts. |
| AC-07 | Flow US-02 → `momDate` → `momTime` → `momConfirm` → `momPast`/`momFut`; "Back to now" → `momNow` | Date range, time kept from the moment shown, fixed moment. Clock-change and time-zone rules are input conversion with no branch of their own (unit tests). |
| AC-08 | Flow US-02 → `momPast` ("only Doses at or before it counted") | Calculation; a moment before every Dose shows 0 mg in the same state. |
| AC-09 | Flow US-02 → `momFuture` yes → `momFut`; `momFut` → `momPast` when the clock passes it | The statement shows only while the moment is in the future. |
| AC-10 | Flow US-03 → `chkRows` → `chkHist` → `chkBack` → `chkSame`/`chkNow` | Half-life as entered and Doses counted per row; the Chosen moment is kept on return. |
| AC-11 | Flow US-01 → `nowShow` | Extreme Half-lives and huge totals still give a normal row; calculation and display rules (unit tests). No error branch per row by design. |
| AC-12 | Flow US-04 → `trHist` → `trCorrect` → `trHistBack` → `trRecalc` | Correct or delete a Dose, come back, recalculated. |
| AC-13 | Flow US-04 → `trHist` "Edit Medicine" → `trHistBack` → `trRecalc` | New name, new Half-life applied to every Dose. |
| AC-14 | Flow US-04 → "Delete Medicine" → `trList` → `trNoRow` | The deleted Medicine has no row; a re-registered namesake starts at 0 mg (the no-Dose rule for that row). |
| AC-15 | N/A: a property of every SCR-07 state that shows an amount (see Out of scope, US-05). | Placed by `screens`; verified by the §6 notice-visibility screen tests. |
| AC-16 | N/A: a privacy property with no path (no account, no transmission). | Covered by steps 2–3's no-network guard tests (spec §6.1). |
