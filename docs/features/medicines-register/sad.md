---
status: Draft
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead", "Security Lead"]
updated_at: "2026-12-05"
feature_size: "S"
target_surfaces: [mobile-app]  # filled in §4 — subset of: backend-service | web-frontend | mobile-app | desktop-app | cli | worker | library-sdk. Read (never re-derived) by api/sequences/tasks/plan-tests/review → _shared/surfaces.md
---

# Software Architecture Document — medicines-register

> **Spec:** [spec.md](./spec.md) · **UX flows:** [ux-flows.md](./ux-flows.md) · **Glossary:** [CONTEXT](../../../CONTEXT.md) (project-wide; no feature-level CONTEXT.md)
> **Foundation:** [architecture map](../../architecture-map.md) and project ADRs [P-0001](../../adr/0001-build-a-flutter-app-with-riverpod.md) (Flutter + Riverpod), [P-0002](../../adr/0002-organise-code-feature-first-with-layers.md) (feature-first, layered), [P-0003](../../adr/0003-persist-locally-in-sqlite-via-drift.md) (drift/SQLite, UUID v7, UTC). "P-NNNN" marks a project ADR in `docs/adr/`. A bare "ADR-NNNN" is one of this feature's ADRs in `./adr/`.
> Interview depth: easy. Decisions taken by default are listed in the assumptions ledger at the end.
>
> **Superseded in part by dose-log (2026-12-12):** tap-to-edit on the list and the form's `true` pop result were replaced by dose-log [ADR-0003](../dose-log/adr/0003-open-a-medicines-dose-history-from-the-medicines-list.md) (the list opens a Dose history; the form pops the saved id); `MedicineRepository` gained `delete(id)`, used only by the doses feature ([dose-log ADR-0002](../dose-log/adr/0002-own-medicine-deletion-in-the-doses-feature.md)); the Half-life decimal parser and formatter moved to `lib/core/text/decimal_input.dart`. The text below is kept as written for step 2.

## 1. Introduction and goals

**Intent.** This slice gives the Medicine taker a register of the Medicines they take. Each Medicine has a name and a Half-life, and the register is kept on their phone only. The Medicine taker adds a Medicine, sees all of them in one list sorted by name, and corrects a Medicine in place when they mistyped it. It is the first slice that stores data and the first that holds health-sensitive personal data. Every later slice (Dose log, Estimate view) refers to a Medicine registered here by its stable identity, so the shape of a Medicine and its Half-life set here is what steps 3 and 4 build on.

**Top-3 quality goals (1-liners; full scenarios in §10):**

1. **Data integrity:** the register holds only valid, uniquely named Medicines, and an edit changes the same Medicine (100% of the validation reference cases pass: AC-02, AC-03, AC-04, AC-08, AC-08b; an edit updates the same Medicine: AC-09).
2. **Privacy and durability on the phone:** no Medicine ever leaves the phone, and no saved Medicine is lost across app close, force-quit or phone restart (US-04, US-05).
3. **Responsiveness:** the list shows 50 Medicines within 200 ms, a cold start reaches the list within 2 s, and registering a Medicine takes a median of 30 s or less.

**Stakeholders.**

| Role | Interest | Sign-off owner? |
|---|---|---|
| Medicine taker (also the product owner) | Registers, lists and corrects their own Medicines. Wants them correct, private and never lost | Yes (product) |
| Tech Lead | SAD approval; the Medicine identity and Half-life shape that steps 3–4 build on | Yes |
| Security Lead | The light security review that spec §6.1 requires (storage location, no transmission) | Yes (§6.1 only) |

<!-- Decision overrides (¶4) — populated by the critic resolution loop, empty otherwise. -->

## 2. Constraints

**Technical.**
- Dart 3.11 (`sdk: ^3.11.1`) / Flutter 3.41. Targets are Android and iOS phones (P-0001).
- `flutter_riverpod` ^3.3.2 for state and dependency injection. Material 3 widgets with the one `ThemeData` in `lib/app.dart` (P-0001).
- SQLite through `drift` **2.34.0** and `drift_dev` **2.34.0**, pinned together, plus `drift_flutter` ^0.3.1. `uuid` ^4.6.0 provides v7 IDs (P-0003).
- Feature-first, layered code: `lib/features/medicines/{domain,data,presentation}/`. `domain/` is pure Dart with no Flutter or drift imports, and dependencies point inward: presentation → domain ← data (P-0002).

**Organisational.**
- Size S: about 1 week and 2–5 PRs (`.size`). Route `quick`.
- One developer, who is also the owner and the only user. There is no external deadline (idea brief §4).
- There is no CI in v1. The local checks in `CLAUDE.md` (analyze, format, test, debug APK build, `build_runner`) gate every commit.

**Conventions.**
- [`CLAUDE.md`](../../../CLAUDE.md) and the [architecture map § Conventions](../../architecture-map.md#conventions-cited--the-rules-a-new-feature-must-match).
- IDs are UUID v7 strings from `IdGenerator.next()`, generated before the insert. Every instant is UTC. The domain reads `clockProvider` and never calls `DateTime.now()`.
- Validation returns a typed `sealed` failure with a human-readable message and never throws for user input. Unexpected exceptions surface as `AsyncValue.error`.
- A schema change follows the 5-step drift recipe: table class, `schemaVersion` bump plus `onUpgrade` step, `build_runner`, schema dump to `drift_schemas/`, migration test.

**Regulatory / external.**
- No formal compliance regime applies. This is personal use by its owner, and no third party processes the data. The data is still classified **confidential**, because a list of medicines reveals health conditions (spec §6.1).
- No accounts, no network transmission, no sync, backup or export (spec §3, §6.1; idea brief §5).

## 3. Context and scope

The Medicine taker uses the app on their own phone to keep a register of the Medicines they take, each with the Half-life they read from its leaflet. The system has no external software partner: there is no server, no account and no drug database. This is deliberate, because the product serves one person, offline (spec §3, §6.1). Its only neighbour is the phone's operating system. The OS provides the app's private storage and the device lock, which is the only access gate (spec §6.1). It also runs a cloud backup service; whether the register may reach that service is decided in §4.

<!-- brownfield: scaffold skeleton only — lib/core/{db,ids,time} exist (AppDatabase with no tables, schemaVersion 1, PRAGMA foreign_keys ON; drift_flutter default file in getApplicationDocumentsDirectory()); lib/features/medicines/{domain,data,presentation}/ are empty; release AndroidManifest declares no INTERNET permission (debug/profile manifests do) and does not set allowBackup. -->

**External systems (in / out):**

| Actor or system | Type | Interaction |
|---|---|---|
| Medicine taker | Person | Adds a Medicine, lists Medicines, corrects a Medicine (US-01 – US-03) |
| Phone OS (Android / iOS) | System (external) | Provides app-private file storage for the database, the device lock and an OS backup service |
| Any server, cloud or other device | — | None, deliberately: there is no account and nothing is transmitted (US-05, AC-12) |

**C4 Context (L1):**

```mermaid
C4Context
    title medicines-register — System Context

    Person(taker, "Medicine taker", "The single person who records their own Medicines")
    System(app, "Medicine level tracker", "Mobile app: registers Medicines with a name and a Half-life, on the phone only")
    System_Ext(os, "Phone OS", "Android or iOS: app-private storage, device lock, OS backup service")

    Rel(taker, app, "Adds, lists and corrects Medicines", "touch UI")
    Rel(app, os, "Keeps its database file in app-private storage", "file I/O")
```

## 4. Solution strategy

**Target surface: `mobile-app` (one surface).** The owner requires a mobile app (idea brief §5). Project ADR P-0001 targets Android and iOS phones, and [ux-flows](./ux-flows.md) has a two-screen phone inventory (SCR-01 Medicines list, SCR-02 Medicine form). There is no backend, worker or other surface, because nothing leaves the phone. With a single surface that an existing constraint already fixes, this needs no ADR.

**UI architecture (mobile-app).** The app is cross-platform Flutter with Material 3, and state and dependency injection go through Riverpod. Both are inherited from P-0001, so this slice adds no new ADR for them. Screens are composed from Material 3 and `lib/core/widgets/` (architecture map § Frontend). This slice is the first UI precedent. Routing is decided below (ADR-0004).

**Top strategic choices (the seeds for ADRs):**

1. **A Half-life is stored exactly as entered: an amount plus a unit (hours or days)** → [ADR-0001](./adr/0001-store-half-life-as-entered-amount-and-unit.md). A pure-Dart value object `HalfLife(amount, unit)` is the one place that turns days into elapsed time for step 4's maths. The list shows the same number and unit that was typed (AC-05), with no round trip through a canonical duration. Supports quality goal 1 (integrity).
2. **Name uniqueness is enforced with a normalised name key and a unique index** → [ADR-0002](./adr/0002-enforce-unique-names-with-a-normalised-name-key.md). The key is the trimmed name in Dart lowercase. The domain checks it first to give the friendly "already exists" message (AC-04, AC-08), and a UNIQUE index on the key is the backstop. Dart lowercasing works for Cyrillic names as well, which SQLite `NOCASE` does not. The list is sorted by the same key (AC-05). Supports quality goal 1.
3. **A Medicine's identity is its UUID v7 id, and an edit updates that row in place.** This is inherited from P-0003, so it has no new ADR. The id is generated by `IdGenerator.next()` before the insert and never changes. A rename or a Half-life change is an update of the same row (AC-07, AC-09). Steps 3–4 refer to a Medicine only by this id, never by its name, so Doses and estimates follow an edit automatically (the spec §1 handover).
4. **Medicine data stays in the app's OS sandbox, is excluded from every OS backup, and uses no app-level encryption** → [ADR-0003](./adr/0003-keep-medicine-data-in-the-os-sandbox-excluded-from-backups.md). On Android, backup and device-to-device transfer are disabled. On iOS, the database moves to Application Support and is flagged as excluded from backup. Encryption at rest is left to the OS file encryption. This answers the light security review that spec §6.1 requires and supports quality goal 2.
5. **Screens are routed with `go_router`** → [ADR-0004](./adr/0004-route-screens-with-go-router.md). Each feature contributes its routes from its `presentation/` layer, and `lib/app.dart` assembles them into `MaterialApp.router`. This slice adds the list (home), the add form and the edit form. How the Medicines list sits next to the Dose log and the Estimate view (for example tabs through a shell route) is decided by step 3's design, on top of this router.

Each tactical decision in later sections should trace to one of these seeds. A tactical decision that *contradicts* a strategic choice is a red flag and is surfaced in §11.

## 5. Building block view

The slice fills the existing, empty `medicines` feature module in the layered, feature-first style of P-0002. It adds no new module. `presentation/` (screens, routes, Riverpod providers) depends on `domain/` (pure Dart: entity, value objects, typed failures, the repository interface, the save use case). `data/` implements that interface with drift, and dependencies only point inward. The shared seams in `lib/core/` (`appDatabaseProvider`, `clockProvider`, `idGeneratorProvider`) are reused unchanged, except that `AppDatabase` gains the Medicines table and the backup-excluded file location (ADR-0003). This keeps every validation rule unit-testable without Flutter or a database, which is quality goal 1.

**Internal decomposition** (file names are indicative; `tasks` fixes them):

```
lib/
├── app.dart                          MaterialApp.router, assembles each feature's routes (ADR-0004)
├── core/db/
│   ├── app_database.dart             registers the Medicines table, schemaVersion bump + onUpgrade step,
│   │                                 opens the file in the backup-excluded directory (ADR-0003)
│   └── medicines_table.dart          drift table class (columns fixed by data-model)
└── features/medicines/
    ├── domain/                       pure Dart: no Flutter, no drift
    │   ├── medicine.dart             entity: id (UUID v7), name, HalfLife
    │   ├── half_life.dart            value object: amount + unit (hours | days), conversion to elapsed time (ADR-0001)
    │   ├── medicine_name.dart        value object: trimmed, 1–100 characters, nameKey (ADR-0002)
    │   ├── medicine_failure.dart     sealed failures: invalid name, invalid Half-life, duplicate name
    │   ├── medicine_repository.dart  interface: watch all, find by id, find id by name key, insert, update
    │   └── save_medicine.dart        use case: validate, check duplicate, insert (new id) or update in place
    ├── data/
    │   ├── medicine_mapper.dart      row to entity and back (writes name_key with name)
    │   └── drift_medicine_repository.dart
    └── presentation/
        ├── medicine_providers.dart   repository Provider, list StreamProvider, form Notifier
        ├── medicines_routes.dart     /, /medicines/new, /medicines/:id/edit
        ├── medicines_list_screen.dart  SCR-01
        └── medicine_form_screen.dart   SCR-02 (add and edit modes)
```

**C4 Container (L2):** one container per declared surface (`mobile-app`), plus its datastore.

```mermaid
C4Container
    title medicines-register — Containers

    Person(taker, "Medicine taker", "Records their own Medicines")

    Container_Boundary(phone, "Medicine taker's phone") {
        Container(mobile, "Mobile app", "Flutter 3.41, Riverpod, go_router", "SCR-01 list and SCR-02 form, domain validation, drift repository")
        ContainerDb(db, "Local database", "SQLite via drift 2.34.0", "Medicines table, app-private, excluded from OS backups")
    }

    System_Ext(os, "Phone OS", "Android or iOS: sandbox, file encryption, device lock")

    Rel(taker, mobile, "Adds, lists and corrects Medicines", "touch UI")
    Rel(mobile, db, "Reads and writes Medicines through the repository", "drift, in-process")
    Rel(db, os, "Kept as a file in app-private storage", "file I/O")
```

## 6. Runtime view

design seeds the two primary flows here. The `sequences` stage then covers every spec §5 AC, including the edit flow (US-03), which differs from flow 1 only in that the duplicate check ignores the Medicine's own id (AC-08) and the write is an update of the same row (AC-09).

**Critical flow 1: register a Medicine (US-01, AC-01 – AC-04)**

```mermaid
sequenceDiagram
    actor Taker as Medicine taker
    participant UI as Mobile app - presentation (SCR-02)
    participant Domain as Mobile app - domain (save Medicine)
    participant Repo as Mobile app - data (repository)
    participant DB as Local database
    Taker->>UI: types a name and a Half-life, taps save
    UI->>Domain: save draft (name text, amount text, unit)
    Domain->>Domain: validate the name and the Half-life
    alt a field is invalid (AC-02, AC-03)
        Domain-->>UI: invalid-field failures, all at once
        UI-->>Taker: explains each invalid field, input kept
    else both fields valid
        Domain->>Repo: find a Medicine with this name key
        Repo->>DB: query by name key
        DB-->>Repo: matching id or nothing
        Repo-->>Domain: existing id or none
        alt the name key is taken (AC-04)
            Domain-->>UI: duplicate-name failure
            UI-->>Taker: a Medicine with that name already exists, input kept
        else the name is free
            Domain->>Repo: insert the Medicine with a new UUID v7 id
            Repo->>DB: insert the row (name, name key, Half-life amount and unit)
            DB-->>Repo: ok
            Repo-->>Domain: saved
            Domain-->>UI: saved
            UI-->>Taker: back on SCR-01 with a saved confirmation, the Medicine in its sorted place (AC-01)
        end
    end
```

**Critical flow 2: open the Medicines list (US-02, US-04, AC-05, AC-06, AC-11)**

```mermaid
sequenceDiagram
    actor Taker as Medicine taker
    participant UI as Mobile app - presentation (SCR-01)
    participant Repo as Mobile app - data (repository)
    participant DB as Local database
    Taker->>UI: opens the app (first launch, reopen, or after a force-quit or restart)
    UI->>Repo: watch all Medicines
    Repo->>DB: select every Medicine ordered by name key
    DB-->>Repo: rows
    Repo-->>UI: stream of Medicines (re-emits after every save)
    alt no Medicine registered (AC-06)
        UI-->>Taker: empty state with a shortcut to add the first Medicine
    else one or more Medicines (AC-05, AC-11)
        UI-->>Taker: every Medicine with its Half-life in the unit entered, sorted by name ignoring case
    end
```

**Critical flow 3: correct a Medicine (US-03, AC-07, AC-08, AC-08b, AC-09)**

Added by `sequences`. Participants are generic: `ui` is the Mobile app's presentation layer (SCR-01, SCR-02), `service` is the domain save use case together with the repository interface, and `data-store` is the Local database.

```mermaid
sequenceDiagram
    autonumber
    actor U as user (Medicine taker)
    participant UI as ui (SCR-01, SCR-02)
    participant S as service (save Medicine)
    participant D as data-store
    Note over U,D: Precondition: Ibuprofen is registered with a Half-life of 2 hours
    U->>UI: taps Ibuprofen on SCR-01
    UI->>S: load the Medicine by its id
    S->>D: read the Medicine by id
    D-->>S: the Medicine (name, Half-life amount and unit)
    S-->>UI: the Medicine
    UI-->>U: SCR-02 in edit mode, filled with the current name and Half-life
    U->>UI: changes the name or the Half-life, taps save
    UI->>S: save draft with the Medicine id (name text, amount text, unit)
    S->>S: validate the name and the Half-life (same rules as adding)
    alt a field is invalid (AC-08b)
        S-->>UI: invalid-field failures, all at once
        UI-->>U: same explanation as when adding, edit kept on SCR-02
        Note over S,D: nothing written, Ibuprofen keeps its Half-life of 2 hours
    else both fields valid
        S->>D: find the Medicine id that holds this name key
        D-->>S: matching id or nothing
        alt the name key belongs to another Medicine (AC-08, rename Paracetamol to IBUPROFEN)
            S-->>UI: duplicate-name failure
            UI-->>U: a Medicine with that name already exists, edit kept on SCR-02
            Note over S,D: nothing written, both Medicines unchanged
        else the name key is free or is this Medicine's own (AC-07, AC-08 own case change, AC-09)
            S->>D: update the same row by id (name, name key, Half-life amount and unit)
            Note over S,D: persists Medicine - update in place by id, lookup by name key
            alt the store write fails unexpectedly
                D-->>S: store error
                S-->>UI: unexpected error
                UI-->>U: generic could not save message, edit kept on SCR-02
            else the write succeeds
                D-->>S: ok
                S-->>UI: saved, and the list stream re-emits with the updated Medicine
                UI-->>U: back on SCR-01 with a saved confirmation, the Medicine listed once with its new values
            end
        end
    end
    Note over U,D: Postcondition: exactly one entry for this Medicine, same id, no leftover under the old name or Half-life
```

**Critical flow 4: leave the form without saving (US-01, US-03, AC-10)**

```mermaid
sequenceDiagram
    autonumber
    actor U as user (Medicine taker)
    participant UI as ui (SCR-01, SCR-02)
    participant S as service (save Medicine)
    participant D as data-store
    Note over U,UI: Precondition: SCR-02 is open in add mode, or in edit mode for Ibuprofen, with typed input
    U->>UI: uses back or the form's cancel
    UI->>UI: discards the draft, no discard prompt
    UI-->>U: back on SCR-01
    alt the form was in add mode
        Note over UI,D: no save call, nothing added
    else the form was in edit mode
        Note over UI,D: no save call, Ibuprofen keeps its previous values
    end
    Note over U,D: Postcondition: the data-store is unchanged, the list shows what it showed before
```

**Cross-cutting: the Medicines stay on the phone (US-05, AC-12)**

The `external-system` here is the Phone OS's backup and device-transfer service (§3), not a server of this product. The flow shows the only runtime path by which the data-store could leave the phone. That path is closed when the exclusion succeeds at launch. If the iOS exclusion fails, the Medicine taker is warned on SCR-01 (ADR-0003 failure policy).

```mermaid
sequenceDiagram
    autonumber
    actor U as Medicine taker
    actor O as someone outside the phone
    participant S as service (Mobile app)
    participant D as data-store
    participant X as external-system (OS backup and transfer)
    Note over S,D: Precondition: Medicines are saved in app-private storage, excluded from backup and device transfer unless the iOS exclusion call failed at launch
    alt the exclusion succeeded at launch (Android always, iOS normally)
        X->>D: collect app files for a cloud backup or a device-to-device transfer
        D-->>X: database location excluded, nothing collected
    else the iOS exclusion call failed or the channel is missing (ADR-0003 failure policy, review R-1)
        S-->>U: the app still starts, and SCR-01 warns "Your Medicines may be included in iCloud backups." for this launch
        X->>D: collect app files for an iCloud backup
        D-->>X: the database may be included in the user's own iCloud backup
        Note over S,X: the next launch tries the exclusion again
    end
    O->>S: tries to reach the Medicines from another device, a computer or a web page
    Note over O,S: the app has no account, no sign-in, no network endpoint and no network code
    S-->>O: nothing reachable, no Medicine is ever sent
    Note over O,X: Postcondition: the app sends no copy anywhere. The only possible copy is the user's own iCloud backup, after a failed exclusion the Medicine taker was warned about
```

**Notes from `sequences` (flags for later stages, not decisions)**

- **Persist steps for `data-model`.** Flows 1 and 3 write a Medicine (insert with a new id; update in place by id) together with its name key. The reads are: every Medicine ordered by name key (flow 2), one Medicine by id (flow 3), and the id holding a name key (flows 1 and 3). The name-key lookup suggests a unique index on the name key, which would also back up the duplicate check at the store level (ADR-0002).
- **Unexpected store failure** is drawn only in flow 3, as the branch from §8 (generic "could not save" message, input kept). It applies to flow 1's insert the same way. Flow 1 was seeded by `design` and is left untouched.
- **Participant labels.** Flows 1 and 2 (seeded by `design`) name the Mobile app layers. Flows 3, 4 and the cross-cutting flow use the generic vocabulary (user, ui, service, data-store, external-system). The two styles describe the same building blocks from §5.
- **Phone OS as `external-system`.** The cross-cutting flow uses the Phone OS's backup and transfer service, which is in §3 and in the §5 C4 Container (`System_Ext`) but not in the §5 internal decomposition. Nothing for `design` to add.

## 7. Deployment view

There is one deployment unit: the app installed on the Medicine taker's own phone (Android or iOS), built locally (`flutter build apk`). There is no server, no replica and no network path, so no infrastructure changes. This slice changes only on-device configuration: the Android manifest gets backup and data-extraction exclusions and stays without the release `INTERNET` permission, iOS gets a small platform channel that flags the database directory as excluded from backup, and the database file moves to Application Support. All of this comes from ADR-0003.

**Monitoring:**
- None in the app by design. There is no telemetry, analytics or crash-reporting SDK, because any of them would transmit data off the phone (US-05).
- Failures surface in the app: an unexpected error shows on the screen (`AsyncValue.error`), and the form keeps the input.
- Release checks are the spec §6 measurements, run by hand on the reference phone (§10).

**Scaling thresholds:**
- The register is sized for one person and "a handful" of Medicines (spec §3). The NFR is set at 50 Medicines. One table with the unique name-key index stays comfortable well beyond that (hundreds of rows), and no pagination or search is needed (spec §3 non-goal).

## 8. Crosscutting concepts

| Concept | Convention | Where defined |
|---|---|---|
| Validation and errors | Value objects (`MedicineName`, `HalfLife`) and the save use case return a `sealed` failure with a human-readable message and never throw for user input. Field failures are **collected, not fail-fast**, so the name and Half-life explanations can show together (ux-flows AC-03 note). A duplicate is its own failure (ADR-0002). An unexpected exception becomes `AsyncValue.error`: the form shows a generic "couldn't save" message and keeps the input | `CLAUDE.md`; here |
| Input parsing | The Half-life amount is trimmed and accepts either `.` or `,` as the decimal separator (Ukrainian phones type a comma). It must parse to a finite number above 0. The spec sets no upper bound and none is added. The name length limit counts **user-perceived characters** (grapheme clusters, via the pure-Dart `characters` package), matching how Flutter's text field counts, so one emoji counts as one character | here |
| Display formatting | The Half-life is shown as amount plus unit, singular or plural ("1 day", "2 hours"), and drops a trailing ".0" (ADR-0001). Names are rendered as plain `Text`, never interpreted as markup (spec §6.1 abuse case) | here |
| ID strategy | UUID v7 strings from `IdGenerator.next()`, generated before the insert and immutable. An edit updates the same row (AC-09) | P-0003, `CLAUDE.md` |
| Time | This slice's domain holds no instants. If `data-model` adds audit columns, they are UTC from `clockProvider` | P-0003 |
| Persistence and migrations | Only `data/` touches drift, and mappers turn rows into entities. The Medicines table arrives through the 5-step drift recipe (`schemaVersion` 1 → 2, schema dump, migration test) | `CLAUDE.md` § drift migrations |
| State and reactivity | The list is a `StreamProvider` over the repository's drift `watch` query (ordered by the name key), so it refreshes itself after every save. The form uses a `Notifier` whose save state is an `AsyncValue` | `CLAUDE.md` § Riverpod wiring |
| Navigation | `go_router`. Each feature exports its routes from `presentation/`, and `app.dart` assembles them | ADR-0004 |
| Authentication / authorization | N/A. There is no sign-in and a single Medicine taker. The device lock is the only gate (spec §6.1) | spec §6.1 |
| Privacy and transmission | No network code, no package that opens network connections, no release `INTERNET` permission, and the database is excluded from OS backups. Medicine names are never written to logs (`debugPrint`/`print`) | ADR-0003; here |
| Internationalisation | A single UI language, English, with strings kept per screen. No localisation framework in v1 | here |
| Observability | None beyond in-app error display (see §7) | §7 |
| Events | None. Features talk through domain interfaces and providers. Steps 3–4 read the `medicines` repository by Medicine id | architecture map § Conventions |

## 9. Architecture decisions

| # | Title | Status | Section |
|---|---|---|---|
| 0001 | [Store the Half-life as the entered amount and unit](./adr/0001-store-half-life-as-entered-amount-and-unit.md) | Accepted | §4 |
| 0002 | [Enforce unique names with a normalised name key and a unique index](./adr/0002-enforce-unique-names-with-a-normalised-name-key.md) | Accepted | §4 |
| 0003 | [Keep medicine data in the OS sandbox, excluded from OS backups, without app-level encryption](./adr/0003-keep-medicine-data-in-the-os-sandbox-excluded-from-backups.md) | Accepted | §4 |
| 0004 | [Route screens with go_router](./adr/0004-route-screens-with-go-router.md) | Accepted | §4 |

ADR files live under `docs/features/medicines-register/adr/NNNN-<title>.md`. The inherited project decisions (P-0001 Flutter + Riverpod, P-0002 feature-first layers, P-0003 drift/SQLite with UUID v7 and UTC) live in `docs/adr/` and are not repeated here.

## 10. Quality requirements

Each top-3 goal from §1 is expanded into scenarios. The targets and measurements are quoted verbatim from spec §6.

**QG-1. Data integrity**
- **When:** the validation reference cases run: an empty, zero, negative or text Half-life (AC-02), a blank, spaces-only or over-100-character name (AC-03), a case or space variant of an existing name (AC-04), a rename onto another Medicine's name and a case change of a Medicine's own name (AC-08), and an invalid edit (AC-08b).
- **Then:** 100% of the validation reference cases pass (AC-02, AC-03, AC-04, AC-08, AC-08b). An edit updates the same Medicine: the same id, one row, no leftover old entry (AC-09).
- **How verify:** the automated test suite (`flutter test`). Domain unit tests in `test/features/medicines/domain/` cover one case per reference case, plus Cyrillic case-folding ("Ібупрофен" vs "ібупрофен ") and "," as the decimal separator. Repository tests on an in-memory drift database (`NativeDatabase.memory()`) check the unique name-key index, the mapping of a UNIQUE violation to the duplicate failure, and the in-place update (the row count and the id are unchanged after a rename).

**QG-2a. Durability**
- **When:** the Medicine taker closes the app, force-quits it, or restarts the phone, and then opens the app again (AC-11).
- **Then:** 0 saved Medicines lost across app close, force-quit or phone restart.
- **How verify:** an automated restart test plus a manual force-quit check. The automated test saves Medicines into a file-backed drift database in a temporary directory, closes it, reopens a new `AppDatabase` on the same file, and asserts that every name and Half-life is unchanged. The manual force-quit check is done on the reference phone before release.

**QG-2b. Privacy and offline operation**
- **When:** the phone has no network connection, or anyone tries to reach the list from outside the phone (AC-12).
- **Then:** 100% of this slice's features work with no network connection.
- **How verify:** a test pass with the phone in airplane mode.
- **Privacy check (AC-12, ADR-0003, not a spec §6 NFR):** nothing is available off the phone: no account, no transmission, no OS backup copy. Verified by an automated manifest check in `flutter test` that reads `android/app/src/main/AndroidManifest.xml` and asserts that there is no `INTERNET` permission, that `allowBackup="false"` is set, and that data-extraction rules are present. That source-level test cannot see permissions that plugins add at build time, so release check RC-8 inspects the manifest inside the built release APK: no `INTERNET`, `allowBackup=false`, and both backup rule sets present. Before release, a manual check on iOS (RC-6) confirms that the database directory carries the excluded-from-backup flag. If the iOS exclusion fails at runtime, the app does not block. It starts and shows the SCR-01 backup warning for that launch ([ADR-0003](./adr/0003-keep-medicine-data-in-the-os-sandbox-excluded-from-backups.md) failure policy, review R-1). Widget tests cover the warning.

**QG-3. Responsiveness**
- **When:** the list is opened with 50 Medicines registered, the app is cold-started, or the Medicine taker registers a Medicine.
- **Then:** time to show the list ≤ 200 ms for 50 Medicines; app start to the list ≤ 2 s cold start; time to register a Medicine ≤ 30 s median, from opening the add form to a saved Medicine.
- **How verify:** a performance test on the reference phone (the owner's own phone) for the list, measured in profile mode with 50 seeded Medicines; manual timing of 5 cold starts on the reference phone; manual timing of 5 registration attempts before release.

## 11. Risks and technical debt

| Risk / debt | Severity | Mitigation | Owner |
|---|---|---|---|
| A new phone, a factory reset or a reinstall loses the whole register, because OS backups are excluded by design (ADR-0003) | Medium | Accepted trade-off. The Durability NFR covers close, force-quit and restart only. The KPI's weekly comparison with the owner's own list catches a loss. Revisit only through an explicit, owner-approved export feature (currently a spec §3 non-goal) | MykhailoYarushevskyi (owner) |
| The iOS backup exclusion is native platform-channel code that `flutter test` cannot exercise | Medium | Keep the channel to one call. Verify the excluded-from-backup flag on an iOS device before release (QG-2b, RC-6). If the call fails at runtime, the app does not block or fail silently: it starts and shows the SCR-01 backup warning (ADR-0003 failure policy, review R-1). The Android side is checked in the built release APK (RC-8). Ship the directory move together with the first table | Tech Lead |
| Steps 3–4 could reference a Medicine by name, or read the raw Half-life columns as hours, and break AC-09 or the estimate maths | Medium | Referencing a Medicine only by id is fixed in §4 (choice 3). ADR-0001 makes `HalfLife`'s conversion the only path. The spec §1 handover requires steps 3–4 to carry ACs for renamed and changed Medicines | Tech Lead |
| There is no CI, so regressions are caught only by the local checks (brownfield gotcha from the architecture map) | Medium | Run the `CLAUDE.md` local checks (analyze, format, test, debug build, `build_runner`) before every commit | MykhailoYarushevskyi (owner) |
| Someone using the unlocked phone can see the list (spec §6.1 abuse case) | Low | Accepted in spec §6.1. The phone's lock is the control | MykhailoYarushevskyi (owner) |
| On a rooted or jailbroken phone, or from a forensic copy taken after the first unlock, the database file is readable in plain text | Low | OS file encryption (Android FBE, iOS Data Protection). SQLCipher can be added later with a one-time migration (ADR-0003) | Security Lead |
| Pinning `go_router` against Flutter 3.41 may need care, as it did for drift | Low | Pin at `implement` and confirm that `flutter pub get` and `flutter analyze` are clean before the first route lands | Tech Lead |
| The scaffold opens the database in Documents. If any build that stores Medicines ships before the move to Application Support, the file must be migrated | Low | Implement the ADR-0003 location change in the same task that adds the Medicines table | Tech Lead |

**Accepted debt (acceptable in v1, plan to fix later):**
- The list sort uses Unicode code-point order on the lowercase name key, so Ukrainian "і", "ї", "є" and "ґ" sort after "я" (ADR-0002). A collation-aware sort key can be added later without a schema change to `name`.
- Names are not Unicode-normalised, so a precomposed "é" and "e" plus an accent count as different names (ADR-0002).
- There is no backup or restore path. Re-entering the register is the recovery (ADR-0003).

## 12. Glossary

Domain terms are canonical in [CONTEXT.md](../../../CONTEXT.md); they are repeated here only as used in this SAD.

| Term | Meaning |
|---|---|
| Medicine | A substance the Medicine taker registers once, with a name and a Half-life. NOT a Dose (CONTEXT) |
| Medicine taker | The single person who uses the app to record their own Medicines and Doses. NOT a clinician or caregiver (CONTEXT) |
| Half-life | The time the body takes to eliminate half of the amount of a Medicine, entered by the Medicine taker as an amount plus a unit, hours or days (CONTEXT; ADR-0001) |
| Dose | One intake of a Medicine (CONTEXT). Out of this slice; step 3 refers to a Medicine by its id |
| Remaining amount | The estimated mg of a Medicine still in the body at the Chosen moment (CONTEXT). Out of this slice; step 4 |
| Name key | The trimmed, lowercased form of a Medicine's name, used for the uniqueness check and the list order (ADR-0002). *Not in CONTEXT; suggested for a `glossary` follow-up* |
| Medicine identity | A Medicine's UUID v7 id. It never changes, so renames and Half-life changes keep the same Medicine (§4, choice 3) |
| Reference phone | The owner's own phone, on which spec §6's performance and timing measurements are taken (spec §6). *Not in CONTEXT; suggested for a `glossary` follow-up* |
| App sandbox | The app-private storage the OS gives each app, which other apps cannot read; here it is also excluded from OS backups (ADR-0003) |

## Assumptions ledger (easy depth)

Defaults chosen instead of asked, at interview depth easy. The owner accepted all sixteen on 2026-12-05.

1. **Target surface `[mobile-app]` only.** The owner's mobile-app constraint (brief §5), P-0001 and the ux-flows inventory fix it; no ADR.
2. **The UI architecture is inherited:** cross-platform Flutter with Material 3 and Riverpod (P-0001); no new ADR.
3. **A Medicine's identity is its UUID v7 id and an edit updates the row in place.** This is inherited from P-0003 and written into §4 as choice 3, without an ADR.
4. **The stored name is the trimmed name, with inner spaces kept as typed.** This answers ux-flows assumption 7 and is recorded in ADR-0002.
5. **The name limit of 100 counts user-perceived characters** (grapheme clusters), so one emoji counts as one (§8).
6. **The Half-life amount accepts `.` or `,` as the decimal separator** and must be finite and above 0, with no upper bound (§8).
7. **Field failures are collected, not fail-fast**, so both explanations can show together (§8).
8. **An unexpected save error** becomes `AsyncValue.error`, the form shows a generic "couldn't save" message, and the input is kept (§8).
9. **The list is a `StreamProvider` over a drift `watch` query** ordered by the name key (§8, flow 2).
10. **The UI is in English only, with no localisation framework in v1** (§8).
11. **No telemetry, analytics or crash-reporting SDK, and Medicine names are never logged** (§7, §8).
12. **Android device-to-device transfer is excluded too**, along with cloud backup, so the database never leaves the phone (part of ADR-0003).
13. **The Medicines table class lives in `lib/core/db/`**, as the architecture map says; `data-model` fixes the columns (§5).
14. **§7 needs no infrastructure change** beyond the manifest, the iOS channel and the database location.
15. **§6 seeds two flows** (register, open list). `sequences` covers the remaining ACs, including the edit flow.
16. **C4 Context (§3):** the Medicine taker uses the app, whose only neighbour is the Phone OS (storage, lock, backup service), with no servers. **C4 Container (§5):** inside the phone, the Mobile app (Flutter, Riverpod, go_router) reads and writes the Local database (SQLite via drift), which the OS keeps as an app-private file.

**Added by `sequences` (easy depth, written without a per-flow question; veto any of them by editing §6):**

17. **Flow 3, correct a Medicine:** tapping a Medicine loads it by id into SCR-02. An invalid field (AC-08b) or a name key held by another Medicine (AC-08) keeps the edit on the form and writes nothing. Otherwise the same row is updated by id (AC-07, AC-09, and AC-08's own-case rename). An unexpected store error shows a generic "could not save" message with the edit kept.
18. **Flow 4, leave without saving:** back or cancel discards the draft with no prompt and makes no save call. In add mode nothing is added; in edit mode the Medicine keeps its values (AC-10).
19. **Cross-cutting, the Medicines stay on the phone:** the OS backup and transfer service finds the database excluded, unless the iOS exclusion failed at launch, in which case SCR-01 warns the Medicine taker that the Medicines may be in their own iCloud backup. Anyone outside the phone finds no account, endpoint or network code to reach (US-05, AC-12, ADR-0003).
