---
id: T7
title: "Wire the medicines Riverpod providers: repository, list stream, medicine-by-id and the form notifier"
layer: "wiring"
deps: ["T5", "T6"]
blocks: ["T8", "T9"]
acs: ["AC-05", "AC-08b"]
files_hint: ["lib/features/medicines/presentation/medicine_providers.dart", "test/features/medicines/presentation/medicine_providers_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-05; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T7 — Wire the medicines Riverpod providers

## Place in the sequence

- **Blocked by:** T5 — SaveMedicine, T6 — drift repository · **Blocks:** T8 — SCR-01 + router, T9 — SCR-02 · **Wave:** 5.
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to see all the Medicines I registered, each with its Half-life, in one list
> **So that** I can check at a glance what I track and that every Half-life is right
>
> — `spec.md §4, US-02, verbatim` · full text: [spec.md](../spec.md)

This task exposes the repository, the live list and the save action to the screens through overridable providers.

## Inlined context

> `medicine_providers.dart` repository Provider, list StreamProvider, form Notifier
>
> — `sad.md §5, internal decomposition, verbatim` · full text: [sad.md](../sad.md)

> **State and reactivity:** The list is a `StreamProvider` over the repository's drift `watch` query (ordered by the name key), so it refreshes itself after every save. The form uses a `Notifier` whose save state is an `AsyncValue`. **Validation and errors:** […] An unexpected exception becomes `AsyncValue.error`: the form shows a generic "couldn't save" message and keeps the input.
>
> — `sad.md §8, «State and reactivity» + «Validation and errors», abridged` · full text: [sad.md](../sad.md)

> **Hard rule:** Each repository is exposed through a `Provider` in its feature's `presentation/`; tests override it with `ProviderScope(overrides: …)` / `ProviderContainer(overrides: …)`. `appDatabaseProvider`, `clockProvider` and `idGeneratorProvider` are the shared seams. Drift streams are exposed as `StreamProvider`s.
>
> — `CLAUDE.md, «Riverpod wiring», abridged` · full text: [CLAUDE.md](../../../../CLAUDE.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([sad.md](../sad.md) · [CLAUDE.md](../../../../CLAUDE.md)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface. Providers: `medicineRepositoryProvider` (`Provider<MedicineRepository>` over `appDatabaseProvider`) · `medicinesProvider` (`StreamProvider<List<Medicine>>`) · `medicineByIdProvider` (family, `String id` → `Medicine?`) · `saveMedicineProvider` / form `Notifier` with `AsyncValue` save state (`newId` = `ref.read(idGeneratorProvider).next`).

## Acceptance criteria

### AC-05 — happy path

> **Given** the Medicine taker has registered "paracetamol" (Half-life 2 hours), "Ibuprofen" (Half-life 2 hours) and "Amiodarone" (Half-life 58 days)
> **When** they open their list of Medicines
> **Then** they see all three, each with its Half-life in the unit they entered, sorted by name regardless of letter case: "Amiodarone", "Ibuprofen", "paracetamol"
>
> — `spec.md §5, AC-05, verbatim` · full text: [spec.md](../spec.md)

### AC-08b — error

> **Given** "Ibuprofen" is registered with a Half-life of 2 hours
> **When** the Medicine taker edits it with an invalid Half-life or name (as in AC-02 and AC-03) and tries to save
> **Then** the change is not saved, the app gives the same explanation as when adding, and "Ibuprofen" keeps its Half-life of 2 hours
>
> — `spec.md §5, AC-08b, verbatim` · full text: [spec.md](../spec.md)

This task owns the provider half: the stream yields the sorted list, and the notifier exposes failures (not an error) for invalid input and leaves the store unchanged.

## Checklist

- [ ] `lib/features/medicines/presentation/medicine_providers.dart` — the four providers above
- [ ] `test/features/medicines/presentation/medicine_providers_test.dart` — `ProviderContainer(overrides: [appDatabaseProvider.overrideWithValue(AppDatabase(NativeDatabase.memory())), clockProvider…])`

## Edge cases

| Case | Behaviour |
|---|---|
| repository throws during save | notifier state = `AsyncValue.error`, no failure list |
| invalid input | notifier state = data with the failure list, store unchanged |
| a save succeeds | `medicinesProvider` re-emits with the new/updated Medicine |

## Definition of Done

- [ ] `medicine_providers_test.dart` passes (sorted stream for AC-05, AC-08b invalid edit leaves 2 hours, error path → `AsyncValue.error`)
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed
