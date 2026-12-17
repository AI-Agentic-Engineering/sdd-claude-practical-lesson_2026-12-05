---
status: Accepted
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead"]
updated_at: "2026-12-05"
feature_size: "S"
ticket: "roadmap step 2 — medicines-register"
---

# 0001 — Store the Half-life as the entered amount and unit

- **Status:** Accepted
- **Date:** 2026-12-05
- **Deciders:** MykhailoYarushevskyi (owner) with Claude during the `design` pass

## Context

The Medicine taker enters a Half-life as a positive number of hours or days, usually read from the leaflet (spec §1). The list must show it in the unit they entered: "2 hours" and "58 days" (AC-05). Step 4 (Estimate view) will turn the same Half-life into elapsed time for the half-life formula, so the representation chosen here is read by two modules, `medicines` and `estimate`. Changing it after Medicines are stored means a data migration (sad.md §4, choice 1).

## Decision drivers

- AC-05: each Half-life is shown "in the unit they entered".
- spec §6 NFR: 100% of the validation reference cases pass (AC-02: empty, zero, negative or text is rejected).
- Quality goal 1 (sad.md §1): data integrity, meaning there is one source of truth for a value the Medicine taker typed.
- The cross-module contract with `estimate` (architecture map: `estimate` reads the `medicines` repository).

## Considered options

1. **The amount and unit as entered.** A value object `HalfLife(amount, unit)` with `unit ∈ {hours, days}` is stored as a number column plus a unit column. It converts to elapsed time on demand.
2. **A canonical duration plus a display unit.** The duration is stored once in seconds, ready for the maths, together with the unit to display it in. The shown number is computed back (seconds ÷ unit factor).

(Storing only a canonical duration without a unit was not considered: AC-05 already excludes it.)

## Decision outcome

**Chosen:** option 1, the amount and unit as entered. The stored value is exactly what the Medicine taker typed, so AC-05 holds by construction and no floating-point round trip can change the displayed number. The conversion to elapsed time lives in one place, `HalfLife` in `lib/features/medicines/domain/`, which step 4 calls instead of re-implementing it.

## Consequences

**Positive**
- The list shows "1.5 hours" or "58 days" exactly as typed, with no rounding artefacts.
- There is one source of truth. Its validation (positive, finite) lives in the `HalfLife` value object's factory, which returns a typed failure (CLAUDE.md validation convention).
- Adding a unit later (for example minutes) is a new enum value plus one conversion factor.

**Negative**
- Every consumer must go through `HalfLife`'s conversion. Reading the raw columns and assuming hours would be a bug (covered by a step 4 test).
- Sorting or filtering by Half-life in SQL would need a computed expression. No AC asks for it.

**Neutral**
- The amount is a floating-point number. Display formatting must drop a trailing ".0" ("2 hours", not "2.0 hours"). This is a `presentation/` formatting rule.
- `data-model` fixes the exact column names and types. This ADR fixes only the shape: amount plus unit, no canonical duration.

## Notes

- **2026-12-17:** the conversion is now `HalfLife.hours`, a double-precision number of hours. It replaced `HalfLife.elapsed`, whose `Duration` could not hold every accepted Half-life ([estimate-view ADR-0002](../../estimate-view/adr/0002-compute-remaining-amounts-in-double-precision-hours.md)). The decision above is unchanged: the Half-life is stored as entered, and `HalfLife` holds its only conversion.

## Links

- Spec: [[../spec.md]] US-01, US-02, AC-02, AC-05
- SAD: [[../sad.md]] §4 (choice 1)
- Related ADR: project [P-0003](../../../adr/0003-persist-locally-in-sqlite-via-drift.md) (drift/SQLite)
