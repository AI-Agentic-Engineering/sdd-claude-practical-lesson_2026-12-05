---
id: T13
title: "Check the built release manifest before release and run the Android backup smoke check on a release build (review R-2)"
layer: "tests"
deps: ["T4", "T10"]
blocks: []
acs: ["AC-12"]
files_hint: ["docs/features/medicines-register/release-checks.md", "test/core/platform/android_manifest_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "todo"
step: "—"
---

# T13 — Check the built release manifest (review R-2)

Follow-up from [`_review/review-2026-12-05.md`](../_review/review-2026-12-05.md) R-2 (resolved **Fix now**).

## Problem

`test/core/platform/android_manifest_test.dart` reads the source manifest (`android/app/src/main/AndroidManifest.xml`). A plugin can add `INTERNET` to the merged release manifest without the test failing. RC-7 runs on a debug build, whose merged manifest has `INTERNET` from the debug overlay.

## Acceptance criteria

- **AC-12** — the app never sends the Medicines anywhere (`spec.md §5`).

## Checklist

- [ ] `release-checks.md` gains a check on the **built release APK's** merged manifest: no `INTERNET`, `allowBackup="false"`.
- [ ] RC-7 runs on a release or profile build.
- [ ] The release-checks note and the manifest test's doc comment describe the source test as a source-level guard only.

## Definition of Done

- [ ] The new release check passes once on this branch (result recorded in the review follow-up).
- [ ] `flutter analyze`, `dart format --set-exit-if-changed .`, `flutter test` clean.
