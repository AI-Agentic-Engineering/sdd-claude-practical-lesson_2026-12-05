---
status: Draft
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead", "Security Lead"]
updated_at: "2026-12-05"
feature_size: "S"
---

# Spec — medicines-register

> **Glossary:** [CONTEXT](../../../CONTEXT.md) (project-wide; no feature-level CONTEXT.md)
> **Idea source:** [idea brief](../../idea-brief.md) (§2–§7, outcome ready-for-specify) and the whole-product spec [`medicine-level-tracker/spec.md`](../medicine-level-tracker/spec.md), which this slice refines
> **Reference module / docs / channels used:** [`docs/roadmap.md`](../../roadmap.md) step 2 and [`docs/architecture-map.md`](../../architecture-map.md). No other channels; the repository holds only the empty skeleton.

## 1. Context

The Medicine taker wants to know how much of each Medicine is still in their body at a Chosen moment (idea brief §2, owner-reported). Every estimate depends on two things the Medicine taker enters: their Medicines (each with a Half-life) and their Doses. This slice covers the first of them. The Medicine taker registers each Medicine they take once, with its name and Half-life, sees them all in one list, and corrects a Medicine when they mistyped it. The product serves one person only (brief §3).

There is no external trigger or deadline (brief §4). This slice comes now because it is step 2 of the roadmap: the project skeleton is in place, and the Dose log (step 3) needs a registered Medicine for every Dose.

**Committed approach.** The Medicine taker types a name and a Half-life (a positive number of hours or days, usually taken from the leaflet) for each Medicine. The app keeps the Medicines on the phone and shows them in one list, sorted by name. Names are unique regardless of letter case. Editing a Medicine changes that same Medicine and does not create a new one, so anything recorded against it later follows the change. Nothing leaves the phone and there is no account (brief §5).

**Traceability.** This spec refines part of the whole-product spec, following the roadmap decision to re-cut it into one feature per step (roadmap D1, decided 2026-12-05):
- parent US-01 → US-01; parent AC-01, AC-02, AC-02b and AC-03 → AC-01, AC-02, AC-03 and AC-04;
- the Medicine part of parent US-04 (editing) → US-03;
- parent US-06 → US-04 and US-05; parent AC-18 → AC-11 (for Medicines); parent AC-17 → AC-12 (for Medicines).

Deleting a Medicine (parent AC-15) and recalculating estimates after a Half-life change (parent AC-13) stay in steps 3 and 4. **Handover to steps 3 and 4:** AC-09 only guarantees that an edit keeps the same Medicine. The specs for the Dose log and the Estimate view must each carry an AC showing that Doses and Remaining amounts follow a Medicine that was renamed or given a new Half-life (critic amendment, 2026-12-05). The owner-required constraints from brief §5 (a mobile app, mg as the unit, a simple half-life model) carry over unchanged.

## 2. Goals

- The Medicine taker can register every Medicine they take in a short time, with the Half-life they read from its leaflet.
- The list of Medicines is always correct and complete, because it rejects invalid values and duplicates and lets the Medicine taker fix a mistake in place.
- Registered Medicines stay on the phone, private and intact across closing the app and restarting the phone.

## 3. Non-goals

- **Logging Doses and deleting a Medicine.** Both belong to step 3 (Dose log), because deleting a Medicine must warn that its Doses go with it (parent AC-15).
- **Showing or recalculating the Remaining amount.** It belongs to step 4 (Estimate view), including the recalculation after a Half-life change (parent AC-13).
- **Looking up a Half-life from a built-in drug database.** The owner rejected it: the data would need collecting and upkeep, and a wrong entry would be the app's mistake (brief §5, §7).
- **Accounts, sync, backup or export.** The product is for one Medicine taker on their own phone (brief §3, §5).
- **Searching, filtering or grouping the list.** One person tracks a handful of Medicines, so a sorted list is enough.

## 4. User stories

### US-01: Register a medicine

**As a** Medicine taker
**I want** to add a Medicine with its name and Half-life
**So that** the app can later estimate how much of it stays in my body

### US-02: See my medicines

**As a** Medicine taker
**I want** to see all the Medicines I registered, each with its Half-life, in one list
**So that** I can check at a glance what I track and that every Half-life is right

### US-03: Correct a medicine

**As a** Medicine taker
**I want** to change the name or Half-life of a Medicine I already registered
**So that** a typing mistake doesn't distort my later estimates

### US-04: Keep my medicines

**As a** Medicine taker
**I want** my Medicines to remain in the app after I close it or restart my phone
**So that** I never have to enter them again

### US-05: Keep my medicines private

**As a** Medicine taker
**I want** my Medicines to stay on my phone only
**So that** nobody else learns which medicines I take

## 5. Acceptance criteria

### AC-01 (US-01) — happy path

**Given** the Medicine taker has no Medicine named "Ibuprofen"
**When** they add a Medicine named "Ibuprofen" with a Half-life of 2 hours
**Then** the app confirms it is saved, and "Ibuprofen" appears in their list of Medicines with a Half-life of 2 hours

### AC-02 (US-01) — error

**Given** the Medicine taker is adding a Medicine
**When** they leave the Half-life empty, or enter zero, a negative number or text, and try to save
**Then** the Medicine is not saved, the app explains that the Half-life must be a positive number of hours or days, and what they typed stays in the form so they can correct it

### AC-03 (US-01) — error

**Given** the Medicine taker is adding a Medicine
**When** they leave the name empty (or type only spaces), or type a name longer than 100 characters, and try to save
**Then** the Medicine is not saved, the app explains that the name is required and can be at most 100 characters, and what they typed stays in the form

