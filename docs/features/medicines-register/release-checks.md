---
status: Draft
owner: "MykhailoYarushevskyi"
updated_at: "2026-12-05"
feature_size: "S"
---

# Release checks — medicines-register

> **Spec:** [spec.md](./spec.md) §6, §6.1 · **SAD:** [sad.md](./sad.md) §10 (QG-2b, QG-3), §11 · **ADR:** [ADR-0003](./adr/0003-keep-medicine-data-in-the-os-sandbox-excluded-from-backups.md)

The automated suite (`flutter test`) covers every acceptance criterion and the validation-correctness NFR. The checks below cannot run in `flutter test`. Do them by hand before each release of this slice, on the **reference phone** (the owner's own phone), and record the results in the table at the end.

## Setup

- Build in **profile mode**: `flutter run --profile` (Android) or a profile build from Xcode (iOS).
- For the timing checks, register **50 Medicines** first. Any names work, for example "Medicine 01" to "Medicine 50", each with a Half-life of 2 hours.

## Checks

| # | Check | Spec / SAD source | How | Pass when |
|---|---|---|---|---|
| RC-1 | Time to show the list | spec §6 "Time to show the list"; SAD QG-3 | With 50 Medicines, open the Medicines list 10 times in one session (go to the form and back). Use Flutter DevTools' performance view to measure from navigation to the fully rendered list | every run ≤ 200 ms |
| RC-2 | App start to the list | spec §6 "App start to the list"; SAD QG-3 | With 50 Medicines, force-quit the app and cold-start it 5 times. Time from tapping the icon to the rendered list | every start ≤ 2 s |
| RC-3 | Time to register a Medicine | spec §6 "Time to register a Medicine"; spec §7 | Time 5 registrations, from tapping add to the "Medicine saved" confirmation | median ≤ 30 s |
| RC-4 | Offline operation | spec §6 "Offline operation"; SAD QG-2b | Turn on airplane mode. Add a Medicine, view the list, edit a Medicine | all three work with no error |
| RC-5 | Durability across force-quit and restart | spec §6 "Durability"; AC-11 | Note the list, force-quit the app, reopen it. Then restart the phone and reopen it | the list is identical both times (0 Medicines lost) |
| RC-6 | iOS backup exclusion | ADR-0003; SAD §11 risk 2; spec §6.1 | On an iOS device, run the app once, then in Xcode → Devices and Simulators → download the app container and check `Library/Application Support` with `xattr -l` (look for `com.apple.metadata:com_apple_backup_excludeItem`), or open Settings → [your name] → iCloud → Manage Storage → Backups and confirm the app's backup data does not contain the database | the database directory is excluded from backup |
| RC-7 | Android backup off (smoke) | ADR-0003; AC-12 | Install the **release** build (`flutter build apk --release`, then `adb install build/app/outputs/flutter-apk/app-release.apk`) and run `adb shell bmgr backupnow <package>`. Do not use a debug build: its merged manifest differs from the one that ships | the app is reported as not eligible / nothing is backed up |
| RC-8 | Shipped release manifest | ADR-0003; AC-12; sad.md §8 "Privacy and transmission"; review R-2 | Run `flutter build apk --release`, then `aapt2 dump permissions build/app/outputs/flutter-apk/app-release.apk` and `aapt2 dump xmltree --file AndroidManifest.xml build/app/outputs/flutter-apk/app-release.apk \| grep -E 'allowBackup\|dataExtractionRules\|fullBackupContent'` (`aapt2` is in `$ANDROID_HOME/build-tools/<version>/`) | no `android.permission.INTERNET` or `ACCESS_NETWORK_STATE`; `allowBackup=false`; `dataExtractionRules` and `fullBackupContent` both set |

`test/core/platform/android_manifest_test.dart` guards the **source** manifest (`android/app/src/main/AndroidManifest.xml`) on every `flutter test`. It cannot see permissions that a plugin adds when the manifests are merged at build time, so RC-8 checks the manifest inside the built release APK. RC-7 is a device smoke check on that same release build.

## Results

| Release | Date | RC-1 | RC-2 | RC-3 | RC-4 | RC-5 | RC-6 | RC-7 | RC-8 | Checked by |
|---|---|---|---|---|---|---|---|---|---|---|
| | | | | | | | | | | |
