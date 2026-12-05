---
status: Draft
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead", "Security Lead"]
updated_at: "2026-12-05"
feature_size: "S"
---

# Spec — dose-log

> **Glossary:** [CONTEXT](../../../CONTEXT.md) (project-wide; no feature-level CONTEXT.md)
> **Idea source:** [idea brief](../../idea-brief.md) (§2–§7, outcome ready-for-specify) and the whole-product spec [`medicine-level-tracker/spec.md`](../medicine-level-tracker/spec.md), which this slice refines
> **Reference module / docs / channels used:** [`docs/roadmap.md`](../../roadmap.md) step 3, [`docs/architecture-map.md`](../../architecture-map.md), and the step-2 [`medicines-register/spec.md`](../medicines-register/spec.md) §1 handover with its [`ux-flows.md`](../medicines-register/ux-flows.md). No other channels.

## 1. Context

The Medicine taker wants to know how much of each Medicine is still in their body at a Chosen moment (idea brief §2, owner-reported). Every estimate is built from two inputs. The first, the Medicines with their Half-lives, is covered by step 2 (`medicines-register`). This slice covers the second: the Doses. The Medicine taker logs every Dose they take (which Medicine, how many mg, and when), sees the Dose history of each Medicine, fixes or removes a Dose they got wrong, and deletes a Medicine together with its Doses once they confirm a warning. The product serves one person only (brief §3).

There is no external trigger or deadline (brief §4). This slice comes now because it is step 3 of the roadmap. Step 2 gives every Dose a registered Medicine to belong to, and step 4 (Estimate view) adds up the Doses logged here.

**Committed approach.** The Medicine taker picks one of their registered Medicines, types the amount in mg and keeps the current time, or picks an earlier date and time. A Dose can only be logged for a time that has already passed. Each Dose stays tied to the same Medicine it was logged for, so it still belongs to that Medicine after a rename or a Half-life change. The Dose history of a Medicine lists its Doses newest first. Deleting a Medicine first warns how many Doses will go with it, and removes both only after the Medicine taker confirms, so no Dose is ever left without its Medicine. Nothing leaves the phone and there is no account (brief §5).

**Traceability.** This spec refines part of the whole-product spec, following the roadmap decision to re-cut it into one feature per step (roadmap D1, decided 2026-12-05):
- parent US-02 → US-01; parent AC-04, AC-05, AC-06 and AC-07 → AC-01, AC-03, AC-04 and AC-05;
- the Dose part of parent US-04 and parent AC-14 (correct or delete a Dose) → US-03, AC-09 – AC-11;
- the Medicine-deletion part of parent US-04 and parent AC-15 → US-04, AC-12 and AC-13;
- parent US-06 for Doses → US-05 and US-06; parent AC-18 → AC-14; parent AC-17 → AC-15.

The step-2 handover (`medicines-register` spec §1) asks this slice to carry an AC showing that Doses follow a Medicine that was renamed or given a new Half-life; that is AC-08. **Handover to step 4:** parent AC-14 also requires every Remaining amount to reflect a corrected or deleted Dose, and AC-12 here deletes a Medicine with its Doses. This slice only guarantees the Dose history. The Estimate view spec must carry ACs showing that Remaining amounts follow corrected, deleted and Medicine-deleted Doses. The owner-required constraints from brief §5 (a mobile app, mg as the unit, a simple half-life model, no reminders) carry over unchanged.

## 2. Goals

- Logging a Dose is quick enough that the Medicine taker records every Dose they take, so later estimates are complete.
- The Dose history is a correct record: amounts that are not a positive number of mg and future times are rejected (there is no upper limit on the amount), and a mistake can be corrected or removed in place.
- Every Dose belongs to a registered Medicine, and the Doses stay on the phone, private and intact across closing the app and restarting the phone.

## 3. Non-goals

