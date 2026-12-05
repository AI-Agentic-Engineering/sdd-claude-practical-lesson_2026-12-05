---
id: T5
title: "Add the MedicineRepository interface and the SaveMedicine use case (validate, de-duplicate, insert or update in place)"
layer: "app"
deps: ["T2"]
blocks: ["T6", "T7"]
acs: ["AC-01", "AC-02", "AC-03", "AC-04", "AC-07", "AC-08", "AC-08b", "AC-09"]
files_hint: ["lib/features/medicines/domain/medicine_repository.dart", "lib/features/medicines/domain/save_medicine.dart", "test/features/medicines/domain/save_medicine_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-05; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T5 — Add the MedicineRepository interface and the SaveMedicine use case

## Place in the sequence

- **Blocked by:** T2 — MedicineName + Medicine (and, through it, T1) · **Blocks:** T6 — drift repository, T7 — providers · **Wave:** 3 (parallel with T4).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to change the name or Half-life of a Medicine I already registered
> **So that** a typing mistake doesn't distort my later estimates
>
> — `spec.md §4, US-03, verbatim` · full text: [spec.md](../spec.md) (US-01 «Register a medicine» is served by the same use case)

This task delivers the one save path for adding and editing: all validation, the duplicate rule and in-place updates.

## Inlined context

> `medicine_repository.dart` interface: watch all, find by id, find id by name key, insert, update · `save_medicine.dart` use case: validate, check duplicate, insert (new id) or update in place
>
> — `sad.md §5, internal decomposition, abridged` · full text: [sad.md](../sad.md)

> Flow 1 (add): validate the name and the Half-life → a field is invalid: invalid-field failures, **all at once** → else find a Medicine with this name key → taken: duplicate-name failure → else insert the Medicine with a new UUID v7 id → saved.
> Flow 3 (edit): save draft **with the Medicine id** → validate (same rules as adding) → invalid: nothing written → find the Medicine id that holds this name key → belongs to **another** Medicine: duplicate-name failure, nothing written → free or this Medicine's own: update the same row by id (name, name key, Half-life amount and unit) → store write fails unexpectedly: unexpected error.
>
> — `sad.md §6, flows 1 and 3, abridged` · full text: [sad.md](../sad.md)

> **Add:** a duplicate exists when any Medicine has the same key. **Edit:** a duplicate exists when a *different* Medicine (another id) has the key, so an own-case rename passes (AC-08).
>
> — `adr/0002-enforce-unique-names-with-a-normalised-name-key.md, Decision outcome «Mechanics», abridged` · full text: [ADR-0002](../adr/0002-enforce-unique-names-with-a-normalised-name-key.md)

> **Hard rule:** IDs are UUID v7 strings from `IdGenerator.next()`, generated in Dart before the insert. `domain/` is pure Dart — no Flutter, no drift imports. Validation returns a typed result (a `sealed` failure) — never throws for user-input errors. Unexpected exceptions surface as `AsyncValue.error`.
>
> — `CLAUDE.md, «IDs and time» + «Layout and layering», abridged` · full text: [CLAUDE.md](../../../../CLAUDE.md)

Note: `lib/core/ids/id_generator.dart` imports `flutter_riverpod`, so the use case must not import it — inject the id source as `String Function() newId` (T7 passes `ref.read(idGeneratorProvider).next`).

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes. (The interface it defines is implemented over `medicines` by T6.)

## API contract

Internal — no API surface. Domain interface: `Stream<List<Medicine>> watchAll()` (ordered by name key) · `Future<Medicine?> findById(String id)` · `Future<String?> findIdByNameKey(String key)` · `Future<void> insert(Medicine)` · `Future<void> update(Medicine)`; `SaveMedicine.call({String? id, String nameText, String amountText, HalfLifeUnit unit})` → typed result: saved `Medicine` or `List<MedicineFailure>`.

## Acceptance criteria

### AC-01 — happy path

> **Given** the Medicine taker has no Medicine named "Ibuprofen"
> **When** they add a Medicine named "Ibuprofen" with a Half-life of 2 hours
> **Then** the app confirms it is saved, and "Ibuprofen" appears in their list of Medicines with a Half-life of 2 hours
>
> — `spec.md §5, AC-01, verbatim` · full text: [spec.md](../spec.md)

### AC-02 — error

> **Given** the Medicine taker is adding a Medicine
> **When** they leave the Half-life empty, or enter zero, a negative number or text, and try to save
> **Then** the Medicine is not saved, the app explains that the Half-life must be a positive number of hours or days, and what they typed stays in the form so they can correct it
>
> — `spec.md §5, AC-02, verbatim` · full text: [spec.md](../spec.md)

### AC-03 — error

> **Given** the Medicine taker is adding a Medicine
> **When** they leave the name empty (or type only spaces), or type a name longer than 100 characters, and try to save
> **Then** the Medicine is not saved, the app explains that the name is required and can be at most 100 characters, and what they typed stays in the form
>
> — `spec.md §5, AC-03, verbatim` · full text: [spec.md](../spec.md)

### AC-04 — domain invariant

> **Given** the Medicine taker already has a Medicine named "Ibuprofen"
> **When** they try to add another Medicine named "ibuprofen " (the same name in a different letter case, with a trailing space)
> **Then** the app does not save it and tells them a Medicine with that name already exists, because each Medicine name is unique regardless of letter case
>
> — `spec.md §5, AC-04, verbatim` · full text: [spec.md](../spec.md)

### AC-07 — happy path

> **Given** "Ibuprofen" is registered with a Half-life of 2 hours
> **When** the Medicine taker changes its Half-life to 4 hours and saves
> **Then** the list shows "Ibuprofen" once, with a Half-life of 4 hours
>
> — `spec.md §5, AC-07, verbatim` · full text: [spec.md](../spec.md)

### AC-08 — domain invariant

> **Given** the Medicine taker has registered "Ibuprofen" and "Paracetamol"
> **When** they rename "Paracetamol" to "IBUPROFEN", or rename "Ibuprofen" to "IBUPROFEN"
> **Then** the first rename is refused with the explanation that a Medicine with that name already exists, and "Paracetamol" keeps its name. The second rename is saved, because a Medicine may change the letter case of its own name
>
> — `spec.md §5, AC-08, verbatim` · full text: [spec.md](../spec.md)

### AC-08b — error

> **Given** "Ibuprofen" is registered with a Half-life of 2 hours
> **When** the Medicine taker edits it with an invalid Half-life or name (as in AC-02 and AC-03) and tries to save
> **Then** the change is not saved, the app gives the same explanation as when adding, and "Ibuprofen" keeps its Half-life of 2 hours
>
> — `spec.md §5, AC-08b, verbatim` · full text: [spec.md](../spec.md)

### AC-09 — cross-context

> **Given** "Ibuprofen" is registered, and the rest of the app (the Dose log and the estimate) will refer to a Medicine as the one the Medicine taker registered
> **When** the Medicine taker renames "Ibuprofen" to "Ibuprofen Forte" or changes its Half-life
> **Then** the change applies to that same Medicine instead of creating a new one: the list holds exactly one entry for it with the new values, no entry under the old name or old Half-life is left behind, and no second Medicine appears
>
> — `spec.md §5, AC-09, verbatim` · full text: [spec.md](../spec.md)

This task owns the domain half of each AC (asserted against an in-memory fake repository); persistence is T6, on-screen behaviour T8/T9.

## Checklist

- [ ] `lib/features/medicines/domain/medicine_repository.dart` — abstract interface (signatures above)
- [ ] `lib/features/medicines/domain/save_medicine.dart` — collect name + Half-life failures together; duplicate check via `findIdByNameKey` (add: any id; edit: an id ≠ own); `insert` with `newId()` or `update` with the existing id; no write on any failure
- [ ] `test/features/medicines/domain/save_medicine_test.dart` — a fake in-memory repository; one test per AC above

## Edge cases

| Case | Behaviour |
|---|---|
| name blank **and** Half-life `0` | both `InvalidName` and `InvalidHalfLife` returned, no write |
| add `"ibuprofen "` when `"Ibuprofen"` exists | `DuplicateName`, no write |
| edit `Ibuprofen` → `IBUPROFEN` | `update` same id, no `DuplicateName` |
| edit `Paracetamol` → `IBUPROFEN` | `DuplicateName`, `Paracetamol` unchanged |
| repository `insert`/`update` throws | exception propagates (becomes `AsyncValue.error` in T7) — not a `MedicineFailure` |

## Definition of Done

- [ ] `save_medicine_test.dart` covers AC-01, AC-02, AC-03, AC-04, AC-07, AC-08 (both halves), AC-08b, AC-09 (same id, one entry) and passes
- [ ] no `package:flutter` / `package:drift` / `flutter_riverpod` import under `domain/`
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed
