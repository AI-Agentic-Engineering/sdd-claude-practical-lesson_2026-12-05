---
id: T4
title: "Exclude the database from Android and iOS backups and guard it with a manifest test"
layer: "infra"
deps: ["T3"]
blocks: ["T10"]
acs: ["AC-12"]
files_hint: ["android/app/src/main/AndroidManifest.xml", "android/app/src/main/res/xml/", "ios/Runner/AppDelegate.swift", "lib/core/db/backup_exclusion.dart", "lib/main.dart", "test/core/platform/android_manifest_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-05; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T4 — Exclude the database from Android and iOS backups

## Place in the sequence

- **Blocked by:** T3 — DB opened from Application Support · **Blocks:** T10 — end-to-end flow tests · **Wave:** 3 (runs in parallel with T5).
- **Lane:** own lane (platform files only).

## Why (user story)

> **As a** Medicine taker
> **I want** my Medicines to stay on my phone only
> **So that** nobody else learns which medicines I take
>
> — `spec.md §4, US-05, verbatim` · full text: [spec.md](../spec.md)

This task closes the only runtime path by which the database could leave the phone: OS backup and device transfer.

## Inlined context

> - **Android:** set `android:allowBackup="false"` and add `android:dataExtractionRules` (Android 12+) that exclude every domain from both `cloud-backup` and `device-transfer`. Also add `android:fullBackupContent` with the same exclusion for Android 11 and below. Keep the release manifest free of the `INTERNET` permission (today only the debug and profile manifests have it).
> - **iOS:** open the database from `getApplicationSupportDirectory()` […] and mark that directory with `NSURLIsExcludedFromBackupKey` through a small platform channel. This covers the database and its `-wal`/`-shm` files. Do not set `UIFileSharingEnabled`, so the Files app cannot reach the directory.
>
> — `adr/0003-keep-medicine-data-in-the-os-sandbox-excluded-from-backups.md, Decision outcome «Mechanics», abridged` · full text: [ADR-0003](../adr/0003-keep-medicine-data-in-the-os-sandbox-excluded-from-backups.md)

> Verified by an automated manifest check in `flutter test` that reads `android/app/src/main/AndroidManifest.xml` and asserts that there is no `INTERNET` permission, that `allowBackup="false"` is set, and that data-extraction rules are present. Before release, a manual check on iOS confirms that the database directory carries the excluded-from-backup flag.
>
> — `sad.md §10, QG-2b «Privacy check», abridged` · full text: [sad.md](../sad.md)

> **Hard rule:** No network code, no package that opens network connections, no release `INTERNET` permission, and the database is excluded from OS backups. Medicine names are never written to logs (`debugPrint`/`print`).
>
> — `sad.md §8, «Privacy and transmission», verbatim` · full text: [sad.md](../sad.md)

> **Hard rule:** Keep the channel to one call. Verify the excluded-from-backup flag on an iOS device before release.
>
> — `sad.md §11, risk row 2, abridged` · full text: [sad.md](../sad.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([sad.md](../sad.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface. (One platform-channel method, e.g. `excludeFromBackup(path)`, iOS only; a no-op on Android.)

## Acceptance criteria

### AC-12 — authorization

> **Given** the Medicine taker has registered Medicines on their phone
> **When** anyone tries to reach that list from outside the phone (another device, a computer, a web page)
> **Then** nothing is available to them: there is no account to sign in to, and the app never sends the Medicines anywhere
>
> — `spec.md §5, AC-12, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] `android/app/src/main/AndroidManifest.xml` — `allowBackup="false"`, `dataExtractionRules="@xml/data_extraction_rules"`, `fullBackupContent="@xml/backup_rules"`; no `INTERNET`
- [ ] `android/app/src/main/res/xml/data_extraction_rules.xml` (exclude all domains from `cloud-backup` + `device-transfer`) and `backup_rules.xml`
- [ ] `ios/Runner/AppDelegate.swift` — one `MethodChannel` call setting `isExcludedFromBackup = true` on the given directory URL
- [ ] `lib/core/db/backup_exclusion.dart` — Dart side; called from `lib/main.dart` (after `WidgetsFlutterBinding.ensureInitialized()`, before `runApp`) on `getApplicationSupportDirectory()`; Android/test = no-op
- [ ] `test/core/platform/android_manifest_test.dart` — parse the release manifest + rules files and assert the ADR-0003 settings

## Edge cases

| Case | Behaviour |
|---|---|
| platform channel missing (widget tests, Android) | call is a no-op, app still boots |
| Android 11 and below | `fullBackupContent` excludes everything |
| someone adds `<uses-permission android:name="android.permission.INTERNET"/>` to the main manifest | manifest test fails |

## Definition of Done

- [ ] `android_manifest_test.dart` passes (no INTERNET, `allowBackup="false"`, extraction + backup rules present and excluding all domains)
- [ ] `test/app_boots_test.dart` still passes
- [ ] iOS excluded-from-backup flag noted as a manual pre-release check (not automatable)
- [ ] `flutter analyze`, `dart format --set-exit-if-changed .`, `flutter test`, `flutter build apk --debug` clean
