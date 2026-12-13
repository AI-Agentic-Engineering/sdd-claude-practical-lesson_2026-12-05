## Summary

Roadmap step 3, the Dose log. The Medicine taker can log each Dose they take (Medicine, mg, and a time that has already passed), see each Medicine's Dose history newest first, correct or delete a Dose, and delete a Medicine with its Doses after a warning that names how many go with it. Doses stay on the phone and survive a force-quit. See the [spec](docs/features/dose-log/spec.md) and the [changelog](docs/features/dose-log/_ship/changelog.md).

## Acceptance criteria

- AC-01: log two Doses of a Medicine; each is confirmed and both are in its Dose history ✓
- AC-02: the time defaults to the minute the form was opened, any earlier minute can be picked, and clock changes follow the phone's rules ✓
- AC-02b: two Doses in the same minute are both kept, the one logged last listed first ✓
- AC-03: no Medicine, or an amount that is empty, zero, negative or not a number, is refused with an explanation, and the input is kept. "0,5" and 2500 are accepted ✓
- AC-04: a future time is refused with an explanation, and the input is kept ✓
- AC-05: with no Medicine, the app sends the Medicine taker to add one and returns to the Dose form with it chosen ✓
- AC-06: a Medicine's history shows only its Doses, newest first, amounts without trailing zeros, in local time ✓
- AC-06b: after a time-zone change, a Dose keeps its real moment and shows in the phone's current zone ✓
- AC-07: an empty history says so and offers to log the first Dose with the Medicine chosen ✓
- AC-08: Doses follow a renamed Medicine, or one with a new Half-life ✓
- AC-09: a corrected Dose shows once, in its place by time ✓
- AC-10: an invalid correction is refused with the same explanation, and the Dose is unchanged ✓
- AC-11: a Dose is deleted only after confirmation; cancelling keeps it ✓
- AC-12: deleting a Medicine warns how many Doses go with it, and nothing changes on cancel ✓
- AC-13: a deleted Medicine's Doses do not come back under a new Medicine with the same name; other Medicines' Doses are unchanged ✓
- AC-14: Doses survive closing the app or a restart, exactly as last saved ✓
- AC-15: there is no account and no network path; the Doses never leave the phone ✓
- AC-16: leaving a Dose form asks nothing and saves nothing ✓

## Design

- Spec: `docs/features/dose-log/spec.md`
- Architecture: `docs/features/dose-log/sad.md`
- Decisions: `docs/features/dose-log/adr/` (ADR-0001 FK cascade, ADR-0002 `doses` owns Medicine deletion, ADR-0003 history opens from the Medicines list)
- Data model + migration: `docs/features/dose-log/data-model.md` (drift schemaVersion 2 to 3, `drift_schemas/drift_schema_v3.json`)
- UX flows: `docs/features/dose-log/ux-flows.md`
- Release checks: `docs/features/dose-log/release-checks.md` (DL-1 to DL-5)
- API: none (offline app)
- Reviews: `docs/features/dose-log/_review/`. Five rounds; round 5 (`review-2026-12-13-r5.md`) is `PASS`.

## Tasks (SDD-Task trailers)

| Task | Commit | Subject | AC |
|---|---|---|---|
| T1 | `4b42740` | share the decimal parser and formatter in core/text | AC-03, AC-06 |
| T2 | `d6f85a8` | add the local-minute helper with the clock-change rules | AC-02, AC-06b |
| T3 | `dcc9325` | add the Dose entity, DoseAmount and the sealed DoseFailure | AC-03, AC-04 |
| T4 | `55ef95c` | create the doses table (schemaVersion 2 → 3) | AC-12, AC-13, AC-14 |
| T5 | `4aa55a9` | add the DoseRepository interface and the SaveDose use case | AC-01–04, AC-02b, AC-09, AC-10 |
| T6 | `d85408c` | add MedicineRepository.delete and DeleteMedicineWithDoses | AC-12, AC-13 |
| T7 | `f3b9bb5` | implement DriftDoseRepository and its mapper | AC-01, AC-02b, AC-06, AC-08, AC-09, AC-11, AC-13, AC-14 |
| T8 | `ec1b1a9` | wire the doses Riverpod providers | AC-01, AC-06, AC-09, AC-11, AC-12 |
| T9 | `b881c34` | build SCR-03 Dose history and open it from the Medicines list | AC-06, AC-06b, AC-07, AC-08, AC-14 |
| T10 | `06811a1` | build SCR-04 Dose form in log mode with Log a Dose actions | AC-01–05, AC-02b, AC-16 |
| T11 | `c7c95c5` | add the SCR-04 no-Medicine state and return with the new Medicine chosen | AC-05 |
| T12 | `6597334` | add SCR-04 correct mode with Delete Dose and its SCR-05 confirmation | AC-09–11, AC-16 |
| T13 | `8724953` | add Delete Medicine with its SCR-06 warning to the Dose history | AC-12, AC-13 |
| T14 | `23f16cd` | add end-to-end dose flows and the no-network-package guard | AC-01, AC-05, AC-07, AC-08, AC-11–13, AC-15, AC-16 |
| T15 | `c4a0788` | record the dose-log changes and write its release checks | AC-14, AC-15 |
| T16 | `5821472` | move the Dose display formatters to dose_format.dart | — (refactor) |
| T17 | `0aacd0d` | share one EmptyStateMessage across SCR-01, SCR-03 and SCR-04 | AC-05, AC-07 |
| T18 | `8f219e5` | show a message when Delete Medicine fails instead of failing silently | AC-12 |
| T19 | `407b392` | say "Couldn't load your Medicines." on the Dose form instead of an empty picker | AC-03, AC-05 |
| T20 | `7376072` | clear the Dose form's failure messages on each new save or delete | AC-11 |
| T21 | `df1e976` | pin AC-02b end to end with real UUID v7 ids | AC-02b |
| T22 | `6433af2` | pin the AC-06b Kyiv-to-Warsaw outcome with a literal time | AC-06b |
| T23 | `9df3eeb` | cover the AC-08 Half-life change in the end-to-end flow | AC-08 |
| T24 | `95027ae` | cover a failed Doses count in Delete Medicine | AC-12 |
| T25 | `2289a59` | disable Delete Medicine while its count or delete runs | AC-12 |
| T26 | `43de0c7` | keep Correct mode working when the Medicines cannot be loaded | AC-09, AC-11 |
| T27 | `dcd2057` | show "Medicine unavailable" in Correct mode when the name cannot be loaded | AC-09 |
| T28 | `6022f16` | keep the Correct-mode Medicine field blank while the Medicines load | AC-09 |

