---
status: Draft
owner: "MykhailoYarushevskyi"
updated_at: "2026-12-12"
feature_size: "S"
---

# Release checks — dose-log

> **Spec:** [spec.md](./spec.md) §6, §6.1 · **SAD:** [sad.md](./sad.md) §10 (QG-2a, QG-2b, QG-3), §11 · **ADR:** [ADR-0001](./adr/0001-delete-doses-with-their-medicine-by-a-foreign-key-cascade.md) · **Step 2:** [medicines-register release checks](../medicines-register/release-checks.md)

The automated suite (`flutter test`) covers every acceptance criterion and the validation-correctness and deletion-completeness NFRs. The restart test (`test/features/doses/data/dose_restart_test.dart`) covers the automated half of durability, and `test/core/platform/no_network_packages_test.dart` guards `pubspec.yaml` against network packages (AC-15). The checks below cannot run in a plain `flutter test`. Do them by hand before each release of this slice, on the **reference phone** (the owner's own phone), and record the results in the table at the end, with the phone's model and OS version. The step-2 checks (RC-1 – RC-8 in the medicines-register release checks) still apply to the shared database and manifest.

## Setup

- Build in **profile mode**: `flutter run --profile` (Android) or a profile build from Xcode (iOS).
- For DL-2, seed **10,000 Doses**: 2,000 for one Medicine and 8,000 spread over four others (any amounts, one Dose per minute going back from now). Seed through a debug-only script or a `flutter test` helper writing to the device's database file; do not ship the seeding code.

## Checks

| # | Check | Spec / SAD source | How | Pass when |
|---|---|---|---|---|
| DL-1 | Time to log a Dose | spec §6 "Time to log a Dose"; SAD QG-3 | With at least one Medicine registered, force-quit the app. Time 10 attempts from tapping the app icon (cold start) to the "Dose saved" confirmation, going through SCR-01's "Log a Dose" | median ≤ 15 s |
| DL-2 | Time to show a Dose history | spec §6 "Time to show a Dose history"; SAD QG-3 | With the DL-2 data, open the history of the Medicine with 2,000 Doses 10 times. In Flutter DevTools' performance view, measure from the tap on SCR-01 to the first frame showing its newest Doses | every run ≤ 200 ms |
| DL-3 | Offline operation | spec §6 "Offline operation"; SAD QG-2b; AC-15 | Turn on airplane mode. Log a Dose, view its history, correct it, delete it, delete a Medicine with its Doses | all five work with no error |
| DL-4 | Durability across force-quit and restart | spec §6 "Durability"; SAD QG-2a; AC-14 | Log, correct and delete a few Doses, note the history, force-quit the app and reopen it. Then restart the phone and reopen it | the history is identical both times: 0 Doses lost, 0 deleted Doses back |
| DL-5 | Clock-change rules and time zones in pinned zones | sad.md §8 "Time"; §11 DST risk; AC-02, AC-06b | On the development machine run `TZ=Europe/Kyiv flutter test test/core/time/` and then `TZ=Europe/Warsaw flutter test test/features/doses/presentation/dose_history_screen_test.dart`, and check neither output shows a skipped test | all tests pass; the two DST cases and the AC-06b Warsaw case ran (not skipped) |

## Results

| Release | Date | Phone (model, OS) | DL-1 | DL-2 | DL-3 | DL-4 | DL-5 | Checked by |
|---|---|---|---|---|---|---|---|---|
| | | | | | | | | |
