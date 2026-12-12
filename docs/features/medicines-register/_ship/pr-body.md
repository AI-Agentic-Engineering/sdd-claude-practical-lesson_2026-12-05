## Summary

Roadmap step 2, the Medicines register. The Medicine taker can add a Medicine with its name and Half-life, see all Medicines in a list sorted by name, and correct one in place. Names are unique regardless of letter case, and the data stays on the phone across restarts and is excluded from OS backups. See the [spec](docs/features/medicines-register/spec.md) and the [changelog](docs/features/medicines-register/_ship/changelog.md).

## Acceptance criteria

- AC-01: add a Medicine, see it confirmed and listed with its Half-life ✓
- AC-02: an empty, zero, negative or non-numeric Half-life is refused with an explanation, and the input is kept ✓
- AC-03: an empty or over-100-character name is refused with an explanation, and the input is kept ✓
- AC-04: a duplicate name in another letter case is refused ✓
- AC-05: the list is sorted by name regardless of case, and each Half-life shows in the unit it was entered in ✓
- AC-06: the empty list says so and offers to add the first Medicine ✓
- AC-07: editing the Half-life updates the one entry ✓
- AC-08: renaming onto another Medicine's name is refused, and changing the case of a Medicine's own name is allowed ✓
- AC-08b: an invalid edit is refused with the same explanation as on add, and the stored values stay ✓
- AC-09: an edit keeps the same Medicine (same id) and leaves no old entry or duplicate ✓
- AC-10: leaving the form saves nothing ✓
- AC-11: Medicines survive closing and reopening the app ✓
- AC-12: nothing leaves the phone. There is no account and no network permission, and backups are off on Android and excluded on iOS, with a warning if the exclusion fails ✓

## Design

- Spec: `docs/features/medicines-register/spec.md` (test plan inline)
- Architecture: `docs/features/medicines-register/sad.md`
- Decisions: `docs/features/medicines-register/adr/` (ADR-0001 to ADR-0004)
- Data model + migration: `docs/features/medicines-register/data-model.md` (drift schemaVersion 1 to 2, `drift_schemas/drift_schema_v2.json`)
- UX flows: `docs/features/medicines-register/ux-flows.md`
- Release checks: `docs/features/medicines-register/release-checks.md`
- API: none (offline app, no interface between participants)
- Reviews: `docs/features/medicines-register/_review/`. Five rounds; round 5 is `PASS`.

## Tasks (SDD-Task trailers)

| Task | Commit | Subject | AC |
|---|---|---|---|
| T1 | `7543203` | add HalfLife value object, HalfLifeUnit and sealed MedicineFailure | AC-02 |
| T2 | `7906645` | add MedicineName value object and Medicine entity | AC-03, AC-04 |
| T3 | `e43edba` | create medicines table (schemaVersion 1 -> 2) in Application Support | AC-11 |
| T4 | `69cfb4a` | exclude the database from Android and iOS backups | AC-12 |
| T5 | `d639863` | add MedicineRepository interface and SaveMedicine use case | AC-01–04, AC-07–09 |
| T6 | `f2475d9` | implement DriftMedicineRepository and its mapper | AC-04, AC-05, AC-09, AC-11 |
| T7 | `0bfe5a2` | wire the medicines Riverpod providers | AC-05, AC-08b |
| T8 | `9dbd817` | route with go_router and build SCR-01 Medicines list | AC-05, AC-06, AC-11 |
| T9 | `957599d` | build SCR-02 Medicine form (add and edit) and its routes | AC-01–04, AC-07, AC-08, AC-08b, AC-10 |
| T10 | `220847c` | add end-to-end flow tests and the release checklist | AC-01, AC-07, AC-09, AC-10 |
| T11 | `58cdac5` | format extreme Half-life amounts without a cap or exponent | AC-05, AC-07, AC-09 |
| T12 | `318eb90` | start the app when the iOS backup exclusion fails and warn on the list | AC-12 |
| T13 | `ebec384` | check the built release manifest before release | AC-12 |
| T14 | `ce94b5f` | record the iOS backup-exclusion fallback in spec, SAD and UX flows | AC-12 |
| T15 | `c6c0e9d` | fix the AC-12 drift in the SAD flow and the spec test plan | AC-12 |
| T16 | `a9df69b` | make the AC-12 diagram render and finish the backup-path wording | AC-12 |
| T17 | `98259f0` | pin the backup warning above the list and the empty state | AC-12 |

## Verification

- Unit, repository and widget tests: `flutter test` passed all 148 tests.
- Integration: in-memory and temp-file drift (SQLite) are part of the 148 tests. No Docker tier applies.
- Lint + vet: `flutter analyze` found no issues, and `dart format --set-exit-if-changed .` changed 0 files.
- Builds: `flutter build apk --debug` and `flutter build apk --release` both succeed.
- Ran the feature: the release APK, on a Pixel 7a emulator (Android) with its data cleared, driven through adb:
  - AC-06: the first launch shows "No Medicine registered yet" with "Add your first Medicine".
  - AC-02: saving "Ibuprofen" with Half-life "0" shows "The Half-life must be a positive number of hours or days.", and "Ibuprofen" and "0" stay in the fields.
  - AC-01: after the Half-life is changed to 2 hours, Save shows "Medicine saved" and the list shows "Ibuprofen · 2 hours".
  - AC-04: adding "ibuprofen " (with a trailing space) shows "A Medicine with that name already exists." and keeps the input.
  - AC-10: cancelling that form leaves the list unchanged.
  - AC-05: after "paracetamol" (2 h) and "Amiodarone" (58 days) are added, the list reads Amiodarone · 58 days, Ibuprofen · 2 hours, paracetamol · 2 hours.
  - AC-07: editing Ibuprofen to 4 hours shows "Ibuprofen · 4 hours" once.
  - AC-08: renaming paracetamol to "IBUPROFEN" is refused with the duplicate message and paracetamol is unchanged. Renaming Ibuprofen to "IBUPROFEN" is saved.
  - AC-09: renaming "IBUPROFEN" to "Ibuprofen Forte" gives one entry, "Ibuprofen Forte · 4 hours", with no old entry left.
  - AC-11: after `am force-stop` (the process is gone) and a relaunch, all three Medicines come back unchanged.
  - RC-4 (offline): in airplane mode, adding "Offline test" with Half-life "1,5" is saved and listed as 1.5 hours.
  - AC-12 / RC-8: in the release APK manifest, the only permission is the app's own `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. There is no `INTERNET` or `ACCESS_NETWORK_STATE`. `allowBackup=false`, and `fullBackupContent` and `dataExtractionRules` are both set.
  - AC-12 / RC-7: `bmgr backupnow` reports "Backup is not allowed" for the package.
- Not run here:
  - iOS. RC-6 (backup-exclusion xattr) needs a real iOS device.
  - The phone-restart half of RC-5.
  - The timing checks RC-1 to RC-3, which belong on the reference phone in profile mode.
  - These remain release-time checks in `release-checks.md`.

## Operational notes

- Migration: drift schemaVersion 1 to 2. `onUpgrade` (`from < 2`) creates the `medicines` table and its unique name-key index the first time the updated app opens the database. Rollback: drift has no down-migration, so to downgrade, clear the app's data or reinstall. Registered Medicines are lost.
- Feature flag / config: none. New dependencies: `go_router` 17.5.0 (pinned), `path_provider`, `sqlite3` and `characters`.
- Known follow-up: spec §8 Q-1. `HalfLife.elapsed` breaks down at extreme values. It is unused here, and step 4 decides how to handle it.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
