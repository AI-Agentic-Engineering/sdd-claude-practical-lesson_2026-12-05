---
status: Draft
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead", "Security Lead"]
updated_at: "2026-12-16"
feature_size: "S"
---

# Spec — estimate-view

> **Glossary:** [CONTEXT](../../../CONTEXT.md) (project-wide; no feature-level CONTEXT.md)
> **Idea source:** [idea brief](../../idea-brief.md) (§2–§7, outcome ready-for-specify) and the whole-product spec [`medicine-level-tracker/spec.md`](../medicine-level-tracker/spec.md), which this slice refines
> **Reference module / docs / channels used:** [`docs/roadmap.md`](../../roadmap.md) step 4, [`docs/architecture-map.md`](../../architecture-map.md), the §1 handovers of [`medicines-register/spec.md`](../medicines-register/spec.md) and [`dose-log/spec.md`](../dose-log/spec.md), and the open question `medicines-register/spec.md` §8 Q-1. No other channels.

## 1. Context

The Medicine taker wants to know how much of each Medicine is still in their body at a Chosen moment (idea brief §2, owner-reported). Steps 2 and 3 of the roadmap let them register their Medicines with a Half-life and log every Dose. This slice turns those records into the answer: one estimated Remaining amount in mg per Medicine for the Chosen moment, labelled as an approximation. The product serves one person only (brief §3).

There is no external trigger or deadline (brief §4). This slice comes now because it is step 4, the last step of the roadmap. Both of its inputs have shipped (Medicines register on 2026-12-05, Dose log on 2026-12-13), and it completes the roadmap's destination. One question deferred by step 2 was due before this spec (`medicines-register` §8 Q-1, Half-lives at extreme values); AC-11 answers it.

**Committed approach.** From the Medicines list, the Medicine taker opens a separate estimate view with one tap. The list offers this only once at least one Medicine is registered. It opens at "now", and "now" follows the clock until they pick another date (and optionally a time). One tap brings them back to "now". Every registered Medicine gets one row with its name, its Remaining amount in mg, its Half-life and the number of Doses counted. Tapping the row opens that Medicine's Dose history. When there is nothing to estimate yet, the view says so and offers a shortcut to register a Medicine or to log the first Dose. The Remaining amount uses the simple half-life decay fixed in the parent spec (§1): each Dose taken at or before the Chosen moment contributes *amount × ½^(elapsed time ÷ Half-life)*, and the contributions are added up. The amounts are always calculated from the current records, so a corrected, deleted or newly logged Dose, a renamed Medicine, a changed Half-life or a deleted Medicine shows up at once. An approximation notice, saying the values are not medical advice, is always visible with the amounts. Nothing leaves the phone and there is no account (brief §5).

**Traceability.** This spec refines part of the whole-product spec, following the roadmap decision to re-cut it into one feature per step (roadmap D1, decided 2026-12-05):
- parent US-03 → US-01 and US-02; parent AC-08, AC-09, AC-10, AC-11 and AC-12 → AC-01, AC-02, AC-08, AC-03 + AC-07, and AC-09;
- the Remaining-amount part of parent US-04: parent AC-13 → AC-13, and the Remaining-amount half of parent AC-14 → AC-12;
- parent US-05 and AC-16 → US-05 and AC-15; parent US-06 and AC-17, for estimates → US-06 and AC-16.

The handovers are carried as follows. `dose-log` §1 asks for ACs showing that Remaining amounts follow corrected, deleted and Medicine-deleted Doses: AC-12 and AC-14. `medicines-register` §1 asks for an AC showing that Remaining amounts follow a renamed Medicine or one with a changed Half-life: AC-13. `medicines-register` §8 Q-1 is answered at product level by AC-11 (any Half-life the register accepts gives a finite amount); how to calculate it is left to `design`. The owner settled these points in this spec's interview on 2026-12-14: a separate view, rows that show the Half-life and the number of Doses counted, a "now" that follows the clock, finite amounts for every accepted Half-life, and "0 mg" only when no Dose is counted. The failure modes behind the last three came from an independent failure-mode review of this slice. The owner-required constraints from brief §5 (a mobile app, mg as the unit, a simple half-life model, a single value rather than a curve, no reminders) carry over unchanged.

