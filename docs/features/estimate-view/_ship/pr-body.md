## Summary

Roadmap step 4, the Estimate view, which is the last step. From the Medicines list, the Medicine taker opens an estimate that shows, for every Medicine, an estimated Remaining amount in mg. It opens at now and can show any past or future moment. Each row shows its Half-life and the Doses counted and leads to the Dose history. An approximation notice that cannot be dismissed is always on screen. Everything is calculated on the phone. See the [spec](docs/features/estimate-view/spec.md) and the [changelog](docs/features/estimate-view/_ship/changelog.md).

## Acceptance criteria

- AC-01: the estimate opens at now with one row per Medicine, in the list's order, with the decayed amount (100 mg, 4 h Half-life, 8 h later → 25 mg) ✓
- AC-02: repeated Doses add up ✓
- AC-02b: amounts follow real elapsed time across a time-zone change ✓
- AC-03: amounts follow the rounding and limit rules ("0.37 mg", "less than 0.01 mg", "0 mg" with no Dose counted) ✓
- AC-04: "now" follows the clock and is current on the first frame after the background or another screen ✓
- AC-05: the estimate is offered only once a Medicine exists. With none left, the view offers "Add a Medicine" ✓
- AC-05b: with no Dose logged at all, the view offers "Log the first Dose", whatever the moment ✓
- AC-06: a read failure shows "Couldn't load your records." and Try again, with no amounts ✓
- AC-07: any date and optional time can be picked, and one tap goes back to now ✓
- AC-08: only Doses at or before the moment count ✓
- AC-09: a future moment lets logged Doses decay, assumes no new ones, and says so ✓
- AC-10: each value shows its Half-life and Doses counted and opens the Dose history ✓
- AC-11: every Half-life the register accepts gives a finite amount ✓
- AC-12: amounts follow corrected and deleted Doses ✓
- AC-13: amounts follow a renamed Medicine or a changed Half-life ✓
- AC-14: a deleted Medicine and its Doses are gone from the estimate ✓
- AC-15: the approximation notice is always visible, also at enlarged text sizes ✓
- AC-16: there is no account and no network path, and nothing leaves the phone ✓

## Design

- Spec: `docs/features/estimate-view/spec.md` (test plan inline)
- Architecture: `docs/features/estimate-view/sad.md`
- Decisions: `docs/features/estimate-view/adr/` (ADR-0001 one stream of all Doses and the estimate in memory, ADR-0002 double-precision hours, bounded only for display)
- Data model: `docs/features/estimate-view/data-model.md`. No schema change, no migration.
- Flows and screens: `docs/features/estimate-view/ux-flows.md`, `docs/features/estimate-view/screens.md`
- API: none (offline app, no contract)

## Tasks (SDD-Task trailers)

- `db4de28` T1 feat: replace HalfLife.elapsed with a double-precision hours getter
- `21a37a3` T2 refactor: move the local date-and-time formatter to lib/core/time/
- `448aaf5` T3 feat: add DoseRepository.watchAll, one watched stream of every Dose
- `f91e472` T4 feat: calculate the Remaining amount of every Medicine in pure Dart
- `1f57160` T5 feat: format a Remaining amount with the rounding and limit rules
- `1aeaec4` T6 feat: wire the records, the clock and the Chosen moment into one estimate
- `fa1cde9` T7 feat: build the estimate view with its loading, default and error states
- `ec85399` T8 feat: keep the estimate current while another screen covers it
- `0504857` T9 feat: pick the Chosen moment and go back to now
- `bbbe212` T10 feat: add the no-Medicine and no-Dose states with their shortcuts
- `20b1e3b` T11 feat: add the two-pane wide layout
- `70b0555` T12 feat: offer the estimate on the Medicines list
- `c4d36b8` T13 test: add end-to-end tests of the estimate flows
- `f86d414` T14 test: add a profile-mode entry point seeded with 20 Medicines and 10,000 Doses
- `78c55c5` T15 docs: add the release checks and update the docs the slice changes
- `dd126b6` T16 fix: keep the future statement, the notice and the rows in view at enlarged text sizes
- `167cbe3` T17 test: make the AC-14 first-frame test able to fail
- `a66ad64` T18 fix: let the Medicines list try again after a failed read
- `4abc820` T19 docs: make release check EV-3 possible to carry out
- `dd03cda` T20 fix: put the notice's safety clause first at enlarged text sizes
- `0df9db9` T21 test: drag the notice from its visible part and test text scale 3.2
- `ed2e0e4` T22 docs: describe the SCR-01 Try again and LoadFailureMessage in sad.md
- `c40dd38` T23 docs: give LoadFailureMessage's per-screen messages in sad.md

Review: four rounds, the last one PASS with no findings (`docs/features/estimate-view/_review/review-2026-12-18-r4.md`).

## Verification

Run on 2026-12-18 at `c4bb692`:

- Unit, repository and widget tests: `flutter test`, 475 passed and 1 skipped (a `dose-log` case that runs only in Warsaw time). `TZ=Europe/Kyiv flutter test test/features/estimate/ test/core/time/`: 144 passed, 0 skipped (release check EV-5).
- Integration: the e2e-through-UI and first-frame tests run on a real in-memory drift database, inside `flutter test`. There is no CI.
- Lint and format: `flutter analyze` found no issues. `dart format --set-exit-if-changed .` changed 0 files.
- Build: `flutter build apk --debug` succeeded.
- Ran the feature: the debug APK on an Android emulator (Pixel 7a), over an existing install with 4 Medicines and no Doses:
  - AC-05: the Medicines list shows the Remaining amounts action, and it opens the estimate.
  - AC-01, AC-05b: the estimate opened at "Now · Dec 18, 2026 · 9:06 PM" with one row per Medicine (0 mg, 0 Doses counted), "Log the first Dose" and the notice.
  - AC-04: logged 100 mg of Ibuprofen Forte (4 h Half-life) at 9:07 PM through that prompt. Back on the estimate: 100 mg, 1 Dose counted, and the prompt was gone.
  - AC-09, AC-03: a picked moment of Dec 19 · 5:07 PM (20 h later) showed 3.13 mg (100 × ½⁵ = 3.125) and "No future Doses are assumed".
  - AC-08: a picked moment of Dec 18 · 8:07 PM, before the Dose, showed 0 mg and 0 Doses counted. The first-Dose prompt stayed hidden.
  - AC-07, AC-04: Back to now showed "Now · 9:08 PM" with 99.71 mg (100 × ½^(1/240)).
  - AC-12: deleted the Dose from the Dose history. The reopened estimate showed 0 mg, 0 Doses counted and the first-Dose prompt again.
- Not verified here, because they need the reference phone (`docs/features/estimate-view/release-checks.md`): EV-1 and EV-2 (the 200 ms target, not yet measured), EV-3 (airplane mode), EV-4 (10 minutes in the background) and EV-6 (a time-zone change in the phone's settings).

## Operational notes

- Migration: none. `schemaVersion` stays at 3. Rollback: revert the merge and reinstall the previous build. Records are kept.
- Feature flag / config: none. No new dependencies or permissions. `tool/estimate_perf_main.dart` is a profile-only entry point for EV-1 and EV-2, with its own database.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
