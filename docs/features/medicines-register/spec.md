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
  - <!-- added-by-fix: review R-1 (2026-12-05) --> Degraded mode: if iOS cannot exclude the database from backups at launch (the native call fails or the channel is missing), the app still starts. The Medicines list warns "Your Medicines may be included in iCloud backups." for that launch, and the next launch tries again. The only copy that can then exist is in the user's own iCloud backup. The app still sends nothing anywhere, so AC-12 holds. The policy is in [ADR-0003](./adr/0003-keep-medicine-data-in-the-os-sandbox-excluded-from-backups.md).
  - Unusual text in a medicine name (very long text, special characters, emoji): names are shown as plain text and limited to 100 characters.
  - Spam or mass creation: not applicable, since there is a single local user and no shared service.
- **Security review:** Required (light). This slice is the first to store health-sensitive personal data. `design` must confirm where on the phone the Medicines are stored and that they are never transmitted.

## 7. Metrics / KPIs

- **Medicines registered:** baseline 0 (no app), target: every medicine the owner currently takes is registered within 7 days of installing this slice.
- **Time to register a Medicine:** baseline TBD; measurement plan: the owner times their first 5 registrations. Target: median ≤ 30 s within the first week.
- **Saved Medicines lost:** baseline 0 (nothing stored yet), target: 0 lost over the first 30 days, checked once a week by comparing the list with the owner's own list of medicines.

## 8. Open questions

The open scope question (roadmap D1) was decided by the owner on 2026-12-05, and every other decision comes from the idea brief, the whole-product spec or the assumptions confirmed in this spec's interview. One question is deferred to step 4:

| # | Question | Owner | Due | Source |
|---|---|---|---|---|
| Q-1 | `HalfLife.elapsed` (`lib/features/medicines/domain/half_life.dart:33-36`) does not hold for every Half-life that `parse` accepts. With days as the unit, 1e10 saturates to the largest `Duration`, 1e300 throws `UnsupportedError`, and 1e-300 becomes `Duration.zero`. ADR-0001 tells step 4 to use `elapsed` for its maths. Step 4 decides how to handle this: for example, a `double hours` getter for the formula, or a deliberate clamp or refusal, each with tests for the extreme values. Nothing in step 2 calls `elapsed`. **Resolved 2026-12-17** by step 4: a double-precision `HalfLife.hours` replaced `elapsed`, with tests for the extreme values → [estimate-view ADR-0002](../estimate-view/adr/0002-compute-remaining-amounts-in-double-precision-hours.md). | owner (step 4 estimate) | before `specify` of step 4 (estimate) | review round 3, R3-3 (2026-12-05) |

## Test plan

Levels used (sad.md `target_surfaces: [mobile-app]`): unit, integration, component, e2e-through-UI. Contract does not apply because the slice has no interface between participants. Visual-regression does not apply because it is for web UIs only.

### AC coverage

