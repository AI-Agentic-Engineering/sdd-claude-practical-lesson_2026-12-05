---
status: Accepted
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead"]
updated_at: "2026-12-05"
feature_size: "S"
ticket: "roadmap step 3 — dose-log"
---

# 0003 — Open a Medicine's Dose history by tapping it in the Medicines list

- **Status:** Accepted
- **Date:** 2026-12-05
- **Deciders:** MykhailoYarushevskyi (owner) with Claude during the `design` pass

## Context

Step 2 made the Medicines list (SCR-01) the app's home: tapping a Medicine opens the Medicine form in edit mode (SCR-02), routed with `go_router` (MR-0004). MR-0004 left one question to this step: how the Medicines list sits next to the Dose log and the Estimate view. This slice adds a Dose history per Medicine, a Dose form (log and correct), the deletion of a Medicine from a `doses` screen (ADR-0002), and a quick path to log a Dose, because logging must take a median of 15 s or less from a cold start. The navigation shape is seen by both features and by step 4 (sad.md §4, choice 3).

## Decision drivers

- Spec §6 NFR **Time to log a Dose**: ≤ 15 s median, from tapping the app icon on a cold start to the confirmation that the Dose is saved.
- AC-05: with no Medicine, the app sends the Medicine taker to add one and returns to the Dose form with it chosen. The Dose form also opens with the Medicine chosen from its Dose history, or when only one Medicine is registered.
- AC-07: an empty Dose history offers to log the first Dose with that Medicine chosen.
- ADR-0002: the "Delete Medicine" action lives on a `doses` screen.
- MR-0004: features export their routes from `presentation/`, and `lib/app.dart` assembles them.

## Considered options

1. **Medicine-centric drill-down.** The Medicines list stays home. Tapping a Medicine opens its Dose history, which offers "Log a Dose", "Edit Medicine" (to SCR-02) and "Delete Medicine". The list also gets a "Log a Dose" action for the quickest path.
2. **A bottom tab shell now.** A `StatefulShellRoute` with "Medicines" and "Log a Dose" tabs, and step 4 adds "Estimate". The Dose history still opens from a Medicine.
3. **Keep tap-to-edit and add a history icon per row.** SCR-01 is unchanged, each row gets a second tap target for the Dose history, and "Delete Medicine" sits on SCR-02.

## Decision outcome

**Chosen:** option 1, the Medicine-centric drill-down. The Dose history is where the Medicine taker looks for it. The home screen keeps a one-tap path to log a Dose. The "Delete Medicine" action sits naturally on the `doses` screen (ADR-0002), and no tab shell is built before step 4 has a spec for its own screen.

Mechanics (paths are indicative; `tasks` fixes them):
- `/` is SCR-01 Medicines list (step 2). Tapping a Medicine now goes to `/medicines/:id/doses`, its Dose history (`doses` feature). SCR-01 also gets a "Log a Dose" action that goes to `/doses/new`.
- `/medicines/:id/doses` is the Dose history: newest first, with "Log a Dose" (to `/doses/new?medicine=:id`, Medicine chosen), "Edit Medicine" (to `/medicines/:id/edit`, step-2 SCR-02) and "Delete Medicine" (ADR-0002, then back to `/`). Its empty state offers "Log the first Dose" with the Medicine chosen (AC-07).
- `/doses/new` is the Dose form in log mode. With exactly one Medicine registered, it is chosen. With none, the form is not shown: a message offers "Add a Medicine", which pushes `/medicines/new` and waits for the new Medicine's id, then shows the Dose form with that Medicine chosen (AC-05).
- `/doses/:doseId/edit` is the Dose form in correct mode, with "Delete Dose" and its confirmation (AC-09 – AC-11).
- `medicines` navigates to `doses` screens **by path only** (path constants in `lib/core/routing/`), never by importing `doses` code, which keeps ADR-0002's one-way dependency.
- Where the Estimate view goes is step 4's decision, on top of this router.

## Consequences

**Positive**
- A simple screen stack with no shell. Each screen has one job, and the history, its actions and the deletion stay together.
- Cold start → "Log a Dose" on the home screen → amount → save is the shortest path. With one Medicine it needs no picker.

**Negative**
- It changes step 2's designed behaviour: tapping a Medicine no longer opens the edit form directly. Editing a Medicine is one more tap, from its Dose history. The step-2 SAD and ux-flows still describe tap-to-edit (sad.md §11).
- The step-2 add form must return the new Medicine's id when it pops (today MR-0004 returns only a "saved" result) for the AC-05 return path.

**Neutral**
- A tab shell (option 2) can still be added in step 4 by wrapping these routes in a `StatefulShellRoute`, without moving any screen.

## Links

- Spec: [[../spec.md]] US-01 – US-04, AC-05, AC-07, AC-09 – AC-12; §6 Time to log a Dose
- SAD: [[../sad.md]] §4 (choice 3), §5, §6
- Related ADR: [[0002-own-medicine-deletion-in-the-doses-feature]], medicines-register [MR-0004](../../medicines-register/adr/0004-route-screens-with-go-router.md) (go_router)
