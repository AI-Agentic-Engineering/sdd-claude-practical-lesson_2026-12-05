---
status: draft            # draft | approved
feature_size: "S"
updated_at: "2026-12-05"
---

# UX flows — medicines-register

> User flows for every UI-touching §4 user story, produced by `ux-flows` (after `clarify`, before
> `design`) and read by `design` (evidence for the target-surface + UI-architecture decisions),
> `sequences` (UI-driven flows align on SCR ids), `screens` (details every inventory row) and
> `plan-tests` (the e2e-through-UI paths). **Always markdown + mermaid `flowchart`**, whatever the
> design tool — this artifact is flow-altitude, not visual design.
>
> **Source:** [spec.md](./spec.md) §4 (US-01…US-05), §5 (AC-01…AC-12). **Glossary:** [CONTEXT](../../../CONTEXT.md).
> Interview depth: easy (decisions made by default are listed in the assumptions ledger at the end).
>
> **Superseded in part by dose-log (2026-12-12):** tapping a Medicine on SCR-01 now opens its Dose history, and SCR-02 is reached in edit mode from there; a saved SCR-02 pops the Medicine's id instead of `true` — see dose-log [ADR-0003](../dose-log/adr/0003-open-a-medicines-dose-history-from-the-medicines-list.md) and [`dose-log/ux-flows.md`](../dose-log/ux-flows.md). The flows below are kept as written for step 2.

## Platform decisions

- **Posture:** mobile-first. The owner confirmed it on 2026-12-05. There is no `docs/design-system.md` yet. The architecture map (ADR-0001) targets Android and iOS phones with Material 3. A tablet uses the same flows, stretched.
- **Navigation shape:** SCR-01 (Medicines list) is the app's home and the only starting point in this slice. Navigation is one level deep: list → form → back to the list. This slice adds no tabs or menu. How the list will sit next to the Dose log and Estimate view (steps 3–4) is **`design` input**, not decided here.
- **Modality:** adding and editing happen on one full-screen form opened over the list, not in a dialog. It is a single form, not a step-by-step wizard, because there are only two inputs: the name, and the Half-life with its unit.
- **One form, two modes:** add mode starts empty. Edit mode starts filled with the Medicine's current values. Both modes run the same checks and give the same explanations (AC-08b).
- **Leaving without saving:** the phone's back gesture or button, or the form's own cancel, returns to the list and discards what was typed. The app does not ask "discard changes?" first (AC-10).
- **Errors stay on the form:** a rejected save never leaves SCR-02. The explanation appears on the form and what was typed stays there (AC-02, AC-03, AC-04, AC-08, AC-08b).
- **After a successful save**, the app returns to SCR-01, shows a short "saved" confirmation, and the Medicine appears in its sorted place (AC-01, AC-07).
- **Out of this slice's flows:** deleting a Medicine (step 3, Dose log) and any Remaining amount display (step 4).

## Screen inventory

| ID | Screen | Purpose | Entry | Exit |
|---|---|---|---|---|
| SCR-01 | Medicines list | The app's home. Shows every registered Medicine with its Half-life, in the unit entered, sorted by name ignoring letter case. When nothing is registered, it shows an empty state with a shortcut to add the first Medicine. **Backup warning:** if iOS could not exclude the database from backups at launch, a warning at the top reads "Your Medicines may be included in iCloud backups." It shows above both the filled list and the empty state, stays for the rest of that launch, and goes when a later launch succeeds ([ADR-0003](./adr/0003-keep-medicine-data-in-the-os-sandbox-excluded-from-backups.md) failure policy, added by review R-1). | App launch: first launch, a reopen, or after a force-quit or phone restart. Return from SCR-02 after a save (with a confirmation) or after leaving without saving. | To SCR-02 in add mode (the add action, or the empty-state shortcut). To SCR-02 in edit mode (tapping a Medicine). |
| SCR-02 | Medicine form | Enter a new Medicine (add mode) or change an existing one (edit mode): the name and the Half-life, a positive number of hours or days. Explains a rejected save on the form and keeps the input. | From SCR-01 (add action, empty-state shortcut, or tapping a Medicine). | To SCR-01 after a successful save, or after leaving without saving. |

## Flows

### Flow: US-01 — Register a medicine