| AC (spec.md §5) | Test name (intent-based) | Level | Expected outcome |
|---|---|---|---|
| AC-01 (happy path) | valid medicine is saved as a new medicine | unit | The save use case stores one new Medicine with a fresh id and the entered name and Half-life |
| AC-01 (happy path) | form saves a valid medicine | component | Entering "Ibuprofen" and 2 hours and tapping save makes exactly one save request with those values |
| AC-01 (happy path) | user adds a medicine and sees it listed | e2e-through-UI | Following list → add → form → save (ux-flows Flow US-01) returns to the list, which shows a saved confirmation and "Ibuprofen — 2 hours" |
| AC-02 (error) | invalid half-life is rejected | unit | Each reference case is refused with the invalid Half-life failure: empty, "0", "-1", "abc" and "   ". A valid amount such as " 2 " or "1,5" (comma as decimal separator) is accepted |
| AC-02 (error) | form explains invalid half-life and keeps input | component | After saving with Half-life "0", the form shows that the Half-life must be a positive number of hours or days. The typed text is still in the field and no save was made |
| AC-03 (error) | invalid name is rejected | unit | An empty or spaces-only name, or one of 101 characters, is refused with the invalid name failure. A name of exactly 100 characters is accepted, and an emoji counts as one character |
| AC-03 (error) | form explains invalid name and keeps input | component | After saving with an empty name and an invalid Half-life, the form shows both explanations together. The typed text stays and no save was made |
| AC-04 (domain invariant) | duplicate name is rejected regardless of case | unit | With "Ibuprofen" stored, saving "ibuprofen " is refused with the duplicate-name failure and nothing is added. The same happens for "Ібупрофен" and "ібупрофен " (Cyrillic case folding) |
| AC-04 (domain invariant) | unique name key backstops duplicates | integration | A second write with the same name key, bypassing the domain check, is stopped by the database. The repository reports the duplicate-name failure and does not throw |
| AC-04 (domain invariant) | form explains duplicate name | component | When the save reports a duplicate name, the form says a Medicine with that name already exists and keeps the input |
| AC-05 (happy path) | half-life is formatted as entered | unit | 1 day shows as "1 day", 58 days as "58 days", 2 hours as "2 hours", and 2.0 hours as "2 hours" (the trailing ".0" is dropped) |
| AC-05 (happy path) | medicines are listed sorted by name ignoring case | integration | After "paracetamol", "Ibuprofen" and "Amiodarone" are stored in a scrambled order, the list query returns Amiodarone, Ibuprofen, paracetamol, each with its amount and unit unchanged |
| AC-05 (happy path) | list shows each medicine with its half-life as entered | component | The Medicines list shows the three Medicines in the given order, as "Amiodarone — 58 days", "Ibuprofen — 2 hours" and "paracetamol — 2 hours" |
| AC-06 (happy path, empty list) | empty list invites adding the first medicine | component | With no Medicines, the list says that none is registered yet. Tapping the shortcut opens the form in add mode |
| AC-07 (happy path) | editing a medicine updates it | unit | Saving "Ibuprofen" with 4 hours in edit mode updates the existing Medicine with the same id and makes no new one |
| AC-07 (happy path) | user corrects a half-life and sees it once | e2e-through-UI | Following list → tap "Ibuprofen" → change 2 to 4 → save (ux-flows Flow US-03) shows "Ibuprofen — 4 hours" exactly once |
| AC-08 (domain invariant) | rename onto another medicine's name is refused | unit | Renaming "Paracetamol" to "IBUPROFEN" while "Ibuprofen" exists is refused with the duplicate-name failure, and "Paracetamol" is unchanged |
| AC-08 (domain invariant) | case change of own name is allowed | unit | Renaming "Ibuprofen" to "IBUPROFEN" is saved, because the duplicate check ignores the Medicine's own id |
| AC-08 (domain invariant) | name key index allows own case change and blocks another's name | integration | In the database, updating "Ibuprofen" to "IBUPROFEN" succeeds. Updating "Paracetamol" to the name key of "Ibuprofen" is stopped and reported as a duplicate name, and both rows stay as they were |
| AC-08 (domain invariant) | edit form explains duplicate name | component | In edit mode, a duplicate-name result shows that a Medicine with that name already exists and keeps the edit |
| AC-08b (error) | invalid edit is rejected and stored medicine is unchanged | unit | Saving "Ibuprofen" in edit mode with an invalid Half-life or name returns the same failure as when adding. No update is made, and the stored Half-life stays 2 hours |
| AC-08b (error) | edit form gives the same explanation as add form | component | In edit mode, an invalid Half-life or name shows the same explanation as in add mode. The edit stays on screen and no save is made |
| AC-09 (cross-context) | edit keeps the medicine's identity | unit | Renaming "Ibuprofen" to "Ibuprofen Forte" or changing its Half-life updates the Medicine with its original id. No new id is generated |
| AC-09 (cross-context) | rename updates the same row in place | integration | After the rename and a Half-life change, the database holds exactly one row for the Medicine, with the same id and the new values. Its name key is rewritten to "ibuprofen forte", and nothing remains under the old name or key |
| AC-09 (cross-context) | renamed medicine is listed once under its new name | e2e-through-UI | After the rename through the app, the list shows "Ibuprofen Forte" exactly once and no "Ibuprofen" entry |
| AC-10 (happy path, leaving) | leaving the form discards the draft without asking | component | Typing into the form and then cancelling or going back closes it with no confirmation prompt, and no save is made |
| AC-10 (happy path, leaving) | user leaves the form and nothing changes | e2e-through-UI | Leaving a started add returns to an unchanged list. Leaving an edit of "Ibuprofen" (2 changed to 4) returns to a list that still shows "Ibuprofen — 2 hours" |
| AC-11 (happy path, durability) | saved medicines survive reopening the database | integration | Medicines saved to a database file, which is then closed and reopened by a new database instance on the same file, come back with the same names, amounts and units |
| AC-12 (authorization) | source manifest cannot send or back up medicines off the phone | unit | The source Android manifest (`android/app/src/main`) has no network permission and has backup turned off, and its backup and transfer rules exclude every data domain. Adding network access there makes this test fail. It is a guard on the source only: permissions that plugins add when the manifests are merged are checked on the built release APK by release check RC-8 <!-- added-by-fix: review R-2 (2026-12-05) --> |
| AC-12 (authorization) | a failed iOS backup exclusion is reported, not thrown | unit | When the native exclusion call fails or the platform channel is missing on iOS, the exclusion reports `failed` instead of throwing, so the app still starts. On Android it reports that no call is needed <!-- added-by-fix: review R-1 (2026-12-05) --> |
| AC-12 (authorization) | list warns when the backup exclusion failed | component | When the exclusion failed, SCR-01 shows "Your Medicines may be included in iCloud backups." above both the filled list and the empty state. When the exclusion succeeded or was not needed, no warning is shown <!-- added-by-fix: review R-1 (2026-12-05) --> |