## Verification

- Unit, repository and widget tests: `flutter test` gave 322 passed and 1 skipped. The skipped test is pinned to Warsaw time. `TZ=Europe/Warsaw flutter test test/features/doses/presentation/` passed all 67 tests, with none skipped. `TZ=Europe/Kyiv flutter test test/core/time/` passed all 10 tests, including both DST cases (release check DL-5).
- Integration: in-memory drift (SQLite), including the restart test, is part of the suite. No Docker tier applies.
- Lint + vet: `flutter analyze` found no issues, and `dart format --set-exit-if-changed .` changed 0 of 76 files.
- Builds: `flutter build apk --debug` and `flutter build apk --release` both succeed.
- Ran the feature: the release APK on an Android 14 emulator (`sdk_gphone64_arm64`, Europe/Kyiv), with its data cleared and the app driven through adb:
  - AC-05: on an empty app, "Log a Dose" shows "Register a Medicine first to log a Dose." with "Add a Medicine". After "Ibuprofen" (2 h) is saved, the Dose form comes back with "Ibuprofen" chosen.
  - AC-02: the form's time defaulted to 6:42 PM, the minute it was opened, and the Dose was logged at 6:42 PM. Picking 8:04 AM logged the next Dose at 8:04 AM.
  - AC-03: an empty amount, "0", "abc" and "-5" are each refused with "The amount must be a positive number of mg.", and what was typed stays in the field.
  - AC-04: at 18:45, picking 8:04 PM is refused with "A Dose can only be logged for a time that has already passed.", and 250 and 8:04 PM stay in the form.
  - AC-01 / AC-06: each save shows "Dose saved", and the history lists the Doses newest first (6:42 PM above 8:04 AM).
  - AC-09: correcting 200 mg to "0,5" shows one Dose, "0.5 mg · 6:42 PM", with no second entry.
  - AC-10 / AC-16: correcting 250 mg to "-5" is refused. Back asks nothing, and the Dose is still 250 mg at 8:04 AM.
  - AC-11: "Delete this Dose?" then Cancel keeps both Doses. Delete removes the 6:42 PM Dose and shows "Dose deleted".
  - AC-08: renaming Ibuprofen to "Ibuprofen Forte" and changing its Half-life from 2 to 3 hours keeps the same two Doses (150 mg at 6:46 PM, 250 mg at 8:04 AM).
  - AC-14: after `am force-stop` (the process is gone) and a relaunch, both Medicines and every Dose come back as last saved, and the deleted Dose does not.
  - AC-12: "Delete Medicine" warns "Delete Ibuprofen Forte? Its 2 Doses will also be deleted." Cancel changes nothing, and Delete removes the Medicine from the list.
  - AC-13 / AC-07: registering "Ibuprofen Forte" again opens an empty history: "No Dose logged yet for Ibuprofen Forte", with "Log the first Dose". That button opens the form with "Ibuprofen Forte" chosen. Paracetamol's 500 mg Dose is unchanged.
  - AC-06b: after the emulator's time zone is switched to Europe/Warsaw, Paracetamol's 6:47 PM Kyiv Dose shows at 5:47 PM, once.
  - AC-15 / DL-3: in the release manifest, the only permission is the app's own `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. There is no `INTERNET`. `allowBackup=false`, and `fullBackupContent` and `dataExtractionRules` are both set. With Wi-Fi and mobile data off, a 250 mg Paracetamol Dose is logged and listed.
- Not run here:
  - AC-02b: two Doses in the same minute. Covered end to end with real UUID v7 ids (T21).
  - The DST edge cases of AC-02. Covered by the Kyiv-pinned tests.
  - iOS.
  - The phone-restart half of DL-4.
  - The timing checks DL-1 and DL-2, which belong on the reference phone in profile mode.
  - These remain release-time checks in `release-checks.md`.

## Operational notes

- Migration: drift schemaVersion 2 to 3. `onUpgrade` (`from < 3`) creates the `doses` table (FK → `medicines` ON DELETE CASCADE) and its `doses_medicine_id_taken_at_id` index the first time the updated app opens the database. Existing Medicines are kept. Rollback: drift has no down-migration, so to downgrade, clear the app's data or reinstall. Medicines and Doses are lost.
- Feature flag / config: none. No new dependencies or permissions.
- Handover to step 4: the Estimate view spec must carry ACs showing that Remaining amounts follow corrected, deleted and Medicine-deleted Doses.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
