---
status: Draft
owner: "MykhailoYarushevskyi"
updated_at: "2026-12-17"
feature_size: "S"
---

# Release checks — estimate-view

> **Spec:** [spec.md](./spec.md) §6, §6.1, Test plan · **SAD:** [sad.md](./sad.md) §7, §10 (QG-2, QG-3) · **ADRs:** [ADR-0001](./adr/0001-read-all-doses-in-one-stream-and-estimate-in-memory.md), [ADR-0002](./adr/0002-compute-remaining-amounts-in-double-precision-hours.md) · **Earlier steps:** [medicines-register](../medicines-register/release-checks.md), [dose-log](../dose-log/release-checks.md)

The automated suite (`flutter test`) covers every acceptance criterion, and the accuracy, freshness, extreme Half-life and notice targets of spec §6. `test/core/platform/` guards against network packages and permissions (AC-16). The checks below cannot run in a plain `flutter test`. Do them by hand before each release of this slice, on the **reference phone** (the owner's own phone), except EV-5, which runs on the development machine. Record the results in the table at the end, with the phone's model and OS version. The checks of steps 2 and 3 still apply.

## Setup

- For EV-1 and EV-2, start the seeded entry point in profile mode: `flutter run --profile -t tool/estimate_perf_main.dart`. It fills its own database file, `estimate_perf`, with 20 invented Medicines and 10,000 Doses on the first start. It never opens the file with the real records.
- It installs over the normal app. When EV-1 and EV-2 are done, install the normal app again. **Do not uninstall** in between: that would delete the real records.
- For the other checks, use a profile build of the normal app: `flutter run --profile` (Android) or a profile build from Xcode (iOS).

## Checks

| # | Check | Spec / SAD source | How | Pass when |
|---|---|---|---|---|
| EV-1 | Time to open the estimate | spec §6 "Time to show the estimate"; SAD QG-2; AC-01 | With the seeded entry point, open the estimate from the Medicines list 10 times, one after another, in one session, starting with the first opening after the app starts. In Flutter DevTools' performance view, measure from the tap to the first frame showing every amount | every run ≤ 200 ms |
| EV-2 | Time to show a picked moment | spec §6 "Time to show the estimate"; SAD QG-2; AC-07 | In the same way, pick 10 different moments, one after another, in one session, both past and future. Measure from the confirming OK to the first frame showing every amount | every run ≤ 200 ms |
| EV-3 | Offline operation | spec §6 "Offline operation"; AC-16 | Turn on airplane mode. Open the estimate and pick a moment. Then, on a phone or emulator without real records: add a Medicine from the Medicines list, open the estimate and follow "Log the first Dose". The estimate's own "Add a Medicine" shortcut cannot be reached by hand, because deleting the last Medicine closes the estimate, so widget tests cover it | all work with no error |
| EV-4 | "Now" after the background | AC-04; SAD §8 "Time" | Open the estimate at now, send the app to the background for 10 minutes, then bring it back | the moment shown is the phone's current minute at once, and the amounts are for it |
| EV-5 | Clock-change rules in a pinned zone | AC-07; SAD §8 "Time" | On the development machine run `TZ=Europe/Kyiv flutter test test/features/estimate/` | all tests pass and none is skipped |
| EV-6 | Time-zone change with a picked moment | AC-02b, AC-07 | Pick a moment and note the amounts. Change the phone's time zone in its settings and return to the app | the local time shown for the moment changes, and no amount or number of Doses counted changes |

**If EV-1 or EV-2 misses 200 ms,** the next step is the first fallback of [sad.md](./sad.md) §7: for the estimate, select only `medicine_id`, `amount_mg` and `taken_at`, and skip the mapping to entities. Then measure again.

## After release

During the first 30 days the owner checks 10 shown values by hand (spec §7), with the Half-life and the Doses the app shows: each Dose at or before the moment leaves *amount × ½^(hours passed ÷ Half-life in hours)*, and the results are added up. Each value must match within 0.01 mg.

## Results

| Release | Date | Phone (model, OS) | EV-1 | EV-2 | EV-3 | EV-4 | EV-5 | EV-6 | Checked by |
|---|---|---|---|---|---|---|---|---|---|
| | | | | | | | | | |
