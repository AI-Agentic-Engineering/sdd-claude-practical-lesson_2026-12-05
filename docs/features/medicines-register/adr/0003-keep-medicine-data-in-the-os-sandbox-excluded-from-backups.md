---
status: Accepted
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead", "Security Lead"]
updated_at: "2026-12-05"
feature_size: "S"
ticket: "roadmap step 2 — medicines-register"
---

# 0003 — Keep medicine data in the OS sandbox, excluded from OS backups, without app-level encryption

- **Status:** Accepted
- **Date:** 2026-12-05
- **Deciders:** MykhailoYarushevskyi (owner) with Claude during the `design` pass

## Context

This slice is the first to store health-sensitive personal data. Spec §6.1 classifies it as confidential and requires `design` to confirm where on the phone the Medicines are stored and that they are never transmitted. US-05 and AC-12 require that the Medicines stay on the phone only. The scaffold's database is a `drift_flutter` default file in `getApplicationDocumentsDirectory()`. The release `AndroidManifest.xml` does not set `allowBackup`. By default, Android Auto Backup and iCloud Backup would therefore copy the database file to the Medicine taker's cloud account. Data that has once been backed up cannot be taken back, and the database location is shared by every feature (sad.md §4, choice 4).

## Decision drivers

- US-05 and AC-12: the Medicines stay on the phone only, and the app never sends them anywhere.
- spec §3 non-goal: no sync, backup or export. spec §6.1 abuse case: "leak through … backup: hidden by design".
- spec §6 NFR **Durability**: 0 saved Medicines lost across app close, force-quit or phone restart. Losing the phone or reinstalling the app is not in scope.
- spec §6 NFR **App start to the list**: ≤ 2 s cold start.
- spec §6.1 accepts the abuse case where someone uses the unlocked phone; the phone's lock is the control.

## Considered options

1. **OS sandbox, excluded from OS backups, no app-level encryption.** The database stays in app-private storage. Every OS backup and device-to-device transfer path is switched off for it, and encryption at rest is left to the OS file encryption.
2. **As option 1, plus SQLCipher encryption of the database file.** The key is held in Android Keystore or iOS Keychain (through `sqlcipher_flutter_libs` and `flutter_secure_storage`).

(Leaving the OS backup defaults on, which is the scaffold's status quo, was not considered: spec §3's non-goal "accounts, sync, backup or export" and spec §6.1's abuse case "leak through … backup: hidden by design" already exclude it.)

## Decision outcome

**Chosen:** option 1. It keeps nothing off the phone without any key management. Option 2 protects against a rooted or forensically copied phone, but adds two native dependencies, a key that can be lost (a Keychain reset makes the data unrecoverable) and start-up cost against the ≤ 2 s target. It also does not help in the abuse case §6.1 actually names (an unlocked phone), because the app opens the database for whoever holds the phone.

Mechanics (implemented in this slice, before any Medicine is stored, so no existing file has to move):
- **Android:** set `android:allowBackup="false"` and add `android:dataExtractionRules` (Android 12+) that exclude every domain from both `cloud-backup` and `device-transfer`. Also add `android:fullBackupContent` with the same exclusion for Android 11 and below. Keep the release manifest free of the `INTERNET` permission (today only the debug and profile manifests have it).
- **iOS:** open the database from `getApplicationSupportDirectory()` (via `DriftNativeOptions.databaseDirectory`) instead of Documents, and mark that directory with `NSURLIsExcludedFromBackupKey` through a small platform channel. This covers the database and its `-wal`/`-shm` files. Do not set `UIFileSharingEnabled`, so the Files app cannot reach the directory.
- **Encryption at rest:** Android file-based encryption and iOS Data Protection (the default class protects files until the first unlock after a restart).
- **iOS failure policy** (added 2026-12-05 by the owner, from review R-1 in [`_review/review-2026-12-05.md`](../_review/review-2026-12-05.md)): the exclusion call never stops the app from starting. If the native call fails, or the channel is missing in a real build, the result is `failed`. The app still starts, and the Medicines list shows "Your Medicines may be included in iCloud backups." for the rest of that launch. The next launch tries again. Blocking the app was rejected because it would lock the Medicine taker out of their own register. Failing silently was rejected because sad.md §7 requires failures to surface in the app.

## Consequences

**Positive**
- Nothing leaves the phone: no app network code, no release `INTERNET` permission, no OS backup or transfer copy. US-05 and AC-12 hold by design. On Android this can be checked from the manifests (source manifest test, RC-7 and RC-8). On iOS the exclusion flag is checked on a device (RC-6). If the iOS exclusion call fails at launch, the failure policy above applies: the app warns on SCR-01, the user's own iCloud backup may hold a copy, and the app itself still sends nothing.
- There is no key management and there are no new native crypto dependencies, so cold start is unaffected.

**Negative**
- A new phone, a factory reset or a reinstall means re-entering the register. This is an accepted trade-off that the Durability NFR does not cover (recorded in sad.md §11).
- On a rooted or jailbroken phone, or with a forensic copy taken after the first unlock, the database file is readable. This is accepted debt (sad.md §11).
- iOS needs a few lines of native code (the platform channel) in the otherwise pure-Flutter app.

**Neutral**
- SQLCipher can be added later with a one-time migration from the plain file to an encrypted copy. The two options are not mutually exclusive.
- Changing the backup flags back is a manifest edit, but data backed up in the meantime cannot be recalled. That is why the exclusion ships with the first table.

## Links

- Spec: [[../spec.md]] US-04, US-05, AC-11, AC-12, §6.1
- SAD: [[../sad.md]] §4 (choice 4), §7, §8, §11
- Review: [[../_review/review-2026-12-05.md]] R-1 (iOS failure policy)
- Related ADR: project [P-0003](../../../adr/0003-persist-locally-in-sqlite-via-drift.md) (drift/SQLite)