### AC-04 (US-01) — domain invariant

**Given** the Medicine taker already has a Medicine named "Ibuprofen"
**When** they try to add another Medicine named "ibuprofen " (the same name in a different letter case, with a trailing space)
**Then** the app does not save it and tells them a Medicine with that name already exists, because each Medicine name is unique regardless of letter case

### AC-05 (US-02) — happy path

**Given** the Medicine taker has registered "paracetamol" (Half-life 2 hours), "Ibuprofen" (Half-life 2 hours) and "Amiodarone" (Half-life 58 days)
**When** they open their list of Medicines
**Then** they see all three, each with its Half-life in the unit they entered, sorted by name regardless of letter case: "Amiodarone", "Ibuprofen", "paracetamol"

### AC-06 (US-02) — happy path (empty list)

**Given** the Medicine taker has not registered any Medicine
**When** they open their list of Medicines
**Then** the app tells them no Medicine is registered yet and lets them go straight to adding the first one

### AC-07 (US-03) — happy path

**Given** "Ibuprofen" is registered with a Half-life of 2 hours
**When** the Medicine taker changes its Half-life to 4 hours and saves
**Then** the list shows "Ibuprofen" once, with a Half-life of 4 hours

### AC-08 (US-03) — domain invariant

**Given** the Medicine taker has registered "Ibuprofen" and "Paracetamol"
**When** they rename "Paracetamol" to "IBUPROFEN", or rename "Ibuprofen" to "IBUPROFEN"
**Then** the first rename is refused with the explanation that a Medicine with that name already exists, and "Paracetamol" keeps its name. The second rename is saved, because a Medicine may change the letter case of its own name

### AC-08b (US-03) — error

**Given** "Ibuprofen" is registered with a Half-life of 2 hours
**When** the Medicine taker edits it with an invalid Half-life or name (as in AC-02 and AC-03) and tries to save
**Then** the change is not saved, the app gives the same explanation as when adding, and "Ibuprofen" keeps its Half-life of 2 hours

### AC-09 (US-03) — cross-context

**Given** "Ibuprofen" is registered, and the rest of the app (the Dose log and the estimate) will refer to a Medicine as the one the Medicine taker registered
**When** the Medicine taker renames "Ibuprofen" to "Ibuprofen Forte" or changes its Half-life
**Then** the change applies to that same Medicine instead of creating a new one: the list holds exactly one entry for it with the new values, no entry under the old name or old Half-life is left behind, and no second Medicine appears

### AC-10 (US-01, US-03) — happy path (leaving without saving)

**Given** the Medicine taker has started adding a Medicine or changing "Ibuprofen"
**When** they leave the form without saving
**Then** nothing is added and "Ibuprofen" keeps its previous values

### AC-11 (US-04) — happy path

**Given** the Medicine taker has saved Medicines
**When** they close the app completely (or the phone restarts) and open it again
**Then** all their Medicines are still in the list, with the same names and Half-lives

### AC-12 (US-05) — authorization

**Given** the Medicine taker has registered Medicines on their phone
**When** anyone tries to reach that list from outside the phone (another device, a computer, a web page)
**Then** nothing is available to them: there is no account to sign in to, and the app never sends the Medicines anywhere

## 6. Non-functional requirements

| Aspect | Target | Measurement |
|---|---|---|
| Time to register a Medicine | ≤ 30 s median, from opening the add form to a saved Medicine | manual timing of 5 attempts before release |
| Time to show the list | ≤ 200 ms for 50 Medicines | performance test on the reference phone (the owner's own phone) |
| App start to the list | ≤ 2 s cold start | manual timing of 5 cold starts on the reference phone |
| Validation correctness | 100% of the validation reference cases pass (AC-02, AC-03, AC-04, AC-08, AC-08b) | automated test suite |
| Offline operation | 100% of this slice's features work with no network connection | test pass with the phone in airplane mode |
| Durability | 0 saved Medicines lost across app close, force-quit or phone restart | automated restart test plus a manual force-quit check |

## 6.1 Security / privacy

- **Data classification:** confidential. The list of medicines a person takes reveals their health conditions.
- **Personal data touched:** medicine names (text, health-sensitive) and half-lives (number with a unit, low sensitivity on their own). Both are entered by the Medicine taker about themselves.
- **AuthZ/AuthN impact:** no sign-in and no permission checks. There is one Medicine taker, and the phone's own lock is the only gate. The app sends no records off the phone.
- **Abuse cases:**
  - Someone else uses the unlocked phone: they can see the list. This is accepted for the first version, and the phone's lock is the control.
  - Leak through sharing, export or backup: hidden by design. The app has no such feature (non-goal, §3).
  - Unusual text in a medicine name (very long text, special characters, emoji): names are shown as plain text and limited to 100 characters.
  - Spam or mass creation: not applicable, since there is a single local user and no shared service.
- **Security review:** Required (light). This slice is the first to store health-sensitive personal data. `design` must confirm where on the phone the Medicines are stored and that they are never transmitted.

## 7. Metrics / KPIs

- **Medicines registered:** baseline 0 (no app), target: every medicine the owner currently takes is registered within 7 days of installing this slice.
- **Time to register a Medicine:** baseline TBD; measurement plan: the owner times their first 5 registrations. Target: median ≤ 30 s within the first week.
- **Saved Medicines lost:** baseline 0 (nothing stored yet), target: 0 lost over the first 30 days, checked once a week by comparing the list with the owner's own list of medicines.

## 8. Open questions

None. The open scope question (roadmap D1) was decided by the owner on 2026-12-05, and every other decision comes from the idea brief, the whole-product spec or the assumptions confirmed in this spec's interview.