## 2. Goals

- For any Chosen moment, the Medicine taker sees an estimated Remaining amount in mg for each registered Medicine in one place, without calculating anything themselves.
- Every value can be checked and is current. It shows the Half-life and the number of Doses behind it, leads to those Doses, and always reflects the latest records.
- No value can be mistaken for a measurement or for advice, because the approximation notice is always visible next to the amounts.

## 3. Non-goals

- **A curve, chart or table over time.** The owner chose a single value for the Chosen moment (brief §5, §7).
- **Dosing advice, warnings or thresholds** (such as a "safe level"). The value is for understanding only (owner decision, brief §2, §5).
- **Assuming future or planned Doses.** A Dose is an intake that already happened (CONTEXT). A future Chosen moment only lets the logged Doses decay.
- **Changing Medicines or Doses from the estimate view.** Records are still edited in the Medicines register and the Dose log. The estimate view only leads there: to a Medicine's Dose history and, in its empty states, to the forms for adding a Medicine or logging a Dose. It never changes a record itself.
- **Showing amounts on the Medicines list, or making the estimate the home screen.** The owner chose a separate view, so the shipped list stays as it is apart from the way in (interview 2026-12-14).
- **Detailed pharmacology** (absorption delay, dose form, metabolism, interactions). The owner judged the simple half-life model to be enough (brief §5).

## 4. User stories

### US-01: See remaining amounts now

**As a** Medicine taker
**I want** to open the estimate and see right away the Remaining amount of each Medicine at the current moment
**So that** I know roughly how much of each medicine is in my body right now

### US-02: Choose another moment

**As a** Medicine taker
**I want** to pick a date, and optionally a time, in the past or the future
**So that** I can see how much was left at a past moment or will be left later

### US-03: Check how a value was calculated

**As a** Medicine taker
**I want** to see the Half-life and the number of Doses behind each Remaining amount, and open that Medicine's Dose history
**So that** I can spot a mistyped Half-life or a missing Dose

### US-04: Trust that values follow my records

**As a** Medicine taker
**I want** the Remaining amounts to reflect every Dose I log, correct or delete and every Medicine I rename, change or delete, without restarting anything
**So that** a correction fixes my estimate at once

### US-05: Know it is an estimate

**As a** Medicine taker
**I want** every Remaining amount to be clearly labelled as an approximation, not advice
**So that** I don't mistake it for a measured value or a medical recommendation

### US-06: Keep my estimates private

**As a** Medicine taker
**I want** my estimates to be calculated on my phone and never sent anywhere
**So that** nobody else learns which medicines I take or how much is in my body

## 5. Acceptance criteria

### AC-01 (US-01) — happy path (one Dose)

**Given** "Ibuprofen" has a Half-life of 4 hours and a single 100 mg Dose logged at 08:00 today, and "Paracetamol" is registered with no Doses
**When** the Medicine taker opens the estimate from the Medicines list at 16:00 today
**Then** the Chosen moment is shown as now (today, 16:00). "Ibuprofen" shows 25 mg, its Half-life of 4 hours and 1 Dose counted. "Paracetamol" shows 0 mg and 0 Doses counted. Every registered Medicine has exactly one row, in the same order as the Medicines list (by name, ignoring letter case)

### AC-02 (US-01) — happy path (repeated Doses add up)

**Given** "Ibuprofen" has a Half-life of 4 hours, with 100 mg Doses logged at 08:00 and at 12:00 on 1 March
**When** the Medicine taker views the Remaining amount at 16:00 on 1 March
**Then** "Ibuprofen" shows 75 mg (25 mg left from the first Dose plus 50 mg from the second) and 2 Doses counted

### AC-02b (US-01) — happy path (the phone's time zone changes)

**Given** "Ibuprofen" has a Half-life of 4 hours and a single 100 mg Dose logged at 08:00 on 1 March while the phone was set to Kyiv time
**When** the Medicine taker travels, their phone switches to Warsaw time (one hour behind), and at 15:00 Warsaw time on 1 March they open the estimate at now
**Then** "Ibuprofen" shows 25 mg, because 8 hours have really passed since the Dose. The amount depends on the real time elapsed, not on the clock times shown, and the Dose is neither counted twice nor left out. A picked moment is read in the phone's current local time

