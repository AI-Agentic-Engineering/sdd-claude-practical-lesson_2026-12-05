---
id: T1
title: "Move the decimal parser and the trailing-zero formatter to lib/core/text/ and reuse them in HalfLife"
layer: "domain"
deps: []
blocks: ["T3", "T9"]
acs: ["AC-03", "AC-06"]
files_hint: ["lib/core/text/decimal_input.dart", "lib/features/medicines/domain/half_life.dart", "lib/features/medicines/presentation/half_life_format.dart", "test/core/text/decimal_input_test.dart", "test/features/medicines/domain/half_life_test.dart", "test/features/medicines/presentation/half_life_format_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T1 — Move the decimal parser and the trailing-zero formatter to lib/core/text/ and reuse them in HalfLife

## Place in the sequence

- **Blocked by:** nothing · **Blocks:** T3 — Add the Dose entity, the DoseAmount value object and the sealed DoseFailure, T9 — Build SCR-03 Dose history, route it, and open it by tapping a Medicine on SCR-01 · **Wave:** 1 (can start immediately).
- **Lane:** own lane.

## Why (user story)

> **As a** Medicine taker
> **I want** to record each Dose I take (which Medicine, the amount in mg, the date and time), as many times as I take it
> **So that** every intake counts towards my later estimates
>
> — `spec.md §4, US-01, verbatim` · full text: [spec.md](../spec.md)

This task gives the Dose amount the same tolerant number parsing and the same trailing-zero display as the Half-life, from one shared place.

## Inlined context

> Input parsing: The amount is trimmed and accepts either `.` or `,` as the decimal separator with any number of decimal places (AC-03). It must parse to a finite number above 0, with no upper limit (2500 is accepted). The parser is pure Dart in `lib/core/text/` and shared with step 2's Half-life
>
> — `sad.md §8, «Input parsing», verbatim` · full text: [sad.md](../sad.md)

> Display formatting: The amount is shown in mg as entered, without trailing zeros (`250`, `0.5`).
>
> — `sad.md §8, «Display formatting», abridged` · full text: [sad.md](../sad.md)

> `core/text/decimal_input.dart` ✱ pure Dart: parses "0.5" or "0,5" to a finite double, moved out of step 2's HalfLife and shared
>
> — `sad.md §5, internal decomposition, verbatim` · full text: [sad.md](../sad.md)

> Today `HalfLife.parse` does `double.tryParse(amountText.trim().replaceAll(',', '.'))` and rejects `null`, non-finite and `<= 0`. `formatAmount(double)` in `medicines/presentation/half_life_format.dart` prints the shortest round-tripping digits, no exponent, no trailing `.0`.
>
> — `lib/features/medicines/domain/half_life.dart + presentation/half_life_format.dart, current code, abridged` · full text: [half_life.dart](../../../../lib/features/medicines/domain/half_life.dart)

> **Hard rule:** **Dependencies point inward:** presentation → domain ← data. `domain/` is pure Dart — no Flutter,
> no drift imports. Only `data/` repositories touch drift; mappers turn rows into entities.
> Validation returns a typed result (a `sealed` failure with a human-readable message) — never
> throws for user-input errors. Unexpected exceptions surface as `AsyncValue.error`.
>
> — `CLAUDE.md, «Layout and layering», verbatim` · full text: [CLAUDE.md](../../../../CLAUDE.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface. Shared pure-Dart functions: `double? parseDecimal(String text)` (trimmed, `,` or `.`, a finite number or `null`; the caller checks `> 0`) · `String formatDecimal(double value)` (moved from `formatAmount`, behaviour unchanged).

## Acceptance criteria

### AC-03 (US-01) — error

> **Given** the Medicine taker is logging a Dose
> **When** they choose no Medicine, or enter an amount that is empty, zero, negative or not a number, and try to save
> **Then** the Dose is not saved, the app explains that a Medicine must be chosen and that the amount must be a positive number of mg (a decimal such as 0.5 or 0,5 is accepted, with either "." or "," as the separator and any number of decimal places; there is no upper limit, so 2500 is accepted), and what they typed stays in the form
>
> — `spec.md §5, AC-03, verbatim` · full text: [spec.md](../spec.md)

### AC-06 (US-02) — happy path

> **Given** "Ibuprofen" has Doses of 250 mg at 08:00 on 1 March, 150 mg at 14:00 on 1 March and 250 mg at 08:00 on 2 March, and "Paracetamol" has one Dose
> **When** the Medicine taker opens the Dose history of "Ibuprofen"
> **Then** they see exactly those three Doses, each with its amount in mg as entered, without trailing zeros (250, 0.5), and its date and time in the phone's local time, newest first: 2 March 08:00, 1 March 14:00, 1 March 08:00. The "Paracetamol" Dose is not listed
>
> — `spec.md §5, AC-06, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Write `test/core/text/decimal_input_test.dart`: `"0.5"`, `" 0,5 "`, `"2500"`, `"250"` parse; `""`, `"abc"`, `"Infinity"`, `"NaN"` return `null`; `formatDecimal` cases moved from `half_life_format_test.dart` (`250.0` → `250`, `0.5`, `1e-7` → `0.0000001`) — `test/core/text/`
- [ ] Create `parseDecimal` and move `formatAmount`'s body (with `_withoutExponent`) to `formatDecimal` — `lib/core/text/decimal_input.dart` (pure Dart, no Flutter import)
- [ ] Make `HalfLife.parse` call `parseDecimal` and keep its `> 0` check — `lib/features/medicines/domain/half_life.dart`
- [ ] Make `formatHalfLife` and the Medicine form use `formatDecimal`; delete `formatAmount` or keep it as a one-line alias — `lib/features/medicines/presentation/`
- [ ] Run the step-2 tests unchanged: they must stay green

## Edge cases

| Case | Behaviour |
|---|---|
| Empty or spaces-only text | `null` → the caller reports its own invalid-amount failure |
| `"1,5"` and `"1.5"` | both 1.5 |
| `"2500"` | 2500 — no upper limit |
| `"Infinity"`, `"NaN"` | `null` (not finite) |
| `250.0` displayed | `250` — no trailing `.0` |

## Definition of Done

- [ ] `test/core/text/decimal_input_test.dart` passes
- [ ] every step-2 Half-life test passes unchanged in what it asserts
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed
