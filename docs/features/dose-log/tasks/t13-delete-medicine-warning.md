---
id: T13
title: "Add Delete Medicine with its SCR-06 warning to the Dose history"
layer: "ui"
deps: ["T9"]
blocks: ["T14"]
acs: ["AC-12", "AC-13"]
files_hint: ["lib/features/doses/presentation/dose_history_screen.dart", "test/features/doses/presentation/dose_history_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "S"
context_budget: "S"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-12; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T13 — Add Delete Medicine with its SCR-06 warning to the Dose history

## Place in the sequence

- **Blocked by:** T9 — Build SCR-03 Dose history, route it, and open it by tapping a Medicine on SCR-01 · **Blocks:** T14 — Add end-to-end widget tests through the real app for the dose flows, and the no-network-package guard · **Wave:** 7 (after its last dependency).
- **Lane:** shares `lib/features/doses/presentation/dose_history_screen.dart` with T9; shares `lib/features/doses/presentation/dose_history_screen.dart` with T10; shares `lib/features/doses/presentation/dose_history_screen.dart` with T12 — serialized.

## Why (user story)

> **As a** Medicine taker
> **I want** to delete a Medicine I no longer track, after being warned that its Doses go with it
> **So that** my list stays tidy without leaving Doses that belong to nothing
>
> — `spec.md §4, US-04, verbatim` · full text: [spec.md](../spec.md)

This task puts the warned, confirmed Medicine deletion where the Medicine taker sees its Doses.

## Inlined context

> SCR-06 Delete Medicine warning: A dialog warning that the Medicine and its Doses will be deleted, naming how many ("its 3 Doses will also be deleted"). With no Doses it still asks to confirm deleting the Medicine (AC-12). Confirm → SCR-01 without the Medicine. Cancel → SCR-03, nothing changed.
>
> — `ux-flows.md §Screen inventory, SCR-06, verbatim` · full text: [ux-flows.md](../ux-flows.md)

> The confirmation dialog and the action live in `lib/features/doses/presentation/`, on the Dose history screen (ADR-0003). After a deletion the app returns to the Medicines list. Cancelling changes nothing.
>
> — `adr/0002, Decision outcome «Mechanics», verbatim` · full text: [ADR-0002](../adr/0002-own-medicine-deletion-in-the-doses-feature.md)

Use `deleteMedicineWithDosesProvider` (T8): read `countDoses` when the dialog opens, call it on confirm, then `context.go(AppPaths.list)`. Navigate before the history stream reports the Medicine missing, or make the missing-Medicine redirect (T9) harmless here.

**Fallback:** insufficient or contradicted by the code → read the named file in full ([spec.md](../spec.md) · [sad.md](../sad.md) · [data-model.md](../data-model.md) · [ux-flows.md](../ux-flows.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes. (The cascade from T4 removes the Doses.)

## API contract

Internal — no API surface.

## Acceptance criteria

### AC-12 (US-04) — domain invariant

> **Given** "Ibuprofen" has three logged Doses
> **When** the Medicine taker deletes "Ibuprofen"
> **Then** the app first warns that its 3 Doses will also be deleted, because every Dose belongs to a registered Medicine. It removes "Ibuprofen" and its Doses only after they confirm; if they cancel, nothing changes. A Medicine with no Doses is also deleted only after they confirm
>
> — `spec.md §5, AC-12, verbatim` · full text: [spec.md](../spec.md)

### AC-13 (US-04) — cross-context

> **Given** the Medicine taker has deleted "Ibuprofen" with its Doses, and "Paracetamol" has Doses of its own
> **When** they register a new Medicine named "Ibuprofen" and open its Dose history
> **Then** the history is empty, because the old Doses were deleted with the old Medicine and do not come back. The Doses of "Paracetamol" are unchanged
>
> — `spec.md §5, AC-13, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] Extend `dose_history_screen_test.dart`: warning names "3 Doses" (and "1 Dose" singular); with 0 Doses it still asks; cancel keeps everything; confirm lands on SCR-01 without the Medicine and Paracetamol's Doses unchanged
- [ ] Add the action and the SCR-06 dialog — `dose_history_screen.dart`

## Edge cases

| Case | Behaviour |
|---|---|
| Medicine with no Doses | dialog asks to confirm deleting the Medicine, no count |
| 1 Dose | singular wording |
| Cancel | history unchanged |

## Definition of Done

- [ ] `flutter test test/features/doses/presentation/dose_history_screen_test.dart` passes
- [ ] every Hard Rule inlined above still holds
- [ ] `flutter analyze` clean and `dart format --set-exit-if-changed .` reports 0 changed