- **Showing or recalculating the Remaining amount.** It belongs to step 4 (Estimate view), including how corrections and deletions made here change it.
- **Reminders, schedules or planned Doses.** The owner excluded reminders (brief §5), and a Dose is an intake that already happened (CONTEXT), never a plan.
- **Units other than mg.** The owner fixed mg as the unit (brief §5).
- **Moving a Dose to another Medicine.** A Dose logged under the wrong Medicine is deleted and logged again, which keeps correcting a Dose to its amount and time.
- **Import, export, sync or backup of Doses.** The product is for one Medicine taker on their own phone (brief §3, §5).

## 4. User stories

### US-01: Log a dose

**As a** Medicine taker
**I want** to record each Dose I take (which Medicine, the amount in mg, the date and time), as many times as I take it
**So that** every intake counts towards my later estimates

### US-02: See a medicine's dose history

**As a** Medicine taker
**I want** to see every Dose I logged for a Medicine, newest first
**So that** I can check that my record is complete and spot a mistake

### US-03: Correct or delete a dose

**As a** Medicine taker
**I want** to change the amount or time of a Dose, or delete a Dose I logged by mistake
**So that** a typing mistake doesn't distort my record or my later estimates

### US-04: Delete a medicine with its doses

**As a** Medicine taker
**I want** to delete a Medicine I no longer track, after being warned that its Doses go with it
**So that** my list stays tidy without leaving Doses that belong to nothing

### US-05: Keep my doses

**As a** Medicine taker
**I want** my Doses to remain in the app after I close it or restart my phone
**So that** I never lose my history

### US-06: Keep my doses private

**As a** Medicine taker
**I want** my Doses to stay on my phone only
**So that** nobody else learns when and how much medicine I take

## 5. Acceptance criteria

### AC-01 (US-01) — happy path

**Given** the Medicine taker has registered "Ibuprofen"
**When** they log a 250 mg Dose of "Ibuprofen" at 08:00 today, and later another 250 mg Dose at 14:00 today
**Then** the app confirms each Dose is saved, and both appear in the Dose history of "Ibuprofen"

### AC-02 (US-01) — happy path (when the Dose was taken)

**Given** the Medicine taker starts logging a Dose of "Ibuprofen" at 09:41
**When** they enter the amount and save without changing the date or time
**Then** the Dose is logged for 09:41 today, even if they save at 09:44: the default is the time the form was opened. Before saving they can instead pick any earlier date and time, to the minute, with no earliest limit, and the Dose is logged for that moment. Every Dose time is kept to the minute, without seconds. A local time that happens twice when the clocks go back is taken as its first occurrence, and a local time skipped when the clocks go forward is moved one hour later (03:30 becomes 04:30), as the phone itself does

### AC-02b (US-01) — happy path (two Doses in the same minute)

**Given** the Medicine taker has already logged a 250 mg Dose of "Ibuprofen" at 08:00 today
**When** they log another 250 mg Dose of "Ibuprofen" for 08:00 today
**Then** the app saves it without a warning, and the Dose history of "Ibuprofen" shows two separate 250 mg Doses at 08:00, the one logged last listed first

### AC-03 (US-01) — error

**Given** the Medicine taker is logging a Dose
**When** they choose no Medicine, or enter an amount that is empty, zero, negative or not a number, and try to save
**Then** the Dose is not saved, the app explains that a Medicine must be chosen and that the amount must be a positive number of mg (a decimal such as 0.5 or 0,5 is accepted, with either "." or "," as the separator and any number of decimal places; there is no upper limit, so 2500 is accepted), and what they typed stays in the form

### AC-04 (US-01) — domain invariant

**Given** the current time is 10:00 today
**When** the Medicine taker tries to log a Dose for 18:00 today, or for any later date
**Then** the Dose is not saved, the app explains that a Dose can only be logged for a time that has already passed, and what they typed stays in the form

### AC-05 (US-01) — cross-context

**Given** the Medicine taker has not registered any Medicine
**When** they try to log a Dose
**Then** the app does not offer an empty Dose form. It tells them to register a Medicine first and lets them go straight to adding one. Once it is saved they return to the Dose form with that Medicine already chosen. The Dose form also opens with the Medicine already chosen when it is opened from that Medicine's Dose history, or when only one Medicine is registered