### AC-03 (US-01) — happy path (how amounts are shown)

**Given** at the Chosen moment the Medicine taker's Medicines have exact Remaining amounts of 12.5 mg, 0.374 mg and 0.004 mg, one more has Doses counted that have all but disappeared, and one has no Dose counted
**When** they look at the estimate
**Then** amounts are rounded to two decimals and shown without trailing zeros: "12.5 mg" and "0.37 mg". An amount above zero but under 0.01 mg is shown as "less than 0.01 mg", and so is the amount of any Medicine with at least one Dose counted, however little of it is left. "0 mg" is shown only for a Medicine with no Dose counted at the Chosen moment. An amount above 1,000,000 mg is shown as "more than 1,000,000 mg" (AC-11)

### AC-04 (US-01) — happy path ("now" follows the clock)

**Given** the Medicine taker opened the estimate at 09:00 and has not picked another moment
**When** they log a 100 mg Dose of "Ibuprofen" for 09:05 and come back to the estimate at 09:06, or they keep the estimate open until 10:00
**Then** the estimate is for the current minute: the 09:05 Dose is counted as soon as they come back, and at 10:00 the amounts are those for 10:00. While "now" is selected, the moment shown and used is never more than one minute behind the phone's clock

### AC-05 (US-01) — cross-context (no Medicine registered)

**Given** the Medicine taker has not registered any Medicine
**When** they look at the Medicines list
**Then** the list does not offer to open the estimate, and it already invites them to add their first Medicine. If the estimate is open when the last Medicine is deleted, it shows no amounts and no empty list. It tells them there is nothing to estimate until they register a Medicine, and lets them go straight to adding one

### AC-05b (US-01) — cross-context (no Dose logged yet)

**Given** the Medicine taker has registered "Ibuprofen" and "Paracetamol" and has not logged any Dose
**When** they open the estimate
**Then** each Medicine shows 0 mg with 0 Doses counted, and the app tells them to log their first Dose and lets them go straight to the Dose form. This prompt depends only on whether any Dose has been logged for any Medicine, not on the Chosen moment: once one Medicine has a Dose, the prompt is gone, even at a moment before that Dose (AC-08) and even if other Medicines have no Dose

### AC-06 (US-01) — error (records cannot be read)

**Given** the app cannot read the Medicine taker's Medicines or Doses, for example because the phone's storage fails
**When** they open the estimate, or the records stop loading while the estimate is shown
**Then** the app shows no Remaining amounts at all, neither partial amounts, nor zeros, nor amounts it showed earlier. It says it couldn't load their records and lets them try again. This holds even if the records of only one Medicine cannot be read

### AC-07 (US-02) — happy path (choosing the moment)

**Given** the Medicine taker opened the estimate at 10:30 on 14 March
**When** they pick 1 March without changing the time
**Then** the Chosen moment becomes 10:30 on 1 March and every amount is shown for that moment. They can also set the time to the minute. Any date from 1 January 1900 to 31 December 2100 can be picked, in the past or the future. Confirming a pick always fixes the moment, even if it is today and the current minute, and a time left unchanged is the time of the Chosen moment shown just before the pick. A picked moment stays fixed (it does not follow the clock) and is shown above the amounts, and one tap brings the estimate back to now. A local time that happens twice when the clocks go back is taken as its first occurrence, and a local time skipped when the clocks go forward is moved one hour later, as for Doses (dose-log AC-02). If the phone's time zone changes while a picked moment is selected, it stays the same real moment: the local time shown for it changes, and the amounts do not

### AC-08 (US-02) — domain invariant (only Doses at or before the moment count)

**Given** "Ibuprofen" has Doses logged at 08:00 and 20:00 on 1 March, and no other Doses
**When** the Medicine taker picks 12:00 on 1 March, or any moment before 08:00 on 1 March
**Then** at 12:00 only the 08:00 Dose is counted (1 Dose counted). A Dose taken exactly at the Chosen moment counts in full. Before 08:00 the Remaining amount is shown as 0 mg with 0 Doses counted

### AC-09 (US-02) — happy path (future moment)

