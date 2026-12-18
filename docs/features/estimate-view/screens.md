---
status: draft            # draft | approved
feature_size: "S"
tool: "code"
updated_at: "2026-12-17"
---

# Screens — estimate-view

> The canonical **screen manifest** — every screen in every state — produced by `screens` (between
> `api` and `tasks`) and read by `tasks` (each `ui` task cites SCR ids + states), `implement`
> (builds the screen to the declared states) and `review` (the built screen must match this).
> Downstream stages reference **only this manifest** — never the raw Figma / `.pen` file.

## Source

- **Tool:** code. There is no `docs/design-system.md`, so this is the default, not a failed design tool. `/sdd:design-system` can record the choice later.
- **File:** inline wireframes below.
- **Component inventory used:** the Material 3 widgets of the Flutter SDK, plus `lib/core/widgets/` (today only `EmptyStateMessage`), as named in the [architecture map § Frontend / UI foundation](../../architecture-map.md#frontend--ui-foundation). Colours and text styles come only from the theme in `lib/app.dart`.
- **Derived from:** [ux-flows.md](./ux-flows.md) (screen inventory), [spec.md](./spec.md) §5, [sad.md](./sad.md) §6 and §8. There is no `contracts/` folder, because the app has no API. The error states come from the ACs and the §6 branches.
- **Interview depth:** easy. The owner's choices and the accepted defaults are in the ledger at the end.

Times in the wireframes are examples. The app uses the phone's own date and time formats.

## Screens

### SCR-01 — Medicines list (shipped, changed)

The main change is one `IconButton` in the app bar: icon `Icons.hourglass_bottom`, tooltip "Remaining amounts", placed left of "Log a Dose". It pushes `AppPaths.estimate`. The error state also gets a "Try again" button (review R-4), because the Medicines are no longer read again automatically after a failure. Everything else on the screen stays as shipped, including the iCloud backup warning.

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default | At least one Medicine is registered (AC-01, AC-05). The estimate action is shown | `AppBar`, `IconButton` (estimate, new here), `IconButton` (Log a Dose), `ListView`, `ListTile`, `FloatingActionButton` | wireframe SCR-01 default |
| loading | The Medicines are being read. No estimate action, because it is not yet known whether a Medicine exists | `CircularProgressIndicator` | shipped, unchanged |
| empty | No Medicine is registered (AC-05, flow US-04 `trNoAction`). No estimate action | `EmptyStateMessage` ("No Medicine registered yet", "Add your first Medicine") | shipped, unchanged |
| error | The Medicines cannot be read. No estimate action. "Try again" reads them again and shows the loading state meanwhile | `LoadFailureMessage` ("Couldn't load your Medicines.", "Try again") | shipped, changed (review R-4) |

```text
SCR-01 default
+--------------------------------------+
| Medicines                 [⧗]  [pill]|   [⧗] = "Remaining amounts" (new)
+--------------------------------------+
| Ibuprofen                            |
| 4 hours                              |
| Paracetamol                          |
| 2 hours                              |
|                                  (+) |
+--------------------------------------+
```

### SCR-02 — Medicine form (shipped, unchanged)

Reached in add mode from the SCR-07 no-Medicine state. Nothing is built here in this slice. The full behaviour is in [`medicines-register/ux-flows.md`](../medicines-register/ux-flows.md). The rows below only record what the round trip relies on.

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default | Add mode, opened with "Add a Medicine" (AC-05) | `TextField`, `SegmentedButton`, `FilledButton`, `TextButton` | shipped, unchanged |
| validation | A rejected name or Half-life (step 2) | `TextField` error text | shipped, unchanged |
| error | The save fails (step 2) | `Text` ("Couldn't save your Medicine. Please try again.") | shipped, unchanged |
| loading / empty | N/A: add mode reads no record before it is shown | — | — |

### SCR-03 — Dose history (shipped, unchanged)

Reached from a row of SCR-07 (AC-10). Nothing is built here in this slice. The full behaviour is in [`dose-log/ux-flows.md`](../dose-log/ux-flows.md).

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default | The Medicine has Doses (AC-10, AC-12) | `AppBar`, `IconButton`, `ListView`, `ListTile`, `FloatingActionButton` | shipped, unchanged |
| loading | The Doses are being read | `CircularProgressIndicator` | shipped, unchanged |
| empty | The Medicine has no Dose (a row with 0 Doses counted can lead here) | `EmptyStateMessage` | shipped, unchanged |
| error | The Doses cannot be read | `Text` ("Couldn't load the Doses.") | shipped, unchanged |

### SCR-04 — Dose form (shipped, unchanged)

Reached in log mode from the SCR-07 no-Dose state (AC-05b). Nothing is built here in this slice. The full behaviour is in [`dose-log/ux-flows.md`](../dose-log/ux-flows.md).

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default | Log mode, opened with "Log the first Dose" (AC-05b) | `DropdownButton`, `TextField`, `InputDecorator`, `IconButton`, `FilledButton`, `TextButton` | shipped, unchanged |
| validation | No Medicine chosen, an invalid amount or a future time (step 3) | `InputDecorator` / `TextField` error text | shipped, unchanged |
| empty | No Medicine is registered (step 3) | `EmptyStateMessage` | shipped, unchanged |
| error | The Medicines cannot be read, or the save fails (step 3) | `Text` | shipped, unchanged |
| loading | N/A: log mode has no loading state of its own in step 3 | — | — |

### SCR-07 — Estimate view (new)

App-bar title: "Remaining amounts". The back arrow returns to SCR-01 and resets the Chosen moment to now (AC-10).

**Parts of the screen**

| Part | Content | Component |
|---|---|---|
| Moment header | With now selected: title "Now", subtitle the current date and minute. With a picked moment: title that date and minute, subtitle "Picked moment", and a "Back to now" button. Tapping the header opens SCR-08. The date and time read as in the Dose history ("Mar 14, 2026 · 10:30 AM"), in the phone's current local time (AC-01, AC-07) | `ListTile` with leading `Icon(Icons.edit_calendar)`; `TextButton` as trailing |
| Future statement | "No future Doses are assumed. Only Doses already logged are counted." (AC-09) | `ListTile` with leading `Icon(Icons.update)` |
| Row | Title: the Medicine's name as plain text. Below it the amount in larger text, then "Half-life 4 hours · 1 Dose counted" ("0 Doses counted", "2 Doses counted"). A tap opens SCR-03 for that Medicine (AC-10) | `ListTile` with trailing `Icon(Icons.chevron_right)` |
| Notice | "These amounts are approximations from a simple half-life model, not measured values and not medical advice." With enlarged text it starts with the safety clause instead: "Not medical advice. These amounts are approximations from a simple half-life model, not measured values." (review R-5). There is no close control (AC-15) | `NEW: ApproximationNotice` |

**States**

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| loading | The first read of the Medicines and Doses, or the read after "Try again". No moment, rows or notice. Picking a moment, a minute tick and coming back from another screen do **not** show it, because the records are already in memory (sad §4) | `AppBar`, `CircularProgressIndicator` | wireframe SCR-07 loading |
| default (amounts, now) | Records read, at least one Medicine, at least one Dose logged for any Medicine, now selected (AC-01 – AC-04, AC-11 – AC-14). One row per Medicine, in the Medicines list's order | Moment header, rows in a `ListView`, `ApproximationNotice` | wireframe SCR-07 default |
| picked moment | A moment is picked and is not later than the current minute (AC-07, AC-08) | As default, plus `TextButton` "Back to now" | wireframe SCR-07 picked |
| future moment | A moment is picked and is later than the current minute (AC-09). It becomes "picked moment" when the clock reaches the picked minute, with no tap | As picked moment, plus the future statement | wireframe SCR-07 future |
| no-Dose | At least one Medicine, and no Dose logged for **any** Medicine (AC-05b). Every row shows "0 mg" and "0 Doses counted". This does not depend on the Chosen moment, so it combines with now, picked and future | As the matching moment state, plus `EmptyStateMessage` ("No Dose logged yet", "Log the first Dose") above the rows | wireframe SCR-07 no-Dose |
| no-Medicine (empty) | The last Medicine is gone while the estimate is open (AC-05). No moment, rows or notice | `EmptyStateMessage` ("Nothing to estimate until you register a Medicine.", "Add a Medicine") | wireframe SCR-07 no-Medicine |
| error | The Medicines or the Doses cannot be read, on opening or later (AC-06). No moment, rows or notice, and never an earlier amount. "Try again" re-reads both | `LoadFailureMessage` ("Couldn't load your records.", "Try again") | wireframe SCR-07 error |
| success | N/A: the screen only reads. "Dose saved" and "Medicine saved" belong to the round trips below | — | — |
| validation | N/A: there is no typed input on this screen. The moment is constrained in SCR-08 | — | — |
| row error | N/A by design: no row has an error state of its own (AC-11) | — | — |

**Amount text in a row** (AC-03, AC-11; the rule order is in sad §8)

| Case | Shown |
|---|---|
| No Dose counted | "0 mg" |
| Above 1,000,000 mg | "more than 1,000,000 mg" |
| Under 0.01 mg with at least one Dose counted | "less than 0.01 mg" |
| Otherwise | two decimals without trailing zeros: "12.5 mg", "0.37 mg" |

**Layout rules**

- **The notice sits in the `Scaffold.bottomNavigationBar` slot at every width**, across the full width and inside the safe area. Scrolling cannot move it, and a "Dose saved" or "Medicine saved" snackbar appears above it instead of covering it (AC-15).
- **The notice takes at most 40% of the screen height.** If it ever needs more, at a very large text size, it scrolls inside that height with a visible scrollbar (review R-1). It then starts with "Not medical advice.", so the safety clause is in view without scrolling at every text size up to 3.2 (review R-5).
- **Narrow (body under 600 dp wide):** the moment header, then the future statement when it applies, stay fixed above the list. The rows scroll. The no-Dose prompt is the first item of the list.
- **Narrow with enlarged text, or a body under 320 dp high:** there is no room for a fixed header, so the header scrolls in one list with the rows (review R-1).
- **Wide (body at least 600 dp wide, after the safe area):** two panes. The left pane is 280 dp wide and holds the moment header, the future statement and the no-Dose prompt. It scrolls on its own if its content is too tall. The rows scroll in the right pane.
- **Enlarged text (the phone's text size above normal), at every width:** the future statement comes first, above the moment, so that it is in view as soon as the moment is shown (AC-09). The statement and the notice use the full width, without their icons, in `bodyMedium`.
- The loading, no-Medicine and error states are centred at every width.
- The amount is below the name, not in the `ListTile` trailing slot. "more than 1,000,000 mg" at a large text size could fill the whole row there, which `ListTile` rejects with an error.
- There is no share, export or edit control (spec §3, §6.1).

**Round trips**

- "Add a Medicine" opens SCR-02. After a save, SCR-07 shows the "Medicine saved" snackbar, as SCR-01 does.
- "Log the first Dose" opens SCR-04. After a save, "Dose saved" is shown and that Medicine's SCR-03 opens. Back returns to SCR-07.
- The Chosen moment is kept on both round trips, and on a visit to SCR-03 (AC-10).

```text
SCR-07 loading                           SCR-07 error
+--------------------------------------+ +--------------------------------------+
| <- Remaining amounts                 | | <- Remaining amounts                 |
+--------------------------------------+ +--------------------------------------+
|                                      | |                                      |
|                 ( o )                | |      Couldn't load your records.     |
|                                      | |             [ Try again ]            |
|                                      | |                                      |
+--------------------------------------+ +--------------------------------------+

SCR-07 default (amounts, now)            SCR-07 picked moment
+--------------------------------------+ +--------------------------------------+
| <- Remaining amounts                 | | <- Remaining amounts                 |
+--------------------------------------+ +--------------------------------------+
| [cal] Now                            | | [cal] Mar 1, 2026 ·    [Back to now] |
|       Mar 14, 2026 · 4:00 PM         | |       10:30 AM                       |
|--------------------------------------| |       Picked moment                  |
| Ibuprofen                          > | |--------------------------------------|
| 25 mg                                | | Ibuprofen                          > |
| Half-life 4 hours · 1 Dose counted   | | 12.5 mg                              |
|                                      | | Half-life 4 hours · 1 Dose counted   |
| Paracetamol                        > | |                                      |
| 0 mg                                 | | Paracetamol                        > |
| Half-life 2 hours · 0 Doses counted  | | 0 mg                                 |
|            (rows scroll)             | | Half-life 2 hours · 0 Doses counted  |
+--------------------------------------+ +--------------------------------------+
| (i) These amounts are approximations | | (i) These amounts are approximations |
|     from a simple half-life model,   | |     from a simple half-life model,   |
|     not measured values and not      | |     not measured values and not      |
|     medical advice.                  | |     medical advice.                  |
+--------------------------------------+ +--------------------------------------+

SCR-07 future moment                     SCR-07 no-Dose (here with now)
+--------------------------------------+ +--------------------------------------+
| <- Remaining amounts                 | | <- Remaining amounts                 |
+--------------------------------------+ +--------------------------------------+
| [cal] Mar 20, 2026 ·   [Back to now] | | [cal] Now                            |
|       4:00 PM                        | |       Mar 14, 2026 · 4:00 PM         |
|       Picked moment                  | |--------------------------------------|
| [fut] No future Doses are assumed.   | |          No Dose logged yet          |
|       Only Doses already logged are  | |       [ + Log the first Dose ]       |
|       counted.                       | |                                      |
|--------------------------------------| | Ibuprofen                          > |
| Ibuprofen                          > | | 0 mg                                 |
| less than 0.01 mg                    | | Half-life 4 hours · 0 Doses counted  |
| Half-life 4 hours · 1 Dose counted   | |            (rows scroll)             |
+--------------------------------------+ +--------------------------------------+
| (i) These amounts are approximati... | | (i) These amounts are approximati... |
+--------------------------------------+ +--------------------------------------+
   (the notice is shortened only in these wireframes; the app shows it in full)

SCR-07 no-Medicine
+--------------------------------------+
| <- Remaining amounts                 |
+--------------------------------------+
|                                      |
|      Nothing to estimate until       |
|       you register a Medicine.       |
|         [ + Add a Medicine ]         |
|                                      |
+--------------------------------------+

SCR-07 wide (body at least 600 dp), here with a future moment
+------------------------------------------------------------------------------+
| <- Remaining amounts                                                         |
+---------------------------+--------------------------------------------------+
| [cal] Mar 20, 2026 ·      | Ibuprofen                                      > |
|       4:00 PM             | less than 0.01 mg                                |
|       Picked moment       | Half-life 4 hours · 1 Dose counted               |
|            [Back to now]  |                                                  |
| [fut] No future Doses are | Paracetamol                                    > |
|       assumed. Only Doses | 0 mg                                             |
|       already logged are  | Half-life 2 hours · 0 Doses counted              |
|       counted.            |                  (rows scroll)                   |
+---------------------------+--------------------------------------------------+
| (i) These amounts are approximations from a simple half-life model, not      |
|     measured values and not medical advice.                                  |
+------------------------------------------------------------------------------+
```

In the 280 dp left pane, "Back to now" goes on its own line below the moment, because the pane is too narrow for both side by side.

### SCR-08 — Moment picker (new)

Two standard Material dialogs over SCR-07, one after the other. OK on the date always opens the time picker, which starts at the time of the moment shown before the pick. Keeping the time is therefore one OK (owner decision).

| State | Trigger / condition | Components (from the inventory) | Source-ref |
|---|---|---|---|
| default (date) | The moment header is tapped (AC-07). Starts at the date of the moment shown. Runs from 1 January 1900 to 31 December 2100 | `showDatePicker` | wireframe SCR-08 date |
| time | OK on the date (AC-07). Starts at the time of the moment shown. OK fixes the moment, even if nothing was changed and it is the current minute | `showTimePicker` | wireframe SCR-08 time |
| validation | A date typed in the date picker's own text mode is malformed or out of range (AC-07 range). The picker shows its built-in message and does not continue | `showDatePicker` (built-in "Invalid format." / "Out of range.") | built in |
| cancelled | Cancel, back or a tap outside, on either dialog. SCR-07 is unchanged, even if a date had been chosen (flow US-02 `momUnchanged`) | — (the dialog closes) | — |
| loading / empty / error | N/A: the dialogs read no records and save nothing | — | — |

- **Start date:** limited to the allowed range before the picker opens. A moment picked at the edge of the range can fall on the day outside it after a time-zone change, and `showDatePicker` fails on a start date outside its range.
- **Clock changes:** no message is shown. A repeated or skipped local time follows the AC-07 rule, and the header shows the resulting moment.
- The dialogs adapt to a wide or sideways screen by themselves.

```text
SCR-08 date                              SCR-08 time
+--------------------------------------+ +--------------------------------------+
|  Select date                         | |  Select time                         |
|  Sat, Mar 14                   [pen] | |      [ 10 ] : [ 30 ]   (AM) ( PM )   |
|  March 2026                    <  >  | |                                      |
|  S   M   T   W   T   F   S           | |             (clock dial)             |
|  1   2   3   4   5   6   7           | |                                      |
|  8   9  10  11  12  13 (14)          | |                                      |
|  ...                                 | |                                      |
|                     Cancel     OK    | | [kbd]               Cancel     OK    |
+--------------------------------------+ +--------------------------------------+
        OK -> the time picker                OK -> SCR-07 at the picked moment
```

## New components

| Component | Why no existing primitive fits | Registered in design-system |
|---|---|---|
| `ApproximationNotice` | Material's `MaterialBanner` requires at least one action, and the notice must have no dismiss control (AC-15). `EmptyStateMessage` is centred and needs a button. SCR-01's backup warning is private to that screen and coloured as an error. It is a small `Material` + `ListTile` (leading `Icon(Icons.info_outline)`, `surfaceContainer` colour) in `estimate/presentation` | pending (there is no `docs/design-system.md` yet) |
| `LoadFailureMessage` | `EmptyStateMessage` is for "nothing here yet" and has an add icon. A failed read needs a plain "Try again". Shared by SCR-01 and SCR-07 in `lib/core/widgets/` (review R-4) | pending (there is no `docs/design-system.md` yet) |

## Notes for `tasks`

- The header must show a date and time as `formatDoseTime` does, but that helper is in `doses/presentation`, and sad §8 allows `estimate` to import only `formatHalfLife` as a display helper. `tasks` should plan the shared home for it (for example `lib/core/time/`) rather than a copy.
- Screen tests for the notice (spec §6) cover the default, picked, future and no-Dose states, at a narrow and a wide size, with 20 Medicines scrolled to the end.

## Assumptions ledger (easy depth)

Asked and decided by the owner on 2026-12-17:

1. **Time step in SCR-08:** the time picker always follows the date picker, set to the time shown before. OK keeps it, Cancel leaves the estimate unchanged.
2. **Wide layout of SCR-07:** two panes from 600 dp, with a 280 dp left pane. The notice is across the bottom at every width.

Defaults shown to the owner and accepted on 2026-12-17:

3. SCR-01's estimate action is an hourglass icon left of "Log a Dose", labelled "Remaining amounts". It is hidden while loading, on error and with no Medicine.
4. The SCR-07 title is "Remaining amounts".
5. A row shows the name, the amount in larger text, then "Half-life … · N Doses counted", with an arrow.
6. The notice text is the sentence given in SCR-07, pinned at the bottom.
7. The no-Dose prompt is above the 0 mg rows (in the left pane when wide).
8. The loading, error and no-Medicine states hide the moment, the rows and the notice.

Smaller defaults added while writing, not asked separately: the header wording ("Now", "Picked moment", "Back to now"), the future-statement, no-Dose, no-Medicine and error texts, the icons other than the hourglass, and the start-date limit in SCR-08.
