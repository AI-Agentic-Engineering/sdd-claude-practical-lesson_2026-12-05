---
status: Draft
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead", "Security Lead"]
updated_at: "2026-12-05"
feature_size: "S"
---

# Spec — medicine-level-tracker

> **Glossary:** [CONTEXT](../../../CONTEXT.md) (project-wide; no feature-level CONTEXT.md)
> **Idea source:** [idea brief](../../idea-brief.md) (§1–§8, outcome ready-for-specify, all questions answered 2026-12-05)
> **Re-cut (2026-12-05, roadmap D1):** roadmap step 2 (US-01, the Medicine part of US-04, US-06; AC-01 – AC-03, AC-18) is refined in [`medicines-register/spec.md`](../medicines-register/spec.md), which wins on conflict. Roadmap step 3 (US-02, the Dose and Medicine-deletion parts of US-04, US-06 for Doses; AC-04 – AC-07, AC-14, AC-15, AC-17, AC-18) is refined in [`dose-log/spec.md`](../dose-log/spec.md), which wins on conflict; the Remaining-amount half of AC-14 is handed to step 4. Step 4 still relies on this spec until its own spec exists.
> **Reference module / docs / channels used:** None. The interview, the idea brief and CONTEXT were the only inputs (the repository contains no code yet).

## 1. Context

A person who takes several medicines has no way to know how much of each one is still in their body on a given day (idea brief §2, owner-reported). This product serves exactly one person, the Medicine taker, who tracks many Medicines and logs many Doses of each (brief §3).

There is no external trigger or deadline (brief §4). The owner is building it as a personal tool.

**Committed approach.** The Medicine taker registers each Medicine once, with a Half-life they type in themselves, and logs every Dose they take (amount in mg, date and time). For any Chosen moment (a date plus an optional time), the product shows one Remaining amount in mg per Medicine. It is calculated with a simple half-life decay: each Dose taken at or before the Chosen moment contributes *amount × ½^(elapsed time ÷ Half-life)*, and the contributions are added up. The value is labelled as an estimate for understanding only, never dosing advice. The product is a mobile app; the specific platform technology is an owner-required constraint recorded in brief §5 and is carried into `design`.

**Traceability.** Scope, exclusions and constraints come from brief §2–§7 and the owner's follow-up decisions of 2026-12-05. These are: a simple model, mg as the unit, a single value per date, a mobile platform, no reminders and no doctor sharing. In this spec's interview the owner also chose "date + optional time" for the Chosen moment. Rejected alternatives (brief §7): a built-in drug database, support for dosing decisions, and a curve over time as the output.

## 2. Goals

- The Medicine taker can see, for any Chosen moment, an estimated Remaining amount in mg for each of their Medicines.
- Every estimate can be reproduced from what the Medicine taker entered (Doses and Half-life) alone. There is no hidden data and no external source.
- Logging a Dose is quick enough that the Medicine taker records every Dose they take, so the estimates stay complete.

## 3. Non-goals

- **Dosing advice or warnings.** The value is for understanding only (owner decision, brief §2). Advice would raise the safety and regulatory bar.
- **Reminders and sharing with a doctor.** The owner excluded both (brief §5).
- **More than one person, accounts, or public distribution.** The first version is for one Medicine taker on their own phone (brief §3, §5).
- **A built-in drug database.** Half-lives are typed in by the Medicine taker, so there is no data to collect or maintain (brief §5, §7).
- **Detailed pharmacology** (absorption delay, dose form, metabolism, interactions). The owner judged a simple half-life model to be enough (brief §5).
- **A curve or chart over time.** The owner chose a single value for the Chosen moment (brief §5).

## 4. User stories

### US-01: Register a medicine

**As a** Medicine taker
**I want** to add a Medicine with its name and Half-life
**So that** the app can estimate how much of it stays in my body

### US-02: Log a dose

**As a** Medicine taker
**I want** to record each Dose I take (Medicine, amount in mg, date and time), as many times as I take it
**So that** every intake counts towards the estimate

### US-03: See remaining amount at a chosen moment

**As a** Medicine taker
**I want** to pick a date (and optionally a time) and see the Remaining amount of each Medicine in mg
**So that** I know roughly how much of each medicine is in my body at that moment

### US-04: Correct my records