**Given** "Ibuprofen" has a Half-life of 4 hours and a single 100 mg Dose logged at 08:00 today, and it is now 10:00
**When** the Medicine taker picks 16:00 today
**Then** "Ibuprofen" shows 25 mg, and the app states that no future Doses are assumed: only Doses already logged are counted. This statement is shown for as long as the Chosen moment is later than the phone's clock, and disappears once it no longer is

### AC-10 (US-03) — happy path (checking a value)

**Given** "Ibuprofen" has a Half-life of 4 hours and "Amiodarone" a Half-life of 58 days, both with Doses
**When** the Medicine taker looks at their rows and then taps "Ibuprofen"
**Then** each row shows its Half-life as it was entered in the Medicines register ("4 hours", "58 days") and the number of Doses counted. The tap opens the Dose history of "Ibuprofen". Coming back shows the estimate for the same Chosen moment: a picked moment is kept, and "now" is still now. A picked moment is also kept when they go from an empty state to the Medicine or Dose form and come back, and while the app is in the background. It goes back to now when they leave the estimate for the Medicines list or the app is started afresh

### AC-11 (US-03) — domain invariant (any positive Half-life gives a finite amount)

**Given** "Fast" has a Half-life of 0.000001 hours, "Faster" 10^-300 hours, "Slow" 10,000,000,000 days and "Slower" 10^300 days, each with a single 100 mg Dose taken at 08:00 yesterday, "Huge" has a Half-life of 4 hours and two Doses of 10^308 mg each taken at 08:00 yesterday, and "Ibuprofen" is as in AC-01
**When** the Medicine taker opens the estimate
**Then** "Fast" and "Faster" show "less than 0.01 mg", "Slow" and "Slower" show 100 mg, "Huge" shows "more than 1,000,000 mg", and "Ibuprofen" shows its normal amount. No row ever shows an error, a value that is not a number or an infinite value for any Half-life the Medicines register accepts and any Doses the Dose log accepts, because a Half-life is always a positive duration and a Dose amount a positive number of mg. Any Remaining amount above 1,000,000 mg is shown as "more than 1,000,000 mg". So no row has an error state of its own: records that cannot be read are covered by AC-06

### AC-12 (US-04) — cross-context (a Dose is corrected or deleted)

**Given** "Ibuprofen" has a Half-life of 4 hours, a Dose mistyped as 2500 mg at 08:00 today and a 100 mg Dose at 12:00 today, and at 16:00 the estimate shows 675 mg with 2 Doses counted
**When** the Medicine taker corrects the mistyped Dose to 100 mg in the Dose log and comes back, and then deletes the 12:00 Dose and comes back again
**Then** after the correction "Ibuprofen" shows 75 mg with 2 Doses counted, and after the deletion 25 mg with 1 Dose counted, without restarting the app

### AC-13 (US-04) — cross-context (a Medicine is renamed or its Half-life changes)

**Given** "Ibuprofen" has a Half-life of 4 hours and 100 mg Doses at 08:00 and 12:00 on 1 March, and the estimate for 16:00 on 1 March shows 75 mg
**When** the Medicine taker renames it to "Ibuprofen Forte" in the Medicines register, and then changes its Half-life to 8 hours
**Then** after the rename the estimate shows one row, "Ibuprofen Forte", with 75 mg and 2 Doses counted, and no row under the old name. After the Half-life change it shows 120.71 mg (50 mg plus 70.71 mg), recalculated with the new Half-life for both Doses, including those logged before the change

### AC-14 (US-04) — cross-context (a Medicine is deleted with its Doses)

