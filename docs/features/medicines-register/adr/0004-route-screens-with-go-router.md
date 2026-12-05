---
status: Accepted
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead"]
updated_at: "2026-12-05"
feature_size: "S"
ticket: "roadmap step 2 — medicines-register"
---

# 0004 — Route screens with go_router

- **Status:** Accepted
- **Date:** 2026-12-05
- **Deciders:** MykhailoYarushevskyi (owner) with Claude during the `design` pass

## Context

This slice brings the app's first real screens: SCR-01 Medicines list (the home) and SCR-02 Medicine form, in add and edit modes ([ux-flows](../ux-flows.md)). Navigation is one level deep: list → form → back to the list, with a "saved" confirmation shown on return. ux-flows left one question to `design`: how the list will sit next to the Dose log and the Estimate view (steps 3–4). Whatever routing approach is chosen now is inherited by every later feature (sad.md §4, choice 5).

## Decision drivers

- The ux-flows navigation shape: the list is home, the form is full-screen in two modes, the list shows a confirmation after a save, and leaving silently discards input (AC-10).
- Steps 3–4 will add their own top-level screens, so features must be able to register routes without editing each other's code (P-0002, feature-first).
- Widget tests must be able to open a screen directly (CLAUDE.md § Tests).

## Considered options

1. **Imperative `Navigator.push` now, shell decided in step 3.** SCR-01 is `MaterialApp.home`, and the form is pushed with `MaterialPageRoute`. There is no new dependency.
2. **`go_router` now.** Declarative routes are assembled into `MaterialApp.router`. A shell route for tabs can be added when step 3 needs it.

## Decision outcome

**Chosen:** option 2, `go_router` now. The owner preferred to fix the routing approach once, in the first UI slice, so that steps 3–4 only add routes (and a shell route if they choose tabs) instead of restructuring the home screen.

Mechanics:
- Routes: `/` → SCR-01 Medicines list; `/medicines/new` → SCR-02 in add mode; `/medicines/:id/edit` → SCR-02 in edit mode, loading the Medicine by id.
- `lib/features/medicines/presentation/` exports its `GoRoute` list. `lib/app.dart` assembles every feature's routes into one `GoRouter`, exposed through a Riverpod `Provider` so tests can override the initial location.
- The form returns a "saved" result when it pops: `context.push<…>()` resolves with it, and the list shows the confirmation. Leaving with back or cancel pops without a result, and nothing is saved (AC-10).
- An edit route whose id no longer exists returns to the list. Deletion arrives in step 3.
- The `go_router` version is pinned in `pubspec.yaml` at `implement` time: the latest release compatible with Flutter 3.41.

## Consequences

**Positive**
- Steps 3–4 add routes (and a `StatefulShellRoute` if they choose tabs) without touching `medicines` code.
- Widget tests can start at any path, for example `/medicines/<id>/edit`, by overriding the router provider.

**Negative**
- One more dependency, and some boilerplate for only two screens.
- Returning a result from a pushed route is a little more ceremony than with `Navigator.push`.

**Neutral**
- Deep links and URL-based navigation come for free but are not needed by an offline app for one person.
- Whether the Medicines list becomes a tab next to the Dose log and the Estimate view stays a step 3 design decision. This ADR fixes only the router.

## Links

- Spec: [[../spec.md]] US-01, US-02, US-03, AC-01, AC-06, AC-07, AC-10
- SAD: [[../sad.md]] §4 (choice 5), §5
- Related ADR: project [P-0001](../../../adr/0001-build-a-flutter-app-with-riverpod.md) (Flutter + Riverpod), [P-0002](../../../adr/0002-organise-code-feature-first-with-layers.md) (feature-first)
