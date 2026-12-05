---
status: Draft
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead", "Security Lead"]
updated_at: "2026-12-05"
feature_size: "S"
target_surfaces: [mobile-app]  # filled in §4 — subset of: backend-service | web-frontend | mobile-app | desktop-app | cli | worker | library-sdk. Read (never re-derived) by api/sequences/tasks/plan-tests/review → _shared/surfaces.md
---

# Software Architecture Document — dose-log

> **Spec:** [spec.md](./spec.md) · **Glossary:** [CONTEXT](../../../CONTEXT.md) (project-wide; no feature-level CONTEXT.md) · **UX flows:** none (skipped on route `quick`; the step-2 [`medicines-register/ux-flows.md`](../medicines-register/ux-flows.md) is the closest precedent)
> **Foundation:** [architecture map](../../architecture-map.md) and project ADRs [P-0001](../../adr/0001-build-a-flutter-app-with-riverpod.md) (Flutter + Riverpod), [P-0002](../../adr/0002-organise-code-feature-first-with-layers.md) (feature-first, layered), [P-0003](../../adr/0003-persist-locally-in-sqlite-via-drift.md) (drift/SQLite, UUID v7, UTC). "P-NNNN" marks a project ADR in `docs/adr/`. "MR-NNNN" marks a `medicines-register` ADR in [`../medicines-register/adr/`](../medicines-register/adr/). A bare "ADR-NNNN" is one of this feature's ADRs in `./adr/`.
> **Builds on:** the [`medicines-register` SAD](../medicines-register/sad.md) and its [data model](../medicines-register/data-model.md) (the `medicines` table, schema version 2). Both are designed but not yet implemented.
> Interview depth: easy. Decisions taken by default are listed in the assumptions ledger at the end.

## 1. Introduction and goals

**Intent.** This slice lets the Medicine taker log every Dose they take: which Medicine, how many mg, and when (now, or any earlier minute). They can see the Dose history of each Medicine newest first, correct or delete a Dose they got wrong, and delete a Medicine together with its Doses after a warning that says how many Doses go with it. It adds the second kind of stored, health-sensitive data, after the Medicines from step 2. Every Dose refers to its Medicine by the Medicine's id only (medicines-register §4, choice 3). Step 4 (Estimate view) adds up the Doses logged here, so the Dose shape fixed here (a positive amount in mg and a UTC instant to the minute) is what the estimate maths reads.

**Top-3 quality goals (1-liners; full scenarios in §10):**

1. **Record correctness:** the Dose history holds only valid Doses, an edit changes the same Dose, and deleting a Medicine leaves no Dose behind (100% of the validation reference cases pass: AC-03, AC-04, AC-10; 0 Doses left without their Medicine: AC-12, AC-13).
2. **Privacy and durability on the phone:** no Dose ever leaves the phone, everything works offline, and no saved Dose is lost (and no deleted Dose comes back) across app close, force-quit or phone restart (US-05, US-06).
3. **Responsiveness:** logging a Dose takes a median of 15 s or less from a cold start, and a Dose history of 2,000 Doses (among 10,000) shows within 200 ms.

**Stakeholders.**

| Role | Interest | Sign-off owner? |
|---|---|---|
| Medicine taker (also the product owner) | Logs, reviews, corrects and deletes their own Doses, and deletes Medicines they no longer track. Wants the record complete, correct, private and never lost | Yes (product) |
| Tech Lead | SAD approval; the Dose shape and the Medicine-deletion contract that step 4 builds on | Yes |
| Security Lead | The light security review that spec §6.1 requires: Doses are stored like the Medicines and never transmitted | Yes (§6.1 only) |

<!-- Decision overrides (¶4) — populated by the critic resolution loop, empty otherwise. -->

## 2. Constraints

**Technical.**
- Dart 3.11 (`sdk: ^3.11.1`) / Flutter 3.41. Targets are Android and iOS phones (P-0001).
- `flutter_riverpod` ^3.3.2 for state and dependency injection. Material 3 widgets with the one `ThemeData` in `lib/app.dart` (P-0001).
- SQLite through `drift` **2.34.0** and `drift_dev` **2.34.0**, pinned together, plus `drift_flutter` ^0.3.1. `uuid` ^4.6.0 provides v7 IDs (P-0003). `PRAGMA foreign_keys = ON` is already set in `AppDatabase.beforeOpen` (scaffold).
- `go_router` for navigation, introduced by step 2 (MR-0004). Each feature exports its routes from `presentation/`; `lib/app.dart` assembles them.
- Feature-first, layered code: this slice fills `lib/features/doses/{domain,data,presentation}/`. `domain/` is pure Dart with no Flutter or drift imports, and dependencies point inward: presentation → domain ← data (P-0002).
- **Builds on step 2.** The `medicines` table (schema version 2, [`01_create_medicines`](../medicines-register/migrations/)), the `Medicine` entity and the medicines repository must exist before this slice's code lands. The `doses` table is therefore schema version 3.

**Organisational.**
- Size S: about 1 week and 2–5 PRs (`.size`). Route `quick`.
- One developer, who is also the owner and the only user. There is no external deadline (spec §1, idea brief §4).
- There is no CI in v1. The local checks in `CLAUDE.md` (analyze, format, test, debug APK build, `build_runner`) gate every commit.

**Conventions.**
- [`CLAUDE.md`](../../../CLAUDE.md) and the [architecture map § Conventions](../../architecture-map.md#conventions-cited--the-rules-a-new-feature-must-match).
- IDs are UUID v7 strings from `IdGenerator.next()`, generated before the insert. Every instant is stored as UTC and converted to local time only at the UI boundary. The domain reads `clockProvider` and never calls `DateTime.now()`.
- Validation returns a typed `sealed` failure with a human-readable message and never throws for user input. Unexpected exceptions surface as `AsyncValue.error`.
- A schema change follows the 5-step drift recipe: table class, `schemaVersion` bump plus `onUpgrade` step, `build_runner`, schema dump to `drift_schemas/`, migration test.
- Features talk through domain interfaces and Riverpod providers, with no events (architecture map § Conventions).

**Regulatory / external.**
- No formal compliance regime applies. This is personal use by its owner, and no third party processes the data. Doses are still classified **confidential**: amounts and times reveal what medicine a person takes and their daily routine (spec §6.1).
- No accounts, no network transmission, no sync, backup or export (spec §3, §6.1; idea brief §5). Doses must be kept the same way as Medicines (spec §6.1, MR-0003).

## 3. Context and scope

The Medicine taker uses the app on their own phone to log each Dose they take against a Medicine they registered in step 2, and to review and correct that record. As in step 2, the system has no external software partner: no server, no account, no drug database and no reminder service (spec §3). Its only neighbour is the phone's operating system. The OS provides the app-private storage that already holds the Medicines database (excluded from OS backups by MR-0003), the device lock that is the only access gate (spec §6.1), and the local time zone and daylight-saving rules used to show and enter Dose times (AC-02, AC-06b).

<!-- brownfield: scaffold skeleton only — lib/core/{db,ids,time} exist (AppDatabase with no tables, schemaVersion 1, PRAGMA foreign_keys ON in beforeOpen); lib/features/doses/{domain,data,presentation}/ are empty; step 2 (medicines-register) is designed and its migration staged, but no medicines code exists yet. No code has changed since scaffold (f335c7b), so the architecture map is current. -->

**External systems (in / out):**

| Actor or system | Type | Interaction |
|---|---|---|
| Medicine taker | Person | Logs a Dose, reads a Dose history, corrects or deletes a Dose, deletes a Medicine with its Doses (US-01 – US-04) |
| Phone OS (Android / iOS) | System (external) | App-private file storage for the database (backup-excluded, MR-0003), the device lock, the clock and the local time zone with its daylight-saving rules |
| Any server, cloud or other device | — | None, deliberately: there is no account and nothing is transmitted (US-06, AC-15) |

**C4 Context (L1):**

```mermaid
C4Context
    title dose-log — System Context

    Person(taker, "Medicine taker", "The single person who logs their own Doses")
    System(app, "Medicine level tracker", "Mobile app: registers Medicines and logs Doses, on the phone only")
    System_Ext(os, "Phone OS", "Android or iOS: app-private storage, device lock, clock and local time zone")

    Rel(taker, app, "Logs, reviews, corrects and deletes Doses; deletes a Medicine with its Doses", "touch UI")
    Rel(app, os, "Keeps its database file in backup-excluded app-private storage; reads the clock and time zone", "file I/O, platform APIs")
```

## 4. Solution strategy

**Target surface: `mobile-app` (one surface).** The owner requires a mobile app (idea brief §5), P-0001 targets Android and iOS phones, and step 2 already declared `[mobile-app]`. Every spec §4 story is a touch interaction by the Medicine taker on their own phone. There is no backend, worker or other surface, because nothing leaves the phone (US-06). With a single surface that an existing constraint already fixes, this needs no ADR.

**UI architecture (mobile-app).** The app is cross-platform Flutter with Material 3, and state and dependency injection go through Riverpod (P-0001). Routing uses `go_router` (MR-0004). Screens are composed from Material 3 and `lib/core/widgets/`, modelled on step 2's list and form (the closest UI precedent). This slice adds two screens, the Dose history and the Dose form (log and correct modes), and fixes where they sit in the navigation (choice 3).

**Top strategic choices (the seeds for ADRs):**

1. **Deleting a Medicine deletes its Doses through a foreign-key cascade** → [ADR-0001](./adr/0001-delete-doses-with-their-medicine-by-a-foreign-key-cascade.md). `doses.medicine_id` references `medicines(id)` with `ON DELETE CASCADE`, and `PRAGMA foreign_keys` is already on. One `DELETE` of the Medicine row removes its Doses atomically, so the storage engine itself guarantees "0 Doses left without their Medicine" (AC-12, AC-13). drift's generated write-propagation rules make `doses` streams re-emit, which step 4 relies on. Supports quality goal 1.
2. **The `doses` feature owns "delete a Medicine with its Doses"** → [ADR-0002](./adr/0002-own-medicine-deletion-in-the-doses-feature.md). A `DeleteMedicineWithDoses` use case in `doses/domain` counts the Doses for the warning and deletes through a new `MedicineRepository.delete(id)`. The dependency stays one-way: `doses` → `medicines`, never back. `medicines` has no delete UI. Supports quality goal 1.
3. **A Medicine's Dose history opens by tapping it in the Medicines list** → [ADR-0003](./adr/0003-open-a-medicines-dose-history-from-the-medicines-list.md). The Medicines list stays home and gains a "Log a Dose" action. The Dose history hosts "Log a Dose", "Edit Medicine" and "Delete Medicine". The Dose form chooses the Medicine itself when it is opened from a history or only one Medicine exists, and sends the Medicine taker to add one when none exists (AC-05). Supports quality goal 3 (≤ 15 s to log).
4. **A Dose is a positive amount in mg plus a UTC instant to the minute, identified by a UUID v7 id that a correction never changes.** This is inherited from P-0003 and needs no new ADR. The amount is kept as entered (a double, no upper limit). The time is converted from the phone's local date and time to UTC at the UI boundary and truncated to the minute (AC-02). It must not be after the clock reading at save time (AC-04). A correction updates the amount and the time of the same row (AC-09) and **never changes its Medicine**: moving a Dose to another Medicine is a spec §3 non-goal, so the Dose is deleted and logged again instead. Showing a Dose converts back to the phone's *current* local time, so a time-zone change shows the same real moment (AC-06b). Step 4's maths reads exactly these two fields. Supports quality goal 1.
5. **Doses live in the same on-phone database as the Medicines, under the same privacy settings.** This is inherited from MR-0003 and needs no new ADR. The `doses` table is added to the existing `AppDatabase` file, which sits in app-private storage, is excluded from OS backup and device transfer, and uses OS file encryption. The slice adds no permission, no network package and no logging of Dose amounts or times. This is the confirmation that the spec §6.1 light security review asks for: Doses are stored like the Medicines and are never transmitted. Supports quality goal 2.

Each tactical decision in later sections should trace to one of these seeds. A tactical decision that *contradicts* a strategic choice is a red flag and is surfaced in §11.

## 5. Building block view

The slice fills the existing, empty `doses` feature module in the layered, feature-first style of P-0002. It adds no new module. `presentation/` (screens, routes, Riverpod providers) depends on `domain/` (pure Dart: the Dose entity, value objects, typed failures, the repository interface and use cases). `data/` implements that interface with drift, and dependencies only point inward. Across features, `doses` depends on `medicines/domain` and on the Riverpod providers in `medicines/presentation` (the repository `Provider` and the Medicines `StreamProvider`, which CLAUDE.md places there): it uses them to list Medicines for the picker, to reference a Medicine by id and to delete one (ADR-0002). `medicines` never imports `doses`; it reaches `doses` screens by route path only (ADR-0003). The shared seams in `lib/core/` (`appDatabaseProvider`, `clockProvider`, `idGeneratorProvider`) are reused unchanged, except that `AppDatabase` gains the Doses table. This keeps every validation and time rule unit-testable without Flutter or a database, which is quality goal 1.

**Internal decomposition** (file names are indicative; `tasks` fixes them; ✱ marks a change to step-2 code):

```
lib/
├── app.dart                          ✱ assembles the doses routes too (MR-0004)
├── core/
│   ├── db/
│   │   ├── app_database.dart         ✱ registers the Doses table, schemaVersion 2 → 3 + onUpgrade step
│   │   └── doses_table.dart          drift table class: medicine_id references medicines(id) ON DELETE CASCADE (ADR-0001); columns fixed by data-model
│   ├── routing/app_paths.dart        route path constants shared by features (ADR-0003)
│   ├── text/decimal_input.dart       ✱ pure Dart: parses "0.5" or "0,5" to a finite double, moved out of step 2's HalfLife and shared
│   └── time/local_minute.dart        pure Dart: local date and time to a UTC minute and back, with the AC-02 DST rules
└── features/
    ├── medicines/                    step 2
    │   ├── domain/medicine_repository.dart   ✱ + delete(id) (ADR-0002)
    │   ├── data/drift_medicine_repository.dart ✱ + delete(id): one DELETE, the cascade removes the Doses
    │   └── presentation/             ✱ SCR-01: tapping a Medicine opens its Dose history, + "Log a Dose" action;
    │                                   the add form pops with the new Medicine's id (ADR-0003, AC-05)
    └── doses/
        ├── domain/                   pure Dart: no Flutter, no drift
        │   ├── dose.dart             entity: id (UUID v7), medicineId, DoseAmount, takenAt (UTC, to the minute)
        │   ├── dose_amount.dart      value object: positive finite mg, no upper limit, shown without trailing zeros
        │   ├── dose_failure.dart     sealed failures: no Medicine chosen, invalid amount, time in the future
        │   ├── dose_repository.dart  interface: watch for a Medicine (newest first), find by id, count for a Medicine,
        │   │                         insert, update, delete
        │   ├── save_dose.dart        use case: validate (all failures at once), insert with a new id, or update the amount
        │   │                         and taken-at in place (a correction never changes medicineId)
        │   └── delete_medicine_with_doses.dart  use case: count Doses for the warning, then delete the Medicine (ADR-0002)
        ├── data/
        │   ├── dose_mapper.dart      row to entity and back (UTC instant)
        │   └── drift_dose_repository.dart
        └── presentation/
            ├── dose_providers.dart   repository Provider, history StreamProvider.family by Medicine id, form Notifier
            ├── doses_routes.dart     /medicines/:id/doses, /doses/new, /doses/:doseId/edit (ADR-0003)
            ├── dose_history_screen.dart  newest first, empty state, Log / Edit Medicine / Delete Medicine actions
            └── dose_form_screen.dart     log and correct modes, Medicine picker (log mode only; read-only in correct mode),
                                          no-Medicine state, Delete Dose
```

**C4 Container (L2):** one container per declared surface (`mobile-app`), plus its datastore.

```mermaid
C4Container
    title dose-log — Containers

    Person(taker, "Medicine taker", "Logs and reviews their own Doses")

    Container_Boundary(phone, "Medicine taker's phone") {
        Container(mobile, "Mobile app", "Flutter 3.41, Riverpod, go_router", "Medicines list and form (step 2), Dose history and Dose form, domain validation, drift repositories")
        ContainerDb(db, "Local database", "SQLite via drift 2.34.0", "medicines and doses tables, doses cascade-deleted with their Medicine, app-private, excluded from OS backups")
    }

    System_Ext(os, "Phone OS", "Android or iOS: sandbox, file encryption, device lock, clock and local time zone")

    Rel(taker, mobile, "Logs, reviews, corrects and deletes Doses; deletes a Medicine with its Doses", "touch UI")
    Rel(mobile, db, "Reads and writes Medicines and Doses through the repositories", "drift, in-process")
    Rel(mobile, os, "Reads the clock and the local time zone", "platform APIs")
    Rel(db, os, "Kept as a file in app-private storage", "file I/O")
```

## 6. Runtime view

design seeds three primary flows here. The `sequences` stage then covers every spec §5 AC, including correcting and deleting a Dose (US-03: AC-09 – AC-11), the same-minute and time-zone cases (AC-02b, AC-06b), leaving the form without saving (AC-16), and the privacy flow (AC-15). Participants are §5 building blocks of the Mobile app container plus the Local database.

**Critical flow 1: log a Dose (US-01, AC-01 – AC-05)**

```mermaid
sequenceDiagram
    actor Taker as Medicine taker
    participant UI as Mobile app - presentation (Dose form)
    participant Save as Mobile app - doses domain (save Dose)
    participant Repo as Mobile app - doses data (repository)
    participant DB as Local database
    Taker->>UI: taps Log a Dose on the Medicines list or on a Dose history
    alt no Medicine registered (AC-05)
        UI-->>Taker: register a Medicine first, with a shortcut to add one
        Note over Taker,UI: after the new Medicine is saved, the Dose form opens with it chosen
    else one or more Medicines
        UI->>UI: default time is the clock reading when the form opens, to the minute (AC-02)
        UI-->>Taker: Dose form, Medicine chosen when opened from its history or when only one exists
        Taker->>UI: enters the amount, keeps or changes the date and time, taps save
        UI->>Save: save draft (Medicine id or none, amount text, taken-at converted from local time to a UTC minute)
        Save->>Save: validate the Medicine choice, the amount and that the time is not after now
        alt a field is invalid (AC-03, AC-04)
            Save-->>UI: failures, all at once
            UI-->>Taker: explains each failure, input kept
        else every field valid
            Save->>Repo: insert the Dose with a new UUID v7 id
            Repo->>DB: insert the row (id, Medicine id, amount, UTC taken-at)
            DB-->>Repo: ok
            Repo-->>Save: saved
            Save-->>UI: saved
            UI-->>Taker: saved confirmation, the Dose appears in its Medicine's Dose history (AC-01)
        end
    end
```

**Critical flow 2: open a Dose history (US-02, US-05, AC-06, AC-07, AC-08, AC-14)**

```mermaid
sequenceDiagram
    actor Taker as Medicine taker
    participant UI as Mobile app - presentation (Dose history)
    participant Repo as Mobile app - doses data (repository)
    participant DB as Local database
    Taker->>UI: taps a Medicine on the Medicines list (also after a rename, a restart or a force-quit)
    UI->>Repo: watch the Doses of this Medicine id
    Repo->>DB: select the Doses by Medicine id, newest taken-at first, then latest id first
    DB-->>Repo: rows
    Repo-->>UI: stream of Doses (re-emits after every save, correction or deletion)
    alt no Dose logged yet (AC-07)
        UI-->>Taker: no Dose logged yet, with a shortcut to log the first one with this Medicine chosen
    else one or more Doses (AC-06, AC-08, AC-14)
        UI-->>Taker: each Dose with its amount in mg without trailing zeros and its date and time in the phone's current local time, newest first
    end
```

**Critical flow 3: delete a Medicine with its Doses (US-04, AC-12, AC-13)**

```mermaid
sequenceDiagram
    actor Taker as Medicine taker
    participant UI as Mobile app - presentation (Dose history)
    participant Del as Mobile app - doses domain (delete Medicine with Doses)
    participant DoseRepo as Mobile app - doses data (repository)
    participant MedRepo as Mobile app - medicines data (repository)
    participant DB as Local database
    Taker->>UI: taps Delete Medicine on the Dose history of Ibuprofen
    UI->>Del: count the Doses of this Medicine
    Del->>DoseRepo: count by Medicine id
    DoseRepo->>DB: count the Doses of this Medicine
    DB-->>DoseRepo: 3
    DoseRepo-->>Del: 3
    Del-->>UI: 3
    UI-->>Taker: warning - Ibuprofen and its 3 Doses will be deleted
    alt the Medicine taker cancels
        UI-->>Taker: nothing changes, the Dose history stays open
    else the Medicine taker confirms
        UI->>Del: delete this Medicine
        Del->>MedRepo: delete the Medicine by id
        MedRepo->>DB: delete the Medicine row
        Note over DB: ON DELETE CASCADE removes its Doses in the same statement (ADR-0001)
        DB-->>MedRepo: ok
        MedRepo-->>Del: deleted
        Del-->>UI: deleted
        UI-->>Taker: back on the Medicines list without Ibuprofen, other Medicines' Doses unchanged (AC-13)
    end
```

**Critical flow 4: log a Dose for a chosen time (US-01, AC-02, AC-02b)**

Added by `sequences`, like flows 5 to 8 and the cross-cutting flow. Participants are generic: `ui` is the Mobile app's presentation layer (Dose history, Dose form), `service` is the doses domain use cases together with the repository interface, and `data-store` is the Local database. Flow 1 shows the validation branches of logging. This flow adds what happens to the time the Medicine taker keeps or picks, and to two Doses in the same minute.

```mermaid
sequenceDiagram
    autonumber
    actor U as user (Medicine taker)
    participant UI as ui (Dose form, Dose history)
    participant S as service (save Dose)
    participant D as data-store
    Note over U,D: Precondition: Ibuprofen is registered, the Dose form opens from its Dose history at 09:41
    UI->>UI: default taken-at is the clock reading when the form opens, without seconds (09:41)
    UI-->>U: Dose form with Ibuprofen chosen and 09:41 today
    alt keeps the default time (AC-02)
        U->>UI: enters 250 mg and taps save at 09:44
    else picks an earlier date and time, to the minute, with no earliest limit (AC-02)
        U->>UI: enters 250 mg, picks the date and time, taps save
    end
    UI->>UI: converts the local date and time to a UTC minute
    alt the local time happens twice because the clocks go back
        Note over UI: takes its first occurrence
    else the local time is skipped because the clocks go forward
        Note over UI: moves it one hour later, 03:30 becomes 04:30
    end
    UI->>S: save draft (Medicine id, amount text, taken-at as a UTC minute)
    S->>S: validate the amount, and that taken-at is not after the clock reading at save (09:41 is accepted at 09:44)
    S->>D: insert the Dose with a new UUID v7 id
    Note over S,D: persists Dose - insert (id, Medicine id, amount, UTC taken-at), no check for another Dose in the same minute
    D-->>S: ok
    S-->>UI: saved, and the Dose history stream re-emits
    S->>D: read the Doses of Ibuprofen by Medicine id, newest taken-at first, then latest id first
    D-->>S: rows
    S-->>UI: Doses of Ibuprofen
    alt another Dose of Ibuprofen is already at the same minute (AC-02b)
        UI-->>U: saved without a warning, two separate 250 mg Doses at that minute, the one logged last listed first
    else no other Dose at that minute
        UI-->>U: saved confirmation, the Dose in its place by time
    end
    Note over U,D: Postcondition: one new Dose for the kept or picked minute, never in the future
```

**Critical flow 5: correct a Dose (US-03, AC-09, AC-10)**

```mermaid
sequenceDiagram
    autonumber
    actor U as user (Medicine taker)
    participant UI as ui (Dose history, Dose form)
    participant S as service (save Dose)
    participant D as data-store
    Note over U,D: Precondition: Ibuprofen has a Dose of 2500 mg at 08:00 today that should have been 250 mg at 07:30
    U->>UI: taps the 08:00 Dose on the Dose history of Ibuprofen
    UI->>S: load the Dose by its id
    S->>D: read the Dose by id
    D-->>S: the Dose (Medicine id, amount, UTC taken-at)
    S-->>UI: the Dose
    UI-->>U: Dose form in correct mode, amount and time filled, Medicine shown read-only
    U->>UI: changes the amount to 250 and the time to 07:30, taps save
    UI->>UI: converts the local date and time to a UTC minute (same rules as logging)
    UI->>S: save draft with the Dose id (amount text, taken-at as a UTC minute)
    S->>S: validate the amount and that taken-at is not after the clock reading (same rules as logging)
    alt the amount is invalid or the time is in the future (AC-10)
        S-->>UI: failures, all at once
        UI-->>U: same explanation as when logging, edit kept in the form
        Note over S,D: nothing written, the Dose keeps its previous amount and time
    else both fields valid (AC-09)
        S->>D: update the same row by id (amount and taken-at only, never the Medicine id)
        Note over S,D: persists Dose - update in place by id
        alt the store write fails unexpectedly
            D-->>S: store error
            S-->>UI: unexpected error
            UI-->>U: generic could not save message, edit kept in the form
        else the write succeeds
            D-->>S: ok
            S-->>UI: saved, and the Dose history stream re-emits
            UI-->>U: back on the Dose history, the Dose listed once as 250 mg at 07:30, in its place by time
        end
    end
    Note over U,D: Postcondition: the same Dose id, one row, no second Dose
```

**Critical flow 6: delete a Dose (US-03, AC-11)**

```mermaid
sequenceDiagram
    autonumber
    actor U as user (Medicine taker)
    participant UI as ui (Dose history, Dose form)
    participant S as service (delete Dose)
    participant D as data-store
    Note over U,D: Precondition: Ibuprofen has Doses at 08:00 and 14:00 today
    U->>UI: taps the 14:00 Dose, then Delete Dose in the Dose form
    UI-->>U: asks to confirm deleting this Dose
    alt the Medicine taker cancels
        UI-->>U: nothing changes, the Dose form stays open
        Note over UI,D: no delete call, both Doses stay
    else the Medicine taker confirms
        UI->>S: delete the Dose by its id
        S->>D: delete the row by id
        Note over S,D: persists Dose - delete by id
        D-->>S: ok
        S-->>UI: deleted, and the Dose history stream re-emits
        UI-->>U: back on the Dose history, only the 08:00 Dose is listed
    end
    Note over U,D: Postcondition: only the confirmed Dose is gone, the other Doses of Ibuprofen are unchanged
```

**Critical flow 7: leave the Dose form without saving (US-01, US-03, AC-16)**

```mermaid
sequenceDiagram
    autonumber
    actor U as user (Medicine taker)
    participant UI as ui (Dose form, Dose history)
    participant S as service (save Dose)
    participant D as data-store
    Note over U,UI: Precondition: the Dose form is open in log mode, or in correct mode for the 08:00 Dose of Ibuprofen, with typed input
    U->>UI: uses back or the form's cancel
    UI->>UI: discards the draft, no discard changes prompt
    UI-->>U: back where the form was opened from
    alt the form was in log mode
        Note over UI,D: no save call, no Dose added
    else the form was in correct mode
        Note over UI,D: no save call, the 08:00 Dose keeps its previous amount and time
    end
    Note over U,D: Postcondition: the data-store is unchanged, the Dose history shows what it showed before
```

**Critical flow 8: reopen a Dose history after a restart, a rename or a time-zone change (US-02, US-05, AC-06b, AC-08, AC-14)**

```mermaid
sequenceDiagram
    autonumber
    actor U as user (Medicine taker)
    participant UI as ui (Medicines list, Dose history)
    participant S as service (watch Doses)
    participant D as data-store
    Note over U,D: Precondition: Doses of Ibuprofen were logged, corrected and deleted, one of them at 08:00 on 1 March in Kyiv time
    opt the app was closed or force-quit, or the phone restarted (AC-14)
        U->>UI: opens the app again
        UI->>S: start data access
        S->>D: open the same database file in app-private storage
        Note over S,D: every saved row is read back as it was last saved, no deleted row is restored
    end
    opt Ibuprofen was renamed to Ibuprofen Forte or given a new Half-life (AC-08)
        Note over UI,D: the Medicine keeps its id, and its Doses refer to that id only
    end
    U->>UI: taps the Medicine on the Medicines list
    UI->>S: watch the Doses of this Medicine id
    S->>D: read the Doses by Medicine id, newest taken-at first, then latest id first
    D-->>S: rows (Medicine id, amount, UTC taken-at)
    S-->>UI: stream of Doses
    UI->>UI: converts each UTC taken-at to the phone's current time zone
    alt the phone switched from Kyiv to Warsaw time (AC-06b)
        UI-->>U: the 08:00 Kyiv Dose shown once, at 07:00 on 1 March
    else the time zone is unchanged
        UI-->>U: the Doses at the times they were logged
    end
    Note over U,D: Postcondition: the same Doses with the same Medicine, amounts and real moments, none lost, duplicated or brought back
```

**Cross-cutting: the Doses stay on the phone (US-06, AC-15)**

The `external-system` here is the Phone OS's backup and device-transfer service (§3), not a server of this product. Doses share the step-2 database file, so this is the same closed path as the step-2 cross-cutting flow, now carrying Doses too (MR-0003, §4 choice 5).

```mermaid
sequenceDiagram
    autonumber
    actor O as someone outside the phone
    participant S as service (Mobile app)
    participant D as data-store
    participant X as external-system (OS backup and transfer)
    Note over S,D: Precondition: Doses are saved in the same app-private database file as the Medicines, excluded from backup and device transfer
    X->>D: collect app files for a cloud backup or a device-to-device transfer
    D-->>X: database location excluded, nothing collected
    O->>S: tries to reach the Doses from another device, a computer or a web page
    Note over O,S: the app has no account, no sign-in, no network endpoint, no network code and logs no Dose amounts or times
    S-->>O: nothing reachable, no Dose is ever sent
    Note over O,X: Postcondition: no copy of the Doses exists outside the phone
```

**Coverage (spec §4 and §5)**

| Story / AC | Where it is shown |
|---|---|
| US-01 | Flows 1, 4 and 7 |
| US-02 | Flows 2 and 8 |
| US-03 | Flows 5, 6 and 7 |
| US-04 | Flow 3 |
| US-05 | Flows 2 and 8 |
| US-06 | Cross-cutting flow |
| AC-01 | Flow 1, the every-field-valid branch |
| AC-02 | Flow 4: default time, earlier time, and the two clock-change branches |
| AC-02b | Flow 4, the same-minute branch |
| AC-03, AC-04 | Flow 1, the invalid-field branch |
| AC-05 | Flow 1, the no-Medicine branch |
| AC-06 | Flow 2, the one-or-more-Doses branch |
| AC-06b | Flow 8, the time-zone branch |
| AC-07 | Flow 2, the no-Dose branch |
| AC-08 | Flow 8, the rename or Half-life option |
| AC-09 | Flow 5, the valid branch |
| AC-10 | Flow 5, the invalid branch |
| AC-11 | Flow 6, both branches |
| AC-12 | Flow 3, cancel and confirm branches. A Medicine with no Doses takes the same path with a count of 0, so it is also deleted only after confirmation |
| AC-13 | Flow 3, the confirm branch (other Medicines' Doses unchanged), then flow 2's no-Dose branch for the new "Ibuprofen", which has a new id |
| AC-14 | Flow 8, the restart option |
| AC-15 | Cross-cutting flow. Its guarantee is also enforced outside runtime: no network package and no release `INTERNET` permission (§8, QG-2b) |
| AC-16 | Flow 7, both branches |

**Notes from `sequences` (flags for later stages, not decisions)**

- **Persist steps for `data-model`.** Writes: insert a Dose with a new id (flows 1, 4), update the amount and taken-at in place by id (flow 5), delete one Dose by id (flow 6), and delete a Medicine whose Doses go by the cascade (flow 3). Reads: the Doses of one Medicine ordered by taken-at descending then id descending (flows 2, 4, 8), one Dose by id (flow 5), and the count of a Medicine's Doses (flow 3). This confirms the `(medicine_id, taken_at, id)` index from §7, which also serves the count and the cascade's lookup of child rows. Lookups by id use the primary key.
- **Unexpected store failure** is drawn only in flow 5, as the §8 branch (generic "could not save" message, input kept). It applies the same way to the inserts in flows 1 and 4 and the delete in flow 6. Flows 1 to 3 were seeded by `design` and are left untouched.
- **Participant labels.** Flows 1 to 3 (seeded by `design`) name the Mobile app layers. Flows 4 to 8 and the cross-cutting flow use the generic vocabulary (user, ui, service, data-store, external-system). Both styles describe the same §5 building blocks.
- **Phone OS as `external-system`.** The cross-cutting flow uses the Phone OS's backup and transfer service, which is in §3 and in the §5 C4 Container but not in the §5 internal decomposition. Nothing for `design` to add.
- **Local-to-UTC conversion in `ui`.** Flows 4, 5 and 8 convert in `ui`, as §8 requires (presentation only, through `lib/core/time/local_minute.dart`). The DST branches in flow 4 are that helper's rules, not the service's.

## 7. Deployment view

The slice ships inside the same app, installed on the Medicine taker's own phone (Android or iOS), and built locally. There is no server, replica or network path. It needs no on-device configuration beyond what step 2 sets (MR-0003: backup and device-transfer exclusions, the backup-excluded database location, no release `INTERNET` permission). The only change on the device is the database schema upgrade from version 2 to 3, which drift runs on the first launch after the update.

**Monitoring:**
- None in the app by design. There is no telemetry, analytics or crash-reporting SDK, because any of them would transmit data off the phone (US-06).
- Failures surface in the app: an unexpected error shows on the screen (`AsyncValue.error`), and the form keeps the input.
- Release checks are the spec §6 measurements, run by hand on the reference phone (§10).

**Scaling thresholds:**
- The NFR sizes the data at 10,000 Doses in total and 2,000 for one Medicine. One `doses` table with an index on `(medicine_id, taken_at, id)` serves the Dose history at that size. The history is loaded whole and rendered lazily, with no pagination.
- If the profile-mode test misses 200 ms, keyset paging (load the newest page, then the next page after the last `taken_at` and `id` seen) can be added in the repository without a schema change (§11).

## 8. Crosscutting concepts

| Concept | Convention | Where defined |
|---|---|---|
| Validation and errors | `DoseAmount`, the taken-at rule and the `SaveDose` use case return a `sealed` failure with a human-readable message and never throw for user input. Failures are **collected, not fail-fast**: a missing Medicine, an invalid amount and a future time can show together. A correction uses the same rules and messages as logging (AC-10). It changes only the amount and the taken-at: the Medicine is shown read-only, and the repository's update never writes `medicine_id` (spec §3 non-goal). An unexpected exception becomes `AsyncValue.error`: the form shows a generic "couldn't save" message and keeps the input | `CLAUDE.md`; here |
| Input parsing | The amount is trimmed and accepts either `.` or `,` as the decimal separator with any number of decimal places (AC-03). It must parse to a finite number above 0, with no upper limit (2500 is accepted). The parser is pure Dart in `lib/core/text/` and shared with step 2's Half-life | here |
| Time | A Dose's taken-at is a UTC instant truncated to the minute. The form's default is the `clockProvider` reading when the form opens, truncated (AC-02). At save, taken-at must not be after the `clockProvider` reading. Local date and time are converted to UTC only in `presentation/`, through one pure-Dart helper (`lib/core/time/local_minute.dart`): a repeated local time (clocks go back) is taken as its **first** occurrence, and a skipped local time (clocks go forward) moves **one hour later** (AC-02). Display converts back to the phone's current time zone (AC-06b) | P-0003; here |
| ID strategy and order | UUID v7 strings from `IdGenerator.next()`, generated before the insert and immutable. A correction updates the same row (AC-09). The Dose history is ordered by taken-at descending, then by id descending, so of two Doses in the same minute the one logged last comes first (AC-02b; v7 ids are time-ordered) | P-0003, `CLAUDE.md` |
| Display formatting | The amount is shown in mg as entered, without trailing zeros (`250`, `0.5`). Dates and times use the phone's current local time zone and Flutter's `MaterialLocalizations`, with no new formatting dependency. Medicine names are rendered as plain `Text` | here |
| Persistence and migrations | Only `data/` repositories touch drift (CLAUDE.md). This slice adds the rule that a table is read and written only by its own feature's `data/`, so only `doses/data` touches the `doses` table (ADR-0002); the cascade is the database's own action. Mappers turn rows into entities. The table arrives through the 5-step drift recipe (`schemaVersion` 2 → 3, schema dump, migration test). `medicine_id` is a foreign key with `ON DELETE CASCADE` (ADR-0001). `data-model` fixes the columns and indexes | `CLAUDE.md` § drift migrations; ADR-0001 |
| State and reactivity | The Dose history is a `StreamProvider.family` keyed by Medicine id, over the repository's drift `watch` query. It re-emits after every save, correction, deletion and Medicine deletion (the cascade's write-propagation, ADR-0001). The list is built lazily. The Dose form uses a `Notifier` whose save state is an `AsyncValue`. The Medicine picker reads step 2's Medicines `StreamProvider` | `CLAUDE.md` § Riverpod wiring |
| Navigation | `go_router` routes exported from `doses/presentation`. The Dose history is reached by tapping a Medicine. Leaving the Dose form with back or cancel discards the draft with no "discard changes?" prompt (AC-16) | ADR-0003, MR-0004 |
| Cross-feature dependencies | `doses` may import `medicines/domain` and the Riverpod providers in `medicines/presentation` (never its widgets). `medicines` never imports `doses`, and links to its screens only by the route paths in `lib/core/routing/`. `estimate` (step 4) may import both | ADR-0002 |
| Authentication / authorization | N/A. There is no sign-in and a single Medicine taker. The device lock is the only gate (spec §6.1) | spec §6.1 |
| Privacy and transmission | Doses live in the same backup-excluded database file as the Medicines. There is no network code and no release `INTERNET` permission. Dose amounts, times and Medicine names are never written to logs (`debugPrint`/`print`) | MR-0003; here |
| Internationalisation | A single UI language, English, with strings kept per screen. A decimal comma is accepted on input | here (as step 2) |
| Observability | None beyond in-app error display (see §7) | §7 |
| Events | None. Features talk through domain interfaces and providers | architecture map § Conventions |

## 9. Architecture decisions

| # | Title | Status | Section |
|---|---|---|---|
| 0001 | [Delete a Medicine's Doses with it through a foreign-key cascade](./adr/0001-delete-doses-with-their-medicine-by-a-foreign-key-cascade.md) | Accepted | §4 |
| 0002 | [Own Medicine deletion in the doses feature](./adr/0002-own-medicine-deletion-in-the-doses-feature.md) | Accepted | §4 |
| 0003 | [Open a Medicine's Dose history by tapping it in the Medicines list](./adr/0003-open-a-medicines-dose-history-from-the-medicines-list.md) | Accepted | §4 |

ADR files live under `docs/features/dose-log/adr/NNNN-<title>.md`. The inherited project decisions (P-0001 Flutter + Riverpod, P-0002 feature-first layers, P-0003 drift/SQLite with UUID v7 and UTC) live in `docs/adr/`, and step 2's (MR-0001 – MR-0004) in `docs/features/medicines-register/adr/`. None is repeated here.

## 10. Quality requirements

Each top-3 goal from §1 is expanded into scenarios. The targets and measurements are quoted verbatim from spec §6.

**QG-1. Record correctness**
- **When:** the validation reference cases run: no Medicine chosen, and an amount that is empty, zero, negative or not a number, plus the accepted forms `0.5`, `0,5` and `2500` (AC-03); a time after the current time, today or on a later date (AC-04); the same invalid amount or future time on a correction (AC-10). Also, a Medicine with 3 Doses is deleted while another Medicine has Doses of its own (AC-12, AC-13).
- **Then:** 100% of the validation reference cases pass (AC-03, AC-04, AC-10). 0 Doses left without their Medicine after a Medicine is deleted (AC-12, AC-13). A correction updates the same Dose: the same id, one row (AC-09).
- **How verify:** the automated test suite (`flutter test`). Domain unit tests in `test/features/doses/domain/` cover one case per reference case, with a `FixedClock` for the future-time rule and the minute truncation. Repository tests on an in-memory drift database (`AppDatabase(NativeDatabase.memory())`) check the cascade (0 Doses left for the deleted Medicine, the other Medicine's Doses unchanged), that a Dose with an unknown Medicine id is refused, the in-place update (row count and id unchanged), and the newest-first order including two Doses in the same minute (AC-02b).

**QG-2a. Durability**
- **When:** the Medicine taker logs, corrects and deletes Doses, closes the app, force-quits it or restarts the phone, and opens the app again (AC-14).
- **Then:** 0 saved Doses lost, and 0 deleted Doses restored, across app close, force-quit or phone restart.
- **How verify:** an automated restart test plus a manual force-quit check. The automated test writes, corrects and deletes Doses in a file-backed drift database in a temporary directory, closes it, reopens a new `AppDatabase` on the same file, and asserts every remaining Dose (Medicine, amount, UTC taken-at) and the absence of the deleted ones. The manual force-quit check is done on the reference phone before release.

**QG-2b. Privacy and offline operation**
- **When:** the phone has no network connection, or anyone tries to reach the Doses from outside the phone (AC-15).
- **Then:** 100% of this slice's features work with no network connection.
- **How verify:** a test pass with the phone in airplane mode.
- **Privacy check (AC-15, MR-0003, not a spec §6 NFR):** nothing is reachable off the phone. Step 2's automated manifest check (no `INTERNET` permission, `allowBackup="false"`, data-extraction rules present) keeps covering the shared database, and `review` confirms that this slice adds no network package to `pubspec.yaml`.

**QG-3. Responsiveness**
- **When:** the Medicine taker logs a Dose starting from a cold start, or opens the Dose history of a Medicine with 2,000 Doses among 10,000 in total.
- **Then:** time to log a Dose ≤ 15 s median, from tapping the app icon on a cold start (the app not in memory) to the confirmation that the Dose is saved; time to show a Dose history ≤ 200 ms for a Medicine with 2,000 Doses, among 10,000 Doses in total, from the tap that opens the history to the first frame showing its newest Doses.
- **How verify:** manual timing of 10 attempts before release on the reference phone, its model and OS version recorded with the results; performance test in profile mode on the reference phone (the owner's own phone), its model and OS version recorded with the results, with 10,000 seeded Doses.

## 11. Risks and technical debt

| Risk / debt | Severity | Mitigation | Owner |
|---|---|---|---|
This slice changes step-2 code and design (✱ in §5): ADR-0003 changes the navigation (tapping a Medicine opens its Dose history, not the edit form), the step-2 add form must return the new Medicine's id, `MedicineRepository` gains `delete(id)`, and the Half-life decimal parser moves to `lib/core/text/`. It also adds two `lib/core/` folders, `text/` and `routing/`, that CLAUDE.md's layout does not list yet (allowed by P-0002 as deliberate shared homes). The step-2 SAD, ux-flows and MR-0004 still describe tap-to-edit and a parser inside `HalfLife` | Medium | If step 2 is built first, dose-log tasks change the SCR-01 tap target, the add form's pop result and the parser's location, with widget and unit tests, and update the CLAUDE.md layout line. If step 2 is not built yet when its `tasks` run, build it the ADR-0003 way directly. ADR-0003 records the change | Tech Lead |
| Dart's local `DateTime` constructor resolves repeated and skipped local times in a platform-dependent way, so the AC-02 rules (first occurrence; one hour later) could differ between Android, iOS and the test host | Medium | One pure-Dart helper (`lib/core/time/local_minute.dart`) checks both cases explicitly instead of trusting the constructor. Its DST unit tests cover 03:30 on the spring-forward day and 03:30 on the fall-back day. They check the host's time zone themselves and skip with a stated reason when it has no matching transition, so plain `flutter test` stays green anywhere. Before release they are run with a pinned zone: `TZ=Europe/Kyiv flutter test test/core/time/` | Tech Lead |
| The Dose history loads every Dose of a Medicine on each emission, with no pagination, and might miss 200 ms for 2,000 Doses on an older phone | Low | Composite index `(medicine_id, taken_at, id)`, lazy list rendering, and the profile-mode test on the reference phone. Fallback: keyset paging in the repository, with no schema change (§7) | Tech Lead |
| Build order: the `doses` table is schema version 3 and references the `medicines` table from step 2's version 2. Building dose-log before step 2 breaks the migration chain | Low | The roadmap orders step 2 before step 3, and `tasks` makes the doses migration depend on step 2's migration | Tech Lead |
| If `PRAGMA foreign_keys` were switched off, the cascade would silently leave Doses without their Medicine | Low | The pragma is set in `AppDatabase.beforeOpen`. The ADR-0001 repository test fails if the cascade stops working | Tech Lead |
| There is no CI, so regressions are caught only by the local checks (brownfield gotcha from the architecture map) | Medium | Run the `CLAUDE.md` local checks (analyze, format, test, debug build, `build_runner`) before every commit | MykhailoYarushevskyi (owner) |
| A new phone, a factory reset or a reinstall loses every Dose, because OS backups are excluded by design (MR-0003) | Medium | Accepted trade-off, as for the Medicines. The KPI's weekly completeness comparison catches a loss. Revisit only through an owner-approved export feature (currently a spec §3 non-goal) | MykhailoYarushevskyi (owner) |
| Someone using the unlocked phone can see, change or delete Doses (spec §6.1 abuse case) | Low | Accepted in spec §6.1. The phone's lock is the control | MykhailoYarushevskyi (owner) |
| A mistyped amount such as 2500 instead of 250 mg is accepted, because there is no upper limit (spec §6.1 abuse case) | Low | Accepted in the spec. The amount is visible in the Dose history and can be corrected in place (AC-09) | MykhailoYarushevskyi (owner) |

**Accepted debt (acceptable in v1, plan to fix later):**
- No pagination of the Dose history (see above). It can be added in the repository without a schema change.
- The same-minute tie-break relies on UUID v7 ids being generated in logging order. Two Doses logged by hand are seconds apart, so their ids are ordered. A `logged_at` column is not added unless `data-model` finds another reader for it.
- The amount is stored as a double. An amount with more significant digits than a double holds (more than about 15) is shown rounded. No realistic mg amount reaches that.

## 12. Glossary

Domain terms are canonical in [CONTEXT.md](../../../CONTEXT.md); they are repeated here only as used in this SAD.

| Term | Meaning |
|---|---|
| Dose | One intake of a Medicine: an amount in mg taken at a specific date and time. NOT the Medicine itself, and NOT a prescription or a planned schedule (CONTEXT) |
| Dose history | Every Dose logged for one Medicine, listed newest first. NOT a schedule of planned Doses, and NOT the Remaining amount (CONTEXT) |
| Medicine | A substance the Medicine taker registers once, with a name and a Half-life. NOT a Dose (CONTEXT) |
| Medicine taker | The single person who uses the app to record their own Medicines and Doses. NOT a clinician or caregiver (CONTEXT) |
| Half-life | The time the body takes to eliminate half of the amount of a Medicine (CONTEXT). Not used by this slice's logic; step 4 reads it |
| Remaining amount | The estimated mg of a Medicine still in the body at the Chosen moment (CONTEXT). Out of this slice; step 4 |
| Taken-at | The moment a Dose was taken, stored as a UTC instant to the minute and shown in the phone's current local time (§4 choice 4). *Not in CONTEXT; suggested for a `glossary` follow-up* |
| Cascade delete | The database rule that removes a Medicine's Doses in the same statement that removes the Medicine (ADR-0001). *Not in CONTEXT; technical term, no glossary follow-up needed* |
| Reference phone | The owner's own phone, on which spec §6's performance and timing measurements are taken (spec §6). *Not in CONTEXT; suggested for a `glossary` follow-up* |
| Medicine identity | A Medicine's UUID v7 id. It never changes, so a Dose follows its Medicine through a rename or a Half-life change (medicines-register §4 choice 3; AC-08). *Not in CONTEXT; defined in the step-2 SAD* |

## Assumptions ledger (easy depth)

Defaults chosen instead of asked, at interview depth easy. The owner accepted all seventeen on 2026-12-05.

1. **Target surface `[mobile-app]` only.** It is fixed by the owner's mobile-app constraint, P-0001 and step 2. No ADR.
2. **The UI architecture is inherited:** cross-platform Flutter with Material 3 and Riverpod (P-0001), and `go_router` (MR-0004). No new ADR.
3. **A Dose is a double amount in mg plus a UTC taken-at truncated to the minute, with a UUID v7 id; a correction updates the row in place.** This is inherited from P-0003 and written into §4 as choice 4, without an ADR.
4. **Doses share the step-2 database file and its MR-0003 privacy settings.** This is §4 choice 5 and the spec §6.1 security confirmation. No new permission, package or logging.
5. **The form's default time is the clock reading when the form opens**, and the future check compares against the clock at save time, so 09:41 is accepted at 09:44 (AC-02, AC-04).
6. **Local ↔ UTC conversion lives in one pure-Dart helper** in `lib/core/time/`, which applies the AC-02 daylight-saving rules explicitly instead of relying on `DateTime`'s platform behaviour (§8, §11).
7. **The decimal parser (`.` or `,`) moves to `lib/core/text/`** and is shared by `DoseAmount` and step 2's `HalfLife` (§5, §8).
8. **Validation failures are collected, not fail-fast**, and a correction shows the same messages as logging (§8).
9. **The newest-first order breaks a same-minute tie by id descending** (UUID v7 is time-ordered). No `logged_at` column (§8, §11).
10. **The Dose history loads whole and renders lazily, with no pagination.** Keyset paging is the fallback if the profile test misses 200 ms (§7, §11).
11. **Route paths are shared constants in `lib/core/routing/`**, so `medicines` links to `doses` screens without importing `doses` code (§5, ADR-0003).
12. **The step-2 add form returns the new Medicine's id** when it pops, for the AC-05 return path (ADR-0003).
13. **The Dose form has a "Delete Dose" action in correct mode**, with a confirmation (AC-11). Leaving the form never asks "discard changes?" (AC-16).
14. **Dates and times are formatted with Flutter's `MaterialLocalizations`.** No `intl` dependency, and the UI is English only (§8).
15. **§7 needs no infrastructure change.** The only on-device change is the schema upgrade from version 2 to 3.
16. **§6 seeds three flows** (log a Dose, open a Dose history, delete a Medicine with its Doses). `sequences` covers the remaining ACs.
17. **C4 Context (§3):** the Medicine taker uses the app, whose only neighbour is the Phone OS (backup-excluded storage, device lock, clock and time zone), with no servers. **C4 Container (§5):** inside the phone, the Mobile app (Flutter, Riverpod, go_router) reads and writes Medicines and Doses in the Local database (SQLite via drift, Doses cascade-deleted with their Medicine). It reads the clock and time zone from the OS, which keeps the database as an app-private file.
