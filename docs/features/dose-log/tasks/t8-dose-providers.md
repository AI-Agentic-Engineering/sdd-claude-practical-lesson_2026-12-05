---
id: T8
title: "Wire the doses Riverpod providers: repository, history stream, save and delete use cases, form notifier"
layer: "wiring"
deps: ["T6", "T7"]
blocks: ["T9"]
acs: ["AC-01", "AC-06", "AC-09", "AC-11", "AC-12"]
files_hint: ["lib/features/doses/presentation/dose_providers.dart", "test/features/doses/presentation/dose_providers_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T8 — Wire the doses Riverpod providers: repository, history stream, save and delete use cases, form notifier

## Place in the sequence

- **Blocked by:** T6 — Add MedicineRepository.delete and the DeleteMedicineWithDoses use case, T7 — Implement DriftDoseRepository and its mapper, with in-memory, ordering and restart tests · **Blocks:** T9 — Build SCR-03 Dose history, route it, and open it by tapping a Medicine on SCR-01 · **Wave:** 5 (after its last dependency).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to see every Dose I logged for a Medicine, newest first
> **So that** I can check that my record is complete and spot a mistake
>
> — `spec.md §4, US-02, verbatim` · full text: [spec.md](../spec.md)

This task exposes the Doses and their use cases to the screens, through the project's Riverpod seams.

## Inlined context

> State and reactivity: The Dose history is a `StreamProvider.family` keyed by Medicine id, over the repository's drift `watch` query. It re-emits after every save, correction, deletion and Medicine deletion (the cascade's write-propagation, ADR-0001). The Dose form uses a `Notifier` whose save state is an `AsyncValue`. The Medicine picker reads step 2's Medicines `StreamProvider`
>
> — `sad.md §8, «State and reactivity», abridged` · full text: [sad.md](../sad.md)

> Each repository is exposed through a `Provider` in its feature's `presentation/`; tests override it with `ProviderScope(overrides: …)` / `ProviderContainer(overrides: …)`.
> `appDatabaseProvider`, `clockProvider` and `idGeneratorProvider` are the shared seams. Drift streams are exposed as `StreamProvider`s.
>
> — `CLAUDE.md, «Riverpod wiring», abridged` · full text: [CLAUDE.md](../../../../CLAUDE.md)

Model it on `lib/features/medicines/presentation/medicine_providers.dart` (`medicineRepositoryProvider`, `medicinesProvider`, `medicineByIdProvider`, `saveMedicineProvider`, `MedicineFormNotifier`).

> **Hard rule:** `doses` may import `medicines/domain` and the Riverpod providers in `medicines/presentation` (the repository `Provider` and the Medicines `StreamProvider`, which CLAUDE.md places there), never its widgets. It routes to `medicines` screens by path. `medicines` never imports `doses`.
>
> — `adr/0002, Decision outcome «Mechanics», abridged` · full text: [ADR-0002](../adr/0002-own-medicine-deletion-in-the-doses-feature.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface. `doseRepositoryProvider` · `doseHistoryProvider` (`StreamProvider.autoDispose.family<List<Dose>, String>`) · `doseByIdProvider` · `saveDoseProvider` (`newId: idGenerator.next`, `now: clock.now`) · `deleteMedicineWithDosesProvider` (with `medicineRepositoryProvider`) · `doseFormProvider` (`NotifierProvider.autoDispose`, `save(...)` and `delete(doseId)`, state `AsyncValue<DoseSaveResult?>`).

## Acceptance criteria

### AC-01 (US-01) — happy path

> **Given** the Medicine taker has registered "Ibuprofen"
> **When** they log a 250 mg Dose of "Ibuprofen" at 08:00 today, and later another 250 mg Dose at 14:00 today
> **Then** the app confirms each Dose is saved, and both appear in the Dose history of "Ibuprofen"
>
> — `spec.md §5, AC-01, verbatim` · full text: [spec.md](../spec.md)

### AC-06 (US-02) — happy path

> **Given** "Ibuprofen" has Doses of 250 mg at 08:00 on 1 March, 150 mg at 14:00 on 1 March and 250 mg at 08:00 on 2 March, and "Paracetamol" has one Dose
> **When** the Medicine taker opens the Dose history of "Ibuprofen"
> **Then** they see exactly those three Doses, each with its amount in mg as entered, without trailing zeros (250, 0.5), and its date and time in the phone's local time, newest first: 2 March 08:00, 1 March 14:00, 1 March 08:00. The "Paracetamol" Dose is not listed
>
> — `spec.md §5, AC-06, verbatim` · full text: [spec.md](../spec.md)

### AC-09 (US-03) — happy path (correct a Dose)

> **Given** "Ibuprofen" has a Dose of 2500 mg at 08:00 today that should have been 250 mg at 07:30
> **When** the Medicine taker corrects its amount to 250 mg and its time to 07:30, and saves
> **Then** the Dose history shows that Dose once, as 250 mg at 07:30, in its place by time. No second Dose appears
>
> — `spec.md §5, AC-09, verbatim` · full text: [spec.md](../spec.md)

### AC-11 (US-03) — happy path (delete a Dose)

> **Given** "Ibuprofen" has Doses at 08:00 and 14:00 today
> **When** the Medicine taker deletes the 14:00 Dose and confirms
> **Then** the Dose history shows only the 08:00 Dose. If they cancel instead, both Doses stay
>
> — `spec.md §5, AC-11, verbatim` · full text: [spec.md](../spec.md)

### AC-12 (US-04) — domain invariant

> **Given** "Ibuprofen" has three logged Doses
> **When** the Medicine taker deletes "Ibuprofen"
> **Then** the app first warns that its 3 Doses will also be deleted, because every Dose belongs to a registered Medicine. It removes "Ibuprofen" and its Doses only after they confirm; if they cancel, nothing changes. A Medicine with no Doses is also deleted only after they confirm
>
> — `spec.md §5, AC-12, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write `dose_providers_test.dart` with a `ProviderContainer` over an in-memory database and a `FixedClock`: saving through the notifier makes `doseHistoryProvider` re-emit; a correction re-emits in place; `delete` removes one; deleting the Medicine through `deleteMedicineWithDosesProvider` re-emits `[]`; an unexpected repository error becomes `AsyncValue.error`
- [ ] Implement the providers and `DoseFormNotifier` — `lib/features/doses/presentation/dose_providers.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| Repository throws unexpectedly | `AsyncValue.error`; the notifier returns `null` |
| Screen disposed mid-save | state not written after dispose (`ref.mounted`) |

## Definition of Done

- [ ] `flutter test test/features/doses/presentation/dose_providers_test.dart` passes
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed
