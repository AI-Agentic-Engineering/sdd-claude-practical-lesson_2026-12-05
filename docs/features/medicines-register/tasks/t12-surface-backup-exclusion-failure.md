---
id: T12
title: "Let the app start when the iOS backup exclusion fails and warn on the Medicines list (review R-1)"
layer: "infra"
deps: ["T4", "T8"]
blocks: []
acs: ["AC-12"]
files_hint: ["lib/core/db/backup_exclusion.dart", "lib/main.dart", "lib/features/medicines/presentation/medicines_list_screen.dart", "test/core/db/backup_exclusion_test.dart", "test/features/medicines/presentation/medicines_list_screen_test.dart", "docs/features/medicines-register/adr/0003-keep-medicine-data-in-the-os-sandbox-excluded-from-backups.md"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

# T12 — Surface a failed iOS backup exclusion (review R-1)

Follow-up from [`_review/review-2026-12-05.md`](../_review/review-2026-12-05.md) R-1 (resolved **Fix now**).

## Problem

`main()` awaits `excludeFromBackup(...)` before `runApp`. A native failure (`FlutterError("backup_exclusion_failed")` → `PlatformException`) is not caught, so the app never starts. A missing channel (`MissingPluginException`) is swallowed in every build mode, so a real build can skip the exclusion silently. `sad.md §7`: failures surface in the app.

## Policy (owner decision, 2026-12-05)

**Start and warn.** The app always starts. When the exclusion fails on iOS (native error or missing channel), the Medicines list shows a banner for the rest of that launch: "Your Medicines may be included in iCloud backups." Recorded in ADR-0003.

## Acceptance criteria

- **AC-12** — nothing about the Medicines leaves the phone (`spec.md §5`). If the backup exclusion did not take effect, the user must be told rather than left unaware.

## Checklist

- [ ] `excludeFromBackup` returns a `BackupExclusion` result (`notNeeded` / `excluded` / `failed`) and never throws for `PlatformException` or `MissingPluginException`.
- [ ] A `backupExclusionProvider` (default `notNeeded`) is overridden in `main()` with the result.
- [ ] SCR-01 shows the warning banner only when the result is `failed`.
- [ ] ADR-0003 gains the failure policy.

## Definition of Done

- [ ] `backup_exclusion_test.dart` covers the success, native-error, missing-channel and Android cases.
- [ ] `medicines_list_screen_test.dart` covers the banner shown on `failed` and hidden otherwise.
- [ ] `flutter analyze`, `dart format --set-exit-if-changed .`, `flutter test` clean.
