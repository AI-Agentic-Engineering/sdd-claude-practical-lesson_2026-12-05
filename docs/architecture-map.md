---
status: current
mode: greenfield-bootstrap # current (brownfield scan) | greenfield-bootstrap (target foundation)
updated_at: "2026-12-05"
reflects_commit: "165f2ac"
# machine-readable keys — the DECIDED toolchain (greenfield); "" = not decided.
language: "dart 3.11 / flutter 3.41"
build_cmd: "flutter build apk --debug"
test_cmd: "flutter test"
lint_cmd: "flutter analyze"
migration_tool: "drift (schemaVersion + MigrationStrategy)"
frontend: "flutter (material 3) + flutter_riverpod"
---

# Architecture map — sdd-claude-practical-lesson (medicine-level-tracker)

> **Greenfield foundation.** No source exists yet: this map is the **target baseline** fixed by
> `survey` on 2026-12-05 and materialized by `/sdd:scaffold`. After scaffold it describes the real
> skeleton; re-run `survey` when the repo drifts past `reflects_commit`.

## Stack

- Language / runtime: Dart 3.11 / Flutter 3.41 (installed locally; versions pinned in `pubspec.yaml` at scaffold). Targets: **Android + iOS**. → [ADR-0001](./adr/0001-build-a-flutter-app-with-riverpod.md)
- Frameworks: `flutter_riverpod` (state + dependency injection), Material 3 widgets, `drift` on SQLite (`drift_flutter`) for local persistence, `uuid` (v7 IDs). → [ADR-0003](./adr/0003-persist-locally-in-sqlite-via-drift.md)
- Build / test / lint: `flutter build apk --debug` (smoke build), `flutter test`, `flutter analyze` with `flutter_lints`, `dart format --set-exit-if-changed .`. Code generation runs with `dart run build_runner build --delete-conflicting-outputs` (drift).
- CI: none in v1 (owner decision). The checks run locally.

## C4 — system as it is

Target baseline: one app on the phone, no backend, no network.

```mermaid
C4Container
    title Target containers — medicine-level-tracker
    Person(taker, "Medicine taker", "The single person tracking their own medicines and doses")
    Container(app, "Mobile app", "Flutter + Riverpod", "Registers medicines, logs doses, estimates the remaining amount")
    ContainerDb(db, "Local database", "SQLite via drift", "Medicines and doses, on the phone only")
    Rel(taker, app, "Uses on their phone")
    Rel(app, db, "Reads and writes through repositories")
```

## Module inventory

Target layout (feature-first, layered). → [ADR-0002](./adr/0002-organise-code-feature-first-with-layers.md)

| Module | Path | Layers | Wired at | Responsibility |
|---|---|---|---|---|
| app shell | `lib/main.dart`, `lib/app.dart` | presentation | `lib/main.dart` (`ProviderScope`) | Entry point, theme, routing |
| core | `lib/core/` | db, time, ids, widgets | `lib/core/db/app_database.dart` | Shared database, UTC clock, UUID v7 generator, shared UI parts |
| medicines | `lib/features/medicines/` | domain / data / presentation | providers in `presentation/` | Medicine register (name, half-life) |
| doses | `lib/features/doses/` | domain / data / presentation | providers in `presentation/` | Dose log (amount mg, taken-at) |
| estimate | `lib/features/estimate/` | domain / presentation | providers in `presentation/` | Remaining amount at a Chosen moment (pure half-life maths) |

Exact files are created by `scaffold` and by feature implementation. Only the shell and `core/db` exist after scaffold.

## Conventions (cited — the rules a new feature must match)

Paths are targets until scaffold creates them; `scaffold` writes the canonical examples.

- **Layering:** `domain/` is pure Dart: entities, value objects, repository interfaces and calculations, with no Flutter or drift imports. `data/` implements the repositories with drift. `presentation/` holds widgets and Riverpod providers or notifiers. Dependencies only point inward (presentation → domain ← data). — `lib/features/<f>/`
- **Module wiring / registration:** a repository is exposed through a Riverpod `Provider` and overridden in tests with `ProviderScope(overrides: …)`. The database provider lives in `lib/core/db/`.
- **Error handling:** domain validation returns a typed result (a `sealed` failure class with a human-readable message) and never throws for user-input errors. The UI shows the message inline. Unexpected exceptions propagate to `AsyncValue.error`.
- **IDs:** UUID v7 strings generated in Dart before the insert (`lib/core/ids/`). → ADR-0003
- **Time:** every instant is stored as UTC and converted to the phone's local time zone only for display and input. The domain gets "now" from an injectable `Clock` provider, so tests can control it. → ADR-0003
- **Persistence / DB access:** only the `data/` repositories touch drift. Domain code never sees drift types; mappers convert rows to entities.
- **Migrations:** drift `schemaVersion` in `lib/core/db/app_database.dart` + `MigrationStrategy.onUpgrade` steps. Each schema change bumps the version and adds a step. Schema snapshots go in `drift_schemas/` and migration tests in `test/core/db/`.
- **Tests:** unit tests for domain maths and validation (`test/features/<f>/domain/`); repository tests against an in-memory drift database (`NativeDatabase.memory()`); widget tests for screens with provider overrides. The layout mirrors `lib/`.
- **Inter-module communication:** direct calls through domain interfaces and Riverpod providers. `estimate` reads the `medicines` and `doses` repositories; there are no events.
- **UI / styling:** Material 3 with one `ThemeData` in `lib/app.dart`. Shared widgets go in `lib/core/widgets/`.
- **Lints / format:** `flutter_lints` via `analysis_options.yaml`. `flutter analyze` and `dart format --set-exit-if-changed .` must both be clean.

## Datastores

| Store | Engine | Accessed via | Notes |
|---|---|---|---|
| Local database | SQLite (drift, `drift_flutter`) | `data/` repositories per feature | On-phone only, never transmitted (spec §6.1). Tables are decided by `data-model`. |

## Frontend / UI foundation

- **Component library / design system:** Material 3 (Flutter SDK); there is no in-repo kit yet. `/sdd:design-system` can formalise it. — `lib/app.dart` (target)
- **Design tokens:** `ThemeData` / `ColorScheme.fromSeed` in `lib/app.dart` (target).
- **Styling approach:** Flutter widgets plus the theme, with no external styling library.
- **Shared primitives:** `lib/core/widgets/` (empty at scaffold).
- **State / data-fetching:** `flutter_riverpod`; drift streams exposed as `StreamProvider`s.
- **Closest UI precedent:** none yet. The first feature screen becomes the precedent.

## Where things live / closest precedents

- A new domain capability → `lib/features/<feature>/{domain,data,presentation}/`, with tests mirrored under `test/features/<feature>/`.
- A new table → drift table class in `lib/core/db/`, a `schemaVersion` bump and a migration step, plus a migration test.
- A new screen / UI component → `lib/features/<feature>/presentation/`, composed from Material 3 and `lib/core/widgets/`.

## Constraints & known tech-debt

- Offline only, no network permission needed, data never leaves the phone (spec §6.1, idea brief §5).
- Single user, no accounts (idea brief §3).
- Doses are stored as UTC instants; the half-life maths uses elapsed real time (ADR-0003).
- No CI in v1: regressions are caught only by running the local checks (owner decision 2026-12-05).
- Code generation (drift) is required, so `build_runner` must be re-run after any table change.

## Reconciliation with the authored architecture doc

There is no authored architecture doc; this map is the current reference.