**Given** the estimate shows "Ibuprofen" and "Paracetamol", each with Doses
**When** the Medicine taker deletes "Ibuprofen" together with its Doses (after the Dose log's warning) and comes back to the estimate
**Then** "Ibuprofen" no longer has a row and the amount of "Paracetamol" is unchanged. If they later register a new Medicine named "Ibuprofen", its row shows 0 mg with 0 Doses counted

### AC-15 (US-05) — happy path (the approximation notice)

**Given** the estimate shows at least one Remaining amount
**When** the Medicine taker looks at it, including while scrolling a list of 20 Medicines
**Then** a notice stays visible on screen the whole time, saying that the amounts are approximations from a simple half-life model, not measured values and not medical advice. The notice cannot be dismissed or hidden

### AC-16 (US-06) — authorization

**Given** the Medicine taker has Medicines and Doses on their phone
**When** anyone tries to reach their estimates from outside the phone (another device, a computer, a web page)
**Then** nothing is available to them: there is no account to sign in to, and the app never sends Medicines, Doses or estimates anywhere

## 6. Non-functional requirements

| Aspect | Target | Measurement |
|---|---|---|
| Accuracy of the Remaining amount | Within 0.01 mg of the half-life formula on 100% of the hand-calculated reference cases (AC-01, AC-02, AC-02b, AC-08, AC-09, AC-11, AC-13) | automated test suite |
| Time to show the estimate | ≤ 200 ms for 20 Medicines and 10,000 Doses in total, from the tap that opens the estimate or picks a new moment to the first frame showing every amount | performance test in profile mode on the reference phone (the owner's own phone), its model and OS version recorded with the results |
| Freshness | While "now" is selected, the moment used is never more than 60 s behind the phone's clock. A Dose or Medicine change made elsewhere shows on the first frame after coming back to the estimate (AC-04, AC-12 – AC-14) | automated tests with a controlled clock |
| Extreme Half-lives | 0 error or non-finite values across the range the Medicines register accepts, including the reference Half-lives 0.000001 hours, 10^-300 hours, 10,000,000,000 days and 10^300 days, and a total of two 10^308 mg Doses (AC-11) | automated test suite |
| Notice visibility | The approximation notice is in view in 100% of the states that show an amount, including a list of 20 Medicines scrolled to its end (AC-15) | automated screen tests |
| Offline operation | 100% of this slice's features work with no network connection | test pass with the phone in airplane mode |

## 6.1 Security / privacy

- **Data classification:** confidential. An estimate shows which medicines a person takes and how much of each is in their body, which is personal health information.
- **Personal data touched:** no new stored data. Remaining amounts are calculated from the Medicines (step 2) and Doses (step 3) each time they are shown and are never saved, so the slice only reads health-sensitive records that already exist.
- **AuthZ/AuthN impact:** no sign-in and no permission checks. There is one Medicine taker, and the phone's own lock is the only gate. The app sends no records or estimates off the phone.
- **Abuse cases:**
  - Someone else uses the unlocked phone: they can see the estimates, just as they can see the records. This is accepted for the first version, and the phone's lock is the control.
  - Leak through sharing, export or screenshots built into the app: hidden by design. The estimate view has no share or export feature (non-goal, §3).
  - Using the value as dosing advice: the approximation notice is always in view with the amounts and cannot be dismissed (AC-15).
  - An absurd Half-life typed by mistake: the estimate still shows a finite amount next to that Half-life, so the mistake is visible and can be fixed in the Medicines register (AC-10, AC-11).
  - Spam or mass creation: not applicable. The slice creates nothing, and there is a single local user with no shared service.
- **Security review:** N/A. The slice adds no stored data, no new permission or network access and no new trust boundary. It only reads records whose storage and non-transmission were reviewed in steps 2 and 3. The no-network guard tests from those steps keep covering AC-16.

## 7. Metrics / KPIs

- **Reference-case accuracy:** baseline 0% (no estimate yet), target: 100% of the hand-calculated reference cases pass at first release.
- **Estimate matches a hand check:** baseline: none, since no estimate exists yet. Measurement plan: during the first 30 days after release the owner checks 10 shown values by hand, using the formula with the Half-life and Doses the app shows. Target: 10 out of 10 match within 0.01 mg.
- **Use of the estimate:** baseline 0 days (no estimate view yet). Measurement plan: the owner notes once a week on how many days they opened the estimate. Target: the estimate is opened on ≥ 4 days a week across the first 4 weeks after release.

## 8. Open questions

None. The scope question (roadmap D1) was decided by the owner on 2026-12-05. `medicines-register` §8 Q-1 (Half-lives at extreme values), which was due before this spec, is answered at product level by AC-11, and how to calculate it is left to `design`. Every other decision comes from the idea brief, the whole-product spec, the step-2 and step-3 handovers, or this spec's interview on 2026-12-14. The clarify sweep on 2026-12-16 resolved nine ambiguities in place (AC-03, AC-05b, AC-06, AC-07, AC-09, AC-10, AC-11 and §6) and deferred none.