### AC-06 (US-02) — happy path

**Given** "Ibuprofen" has Doses of 250 mg at 08:00 on 1 March, 150 mg at 14:00 on 1 March and 250 mg at 08:00 on 2 March, and "Paracetamol" has one Dose
**When** the Medicine taker opens the Dose history of "Ibuprofen"
**Then** they see exactly those three Doses, each with its amount in mg as entered, without trailing zeros (250, 0.5), and its date and time in the phone's local time, newest first: 2 March 08:00, 1 March 14:00, 1 March 08:00. The "Paracetamol" Dose is not listed

### AC-06b (US-02) — happy path (the phone's time zone changes)

**Given** the Medicine taker logged a Dose of "Ibuprofen" at 08:00 on 1 March while their phone was set to Kyiv time
**When** they travel, their phone switches to Warsaw time (one hour behind), and they open the Dose history of "Ibuprofen"
**Then** the Dose is shown at 07:00 on 1 March, because it keeps the real moment it was taken and is shown in the phone's current local time. It is neither moved to 08:00 Warsaw time nor duplicated

### AC-07 (US-02) — happy path (no Doses yet)

**Given** "Ibuprofen" is registered and has no Doses
**When** the Medicine taker opens its Dose history
**Then** the app tells them no Dose is logged yet for "Ibuprofen" and lets them go straight to logging the first one, with "Ibuprofen" already chosen

### AC-08 (US-02) — cross-context

**Given** "Ibuprofen" has two logged Doses
**When** the Medicine taker renames it to "Ibuprofen Forte", or changes its Half-life, in the Medicines register
**Then** the Dose history of "Ibuprofen Forte" shows the same two Doses with the same amounts and times. No Dose is lost, duplicated or left under the old name

### AC-09 (US-03) — happy path (correct a Dose)

**Given** "Ibuprofen" has a Dose of 2500 mg at 08:00 today that should have been 250 mg at 07:30
**When** the Medicine taker corrects its amount to 250 mg and its time to 07:30, and saves
**Then** the Dose history shows that Dose once, as 250 mg at 07:30, in its place by time. No second Dose appears

### AC-10 (US-03) — error

**Given** "Ibuprofen" has a Dose of 250 mg at 08:00 today
**When** the Medicine taker edits it with an invalid amount (as in AC-03) or a future time (as in AC-04) and tries to save
**Then** the change is not saved, the app gives the same explanation as when logging, and the Dose keeps 250 mg at 08:00

### AC-11 (US-03) — happy path (delete a Dose)

**Given** "Ibuprofen" has Doses at 08:00 and 14:00 today
**When** the Medicine taker deletes the 14:00 Dose and confirms
**Then** the Dose history shows only the 08:00 Dose. If they cancel instead, both Doses stay

### AC-12 (US-04) — domain invariant

**Given** "Ibuprofen" has three logged Doses
**When** the Medicine taker deletes "Ibuprofen"
**Then** the app first warns that its 3 Doses will also be deleted, because every Dose belongs to a registered Medicine. It removes "Ibuprofen" and its Doses only after they confirm; if they cancel, nothing changes. A Medicine with no Doses is also deleted only after they confirm

### AC-13 (US-04) — cross-context

**Given** the Medicine taker has deleted "Ibuprofen" with its Doses, and "Paracetamol" has Doses of its own
**When** they register a new Medicine named "Ibuprofen" and open its Dose history
**Then** the history is empty, because the old Doses were deleted with the old Medicine and do not come back. The Doses of "Paracetamol" are unchanged

### AC-14 (US-05) — happy path

**Given** the Medicine taker has logged, corrected and deleted Doses
**When** they close the app completely (or the phone restarts) and open it again
**Then** every Dose is still there exactly as it was last saved, with the same Medicine, amount, date and time, and no deleted Dose comes back