```mermaid
flowchart TD
    regList["SCR-01 Medicines list"] -->|"taps add, or the add-first shortcut on the empty list"| regForm["SCR-02 Medicine form - add mode, empty"]
    regForm -->|leaves without saving| regDiscard["SCR-01 Medicines list - nothing added"]
    regForm -->|types name and Half-life, taps save| regValid{"Name and Half-life valid?"}
    regValid -->|"a field is invalid: Half-life empty, zero, negative or text, or name blank or over 100 characters"| regFieldErr["SCR-02 stays open - explains each invalid field, input kept"]
    regValid -->|both valid| regDup{"Name already used, ignoring letter case and surrounding spaces?"}
    regDup -->|yes| regDupErr["SCR-02 stays open - a Medicine with that name already exists, input kept"]
    regDup -->|no| regSaved["SCR-01 Medicines list - saved confirmation, new Medicine in its sorted place"]
    regFieldErr -->|corrects and taps save again| regValid
    regDupErr -->|corrects and taps save again| regValid
    regFieldErr -->|leaves without saving| regDiscard
    regDupErr -->|leaves without saving| regDiscard
```

From the Medicines list, the Medicine taker taps add, or uses the shortcut shown when the list is empty, and lands on an empty Medicine form. If they leave without saving, they are back on the list and nothing was added. When they tap save, the app first checks the two inputs. If the Half-life is empty, zero, negative or text, or the name is blank or longer than 100 characters, the form stays open, explains each problem, and keeps what they typed so they can fix it and save again. Then it checks the name against the existing Medicines, ignoring letter case and surrounding spaces. If the name is taken, the form stays open with an "already exists" explanation and keeps the input. If both checks pass, the app returns to the list, shows a saved confirmation, and the new Medicine appears in its sorted place. From any error state they can still leave without saving, and nothing is added.

### Flow: US-02 — See my medicines

```mermaid
flowchart TD
    seeOpen(["Opens the app - first launch, reopen, or after a force-quit or phone restart"]) --> seeList["SCR-01 Medicines list"]
    seeReturn(["Returns from SCR-02 after a save or after leaving"]) --> seeList
    seeList --> seeAny{"Any Medicine registered?"}
    seeAny -->|no| seeEmpty["SCR-01 empty state - no Medicine registered yet, shortcut to add the first one"]
    seeAny -->|yes| seeFilled["SCR-01 every Medicine with its Half-life in the unit entered, sorted by name ignoring letter case"]
    seeEmpty -->|takes the shortcut| seeAdd["SCR-02 Medicine form - add mode, continues in Flow US-01"]
    seeFilled -->|taps add| seeAdd
    seeFilled -->|taps a Medicine| seeEdit["SCR-02 Medicine form - edit mode, continues in Flow US-03"]
```

The Medicine taker reaches the Medicines list in two ways. One is by opening the app, which includes the first launch and reopening it after closing it completely or restarting the phone. The other is by coming back from the form. If no Medicine is registered, the list says so and offers a shortcut straight to adding the first one. Otherwise it shows every registered Medicine with its Half-life in the unit they entered (hours or days), sorted by name ignoring letter case, so "Amiodarone", "Ibuprofen" and "paracetamol" appear in that order. From the filled list they can tap add to register another Medicine (Flow US-01) or tap a Medicine to correct it (Flow US-03).

### Flow: US-03 — Correct a medicine

```mermaid
flowchart TD
    corList["SCR-01 Medicines list"] -->|taps a Medicine| corForm["SCR-02 Medicine form - edit mode, filled with its current name and Half-life"]
    corForm -->|leaves without saving| corDiscard["SCR-01 Medicines list - the Medicine keeps its previous values"]
    corForm -->|changes name or Half-life, taps save| corValid{"Name and Half-life valid?"}
    corValid -->|a field is invalid, same rules as adding| corFieldErr["SCR-02 stays open - same explanation as when adding, edit kept, stored values unchanged"]
    corValid -->|both valid| corDup{"Name used by another Medicine, ignoring letter case?"}
    corDup -->|yes| corDupErr["SCR-02 stays open - a Medicine with that name already exists, both Medicines unchanged"]
    corDup -->|"no, or only the letter case of its own name changed"| corSaved["SCR-01 Medicines list - saved confirmation, the same Medicine updated in place, listed once with its new values in its sorted place"]
    corFieldErr -->|corrects and taps save again| corValid
    corDupErr -->|corrects and taps save again| corValid
    corFieldErr -->|leaves without saving| corDiscard
    corDupErr -->|leaves without saving| corDiscard
```

From the Medicines list, the Medicine taker taps a Medicine and lands on the form in edit mode, filled with that Medicine's current name and Half-life. If they leave without saving, they are back on the list and the Medicine keeps its previous values. When they save, the same checks as in adding apply. An invalid name or Half-life keeps the form open with the same explanation as when adding, and the stored Medicine is unchanged. A new name that belongs to a different Medicine, ignoring letter case, is refused with "already exists", and neither Medicine changes. If the new name differs from the Medicine's own name only in letter case, the save goes through. A valid save returns to the list with a saved confirmation. The list then shows that same Medicine once, with its new values, in its sorted place. Nothing is left under the old name or old Half-life, and no second Medicine appears. From any error state they can still leave without saving, and nothing changes.

