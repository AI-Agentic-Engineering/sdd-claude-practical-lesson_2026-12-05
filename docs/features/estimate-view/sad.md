---
status: Draft
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead", "Security Lead"]
updated_at: "2026-12-16"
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
- Shipped helpers reused as they are: `clockProvider` / `FixedClock` and `truncateToMinute`, `localMinuteToUtc`, `utcToLocal` in `lib/core/time/` (the dose-log daylight-saving rules), `formatDecimal` in `lib/core/text/`, `EmptyStateMessage` in `lib/core/widgets/`, and `formatHalfLife` in `medicines/presentation/`.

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

**UI architecture (mobile-app).** This is inherited: cross-platform Flutter with Material 3, Riverpod for state and dependency injection (P-0001), and `go_router` (MR-0004) with every path in `AppPaths` (DL-0003). The slice adds two screens, SCR-07 (estimate view) and SCR-08 (moment picker, the Material date and time pickers over SCR-07), and one action on the shipped SCR-01. SCR-07 is a pushed drill-down from SCR-01, not a tab and not the home screen (spec §3). It composes Material 3 and `lib/core/widgets/` (`EmptyStateMessage` for its empty states), modelled on the Medicines list and the Dose history (the closest UI precedents). The wide layout is a `screens` decision.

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
│   └── routing/app_paths.dart             ✱ + estimate = '/estimate' (SCR-07)
└── features/
    ├── medicines/
    │   ├── domain/half_life.dart          ✱ + double get hours (amount × 1 or × 24), − elapsed (ADR-0002)
    │   └── presentation/
    │       └── medicines_list_screen.dart ✱ SCR-01: an app-bar action that opens the estimate by path,
    │                                        shown only while at least one Medicine is registered (AC-05)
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