**As a** Medicine taker
**I want** to edit or delete a Medicine or a Dose
**So that** a typing mistake doesn't distort my estimates

### US-05: Know it is an estimate

**As a** Medicine taker
**I want** every Remaining amount to be clearly labelled as an approximation, not advice
**So that** I don't mistake it for a measured value or a medical recommendation

### US-06: Keep my records private and kept

**As a** Medicine taker
**I want** my Medicines and Doses to stay on my phone and remain there after I close the app
**So that** my health information stays private and I never lose my history

## 5. Acceptance criteria

### AC-01 (US-01) — happy path

**Given** the Medicine taker has no Medicine named "Ibuprofen"
**When** they add a Medicine named "Ibuprofen" with a Half-life of 2 hours
**Then** "Ibuprofen" appears in their list of Medicines with a Half-life of 2 hours

### AC-02 (US-01) — error

**Given** the Medicine taker is adding a Medicine
**When** they leave the Half-life empty, or enter zero, a negative number or text
**Then** the Medicine is not saved, and the app explains that the Half-life must be a positive number of hours or days

### AC-02b (US-01) — error

**Given** the Medicine taker is adding a Medicine
**When** they leave the name empty or type a name longer than 100 characters
**Then** the Medicine is not saved, and the app explains that the name is required and can be at most 100 characters

### AC-03 (US-01) — domain invariant

**Given** the Medicine taker already has a Medicine named "Ibuprofen"
**When** they try to add another Medicine named "ibuprofen" (the name compared without regard to letter case)
**Then** the app does not save it and tells them a Medicine with that name already exists

### AC-04 (US-02) — happy path

**Given** the Medicine taker has the Medicine "Ibuprofen"
**When** they log a 250 mg Dose of "Ibuprofen" at 08:00 today, and later another 250 mg Dose at 14:00 today
**Then** both Doses are saved and both appear in the Dose history of "Ibuprofen"

### AC-05 (US-02) — error

**Given** the Medicine taker is logging a Dose
**When** they enter an amount that is empty, zero, negative or not a number
**Then** the Dose is not saved, and the app explains that the amount must be a positive number of mg

### AC-06 (US-02) — domain invariant

**Given** the current time is 10:00 today
**When** the Medicine taker tries to log a Dose for 18:00 today
**Then** the Dose is not saved, and the app explains that a Dose can only be logged for a time that has already passed

### AC-07 (US-02) — cross-context

**Given** the Medicine taker has not registered any Medicine
**When** they try to log a Dose
**Then** the app does not offer an empty Dose form. It tells them to register a Medicine first and lets them go straight to adding one

### AC-08 (US-03) — happy path (single dose)

**Given** "Ibuprofen" has a Half-life of 4 hours and a single 100 mg Dose logged at 08:00 on 1 March
**When** the Medicine taker asks for the Remaining amount at 16:00 on 1 March
**Then** the app shows 25 mg for "Ibuprofen"

### AC-09 (US-03) — happy path (repeated doses add up)

**Given** "Ibuprofen" has a Half-life of 4 hours, with 100 mg Doses logged at 08:00 and at 12:00 on 1 March
**When** the Medicine taker asks for the Remaining amount at 16:00 on 1 March
**Then** the app shows 75 mg for "Ibuprofen" (25 mg left from the first Dose plus 50 mg from the second)

### AC-10 (US-03) — domain invariant (only doses at or before the moment count)

**Given** "Ibuprofen" has Doses logged at 08:00 and 20:00 on 1 March, and no other Doses
**When** the Medicine taker asks for the Remaining amount at 12:00 on 1 March, or at any moment before 08:00 on 1 March
**Then** only the 08:00 Dose is counted at 12:00 (a Dose taken exactly at the Chosen moment counts in full), and the Remaining amount before 08:00 is shown as 0 mg

### AC-11 (US-03) — happy path (choosing the moment)

**Given** the Medicine taker has at least one Medicine with Doses
**When** they pick a date without changing the time
**Then** the moment used is the current time for today, or the same clock time on any other date. They can change the time, and the app shows one Remaining amount per Medicine for that moment, rounded to two decimals in mg. An amount above zero but under 0.01 mg is shown as "less than 0.01 mg", and a Medicine with no Doses counted at that moment is shown as 0 mg

### AC-12 (US-03) — happy path (future moment)