### Edge cases / error paths

Each error or authorization AC (AC-02, AC-03, AC-08b, AC-12) and each invariant AC (AC-04, AC-08) has its own rows above. The cases below are the further boundaries and failures the spec and SAD imply.

- **Unexpected storage failure while saving** (the database write throws something other than a duplicate) → expected: the form shows a general "couldn't save" message and keeps the input, and the list is unchanged. The app does not crash. Level: component.
- **List refreshes itself after a save** → expected: the repository's watch stream emits the new list after an insert and after an update, with no manual refresh. Level: integration.
- **Surrounding spaces in a name** → expected: "  Ibuprofen  " is saved as "Ibuprofen", and its name key equals the key of "ibuprofen". Level: unit.
- **Half-life boundaries** → expected: a very small positive amount such as "0.01" is accepted, there is no upper bound, and values like "1e400" (not finite), "NaN" and "2 hours" (unit typed into the number field) are refused with the Half-life explanation. Level: unit.
- **Schema upgrade from the skeleton** (schemaVersion 1 → 2) → expected: an existing version-1 database file gains the medicines table and its unique name-key index. The database rejects a Half-life amount of 0 and a duplicate name key. Level: integration.
- **iOS backup exclusion** → expected: on a real iOS device, the database directory carries the excluded-from-backup flag. Level: manual pre-release check RC-6, for the flag itself only, because automated tests cannot reach the native iOS side (SAD §11). What the app does when the call fails or the channel is missing is covered by the automated AC-12 unit and component rows above.
- **Force-quit and airplane mode** → expected: after a force-quit on the reference phone, all Medicines are still listed. With the phone in airplane mode, adding, listing and editing all work. Level: manual pre-release check (spec §6 durability and offline NFRs).

### Test data

- **Seed strategy:** the shared fixtures from data-model.md: a `medicine(...)` factory (defaults "Ibuprofen", 2 hours, a fixed UUID v7 id) and `seedMedicines(db, list)`, which inserts through the real drift repository so the name key is always written by the real mapper. Domain unit tests build value objects directly. They use fixed ids from a test id generator and a fixed clock, and never the real clock.
- **Integration dependency:** real SQLite. It is an in-memory database created fresh for each test, or a database file in a temporary directory for the restart test and the schema-upgrade test. The datastore is never mocked. Unit tests of the use case may use a hand-written in-memory repository fake, because they exercise domain rules, not persistence.
- **Cleanup boundary:** per test. Each test opens its own database and closes it in teardown. Temporary directories are deleted after each test, so no state carries over between tests or between runs.
- **UI tests:** component and e2e-through-UI tests run the real app widgets with the repository, database, clock and id-generator providers overridden. The e2e-through-UI tests use a fresh in-memory database per test.

### NFR validation (load)

The spec §6 numeric targets are about latency on one phone, not throughput, so they are checked as single-device performance scenarios with the performance tooling the repo already has. All of them run on the reference phone (the owner's own phone) in profile mode.

- **Time to show the list ≤ 200 ms for 50 Medicines** → scenario: seed 50 Medicines and open the Medicines list 10 times in one session. Metric: time from navigation to the fully rendered list. Threshold: every run ≤ 200 ms.
- **App start to the list ≤ 2 s cold start** → scenario: 5 cold starts with 50 Medicines seeded. Metric: time from launch to the rendered list. Threshold: every start ≤ 2 s.
- **Time to register a Medicine ≤ 30 s median** → scenario: 5 manually timed registrations, from opening the add form to the saved confirmation. Threshold: median ≤ 30 s.
- The validation-correctness (100%), offline (100%) and durability (0 lost) targets are covered by the AC rows and edge cases above, not by load scenarios.

### CI placement

The repo has no CI (CLAUDE.md), so this is advice for the local checks.

- **Before every commit (local checks):** unit, integration, component and e2e-through-UI. All of them run with the repo's standard test command on in-memory or temp-file databases and are fast.
- **Before release:** the NFR performance scenarios on the reference phone, plus the manual checks for iOS backup exclusion, force-quit and airplane mode.
