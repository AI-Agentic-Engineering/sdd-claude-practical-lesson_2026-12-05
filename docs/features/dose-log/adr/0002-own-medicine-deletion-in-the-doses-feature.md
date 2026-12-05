---
status: Accepted
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead"]
updated_at: "2026-12-05"
feature_size: "S"
ticket: "roadmap step 3 — dose-log"
---

# 0002 — Own Medicine deletion in the doses feature

- **Status:** Accepted
- **Date:** 2026-12-05
- **Deciders:** MykhailoYarushevskyi (owner) with Claude during the `design` pass

## Context

US-04 deletes a Medicine together with its Doses, after a warning that names how many Doses go with it (AC-12). The rule touches both features. The Medicine row belongs to `medicines` (step 2), while the count and the invariant "every Dose belongs to a registered Medicine" are about Doses. Today the dependency runs one way: `doses` uses `medicines` to let the Medicine taker pick a Medicine and to reference it by id, and `medicines` knows nothing about Doses. Placing the warning in `medicines` would make it ask `doses` for a count, so the two features would depend on each other (sad.md §4, choice 2).

## Decision drivers

- Dependencies point inward, and features talk through domain interfaces and Riverpod providers with no events (CLAUDE.md, P-0002, architecture map § Conventions).
- Only `data/` repositories touch drift (CLAUDE.md § Layout and layering). That rule does not say whose tables, so a feature reading another feature's table would couple it to that table's schema: a renamed `doses` column would silently break `medicines`.
- Spec §6 NFR **Deletion completeness**: 0 Doses left without their Medicine (AC-12, AC-13).
- Step 4 (`estimate`) will read both features. A cycle between `medicines` and `doses` would make that graph harder to reason about.

## Considered options

1. **`doses` owns it.** A `DeleteMedicineWithDoses` use case in `lib/features/doses/domain/` reads the count from `DoseRepository` and deletes through a new `MedicineRepository.delete(id)`. The "Delete Medicine" action and its confirmation live on a `doses` screen.
2. **`medicines` owns it, through a port.** The `medicines` domain declares an interface (for example `MedicineDependents.count(id)`). `doses/data` implements it, and a provider in `lib/app.dart` binds the two. The delete button sits on the step-2 Medicine form (SCR-02).
3. **`medicines` counts the Doses itself.** The medicines repository runs `SELECT count(*) FROM doses WHERE medicine_id = ?`, and the delete button sits on SCR-02.

## Decision outcome

**Chosen:** option 1, `doses` owns Medicine deletion. The dependency stays one-way (`doses` → `medicines`), no new abstraction is needed for a single caller, and the invariant lives in the feature that holds the Doses. Option 3 was the smallest, but it ties `medicines` to the `doses` schema. This ADR therefore adds a rule: a table is read and written only by its own feature's `data/`. The cascade inside SQLite is the database's own action, not a read or write by `medicines` code. It fits ADR-0003: the Dose history screen, which belongs to `doses`, is where the "Delete Medicine" action sits.

Mechanics:
- `lib/features/medicines/domain/medicine_repository.dart` gains `Future<void> delete(String id)`. Its drift implementation is one `DELETE` (ADR-0001 cascades the Doses). `medicines` has no delete UI.
- `lib/features/doses/domain/delete_medicine_with_doses.dart` has two calls: `countDoses(medicineId)` for the warning text ("3 Doses will also be deleted"), and `call(medicineId)` after the confirmation. A Medicine with no Doses is also deleted only after a confirmation (AC-12).
- The confirmation dialog and the action live in `lib/features/doses/presentation/`, on the Dose history screen (ADR-0003). After a deletion the app returns to the Medicines list. Cancelling changes nothing.
- The rule for later features: `doses` may import `medicines/domain` and the Riverpod providers in `medicines/presentation` (the repository `Provider` and the Medicines `StreamProvider`, which CLAUDE.md places there), never its widgets. It routes to `medicines` screens by path. `medicines` never imports `doses`. `estimate` may import both.

## Consequences

**Positive**
- No dependency cycle between features, and no port or binding provider to maintain.
- The deletion rule, its warning and its tests sit next to the Doses they protect.

**Negative**
- An action on a Medicine lives outside the `medicines` feature. Someone reading only `medicines` code will not find the deletion there. The `delete` method's doc comment points to `DeleteMedicineWithDoses`.
- Step 2's repository interface grows by one method that step 2 itself does not call.

**Neutral**
- If a later feature needs to delete Medicines from `medicines` screens, option 2 (a port) can be introduced then without changing the schema.

## Links

- Spec: [[../spec.md]] US-04, AC-12, AC-13
- SAD: [[../sad.md]] §4 (choice 2), §5
- Related ADR: [[0001-delete-doses-with-their-medicine-by-a-foreign-key-cascade]] (how the Doses go), [[0003-open-a-medicines-dose-history-from-the-medicines-list]] (where the action sits), project [P-0002](../../../adr/0002-organise-code-feature-first-with-layers.md) (feature-first layers)
