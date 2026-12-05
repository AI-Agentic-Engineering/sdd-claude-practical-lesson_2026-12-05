# Epic — medicines-register

> **Spec:** [spec.md](../spec.md) · **Design:** [sad.md](../sad.md) · **UX flows:** [ux-flows.md](../ux-flows.md) · **Data model:** [data-model.md](../data-model.md) · **API:** none (`target_surfaces: [mobile-app]`, no external interface) · **ADRs:** [adr/](../adr/)

## Goal

The Medicine taker can register every Medicine they take with the Half-life from its leaflet, see them all in one list sorted by name, and correct a Medicine in place (spec §2). The register is valid and unique by name regardless of letter case. It survives closing the app and restarting the phone, and it never leaves the phone. This is the first slice that stores data, and steps 3–4 refer to its Medicines by id.

## Scope

- **In:** `lib/features/medicines/{domain,data,presentation}/`; `lib/core/db/` (medicines table, schemaVersion 2, Application Support location); `lib/app.dart` (go_router); Android manifest + iOS `AppDelegate.swift` (backup exclusion); tests under `test/core/` and `test/features/medicines/`.
- **Out:** logging Doses and deleting a Medicine (step 3); the Remaining amount and its recalculation (step 4); a built-in drug database; accounts, sync, backup or export; searching, filtering or grouping the list (spec §3).

## Task map

```mermaid
flowchart LR
    T1["T1 domain: HalfLife + failures"] --> T2["T2 domain: MedicineName + entity"]
    T1 --> T3["T3 migration: medicines table v2"]
    T2 --> T5["T5 app: SaveMedicine"]
    T3 --> T4["T4 infra: backup exclusion"]
    T3 --> T6["T6 infra: drift repository"]
    T5 --> T6
    T5 --> T7["T7 wiring: providers"]
    T6 --> T7
    T7 --> T8["T8 ui: router + SCR-01 list"]
    T7 --> T9["T9 ui: SCR-02 form"]
    T8 --> T9
    T4 --> T10["T10 tests: end-to-end flows"]
    T9 --> T10
    T9 --> T11["T11 ui: extreme Half-life format (R-3)"]
    T4 --> T12["T12 infra: backup-exclusion failure warning (R-1)"]
    T8 --> T12
    T4 --> T13["T13 tests: built release manifest (R-2)"]
    T10 --> T13
    T12 --> T14["T14 docs: backup fallback in docs (R2-1)"]
    T13 --> T14
    T14 --> T15["T15 docs: AC-12 SAD flow and test plan (R3-1, R3-2)"]
    T15 --> T16["T16 docs: AC-12 diagram, wording, epic (R4-1, R4-2, R4-4)"]
    T12 --> T17["T17 tests: warning above the list (R4-3)"]
```

Parallel branches: T2 ∥ T3 (wave 2), T4 ∥ T5 (wave 3), T4 ∥ T6–T9. Serialized lanes: `pubspec.yaml` (T2, T3, T8); `medicines_routes.dart` (T8 → T9); `layer: migration` (T3). T11–T17 are review follow-ups, added after T10.

## Tasks

See [tracker.md](./tracker.md) for status. Machine contract: [tasks.json](../tasks.json).