### Out of scope (no flow drawn)

- **US-04 — Keep my medicines.** This is a durability property and has no screen of its own. What the Medicine taker sees is the list after reopening the app, and that is Flow US-02's app-open entry (`seeOpen` → `seeFilled`). Durability itself is tested in the data layer and with the restart test from spec §6.
- **US-05 — Keep my medicines private.** This is a privacy property: there is no account, no sign-in, and nothing is sent off the phone, so there is no path to draw. It has one visible state. If iOS could not exclude the database from backups, SCR-01 shows the backup warning for that launch (see the screen inventory; added by review R-1). That warning is a state of SCR-01, not a separate flow.

## AC coverage

| AC | Shown by | Notes |
|---|---|---|
| AC-01 | Flow US-01 → `regValid` both valid → `regDup` no → `regSaved` | Confirmation is shown on return to SCR-01; the Medicine appears with its Half-life. |
| AC-02 | Flow US-01 → `regValid` "a field is invalid" → `regFieldErr` | Half-life explanation: a positive number of hours or days. Input kept. |
| AC-03 | Flow US-01 → `regValid` "a field is invalid" → `regFieldErr` | Name explanation: required, at most 100 characters. Spaces only count as empty. Input kept. Both fields' explanations can show at once. |
| AC-04 | Flow US-01 → `regDup` yes → `regDupErr` | The comparison ignores letter case and surrounding spaces ("ibuprofen " matches "Ibuprofen"). |
| AC-05 | Flow US-02 → `seeAny` yes → `seeFilled` | Each Half-life is shown in the unit entered, sorted by name ignoring letter case. |
| AC-06 | Flow US-02 → `seeAny` no → `seeEmpty` → `seeAdd` | The empty state offers a direct path to adding the first Medicine. |
| AC-07 | Flow US-03 → `corValid` both valid → `corDup` no → `corSaved` | "Ibuprofen" listed once with its new Half-life of 4 hours. |
| AC-08 | Flow US-03 → `corDup` yes → `corDupErr` (rename to another Medicine's name); `corDup` "no, or only the letter case of its own name changed" → `corSaved` (own case change) | Both halves of the AC are explicit branches. |
| AC-08b | Flow US-03 → `corValid` "a field is invalid" → `corFieldErr` | Same explanation as when adding. Stored values unchanged. |
| AC-09 | Flow US-03 → `corSaved` | The same Medicine is updated in place, listed once, with no leftover old entry. That Doses and estimates follow the edit is checked in steps 3–4 (spec §1 handover). |
| AC-10 | Flow US-01 → `regForm`/`regFieldErr`/`regDupErr` "leaves without saving" → `regDiscard`; Flow US-03 → `corForm`/`corFieldErr`/`corDupErr` → `corDiscard` | No "discard changes?" prompt (see the platform decisions). |
| AC-11 | Flow US-02 → `seeOpen` (after a force-quit or phone restart) → `seeFilled` | The UI side only. Durability itself is tested in the data layer and with the spec §6 restart test. |
| AC-12 | No flow: this is a privacy property (no account, no transmission). Its one visible state is the SCR-01 backup warning when iOS could not exclude the database from backups (added by review R-1). | Verified by `design` (§6.1 security review), the manifest test, release checks RC-6 to RC-8, and the widget tests for the warning (`medicines_list_screen_test.dart`). |

## Assumptions ledger (easy depth)

Defaults chosen instead of asked. The owner accepted all seven on 2026-12-05.

1. **One form for add and edit** (SCR-02 in two modes) instead of two separate screens, because the checks and explanations are identical (AC-08b).
2. **Full-screen form, not a dialog.** This suits a phone keyboard, and back/cancel is the natural way out.
3. **Leaving the form discards silently**, with no "discard changes?" prompt. The form has two fields, so retyping costs little, and AC-10 asks only that nothing is saved.
4. **A saved confirmation is shown after edits too** (AC-07), not only after adds (AC-01), so the feedback is the same in both modes.
5. **Tapping a Medicine in the list opens it for editing.** There is no separate detail screen, because a Medicine has nothing to show beyond its name and Half-life in this slice.
6. **The add action is always available on the list**, and the empty state also offers its own shortcut (AC-06).
7. **Name checks run on the trimmed name.** Surrounding spaces are ignored for "blank" (AC-03) and for "already exists" (AC-04). Whether the stored name is trimmed is `design`/`data-model`'s call.
