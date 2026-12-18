---
status: Draft
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead", "Security Lead"]
updated_at: "2026-12-17"
feature_size: "S"
target_surfaces: [mobile-app]  # filled in §4 — subset of: backend-service | web-frontend | mobile-app | desktop-app | cli | worker | library-sdk. Read (never re-derived) by api/sequences/tasks/plan-tests/review → _shared/surfaces.md
---

# Software Architecture Document — estimate-view

> **Spec:** [spec.md](./spec.md) · **Glossary:** [CONTEXT](../../../CONTEXT.md) (project-wide; no feature-level CONTEXT.md) · **UX flows:** [ux-flows.md](./ux-flows.md)
> **Foundation:** [architecture map](../../architecture-map.md) and project ADRs [P-0001](../../adr/0001-build-a-flutter-app-with-riverpod.md) (Flutter + Riverpod), [P-0002](../../adr/0002-organise-code-feature-first-with-layers.md) (feature-first, layered), [P-0003](../../adr/0003-persist-locally-in-sqlite-via-drift.md) (drift/SQLite, UUID v7, UTC). "P-NNNN" marks a project ADR in `docs/adr/`. "MR-NNNN" marks a `medicines-register` ADR in [`../medicines-register/adr/`](../medicines-register/adr/). "DL-NNNN" marks a `dose-log` ADR in [`../dose-log/adr/`](../dose-log/adr/). A bare "ADR-NNNN" is one of this feature's ADRs in `./adr/`.
> **Builds on:** the shipped [`medicines-register`](../medicines-register/sad.md) (step 2, shipped 2026-12-05) and [`dose-log`](../dose-log/sad.md) (step 3, shipped 2026-12-13). Their code is in `lib/features/medicines/` and `lib/features/doses/`; the database is at schema version 3.
> Interview depth: easy. Decisions taken by default are listed in the assumptions ledger at the end.

## 1. Introduction and goals

**Intent.** This slice gives the Medicine taker the answer the product exists for: an estimated Remaining amount in mg for each registered Medicine at a Chosen moment. A separate estimate view opens from the Medicines list at "now", which follows the clock, and the Medicine taker can pick any other date and time in the past or the future. Every row shows the Medicine's name, its Remaining amount, its Half-life as entered and the number of Doses counted, and leads to that Medicine's Dose history. The amounts come from the simple half-life decay fixed in the parent spec and are recalculated from the current records every time, so a corrected or deleted Dose, a renamed Medicine or a changed Half-life shows at once. They are never stored. An approximation notice is always in view. The slice adds no stored data and only reads the Medicines (step 2) and Doses (step 3) that already exist on the phone.

**Top-3 quality goals (1-liners; full scenarios in §10):**

1. **Correct and always finite amounts:** every Remaining amount is within 0.01 mg of the half-life formula on the hand-calculated reference cases, and no Half-life or Dose the app accepts ever shows an error or a non-finite value. Both are measured on the displayed value: a sum above 1,000,000 mg, even one that is +∞ inside the calculation, is shown as "more than 1,000,000 mg" (ADR-0002) (AC-01 – AC-03, AC-08, AC-09, AC-11, AC-13).
2. **Fresh and fast:** the estimate shows every amount within 200 ms for 20 Medicines and 10,000 Doses, "now" is never more than 60 s behind the phone's clock, and a change made elsewhere shows on the first frame after coming back (AC-04, AC-12 – AC-14).
3. **Never mistaken, never shared:** the approximation notice is in view in every state that shows an amount, and the slice works fully offline with nothing leaving the phone (AC-15, AC-16).

**Stakeholders.**

| Role | Interest | Sign-off owner? |
|---|---|---|
| Medicine taker (also the product owner) | Reads the Remaining amount of each Medicine now or at another moment, checks how a value was calculated, and trusts it follows their records. Wants it correct, current, clearly an estimate and private | Yes (product) |
| Tech Lead | SAD approval; the estimate maths (the answer to `medicines-register` §8 Q-1) and the changes to shipped step-2/3 code | Yes |
| Security Lead | Confirms the slice adds no stored data, permission, network access or trust boundary (spec §6.1: security review N/A) | Yes (§6.1 only) |

<!-- Decision overrides (¶4) — populated by the critic resolution loop, empty otherwise. -->

- Decision override: `estimate` imports the pure `formatHalfLife` helper from `medicines/presentation` — rationale: one definition of "Half-life as entered" for SCR-01 and SCR-07 (AC-10); it is a function, not a widget, so CLAUDE.md's rule against importing another feature's widgets is not broken. Moving it to `lib/core/` would make `core` depend on `medicines/domain` (critic finding, owner decision 2026-12-16).

## 2. Constraints

**Technical.**
- Dart 3.11 (`sdk: ^3.11.1`) / Flutter 3.41. Targets are Android and iOS (P-0001).
- `flutter_riverpod` ^3.3.2 for state and dependency injection. Material 3 widgets with the one `ThemeData` in `lib/app.dart` (P-0001).
- `go_router` 17.5.0 for navigation (MR-0004). Each feature exports its routes from `presentation/`; `lib/app.dart` assembles them. Every screen path is a constant in `lib/core/routing/app_paths.dart` (DL-0003).
- SQLite through `drift` **2.34.0** / `drift_dev` **2.34.0**, pinned together (P-0003). The database is at schema version 3 (`medicines`, `doses`). This slice needs no schema change.
- Feature-first, layered code: this slice fills the empty `lib/features/estimate/{domain,presentation}/` (no `data/`, as the architecture map plans). `domain/` is pure Dart with no Flutter or drift imports, and dependencies point inward: presentation → domain ← data (P-0002).
- Shipped helpers reused as they are: `clockProvider` / `FixedClock` and `truncateToMinute`, `localMinuteToUtc`, `utcToLocal` in `lib/core/time/` (the dose-log daylight-saving rules), `formatDecimal` in `lib/core/text/`, `EmptyStateMessage` in `lib/core/widgets/`, and `formatHalfLife` in `medicines/presentation/`. The slice adds one shared widget, `LoadFailureMessage` in `lib/core/widgets/`: the error message with "Try again" that SCR-01 and SCR-07 both show (review 2026-12-17 R-4).

**Organisational.**
- Size S: about 1 week and 2–5 PRs (`.size`). Route `standard` (`.route`). S still holds: of new module / new API / migration, only the module `estimate` is new, and the architecture map planned it from the start. `HalfLife.hours` and `DoseRepository.watchAll()` are internal methods with no outside consumer, not a new API, and there is no migration. If `tasks` produces more than 5 PRs, re-run `/sdd:classify-size estimate-view` (critic finding, owner decision 2026-12-16).
- One developer, who is also the owner and the only user. There is no external deadline (spec §1, idea brief §4).
- There is no CI in v1. The local checks in `CLAUDE.md` (analyze, format, test, debug APK build) gate every commit.