| # | Task | Layer | Blocked by | DoD (short) |
|---|---|---|---|---|
| T1 | [Add HalfLife, HalfLifeUnit and the sealed MedicineFailure](./t1-half-life-value-object.md) | domain | — | `half_life_test.dart` covers AC-02 inputs incl. `,` decimal |
| T2 | [Add MedicineName (trim, 1–100 graphemes, name key) and Medicine](./t2-medicine-name-and-entity.md) | domain | T1 | `medicine_name_test.dart` covers AC-03 rules + AC-04 key incl. Cyrillic |
| T3 | [Create the medicines table (v1 → v2) in Application Support](./t3-medicines-table-migration.md) | migration | T1 | schema v2 matches staged DDL; migration test passes |
| T4 | [Exclude the database from Android and iOS backups](./t4-exclude-database-from-backups.md) | infra | T3 | manifest test asserts no INTERNET, no backup (AC-12) |
| T5 | [Add MedicineRepository + SaveMedicine](./t5-save-medicine-use-case.md) | app | T2 | `save_medicine_test.dart` covers AC-01–04, 07, 08, 08b, 09 |
| T6 | [Implement DriftMedicineRepository + mapper](./t6-drift-medicine-repository.md) | infra | T3, T5 | in-memory + restart tests pass (AC-04, 05, 09, 11) |
| T7 | [Wire the medicines Riverpod providers](./t7-medicine-providers.md) | wiring | T5, T6 | provider tests pass (AC-05 stream, AC-08b, error path) |
| T8 | [Route with go_router + SCR-01 Medicines list](./t8-medicines-list-screen-and-router.md) | ui | T7 | widget tests for AC-05, AC-06, AC-11 |
| T9 | [SCR-02 Medicine form (add + edit) + routes](./t9-medicine-form-screen.md) | ui | T7, T8 | widget tests for AC-01–04, 07, 08, 08b, 10 |
| T10 | [End-to-end flow tests + release checklist](./t10-end-to-end-flow-tests.md) | tests | T4, T9 | flow test for AC-01, 07, 09, 10 through the real app |
| T11 | [Format extreme Half-life amounts (review R-3)](./t11-format-extreme-half-life-amounts.md) | ui | T9 | no exponent or cap; amounts parse back unchanged (AC-05, 07, 09) |
| T12 | [Surface a failed iOS backup exclusion (review R-1)](./t12-surface-backup-exclusion-failure.md) | infra | T4, T8 | app always starts; SCR-01 warns on `failed` (AC-12) |
| T13 | [Check the built release manifest (review R-2)](./t13-check-the-built-release-manifest.md) | tests | T4, T10 | RC-8 checks the built release APK; RC-7 uses a release build (AC-12) |
| T14 | [Record the iOS backup-exclusion fallback in the docs (review R2-1)](./t14-record-backup-exclusion-fallback-in-docs.md) | docs | T12, T13 | spec, SAD and UX flows describe the warning (AC-12) |
| T15 | [Fix the AC-12 drift in the SAD flow and the spec test plan (review R3-1, R3-2)](./t15-fix-ac12-drift-in-sad-and-test-plan.md) | docs | T14 | warning goes to the Medicine taker; test plan matches the tests (AC-12) |
| T16 | [Make the AC-12 diagram render, finish the wording and the epic (review R4-1, R4-2, R4-4)](./t16-render-ac12-diagram-and-finish-wording.md) | docs | T15 | diagram parses; summaries are conditional; epic lists T11–T17 |
| T17 | [Pin the backup warning above the list (review R4-3)](./t17-pin-backup-warning-order.md) | tests | T12 | order asserted; a mutation turns the tests red (AC-12) |

## Risks / Hard rules

- `domain/` is pure Dart: no Flutter, drift or `flutter_riverpod` imports. The id source is injected into `SaveMedicine`, because `IdGenerator` imports Riverpod (CLAUDE.md).
- Validation returns typed `sealed` failures, collected rather than fail-fast, and never throws for user input. Unexpected errors become `AsyncValue.error` (sad.md §8).
- `name_key` is written only by the `data/` mapper, on every insert and update (ADR-0002).
- Every Half-life consumer goes through `HalfLife.elapsed` and never reads the raw columns as hours (ADR-0001, sad.md §11).
- The database moves to Application Support in the same task that adds the table (T3), and the backup exclusion (T4) ships in the same release (ADR-0003, sad.md §11).
- No network code, no release `INTERNET` permission, and Medicine names are never logged (sad.md §8).
- There is no CI: run every `CLAUDE.md` local check before each commit.
