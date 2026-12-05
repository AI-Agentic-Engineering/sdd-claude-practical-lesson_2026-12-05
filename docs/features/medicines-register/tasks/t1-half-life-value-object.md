---
id: T1
title: "Add the HalfLife value object, HalfLifeUnit and the sealed MedicineFailure"
layer: "domain"
deps: []
blocks: ["T2", "T3"]
acs: ["AC-02"]
files_hint: ["lib/features/medicines/domain/half_life.dart", "lib/features/medicines/domain/medicine_failure.dart", "test/features/medicines/domain/half_life_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-05; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T1 — Add the HalfLife value object, HalfLifeUnit and the sealed MedicineFailure

## Place in the sequence

- **Blocked by:** — · **Blocks:** T2 — MedicineName + Medicine entity, T3 — Medicines table + DB location · **Wave:** 1 (pure Dart, no dependencies; the enum and the failure type are what T2 and T3 build on).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to add a Medicine with its name and Half-life
> **So that** the app can later estimate how much of it stays in my body
>
> — `spec.md §4, US-01, verbatim` · full text: [spec.md](../spec.md)

This task delivers the one place a typed Half-life is parsed, validated and turned into elapsed time.

## Inlined context

> **Chosen:** option 1, the amount and unit as entered. […] The conversion to elapsed time lives in one place, `HalfLife` in `lib/features/medicines/domain/`, which step 4 calls instead of re-implementing it. […] Its validation (positive, finite) lives in the `HalfLife` value object's factory, which returns a typed failure.
>
> — `adr/0001-store-half-life-as-entered-amount-and-unit.md, Decision outcome + Consequences, abridged` · full text: [ADR-0001](../adr/0001-store-half-life-as-entered-amount-and-unit.md)

> **Input parsing:** The Half-life amount is trimmed and accepts either `.` or `,` as the decimal separator (Ukrainian phones type a comma). It must parse to a finite number above 0. The spec sets no upper bound and none is added.
> **Validation and errors:** Value objects (`MedicineName`, `HalfLife`) and the save use case return a `sealed` failure with a human-readable message and never throw for user input. Field failures are **collected, not fail-fast** […]. A duplicate is its own failure (ADR-0002).
>
> — `sad.md §8, «Input parsing» + «Validation and errors», abridged` · full text: [sad.md](../sad.md)

> `half_life.dart` value object: amount + unit (hours | days), conversion to elapsed time (ADR-0001) · `medicine_failure.dart` sealed failures: invalid name, invalid Half-life, duplicate name
>
> — `sad.md §5, internal decomposition, abridged` · full text: [sad.md](../sad.md)

> **Hard rule:** `domain/` is pure Dart — no Flutter, no drift imports. Validation returns a typed result (a `sealed` failure with a human-readable message) — never throws for user-input errors.
>
> — `CLAUDE.md, «Layout and layering», verbatim` · full text: [CLAUDE.md](../../../../CLAUDE.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes. (`HalfLifeUnit` is later stored by T3 as its enum name, `'hours'` / `'days'` — keep exactly those two value names.)

— `data-model.md §Entities, medicines.half_life_unit, abridged` · full text: [data-model.md](../data-model.md)

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-02 — error

> **Given** the Medicine taker is adding a Medicine
> **When** they leave the Half-life empty, or enter zero, a negative number or text, and try to save
> **Then** the Medicine is not saved, the app explains that the Half-life must be a positive number of hours or days, and what they typed stays in the form so they can correct it
>
> — `spec.md §5, AC-02, verbatim` · full text: [spec.md](../spec.md)

This task owns the domain half: `HalfLife.parse` rejects these inputs with `InvalidHalfLife` carrying that message. Saving/form behaviour is T5/T9.

## Checklist

- [ ] `enum HalfLifeUnit { hours, days }` — `lib/features/medicines/domain/half_life.dart`
- [ ] `sealed class MedicineFailure { String get message; }` with `InvalidName`, `InvalidHalfLife`, `DuplicateName` — `lib/features/medicines/domain/medicine_failure.dart` (messages: «The Half-life must be a positive number of hours or days.», «The name is required and can be at most 100 characters.», «A Medicine with that name already exists.»)
- [ ] `HalfLife(amount, unit)` with value equality; a static parser taking `(String amountText, HalfLifeUnit unit)` returning a typed result (`HalfLife` or `InvalidHalfLife`): trim, `,` → `.`, `double.tryParse`, finite and `> 0`
- [ ] `Duration get elapsed` (hours ×1, days ×24) — the only conversion path
- [ ] Unit tests — `test/features/medicines/domain/half_life_test.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| `""`, `"   "` | `InvalidHalfLife` |
| `"0"`, `"-2"`, `"abc"`, `"NaN"`, `"Infinity"`, `"1e400"` | `InvalidHalfLife` |
| `"1,5"` / `" 1.5 "` | `HalfLife(1.5, unit)` |
| `"58"` days | `elapsed == Duration(hours: 1392)` |

## Definition of Done

- [ ] `half_life_test.dart` passes every edge-case row above (AC-02 domain half)
- [ ] no `package:flutter` / `package:drift` import under `domain/`
- [ ] `flutter analyze` clean, `dart format --set-exit-if-changed .` reports 0 changed