**Conventions.**
- [`CLAUDE.md`](../../../CLAUDE.md) and the [architecture map § Conventions](../../architecture-map.md#conventions-cited--the-rules-a-new-feature-must-match).
- Every instant is UTC; local time exists only at the UI boundary. The domain never calls `DateTime.now()`: it reads `clockProvider`, and tests use `FixedClock`.
- Features talk through domain interfaces and Riverpod providers, with no events. Features reach each other's screens by `AppPaths` only, never by importing another feature's widgets. A table is read only through its own feature's `data/` repository (dose-log §8).
- Unexpected exceptions surface as `AsyncValue.error`. This slice has no user input to validate except the picked moment, which the date and time pickers constrain.

**Regulatory / external.**
- No formal compliance regime applies (personal use by the owner). The estimate is still **confidential** personal health information (spec §6.1).
- No accounts, no network transmission, no share or export, and estimates are never stored (spec §3, §6.1). The slice adds no package, permission or logging of names, amounts or times.

## 3. Context and scope

The Medicine taker opens the estimate on their own phone to see how much of each of their Medicines is left in their body now or at another moment, and to check the Doses behind a value. As in steps 2 and 3, the system has no external software partner: no server, no account, no drug database and no reminder service (spec §3, §6.1). Its only neighbour is the phone's operating system. The OS provides the app-private storage that holds the Medicines and Doses (backup-excluded, MR-0003), the clock that "now" follows, the local time zone with its daylight-saving rules used to show and pick the Chosen moment (AC-02b, AC-07), and the app lifecycle signals (backgrounded, resumed) that the Chosen moment survives (AC-10).

<!-- brownfield: steps 2 and 3 are shipped. lib/features/medicines and lib/features/doses are complete (domain/data/presentation); lib/features/estimate/{domain,presentation}/ hold only .gitkeep. AppDatabase is at schemaVersion 3 (medicines, doses with ON DELETE CASCADE). DoseRepository can watch the Doses of one Medicine only (no all-Doses stream). HalfLife.elapsed rounds to a Duration in microseconds, which breaks at extreme Half-lives (medicines-register §8 Q-1). The architecture map reflects 165f2ac (scaffold), 81 files behind HEAD 511306a: re-running `survey` is recommended; this SAD was drafted from a direct read of lib/. -->

**External systems (in / out):**

| Actor or system | Type | Interaction |
|---|---|---|
| Medicine taker | Person | Opens the estimate, picks a Chosen moment or goes back to now, opens a Medicine's Dose history from a row, follows the empty-state shortcuts (US-01 – US-05) |
| Phone OS (Android / iOS) | System (external) | App-private storage holding the database, the device lock, the clock, the local time zone with its daylight-saving rules, and the app lifecycle (background / resume) |
| Any server, cloud or other device | — | None, deliberately: there is no account and nothing is transmitted (US-06, AC-16) |

**C4 Context (L1):**

```mermaid
C4Context
    title estimate-view — System Context

    Person(taker, "Medicine taker", "The single person who tracks their own Medicines and Doses")
    System(app, "Medicine level tracker", "Mobile app: registers Medicines, logs Doses and estimates the Remaining amount, on the phone only")
    System_Ext(os, "Phone OS", "Android or iOS: app-private storage, device lock, clock, local time zone and app lifecycle")

    Rel(taker, app, "Opens the estimate, picks a Chosen moment, checks the Doses behind a value", "touch UI")
    Rel(app, os, "Reads its database file, the clock, the time zone and lifecycle events", "file I/O, platform APIs")
```

## 4. Solution strategy

**Target surface: `mobile-app` (one surface).** The owner requires a mobile app (idea brief §5), P-0001 targets Android and iOS, and steps 2 and 3 declared `[mobile-app]`. Every spec §4 story is a touch interaction by the Medicine taker on their own phone, and nothing leaves the phone (US-06), so there is no backend, worker or other surface. The ux-flows posture "responsive-both" (tablet, or a phone in landscape) changes only the layout inside SCR-07. It is the same app on the same devices, not another surface. A single surface fixed by an existing constraint needs no ADR.

**UI architecture (mobile-app).** This is inherited: cross-platform Flutter with Material 3, Riverpod for state and dependency injection (P-0001), and `go_router` (MR-0004) with every path in `AppPaths` (DL-0003). The slice adds two screens, SCR-07 (estimate view) and SCR-08 (moment picker, the Material date and time pickers over SCR-07), and, on the shipped SCR-01, the estimate action and "Try again" in its error state. SCR-07 is a pushed drill-down from SCR-01, not a tab and not the home screen (spec §3). It composes Material 3 and `lib/core/widgets/` (`EmptyStateMessage` for its empty states, and the new `LoadFailureMessage` for the error state that SCR-01 shares), modelled on the Medicines list and the Dose history (the closest UI precedents). The wide layout is a `screens` decision.

**Top strategic choices (the seeds for ADRs):**

1. **Read all Doses in one watched stream and calculate the estimate in memory** → [ADR-0001](./adr/0001-read-all-doses-in-one-stream-and-estimate-in-memory.md). `DoseRepository` gains `watchAll()`. `estimate` combines it with the shipped Medicines stream into one result. Changing the moment, by a pick or by the minute tick, is then a recalculation with no database access. One failed read leaves no amounts to show (AC-06), and the "log your first Dose" prompt reads the same list (AC-05b). No schema change. Supports quality goals 1 and 2.
2. **Compute Remaining amounts in double-precision hours and bound them only for display** → [ADR-0002](./adr/0002-compute-remaining-amounts-in-double-precision-hours.md). `HalfLife` gains `double get hours` and loses the `elapsed` getter, which breaks at extreme values. One pure function in `estimate/domain` evaluates *amount × 2^(−elapsedHours ÷ halfLifeHours)* per counted Dose and adds the results. IEEE arithmetic makes extreme Half-lives give 0 or the full amount, never an error or NaN. Only the display turns +∞ or anything above 1,000,000 mg into "more than 1,000,000 mg". This answers `medicines-register` §8 Q-1. Supports quality goal 1.
3. **The Chosen moment is screen-scoped state, and "now" is a minute tick of the clock.** This is inline, with no ADR: it stays inside `estimate`, it is quick to change, and only its lifetime matters. The Chosen moment is either *now* or a *picked* UTC minute, held in an `autoDispose` provider that lives exactly as long as SCR-07 is on the navigation stack. It therefore survives a visit to SCR-02, SCR-03 or SCR-04 and the app going to the background, and it resets to now when SCR-07 is popped back to SCR-01 or the app starts afresh (AC-10). *Now* is the `clockProvider` reading truncated to the minute. It is re-read at every minute boundary and whenever the app resumes, so it is never more than 60 s behind (AC-04). Supports quality goal 2.
4. **Estimates are derived, never stored.** This is fixed by spec §6.1 (no new stored data). Every emission of the Medicines or Doses stream, and every new moment, recalculates the whole estimate from the current records. A renamed Medicine, a changed Half-life or a corrected, deleted or newly logged Dose therefore shows on the first frame back (AC-12 – AC-14), and nothing needs invalidating. Supports quality goals 2 and 3.

Each tactical decision in later sections should trace to one of these seeds. Tactical decisions that *contradict* a strategic choice are red flags — surface them in §11.

## 5. Building block view

The slice fills the empty `estimate` feature module in the layered, feature-first style of P-0002. It has `domain/` and `presentation/` and no `data/`, because it owns no table. `estimate/domain` is pure Dart: the Chosen moment, the estimate rows and the calculation. It imports `medicines/domain` (`Medicine`, `HalfLife`) and `doses/domain` (`Dose`). `estimate/presentation` holds SCR-07, SCR-08, the display formatter and the Riverpod providers. It reads the shipped `medicinesProvider` and `doseRepositoryProvider` and imports the pure `formatHalfLife` helper from `medicines/presentation`, so a Half-life reads the same everywhere (AC-10). It never imports another feature's widgets. The dependency is one-way: `estimate` → `medicines`, `doses`, and neither of them imports `estimate`. SCR-01 reaches SCR-07 by the path `AppPaths.estimate`, and SCR-07 reaches SCR-02, SCR-03 and SCR-04 by their `AppPaths` (DL-0003). The shared seams in `lib/core/` (`clockProvider`, `appDatabaseProvider`, the `local_minute` helpers) are reused unchanged. This keeps the maths and the moment rules unit-testable without Flutter or a database (quality goal 1).

**Internal decomposition** (file names are indicative; `tasks` fixes them; ✱ marks a change to shipped step-2/3 code):

```
lib/
├── app.dart                               ✱ assembles the estimate routes too (MR-0004)
├── core/
│   ├── routing/app_paths.dart             ✱ + estimate = '/estimate' (SCR-07)
│   └── widgets/load_failure_message.dart  + LoadFailureMessage: a failed-read message passed in by the
│                                            caller, with Try again; SCR-01 "Couldn't load your Medicines.",
│                                            SCR-07 "Couldn't load your records." (AC-06)
└── features/
    ├── medicines/
    │   ├── domain/half_life.dart          ✱ + double get hours (amount × 1 or × 24), − elapsed (ADR-0002)
    │   └── presentation/
    │       └── medicines_list_screen.dart ✱ SCR-01: an app-bar action that opens the estimate by path,
    │                                        shown only while at least one Medicine is registered (AC-05);
    │                                        its error state shows LoadFailureMessage, whose Try again
    │                                        invalidates medicinesProvider (no automatic retry, AC-06)
    ├── doses/
    │   ├── domain/dose_repository.dart    ✱ + watchAll(): every Dose, re-emitted on each change (ADR-0001)
    │   └── data/drift_dose_repository.dart ✱ + watchAll(): one drift watch query over the doses table
    └── estimate/
        ├── domain/                        pure Dart: no Flutter, no drift
        │   ├── chosen_moment.dart         sealed: Now | Picked(UTC minute)
        │   ├── estimate.dart              EstimateRow (Medicine, remaining mg as a double, Doses counted);
        │   │                              Estimate (rows in Medicines-list order, any Dose logged)
        │   └── remaining_amount.dart      the calculation: Medicines + Doses + moment → Estimate (ADR-0002)
        └── presentation/
            ├── estimate_providers.dart    allDosesProvider (StreamProvider over watchAll), currentMinuteProvider
            │                              (minute tick + resume), chosenMomentProvider (autoDispose Notifier),
            │                              estimateProvider (combines all of them into one AsyncValue)
            ├── estimate_routes.dart       /estimate, pushed over SCR-01
            ├── estimate_screen.dart       SCR-07: Chosen moment header with Back to now, rows, the pinned
            │                              approximation notice, the future-moment statement, all states
            ├── moment_picker.dart         SCR-08: Material date picker (1900-01-01 – 2100-12-31), then an
            │                              optional time picker; local date and time → UTC via local_minute
            └── remaining_amount_format.dart  the AC-03 / AC-11 display rules
```

**C4 Container (L2):** one container per declared surface (`mobile-app`), plus its datastore.

```mermaid
C4Container
    title estimate-view — Containers

    Person(taker, "Medicine taker", "Reads the Remaining amount of their own Medicines")

    Container_Boundary(phone, "Medicine taker's phone") {
        Container(mobile, "Mobile app", "Flutter 3.41, Riverpod, go_router", "Medicines and Doses screens (steps 2-3), estimate view and moment picker, half-life maths in pure Dart, drift repositories")
        ContainerDb(db, "Local database", "SQLite via drift 2.34.0", "medicines and doses tables (schema version 3, unchanged), app-private, excluded from OS backups")
    }

    System_Ext(os, "Phone OS", "Android or iOS: sandbox, file encryption, device lock, clock, local time zone and app lifecycle")

    Rel(taker, mobile, "Opens the estimate, picks a Chosen moment, opens a Dose history from a row", "touch UI")
    Rel(mobile, db, "Watches every Medicine and every Dose (read only for this slice)", "drift, in-process")
    Rel(mobile, os, "Reads the clock, the time zone and resume events", "platform APIs")
    Rel(db, os, "Kept as a file in app-private storage", "file I/O")
```

## 6. Runtime view

design seeds the two primary flows here. The `sequences` stage then covers every spec §5 AC, including coming back after a correction, a rename or a deletion (US-04: AC-12 – AC-14), the time-zone cases (AC-02b, AC-07), checking a value through the Dose history (AC-10) and the extreme Half-lives (AC-11). Participants are §5 building blocks of the Mobile app container plus the Local database.

**Critical flow 1: open the estimate at now (US-01, US-04, AC-01, AC-04 – AC-06, AC-12 – AC-14)**

```mermaid
sequenceDiagram
    actor Taker as Medicine taker
    participant UI as Mobile app - presentation (estimate view)
    participant State as Mobile app - estimate providers
    participant Calc as Mobile app - estimate domain (calculate)
    participant MedRepo as Mobile app - medicines data (repository)
    participant DoseRepo as Mobile app - doses data (repository)
    participant DB as Local database
    Taker->>UI: taps the estimate action on the Medicines list
    UI->>State: watch the estimate, Chosen moment is now
    State->>MedRepo: watch every Medicine, in name order
    MedRepo->>DB: select the Medicines
    State->>DoseRepo: watch every Dose
    DoseRepo->>DB: select the Doses
    alt either read fails, on opening or later (AC-06)
        DB-->>DoseRepo: storage error
        DoseRepo-->>State: error
        State-->>UI: error, no amounts at all
        UI-->>Taker: could not load your records, with Try again
    else both reads succeed
        DB-->>MedRepo: Medicine rows
        MedRepo-->>State: Medicines
        DB-->>DoseRepo: Dose rows
        DoseRepo-->>State: Doses
        State->>State: now is the clock reading truncated to the minute
        State->>Calc: Medicines, Doses grouped by Medicine, Chosen moment
        Calc-->>State: one row per Medicine with its Remaining amount and Doses counted, and whether any Dose exists
        State-->>UI: the estimate
        alt no Medicine registered (AC-05)
            UI-->>Taker: nothing to estimate yet, with Add a Medicine
        else no Dose logged for any Medicine (AC-05b)
            UI-->>Taker: every row 0 mg with 0 Doses counted, Log the first Dose, notice in view
        else at least one Dose logged
            UI-->>Taker: one row per Medicine with name, amount, Half-life and Doses counted, notice in view
        end
    end
    loop at every minute boundary and when the app resumes, while the estimate is shown
        State->>State: reads the clock, truncated to the minute
        alt now is selected
            State->>Calc: the same records, the new current minute
            Calc-->>State: rows for the new minute
            State-->>UI: amounts for the new minute (AC-04)
        else a moment is picked
            State-->>UI: the same amounts, the future-moment statement rechecked (AC-09)
        end
    end
    Note over DoseRepo,DB: a change on another screen makes drift re-emit, so the rows are current on return (AC-12 to AC-14)
```

**Critical flow 2: choose another moment (US-02, AC-07 – AC-10)**

```mermaid
sequenceDiagram
    actor Taker as Medicine taker
    participant UI as Mobile app - presentation (estimate view, moment picker)
    participant State as Mobile app - estimate providers
    participant Calc as Mobile app - estimate domain (calculate)
    Taker->>UI: taps the Chosen moment
    UI-->>Taker: date picker at the moment shown, 1 January 1900 to 31 December 2100
    alt cancels the date or the time picker
        UI-->>Taker: the estimate is unchanged
    else confirms a date, and optionally a time to the minute
        UI->>UI: converts the local date and time to a UTC minute, first occurrence if repeated, one hour later if skipped
        UI->>State: pick this moment, fixed
        State->>Calc: the records already in memory, the picked moment
        Calc-->>State: rows counting only Doses at or before the picked moment
        State-->>UI: the estimate for the picked moment
        alt the picked moment is later than the clock (AC-09)
            UI-->>Taker: amounts, Back to now, and the statement that no future Doses are assumed
        else the picked moment is not later than the clock
            UI-->>Taker: amounts and Back to now
        end
    end
    opt the clock passes a picked future moment while the estimate is shown
        State-->>UI: the minute tick finds the moment no longer later than the clock
        UI-->>Taker: the statement that no future Doses are assumed disappears, the amounts stay
    end
    opt taps Back to now
        Taker->>UI: Back to now
        UI->>State: follow the clock again
        State-->>UI: the estimate for the current minute
    end
    Note over UI,State: a picked moment survives a visit to a Dose history or a form and the background, and resets when the estimate is closed (AC-10)
```

**Critical flow 3: calculate and show the amounts (US-01, US-03, US-05, AC-01, AC-02, AC-02b, AC-03, AC-08, AC-11, AC-15)**

Added by `sequences`, like flows 4 to 8 and the cross-cutting flow. Participants are generic: `ui` is the Mobile app's presentation layer, `service` is the estimate providers and the estimate domain together with the `medicines` and `doses` repositories, and `data-store` is the Local database. Flow 1 shows how the records are read. This flow opens up its calculate step and the display rules.

```mermaid
sequenceDiagram
    autonumber
    actor U as user (Medicine taker)
    participant UI as ui (estimate view)
    participant S as service (estimate)
    participant D as data-store
    Note over U,D: Precondition: Ibuprofen has a Half-life of 4 hours and one 100 mg Dose at 08:00, Paracetamol has no Dose, it is 16:00
    U->>UI: opens the estimate from the Medicines list
    UI->>S: watch the estimate at now
    S->>D: read every Medicine in name order, and every Dose
    D-->>S: Medicines with their Half-lives, Doses with amount and UTC taken-at
    loop for each Medicine
        S->>S: count only its Doses taken at or before the Chosen moment, one exactly at the moment included (AC-08)
        S->>S: elapsed hours between two UTC instants, so a time-zone change does not matter (AC-02b)
        S->>S: add up what is left of each counted Dose (AC-02)
    end
    S-->>UI: one row per Medicine with the exact sum and the number of Doses counted
    loop for each row
        alt no Dose counted (AC-03, AC-08)
            UI->>UI: amount text is 0 mg
        else the sum is above 1,000,000 mg, also when it overflows to infinity (AC-11)
            UI->>UI: amount text is more than 1,000,000 mg
        else the sum is under 0.01 mg, also when it is exactly 0 (AC-03, AC-11)
            UI->>UI: amount text is less than 0.01 mg
        else any other sum
            UI->>UI: amount text is rounded to two decimals, without trailing zeros
        end
    end
    UI-->>U: Ibuprofen 25 mg with 1 Dose counted, Paracetamol 0 mg with 0 Doses counted, each with its Half-life as entered (AC-01)
    Note over U,UI: the approximation notice is in view the whole time, also while scrolling, and cannot be dismissed (AC-15)
    Note over U,D: Postcondition: every Medicine has one row with a finite amount, no row has an error state, nothing is stored
```

**Critical flow 4: check a value in the Dose history and come back (US-03, AC-10)**

The screens are SCR-07 (estimate view), SCR-03 (Dose history) and SCR-01 (Medicines list).

```mermaid
sequenceDiagram
    autonumber
    actor U as user (Medicine taker)
    participant UI as ui (estimate view, Dose history, Medicines list)
    participant S as service (estimate, doses)
    participant D as data-store
    Note over U,D: Precondition: the estimate shows Ibuprofen (4 hours) and Amiodarone (58 days), at now or at a picked moment
    U->>UI: taps the Ibuprofen row
    UI->>S: watch the Doses of Ibuprofen by its Medicine id
    S->>D: read the Doses by Medicine id, newest first
    D-->>S: rows
    S-->>UI: Doses of Ibuprofen
    UI-->>U: the Dose history of Ibuprofen, the estimate stays open underneath
    Note over UI,S: the Chosen moment is kept while the estimate is open, also in the background
    alt goes back to the estimate
        U->>UI: back
        UI->>S: show the estimate again for the kept Chosen moment
        alt a moment was picked
            S-->>UI: the estimate for the same picked moment
        else now was selected
            S->>S: reads the clock, truncated to the minute
            S-->>UI: the estimate for the current minute
        end
        UI-->>U: amounts from the current records
    else sends the app to the background and returns
        U->>UI: returns to the app
        UI->>S: the app resumed, read the clock again
        S-->>UI: the same Chosen moment, with now moved to the current minute
        UI-->>U: the screen they left
    end
    opt leaves the estimate for the Medicines list, or the app is started afresh
        U->>UI: back from the estimate, or a new start
        UI->>S: the estimate is closed, drop the Chosen moment
        Note over UI,S: the next opening starts at now
    end
    Note over U,D: Postcondition: looking at a value changes no record
```

**Critical flow 5: a record changes and the estimate follows (US-04, AC-12, AC-13, AC-14)**

The writes belong to steps 2 and 3 and are unchanged (dose-log flows 3, 5 and 6). They are drawn only to show what the estimate reacts to.

```mermaid
sequenceDiagram
    autonumber
    actor U as user (Medicine taker)
    participant UI as ui (estimate view, Dose history, forms)
    participant S as service (medicines, doses, estimate)
    participant D as data-store
    Note over U,D: Precondition: the estimate is open and shows Ibuprofen and Paracetamol, each with Doses
    U->>UI: taps the Ibuprofen row, then changes a record on a step 2 or step 3 screen
    alt corrects, deletes or logs a Dose (AC-12)
        UI->>S: save or delete the Dose
        S->>D: write the Dose
        Note over S,D: persists Dose - insert, update in place by id or delete by id (step 3, unchanged)
        D-->>S: ok
    else renames Ibuprofen or changes its Half-life (AC-13)
        UI->>S: save the Medicine
        S->>D: write the Medicine
        Note over S,D: persists Medicine - update in place by id, its Doses are untouched (step 2, unchanged)
        D-->>S: ok
    else deletes Ibuprofen with its Doses and confirms (AC-14)
        UI->>S: delete the Medicine by its id
        S->>D: delete the Medicine
        Note over S,D: persists Medicine - delete by id, its Doses go with it (step 3, unchanged)
        D-->>S: ok
        UI-->>U: the Medicines list, the estimate is closed
    end
    alt the estimate is still open underneath
        U->>UI: back to the estimate, same Chosen moment
    else it was closed by the deletion, and a Medicine is left
        U->>UI: opens the estimate again, at now
    end
    UI->>S: show the estimate
    S->>D: read every Medicine and every Dose as they are now
    D-->>S: current Medicines and Doses
    S->>S: recalculate every row, no earlier amount is reused
    S-->>UI: the estimate
    alt a Dose was changed (AC-12)
        UI-->>U: the new amount and number of Doses counted, on the first frame
    else the Medicine was changed (AC-13)
        UI-->>U: one row under the new name, the new Half-life applied to every Dose, earlier ones too
    else the Medicine was deleted (AC-14)
        UI-->>U: no Ibuprofen row, Paracetamol unchanged
        Note over U,UI: a new Medicine named Ibuprofen gets a new id, so it shows 0 mg with 0 Doses counted
    end
    Note over U,D: Postcondition: the amounts match the current records, without a restart
```

**Critical flow 6: start from an empty state (US-01, AC-05, AC-05b, AC-10)**

```mermaid
sequenceDiagram
    autonumber
    actor U as user (Medicine taker)
    participant UI as ui (Medicines list, estimate view, forms)
    participant S as service (medicines, doses, estimate)
    participant D as data-store
    U->>UI: looks at the Medicines list
    UI->>S: watch every Medicine
    S->>D: read the Medicines in name order
    D-->>S: rows
    S-->>UI: Medicines
    alt no Medicine registered (AC-05)
        UI-->>U: invitation to add the first Medicine, no estimate action
    else at least one Medicine
        UI-->>U: the list with the estimate action
        U->>UI: opens the estimate
        UI->>S: watch the estimate at now
        S->>D: read every Medicine and every Dose
        D-->>S: rows
        S-->>UI: the estimate, and whether any Dose exists for any Medicine
        alt no Dose logged for any Medicine (AC-05b)
            UI-->>U: every row 0 mg with 0 Doses counted, the notice, and Log the first Dose
            U->>UI: taps Log the first Dose
            UI-->>U: the Dose form in log mode
            alt saves the Dose
                U->>UI: saves a Dose
                UI->>S: save the Dose
                S->>D: insert the Dose
                Note over S,D: persists Dose - insert with a new id (step 3, unchanged)
                D-->>S: ok
                UI-->>U: that Medicine's Dose history, back returns to the estimate
                Note over U,UI: the prompt is gone at every Chosen moment, even one before this Dose
            else leaves without saving
                UI-->>U: the estimate, unchanged
            end
        else the last Medicine is gone while the estimate is open (AC-05)
            UI-->>U: nothing to estimate yet, no amounts and no empty list, with Add a Medicine
            U->>UI: taps Add a Medicine
            UI-->>U: the Medicine form in add mode
            alt saves the Medicine
                U->>UI: saves a Medicine
                UI->>S: save the Medicine
                S->>D: insert the Medicine
                Note over S,D: persists Medicine - insert with a new id (step 2, unchanged)
                D-->>S: ok
                UI-->>U: the estimate with one row for the new Medicine
            else leaves without saving
                UI-->>U: nothing to estimate yet, as before
            end
        end
    end
    Note over U,S: Postcondition: the Chosen moment is the same before and after the visit to a form (AC-10)
```

**Critical flow 7: the clocks or the time zone change (US-01, US-02, AC-02b, AC-07)**

```mermaid
sequenceDiagram
    autonumber
    actor U as user (Medicine taker)
    participant UI as ui (estimate view, moment picker)
    participant S as service (estimate)
    Note over U,S: Precondition: the estimate is open and its records are in memory
    U->>UI: taps the Chosen moment
    UI-->>U: date, then time, starting at the Chosen moment shown before the pick
    U->>UI: confirms a local date and time
    alt the local time happens twice because the clocks go back (AC-07)
        UI->>UI: takes its first occurrence
    else the local time is skipped because the clocks go forward (AC-07)
        UI->>UI: moves it one hour later
    else an ordinary local time
        UI->>UI: takes it as it is
    end
    UI->>S: pick this UTC minute, fixed even when it is the current minute
    S-->>UI: the estimate for that minute
    UI-->>U: the picked moment in local time, the amounts and Back to now
    opt the phone's time zone changes
        alt a picked moment is selected (AC-07)
            UI->>UI: converts the same UTC minute to the new local time
            UI-->>U: another local time for the moment, the same amounts
        else now is selected (AC-02b)
            UI->>S: the estimate at the current minute
            S-->>UI: amounts from the real time elapsed since each Dose
            UI-->>U: now in the new local time, every Dose counted once
        end
    end
    Note over U,S: Postcondition: a picked moment is one fixed UTC minute, and nothing is written
```

**Critical flow 8: the records cannot be read, then Try again (US-01, AC-06)**

Flow 1 shows the first failure. This flow adds a failure while amounts are already shown, and the retry.

```mermaid
sequenceDiagram
    autonumber
    actor U as user (Medicine taker)
    participant UI as ui (estimate view)
    participant S as service (estimate)
    participant D as data-store
    Note over U,D: Precondition: the estimate is open and shows amounts
    S->>D: read again after a record changed
    D-->>S: storage error for the Medicines or for the Doses
    S-->>UI: error for the whole estimate
    UI-->>U: could not load your records, with Try again, and no earlier amounts, zeros or partial rows
    loop each time the Medicine taker taps Try again
        U->>UI: taps Try again
        UI->>S: read both sources again
        UI-->>U: loading, without amounts
        S->>D: read every Medicine and every Dose
        alt either read still fails
            D-->>S: storage error
            S-->>UI: error for the whole estimate
            UI-->>U: the same message with Try again
        else both reads succeed
            D-->>S: Medicines and Doses
            S-->>UI: the estimate for the same Chosen moment
            UI-->>U: every row, with the notice
        end
    end
    Note over U,D: Postcondition: amounts are shown only when every record was read
```

**Cross-cutting: the estimate stays on the phone (US-06, AC-16)**

```mermaid
sequenceDiagram
    autonumber
    actor O as someone outside the phone
    participant S as service (Mobile app)
    participant D as data-store
    Note over S,D: Precondition: the Medicines and Doses are in the app-private database file on the phone
    S->>D: read every Medicine and every Dose
    D-->>S: rows
    S->>S: calculates the estimate in memory
    Note over S,D: nothing is written, the estimate is never stored
    O->>S: tries to reach the estimate from another device, a computer or a web page
    Note over O,S: the app has no account, no sign-in, no network endpoint, no share or export, and logs no names, amounts or moments
    S-->>O: nothing reachable, no estimate is ever sent
    Note over O,D: Postcondition: no estimate exists outside the running app
```

**Coverage (spec §4 and §5)**

| Story / AC | Where it is shown |
|---|---|
| US-01 | Flows 1, 3, 6, 7 and 8 |
| US-02 | Flows 2 and 7 |
| US-03 | Flows 3 and 4 |
| US-04 | Flows 1 and 5 |
| US-05 | Flow 3, the notice. Flow 1 shows it in the no-Dose and amounts branches |
| US-06 | Cross-cutting flow |
| AC-01 | Flow 1, the at-least-one-Dose branch. Flow 3 with the AC's own values |
| AC-02 | Flow 3, the step that adds up the counted Doses |
| AC-02b | Flow 3, the elapsed-hours step. Flow 7, the time-zone option with now selected |
| AC-03 | Flow 3, the four amount-text branches |
| AC-04 | Flow 1, the minute and resume loop. Flow 4, back with now selected |
| AC-05 | Flow 6, the no-Medicine branch and the last-Medicine-gone branch. Flow 1, the no-Medicine branch |
| AC-05b | Flow 6, the no-Dose branch. Flow 1, the same branch |
| AC-06 | Flow 1, the failed-read branch. Flow 8, a later failure and Try again |
| AC-07 | Flow 2, the pick. Flow 7, the clock-change branches and the time-zone option with a picked moment |
| AC-08 | Flow 3, the counting step and the no-Dose-counted branch. Flow 2, rows for the picked moment |
| AC-09 | Flow 2, the later-than-the-clock branch and the clock passing the moment |
| AC-10 | Flow 4, all branches. Flow 6, the moment kept after a visit to a form. Flow 3, the Half-life as entered |
| AC-11 | Flow 3, the above-1,000,000 and under-0.01 branches, with no row error state |
| AC-12 | Flow 5, the Dose branches |
| AC-13 | Flow 5, the Medicine-changed branches |
| AC-14 | Flow 5, the Medicine-deleted branches |
| AC-15 | Flow 3, the notice. Its place on the screen is in [screens.md](./screens.md) |
| AC-16 | Cross-cutting flow. Its guarantee is also enforced outside runtime: no network package and no release `INTERNET` permission (§7) |

**Notes from `sequences` (flags for later stages, not decisions)**

- **Persist steps for `data-model`: none are new.** The estimate only reads: every Medicine in name order, and every Dose with no filter. The writes in flows 5 and 6 are the shipped step-2 and step-3 ones. Reading the whole `doses` table needs no index, so there is no schema change.
- **Open risk for `tasks`: coming back to the estimate may show old amounts for a moment (flow 5, AC-04, AC-12).** Riverpod 3 pauses the providers of a screen that another screen covers. While paused, the drift 2.34.0 watch query does not read again after a change. It reads only when the screen is back, and asynchronously. So the first frame on return could still use the Doses from before the change, although spec §6 asks for the current ones on that frame. This comes from reading the package sources (`flutter_riverpod` 3.3.2 `consumer.dart`, `drift` `stream_queries.dart`), not from a running test. It also qualifies the last note of flow 1, which says drift re-emits while the estimate is covered. `tasks` should plan the first-frame widget test of QG-2 early, with a real pushed route over SCR-07. If it fails, the all-Doses stream has to stay active while SCR-07 is covered.
- **The no-Medicine state is hard to reach.** The shipped Dose history goes to the Medicines list after a deletion, which closes the estimate. So the last-Medicine-gone branch of flow 6 is a safeguard that AC-05 requires, not a normal path. Its test has to empty the Medicines stream while SCR-07 is shown.
- **Participant labels.** Flows 1 and 2 (seeded by `design`) name the Mobile app layers. Flows 3 to 8 and the cross-cutting flow use the generic vocabulary. Both describe the same §5 building blocks, and no flow needs a participant that §5 does not declare.

## 7. Deployment view

The slice ships inside the same app, installed on the Medicine taker's own phone (Android or iOS) and built locally. There is no server, replica or network path. Nothing changes on the device: the database stays at schema version 3, and the slice adds no package, permission, background task or on-device configuration. The MR-0003 settings (backup and device-transfer exclusions, no release `INTERNET` permission) keep covering the records the estimate reads.

**Monitoring:**
- None in the app by design. There is no telemetry, analytics or crash reporting, because any of them would transmit data off the phone (US-06).
- A failed read shows on the screen as the AC-06 error state with "Try again".
- Release checks are the spec §6 measurements, run on the reference phone (§10).

**Scaling thresholds:**
- The NFR sizes the data at 20 Medicines and 10,000 Doses in total. At that size the whole `doses` table is read once per emission and kept in memory, and each recalculation is a single pass over it (ADR-0001).
- If the profile-mode test misses 200 ms, the first fallback is to select only `medicine_id`, `amount_mg` and `taken_at` for the estimate and skip the entity mapping. Neither fallback changes the schema (§11).

## 8. Crosscutting concepts

| Concept | Convention | Where defined |
|---|---|---|
| Calculation | One pure function in `estimate/domain`. For each Medicine, the counted Doses are those with `takenAt` ≤ the Chosen moment, a Dose exactly at the moment counting in full (AC-08). Each contributes `amount × 2^(−elapsedHours ÷ halfLife.hours)` in doubles (ADR-0002). `elapsedHours` comes from the difference between two UTC instants, so it is real elapsed time and a time-zone change does not affect it (AC-02b). A changed Half-life applies to every Dose, including earlier ones, because nothing is stored (AC-13). The result per row is the exact sum as a double (possibly 0 or +∞) and the number of Doses counted | ADR-0002; here |
| Display formatting | The AC-03 / AC-11 rules, applied in this order: no Dose counted → "0 mg". Exact sum above 1,000,000 (including +∞) → "more than 1,000,000 mg". Exact sum under 0.01 (including an exact 0 with a Dose counted) → "less than 0.01 mg". Otherwise rounded to two decimals and shown through the shared `formatDecimal`, with no trailing zeros ("12.5 mg", "0.37 mg", "120.71 mg"). The Half-life is shown through the shipped `formatHalfLife`, in the unit it was entered ("4 hours", "58 days"). The Chosen moment is shown in the phone's current local time, using Flutter's `MaterialLocalizations` | ADR-0002; here |
| Time | Every instant is UTC. *Now* is `truncateToMinute(clock.now())`. The current minute is re-read at each minute boundary for as long as SCR-07 is on the stack, whether now or a picked moment is selected, by a timer scheduled from the clock reading, and again on app resume (timers may not run in the background), so it is never more than 60 s behind (AC-04). A picked moment is converted from the local date and time with the shipped `localMinuteToUtc`, using the dose-log rules: first occurrence of a repeated time, one hour later for a skipped time (AC-07). A picked moment stays the same UTC instant when the time zone changes, so only its local display changes (AC-07). The future-moment statement shows while the picked moment is later than the current minute (AC-09) | P-0003; dose-log §8; here |
| Chosen-moment lifetime | `chosenMomentProvider` is an `autoDispose` `Notifier` watched by SCR-07, so it lives exactly while SCR-07 is on the stack. Pushing SCR-02, SCR-03 or SCR-04 over it, or backgrounding the app, keeps it. Popping to SCR-01, being sent to SCR-01 after a Medicine deletion, or a fresh start resets it to now (AC-10). A pick always fixes the moment, even when it is today and the current minute (AC-07) | here |
| State and errors | `estimateProvider` combines the Medicines stream, the all-Doses stream, the Chosen moment and the current minute into one `AsyncValue`. SCR-07 switches on its subtype **error first** and never reads `.value` / `valueOrNull`, because Riverpod keeps the previous value on an `AsyncError`, and showing it would show earlier amounts (AC-06). "Try again" invalidates the two source streams. There is no per-row error state (AC-11) | `CLAUDE.md` § Riverpod wiring; here |
| Persistence | Read only. `estimate` has no `data/` and no table. It reads `doses` only through `DoseRepository.watchAll()` and `medicines` only through the shipped `medicinesProvider` (a table is read only through its own feature's `data/`, dose-log §8). No schema change and no migration | ADR-0001 |
| Navigation | `/estimate` is pushed from SCR-01 and exported from `estimate/presentation`. A row pushes `AppPaths.doseHistory(id)`. The no-Medicine state pushes `AppPaths.addMedicine`. The no-Dose state pushes `AppPaths.logDose()` and, when the form pops with a saved Medicine id, pushes that Medicine's Dose history, as SCR-01 does (ux-flows SCR-04 exit) | DL-0003, MR-0004 |
| Layout | The approximation notice is placed outside the scrolling list of rows, so scrolling cannot move it out of view at any width (AC-15). It has no dismiss control. The wide-screen arrangement of SCR-07 is decided in `screens` | ux-flows § Platform decisions; here |
| Cross-feature dependencies | `estimate` may import `medicines/domain`, `doses/domain`, their Riverpod providers and the pure `formatHalfLife` helper, never their widgets. `medicines` and `doses` never import `estimate`. SCR-01 opens SCR-07 by `AppPaths.estimate` only | dose-log §8; here |
| Authentication / authorization | N/A. There is no sign-in and a single Medicine taker. The device lock is the only gate (spec §6.1) | spec §6.1 |
| Privacy and transmission | Nothing is stored and nothing is sent. There is no share or export action on SCR-07. Medicine names, amounts and moments are never written to logs (`debugPrint` / `print`) | MR-0003; dose-log §8; here |
| Internationalisation | A single UI language, English, with strings kept per screen, as in steps 2 and 3 | here |
| Observability | None beyond the in-app error state (see §7) | §7 |
| Events | None. Features talk through domain interfaces and providers | architecture map § Conventions |

## 9. Architecture decisions

| # | Title | Status | Section |
|---|---|---|---|
| 0001 | [Read all Doses in one watched stream and calculate the estimate in memory](./adr/0001-read-all-doses-in-one-stream-and-estimate-in-memory.md) | Accepted | §4 |
| 0002 | [Compute Remaining amounts in double-precision hours and bound them only for display](./adr/0002-compute-remaining-amounts-in-double-precision-hours.md) | Accepted | §4 |

ADR files live under `docs/features/estimate-view/adr/NNNN-<title>.md`. The inherited decisions (P-0001 – P-0003 in `docs/adr/`, MR-0001 – MR-0004 and DL-0001 – DL-0003 in the step-2 and step-3 folders) are not repeated here. ADR-0002 changes a consequence of MR-0001 (step 4 no longer calls `elapsed`), but not its storage decision.

## 10. Quality requirements

Each top-3 goal from §1 is expanded into scenarios. The targets and measurements are quoted verbatim from spec §6.

**QG-1. Correct and always finite amounts**
- **When:** the hand-calculated reference cases run: one Dose and repeated Doses (AC-01, AC-02), a time-zone change (AC-02b), Doses after the Chosen moment (AC-08), a future moment (AC-09), a changed Half-life (AC-13), and the extreme Half-lives and amounts of AC-11.
- **Then:** Within 0.01 mg of the half-life formula on 100% of the hand-calculated reference cases (AC-01, AC-02, AC-02b, AC-08, AC-09, AC-11, AC-13). 0 error or non-finite values across the range the Medicines register accepts, including the reference Half-lives 0.000001 hours, 10^-300 hours, 10,000,000,000 days and 10^300 days, and a total of two 10^308 mg Doses (AC-11).
- **How verify:** automated test suite. Domain unit tests in `test/features/estimate/domain/` call the calculation with a `FixedClock` moment, one test per reference case, and assert the exact sum within 0.01 mg and the Doses counted. For sums above 1,000,000 mg (the 10^308 mg Doses of AC-11, whose sum is +∞) they assert only that the sum is above 1,000,000 and not NaN, and the display test asserts "more than 1,000,000 mg" (ADR-0002). A display test in `test/features/estimate/presentation/` asserts the AC-03 / AC-11 text for 12.5, 0.374, 0.004, an exact 0 with a Dose counted, no Dose counted, and +∞. A `HalfLife.hours` test covers both units and the reference extremes.

**QG-2. Fresh and fast**
- **When:** the Medicine taker opens the estimate or picks a new moment with 20 Medicines and 10,000 Doses; keeps the estimate open while "now" is selected; or comes back after changing a Dose or a Medicine on another screen.
- **Then:** ≤ 200 ms for 20 Medicines and 10,000 Doses in total, from the tap that opens the estimate or picks a new moment to the first frame showing every amount. While "now" is selected, the moment used is never more than 60 s behind the phone's clock. A Dose or Medicine change made elsewhere shows on the first frame after coming back to the estimate (AC-04, AC-12 – AC-14).
- **How verify:** performance test in profile mode on the reference phone (the owner's own phone), its model and OS version recorded with the results, with 20 Medicines and 10,000 seeded Doses, timing both the opening tap and a pick. Automated tests with a controlled clock: a provider test advances a fake clock and timer past a minute boundary and asserts the new minute's amounts. A resume test asserts an immediate refresh. Widget tests with an in-memory drift database correct, delete and log Doses, rename a Medicine and change its Half-life, then come back and assert the first frame (AC-12 – AC-14).

**QG-3. Never mistaken, never shared**
- **When:** any state of SCR-07 that shows an amount, including a list of 20 Medicines scrolled to its end, at phone and wide widths; and the phone has no network connection.
- **Then:** The approximation notice is in view in 100% of the states that show an amount, including a list of 20 Medicines scrolled to its end (AC-15). 100% of this slice's features work with no network connection.
- **How verify:** automated screen tests that pump each amount state (amounts, no-Dose, future moment, picked moment), scroll a 20-Medicine list to its end and assert that the notice is visible and has no dismiss control, at a phone size and a wide size. Test pass with the phone in airplane mode. The privacy property (AC-16) stays covered by the step 2–3 no-network guard tests, and `review` confirms that the slice adds no network package (spec §6.1).

## 11. Risks and technical debt

| Risk / debt | Severity | Mitigation | Owner |
|---|---|---|---|
| Riverpod keeps the previous value on an `AsyncError`. A screen that reads `.value` would show amounts from before a failure, which breaks AC-06 | Medium | SCR-07 switches on the `AsyncValue` subtype with the error case first and never reads `.value` / `valueOrNull` (§8). A widget test emits data, then an error, and asserts that no amount is shown | Tech Lead |
| Opening the estimate reads and maps all 10,000 Doses before the first frame and might miss 200 ms on an older phone (ADR-0001) | Low | Profile-mode test on the reference phone. Fallback: select only the three columns the maths needs and skip the entity mapping. Neither changes the schema (§7) | Tech Lead |
| The slice changes shipped step-2/3 code (✱ in §5): `HalfLife.elapsed` is replaced by `hours` (ADR-0002), `DoseRepository` gains `watchAll()` (ADR-0001), SCR-01 gains the estimate action, and `AppPaths` and `lib/app.dart` gain the estimate route. MR-0001 still says step 4 calls `elapsed` | Low | Each change comes with its test: a `HalfLife` unit test, a repository test on an in-memory drift database, and an SCR-01 widget test for the action appearing only with ≥ 1 Medicine. ADR-0002 records the MR-0001 change | Tech Lead |
| Timers may not run while the app is in the background, so "now" could be stale on return | Low | `currentMinuteProvider` re-reads the clock on app resume as well as at minute boundaries (§8). A test simulates a resume after more than a minute | Tech Lead |
| `medicines-register` spec §8 Q-1 is still listed as open in that spec, although ADR-0002 answers it | Low | When this SAD is committed, mark Q-1 resolved in `medicines-register/spec.md` §8, pointing to ADR-0002. `tasks` can carry it as a doc task | MykhailoYarushevskyi (owner) |
| There is no CI, so regressions are caught only by the local checks (brownfield gotcha from the architecture map) | Medium | Run the `CLAUDE.md` local checks (analyze, format, test, debug build) before every commit | MykhailoYarushevskyi (owner) |
| The architecture map reflects scaffold (165f2ac) and is 81 files behind HEAD, so later stages that read it see a skeleton, not the shipped steps 2–3 | Low | Re-run `/sdd:survey` to refresh it. This SAD was drafted from a direct read of `lib/` | MykhailoYarushevskyi (owner) |
| Someone using the unlocked phone can see the estimates (spec §6.1 abuse case) | Low | Accepted in spec §6.1. The phone's lock is the control | MykhailoYarushevskyi (owner) |
| A mistyped Half-life gives a misleading amount (spec §6.1 abuse case) | Low | Accepted. The row shows the Half-life as entered next to the amount and leads to the Dose history, where "Edit Medicine" fixes it (AC-10, AC-11) | MykhailoYarushevskyi (owner) |

**Accepted debt (acceptable in v1, plan to fix later):**
- The whole `doses` table is re-read on every change, even a one-row change. This is fine at 10,000 Doses. Incremental updates would only be worth it at far larger sizes.
- Amounts above 1,000,000 mg are not shown exactly (AC-03, AC-11), and the maths does not try to keep them exact (ADR-0002).
- The picked moment does not survive the OS killing the app in the background. The app then starts afresh at now, which AC-10 allows.

## 12. Glossary

Domain terms are canonical in [CONTEXT.md](../../../CONTEXT.md); they are repeated here only as used in this SAD.

| Term | Meaning |
|---|---|
| Chosen moment | The date and time for which the Medicine taker asks for an estimate. NOT the time a Dose was taken (CONTEXT). In this slice it is either *now*, following the clock to the minute, or a *picked* UTC minute (§4 choice 3) |
| Remaining amount | The estimated mg of a Medicine still in the body at the Chosen moment, added up over every Dose taken at or before that moment. NOT a measured blood concentration and NOT dosing advice (CONTEXT) |
| Half-life | The time the body takes to eliminate half of the amount of a Medicine, entered by the Medicine taker. NOT how long the medicine's effect lasts (CONTEXT). Read here as `HalfLife.hours` (ADR-0002) |
| Dose | One intake of a Medicine: an amount in mg taken at a specific date and time. NOT the Medicine itself, and NOT a prescription or a planned schedule (CONTEXT) |
| Dose history | Every Dose logged for one Medicine, listed newest first. NOT the Remaining amount (CONTEXT). SCR-03, opened from an estimate row |
| Medicine | A substance the Medicine taker registers once, with a name and a Half-life (CONTEXT) |
| Medicine taker | The single person who uses the app to record their own Medicines and Doses. NOT a clinician or caregiver (CONTEXT) |
| Doses counted | The number of a Medicine's Doses taken at or before the Chosen moment, shown on its row. It decides "0 mg" (none counted) against "less than 0.01 mg" (some counted) (AC-03). *Not in CONTEXT; suggested for a `glossary` follow-up* |
| Approximation notice | The always-visible, non-dismissable statement that the amounts are approximations from a simple half-life model, not measured values and not medical advice (AC-15). *Not in CONTEXT; suggested for a `glossary` follow-up* |
| Reference phone | The owner's own phone, on which the spec §6 performance measurement is taken. *Not in CONTEXT; suggested for a `glossary` follow-up (also flagged by dose-log)* |

## Assumptions ledger (easy depth)

Defaults chosen instead of asked, at interview depth easy. The two ADR decisions (§4 choices 1 and 2) were asked separately. The owner accepted all fifteen defaults below, and both ADR decisions, on 2026-12-16.

1. **Target surface `[mobile-app]` only.** It is fixed by the owner's mobile-app constraint, P-0001 and steps 2–3. "Responsive-both" is a layout inside SCR-07, not another surface. No ADR.
2. **The UI architecture is inherited:** Flutter with Material 3 and Riverpod (P-0001), and `go_router` with `AppPaths` (MR-0004, DL-0003). SCR-07 is pushed from SCR-01. No new ADR.
3. **The Chosen moment lives in an `autoDispose` provider scoped to SCR-07** (Now | Picked UTC minute), which gives the AC-10 keep and reset rules for free (§4 choice 3, §8). Not a route parameter, not global state.
4. **"Now" is the clock reading truncated to the minute, re-read at each minute boundary and on app resume** (§8). The tick runs while SCR-07 is shown, also with a picked moment, so the future-moment statement disappears on time (AC-09; changed after the critic, owner decision 2026-12-16). Truncation makes the AC-01 / AC-04 reference cases exact.
5. **Estimates are never stored or cached.** They are recalculated on every emission and every new moment (§4 choice 4).
6. **SCR-07 handles `AsyncValue` error first and never shows a previous value** (§8, §11), for AC-06.
7. **Display rule order:** no Dose counted → "0 mg"; above 1,000,000 → "more than 1,000,000 mg"; under 0.01 → "less than 0.01 mg"; otherwise two decimals through `formatDecimal` (§8). No thousands separator, as in steps 2–3.
8. **`estimate` reuses `formatHalfLife` from `medicines/presentation`** (a pure function, not a widget), so the Half-life reads the same on SCR-01 and SCR-07.
9. **`allDosesProvider` lives in `estimate/presentation`** over the new `DoseRepository.watchAll()`. The `doses` feature gains only the repository method.
10. **`HalfLife.elapsed` is removed**, not kept beside `hours`, so nobody uses the broken conversion (ADR-0002).
11. **The approximation notice sits outside the scrolling list** at every width (§8). The exact placement and wide layout are left to `screens`.
12. **The no-Dose shortcut follows SCR-01's pattern:** open the Dose form and, after a save, that Medicine's Dose history (§8 Navigation).
13. **§7 needs no infrastructure or schema change.** `data-model` has nothing to do for this slice.
14. **§6 seeds two flows** (open at now, choose another moment). `sequences` covers the remaining ACs.
15. **C4 Context (§3):** the Medicine taker uses the app, whose only neighbour is the Phone OS (storage, device lock, clock, time zone, lifecycle), with no servers. **C4 Container (§5):** inside the phone, the Mobile app (Flutter, Riverpod, go_router) watches every Medicine and Dose in the Local database (SQLite via drift, schema version 3, unchanged, read only for this slice). It reads the clock, time zone and resume events from the OS, which keeps the database as an app-private file.