### AC-15 (US-06) — authorization

**Given** the Medicine taker has logged Doses on their phone
**When** anyone tries to reach them from outside the phone (another device, a computer, a web page)
**Then** nothing is available to them: there is no account to sign in to, and the app never sends the Doses anywhere

### AC-16 (US-01, US-03) — happy path (leaving without saving)

**Given** the Medicine taker has started logging a Dose, or changing the 08:00 Dose of "Ibuprofen"
**When** they leave the form without saving
**Then** the app does not ask "discard changes?" first (as in the Medicines register), no Dose is added, and the 08:00 Dose keeps its previous amount and time

## 6. Non-functional requirements

| Aspect | Target | Measurement |
|---|---|---|
| Time to log a Dose | ≤ 15 s median, from tapping the app icon on a cold start (the app not in memory) to the confirmation that the Dose is saved | manual timing of 10 attempts before release on the reference phone, its model and OS version recorded with the results |
| Time to show a Dose history | ≤ 200 ms for a Medicine with 2,000 Doses, among 10,000 Doses in total, from the tap that opens the history to the first frame showing its newest Doses | performance test in profile mode on the reference phone (the owner's own phone), its model and OS version recorded with the results |
| Validation correctness | 100% of the validation reference cases pass (AC-03, AC-04, AC-10) | automated test suite |
| Deletion completeness | 0 Doses left without their Medicine after a Medicine is deleted (AC-12, AC-13) | automated test suite |
| Offline operation | 100% of this slice's features work with no network connection | test pass with the phone in airplane mode |
| Durability | 0 saved Doses lost, and 0 deleted Doses restored, across app close, force-quit or phone restart | automated restart test plus a manual force-quit check |

## 6.1 Security / privacy

- **Data classification:** confidential. A Dose history shows when and how much medicine a person takes, which is personal health information.
- **Personal data touched:** dose amounts (number in mg, health-sensitive) and dose dates and times (timestamps, health-sensitive, they also reveal daily routine). Both are entered by the Medicine taker about themselves and are tied to the Medicines from step 2.
- **AuthZ/AuthN impact:** no sign-in and no permission checks. There is one Medicine taker, and the phone's own lock is the only gate. The app sends no records off the phone.
- **Abuse cases:**
  - Someone else uses the unlocked phone: they can see, change or delete Doses. This is accepted for the first version, and the phone's lock is the control.
  - Leak through sharing, export or backup: hidden by design. The app has no such feature (non-goal, §3), and Doses must be kept the same way as Medicines (step 2, ADR-0003 of `medicines-register`).
  - Losing a whole history by accident: deleting a Medicine removes its Doses only after a warning that names how many Doses go with it (AC-12).
  - A mistyped amount (for example 2500 instead of 250 mg): it is accepted as a positive number, but it is visible in the Dose history and can be corrected in place (AC-09).
  - Spam or mass creation: not applicable, since there is a single local user and no shared service.
- **Security review:** Required (light). This slice adds a new kind of health-sensitive data. `design` must confirm that Doses are stored like the Medicines (step 2) and are never transmitted.

## 7. Metrics / KPIs

- **Dose logging completeness:** baseline TBD; measurement plan: for 30 days after release the owner compares the logged Doses against the doses actually taken, once a week. Target: ≥ 90% of doses taken are logged within those 30 days.
- **Time to log a Dose:** baseline TBD; measurement plan: the owner times the first 10 Doses logged after release. Target: median ≤ 15 s within the first 2 weeks.
- **Saved Doses lost:** baseline 0 (nothing stored yet), target: 0 lost over the first 30 days, checked during the weekly completeness comparison above.

## 8. Open questions

None. The scope question (roadmap D1) was decided by the owner on 2026-12-05, and every other decision comes from the idea brief, the whole-product spec, the step-2 handover, or the assumptions confirmed in this spec's interview. The clarify sweep (2026-12-05) resolved all 7 ambiguities it found in place and deferred none.
