---
id: T2
title: "Add the MedicineName value object (trim, 1–100 graphemes, name key) and the Medicine entity"
layer: "domain"
deps: ["T1"]
blocks: ["T5"]
acs: ["AC-03", "AC-04"]
files_hint: ["lib/features/medicines/domain/medicine_name.dart", "lib/features/medicines/domain/medicine.dart", "test/features/medicines/domain/medicine_name_test.dart", "pubspec.yaml", "pubspec.lock"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-05; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T2 — Add the MedicineName value object and the Medicine entity

## Place in the sequence

- **Blocked by:** T1 — HalfLife + MedicineFailure · **Blocks:** T5 — repository interface + SaveMedicine · **Wave:** 2 (needs `InvalidName` and `HalfLife` from T1).
- **Lane:** shares `pubspec.yaml` with T3 and T8 — serialized with them (adds the `characters` dependency).

## Why (user story)

> **As a** Medicine taker
> **I want** to add a Medicine with its name and Half-life
> **So that** the app can later estimate how much of it stays in my body
>
> — `spec.md §4, US-01, verbatim` · full text: [spec.md](../spec.md)

This task delivers the name rules (required, ≤100 characters) and the name key that makes names unique regardless of letter case.

## Inlined context

> The domain computes `nameKey = name.trim().toLowerCase()` (Unicode-aware Dart lowercasing) and stores it in its own column with a UNIQUE index. […] The stored `name` is the **trimmed** name, with inner spaces as typed. […] Option 2 fails the invariant for Cyrillic names, because SQLite `NOCASE` folds only ASCII A–Z.
>
> — `adr/0002-enforce-unique-names-with-a-normalised-name-key.md, Decision outcome, abridged` · full text: [ADR-0002](../adr/0002-enforce-unique-names-with-a-normalised-name-key.md)

> The name length limit counts **user-perceived characters** (grapheme clusters, via the pure-Dart `characters` package), matching how Flutter's text field counts, so one emoji counts as one character.
>
> — `sad.md §8, «Input parsing», abridged` · full text: [sad.md](../sad.md)

> `medicine.dart` entity: id (UUID v7), name, HalfLife · `medicine_name.dart` value object: trimmed, 1–100 characters, nameKey (ADR-0002)
>
> — `sad.md §5, internal decomposition, abridged` · full text: [sad.md](../sad.md)

> **Hard rule:** `domain/` is pure Dart — no Flutter, no drift imports. Validation returns a typed result (a `sealed` failure with a human-readable message) — never throws for user-input errors.
>
> — `CLAUDE.md, «Layout and layering», verbatim` · full text: [CLAUDE.md](../../../../CLAUDE.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes. (The entity mirrors these columns, which T3 creates: `id` TEXT PK, `name` trimmed, `name_key` = `name.trim().toLowerCase()`, `half_life_amount`, `half_life_unit`.)

— `data-model.md §Entities, medicines, abridged` · full text: [data-model.md](../data-model.md)

## API contract

Internal — no API surface.

## Acceptance criteria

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

This task owns the name-key half of AC-04 (`"ibuprofen "` and `"Ibuprofen"` share a key); the duplicate check itself is T5.

## Checklist

- [ ] Add `characters` to `pubspec.yaml` dependencies (version that the Flutter 3.41 SDK pins; `flutter pub get`)
- [ ] `MedicineName` — `lib/features/medicines/domain/medicine_name.dart`: parser from raw text returning `MedicineName` or `InvalidName`; `value` = trimmed text; `key` = `value.toLowerCase()`; 1–100 `characters.length`
- [ ] `Medicine(id, name, halfLife)` entity with value equality — `lib/features/medicines/domain/medicine.dart`
- [ ] Unit tests — `test/features/medicines/domain/medicine_name_test.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| `""`, `"   "` | `InvalidName` |
| 100 graphemes incl. emoji (`"💊"` ×100) | valid |
| 101 graphemes | `InvalidName` |
| `"  Ibuprofen  Forte "` | value `"Ibuprofen  Forte"` (inner spaces kept) |
| `"ibuprofen "` vs `"Ibuprofen"` | equal `key` |
| `"Ібупрофен"` vs `"ібупрофен "` | equal `key` (Cyrillic folds) |

## Definition of Done

- [ ] `medicine_name_test.dart` passes every edge-case row (AC-03 rules, AC-04 key)
- [ ] no `package:flutter` / `package:drift` import under `domain/`
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed
