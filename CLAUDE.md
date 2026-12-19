# CLAUDE.md — medicine-level-tracker

Single-user, offline Flutter app (Android + iOS) that estimates how much of each medicine
remains in the body at a chosen moment. The foundation lives in
[`docs/architecture-map.md`](docs/architecture-map.md) and ADRs
[0001](docs/adr/0001-build-a-flutter-app-with-riverpod.md) (Flutter + Riverpod),
[0002](docs/adr/0002-organise-code-feature-first-with-layers.md) (feature-first, layered),
[0003](docs/adr/0003-persist-locally-in-sqlite-via-drift.md) (drift/SQLite, UUID v7, UTC),
[0004](docs/adr/0004-localize-the-ui-with-gen-l10n-and-arb-files.md) (English + Ukrainian UI via gen-l10n).
Domain terms: [`CONTEXT.md`](CONTEXT.md). Plan: [`docs/roadmap.md`](docs/roadmap.md).

## Local checks (no CI — run all of them before committing)

```sh
flutter analyze                          # flutter_lints, must be clean
dart format --set-exit-if-changed .      # must report 0 changed
flutter test                             # unit + repository + widget tests
flutter build apk --debug                # smoke build
dart run build_runner build --delete-conflicting-outputs   # after any drift table change
flutter gen-l10n                         # after any ARB change (pub get / build also run it)
```

## Layout and layering

- `lib/main.dart` — `ProviderScope` entry point. `lib/app.dart` — the one Material 3 `ThemeData` and home.
- `lib/l10n/` — `app_en.arb` (template) + `app_uk.arb`, the generated `app_localizations*.dart`
  (committed), and `l10n.dart` (`context.l10n`, `l10n.decimal(...)`, `pluralCount`).
- `lib/core/` — `db/` (AppDatabase), `time/` (Clock, local-minute ↔ UTC helper, `formatLocalDateTime` for display), `ids/` (IdGenerator),
  `text/` (shared decimal parse/format), `routing/` (`AppPaths`: every screen path), `widgets/` (shared UI).
  Features navigate to each other's screens by `AppPaths` only, never by importing another feature's widgets.
- `lib/features/<feature>/{domain,data,presentation}/` — `medicines`, `doses`, `estimate` (no `data/`).
- **Dependencies point inward:** presentation → domain ← data. `domain/` is pure Dart — no Flutter,
  no drift imports. Only `data/` repositories touch drift; mappers turn rows into entities.
- Validation returns a typed result (a `sealed` failure with a human-readable message) — never
  throws for user-input errors. Unexpected exceptions surface as `AsyncValue.error`.
- **No user-visible text in widgets:** every string is an ARB entry in *both* `app_en.arb` and
  `app_uk.arb` (Ukrainian plurals: `one/few/many/other`). Screens show failures through
  `presentation/*_failure_text.dart`, not the domain's English `message`. Numbers go through
  `l10n.decimal(...)` (decimal comma in Ukrainian).
- Features talk through domain interfaces and Riverpod providers; no events.

## Riverpod wiring

- Each repository is exposed through a `Provider` in its feature's `presentation/`; tests override
  it with `ProviderScope(overrides: …)` / `ProviderContainer(overrides: …)`.
- `appDatabaseProvider` (`lib/core/db/app_database.dart`), `clockProvider`
  (`lib/core/time/clock.dart`) and `idGeneratorProvider` (`lib/core/ids/id_generator.dart`) are
  the shared seams. Drift streams are exposed as `StreamProvider`s.
- The estimate's two record streams, `medicinesProvider` and `allDosesProvider`, set
  `retry: (_, _) => null`: Riverpod's automatic retry would show a storage failure as "loading".
- Riverpod pauses what a covered screen watches. A screen that must be current on its first frame
  back (`EstimateScreen`) also calls `ref.listenManual(provider, (_, _) {})` in `initState`.

## IDs and time

- IDs are UUID v7 strings from `IdGenerator.next()`, generated in Dart before the insert.
- Every instant is stored as **UTC**; convert to local time only at the UI boundary (display, input).
- Domain code never calls `DateTime.now()` — it reads `clockProvider`; tests use `FixedClock`.

## drift migrations

A schema change is always these steps, together:
1. Add/alter the table class (tables are registered in `@DriftDatabase` in `lib/core/db/app_database.dart`).
2. Bump `schemaVersion` and add an `onUpgrade` step for `from < new`.
3. `dart run build_runner build --delete-conflicting-outputs` (generated `*.g.dart` files are committed).
4. `dart run drift_dev schema dump lib/core/db/app_database.dart drift_schemas/` → `drift_schema_vN.json`.
5. Add a migration test under `test/core/db/`.

`drift` and `drift_dev` are pinned to the same version (2.34.0) — bump them together (see `pubspec.yaml`).

## Tests

`test/` mirrors `lib/`. Domain maths and validation → unit tests (`test/features/<f>/domain/`);
repositories → in-memory drift (`AppDatabase(NativeDatabase.memory())`); screens → widget tests
with provider overrides. `test/app_boots_test.dart` is the skeleton smoke test.