**Given** the Medicine taker has logged Doses up to now
**When** they pick a Chosen moment in the future
**Then** the app shows the Remaining amount from the Doses already logged, and states that no future Doses are assumed

### AC-13 (US-04) — cross-context

**Given** "Ibuprofen" has logged Doses and the Medicine taker has seen its Remaining amount for a Chosen moment
**When** they change the Half-life of "Ibuprofen"
**Then** every Remaining amount for "Ibuprofen" is recalculated with the new Half-life, including for Doses logged before the change

### AC-14 (US-04) — happy path

**Given** "Ibuprofen" has a Dose recorded with a wrong amount
**When** the Medicine taker corrects the amount or deletes that Dose
**Then** the Dose history and every Remaining amount reflect the change immediately

### AC-15 (US-04) — domain invariant

**Given** "Ibuprofen" has logged Doses
**When** the Medicine taker deletes "Ibuprofen"
**Then** the app first warns them that all of its Doses will also be deleted, and only removes the Medicine and its Doses after they confirm

### AC-16 (US-05) — happy path

**Given** the app shows any Remaining amount
**When** the Medicine taker looks at the result
**Then** a notice is visible next to it, saying the value is an approximation from a simple half-life model and is not medical advice

### AC-17 (US-06) — authorization

**Given** the Medicine taker has recorded Medicines and Doses on their phone
**When** anyone tries to reach that information from outside that phone (another device, a computer, a web page)
**Then** nothing is available to them: there is no account to sign in to, and the app never sends the records anywhere

### AC-18 (US-06) — happy path

**Given** the Medicine taker has saved Medicines and Doses
**When** they close the app completely (or the phone restarts) and open it again
**Then** all their Medicines and Doses are still there, unchanged

## 6. Non-functional requirements

| Aspect | Target | Measurement |
|---|---|---|
| Accuracy of the Remaining amount | Matches the half-life formula within 0.01 mg | automated test suite of hand-calculated reference cases (incl. AC-08, AC-09) |
| Latency to show Remaining amounts | ≤ 200 ms for 20 Medicines and 10,000 Doses in total | performance test on a mid-range reference phone |
| Time to log a Dose | ≤ 15 s median, from opening the app to a saved Dose | manual timing of 10 attempts before release |
| Offline operation | 100% of features work with no network connection | test pass with the phone in airplane mode |
| Durability | 0 confirmed records lost across app close, force-quit or phone restart | automated restart test plus manual force-quit check |
| App start to first result | ≤ 2 s cold start on the reference phone | manual timing of 5 cold starts |

## 6.1 Security / privacy

- **Data classification:** confidential. A history of medicine intake is personal health information.
- **Personal data touched:** medicine names (text, health-sensitive), half-lives (number), dose amounts (number, health-sensitive), dose dates and times (timestamps, health-sensitive). All of it is entered by the Medicine taker about themselves.
- **AuthZ/AuthN impact:** no sign-in and no permission checks. There is one Medicine taker, and access to the phone (its own lock) is the only gate. The app sends no records off the phone.
- **Abuse cases:**
  - Someone else uses the unlocked phone: they can see the records. This is accepted for the first version, and the phone's own lock is the control.
  - Leak through sharing or export: hidden by design. The app has no share or export feature (non-goal, §3).
  - Unusual text in medicine names (very long text, special characters): names are shown as plain text and limited to 100 characters.
  - Misuse of the value as dosing advice: the notice in AC-16 is shown with every value.
  - Spam or mass creation: not applicable, since there is a single local user and no shared service.
- **Security review:** Required (light). The product stores new health-sensitive personal data. `design` must confirm where on the phone the records are stored and that they are never transmitted.

## 7. Metrics / KPIs

- **Reference-case accuracy:** baseline 0% (no app), target 100% of the hand-calculated reference cases pass at first release.
- **Dose logging completeness:** baseline TBD; measurement plan: for 30 days after release the owner compares logged Doses against the doses actually taken once a week. Target: ≥ 90% of doses taken are logged within those 30 days.
- **Time to log a Dose:** baseline TBD; measurement plan: time the first 10 Doses logged after release. Target: median ≤ 15 s within the first 2 weeks.

## 8. Open questions

None. Every consequential decision was answered by the owner in the idea brief, its follow-ups, or this spec's interview on 2026-12-05.
