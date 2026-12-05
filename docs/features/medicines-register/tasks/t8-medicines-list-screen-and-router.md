---
id: T8
title: "Route the app with go_router and build SCR-01 Medicines list (sorted list, empty state, saved confirmation)"
layer: "ui"
deps: ["T7"]
blocks: ["T9"]
acs: ["AC-05", "AC-06", "AC-11"]
files_hint: ["pubspec.yaml", "pubspec.lock", "lib/app.dart", "lib/features/medicines/presentation/medicines_routes.dart", "lib/features/medicines/presentation/medicines_list_screen.dart", "lib/features/medicines/presentation/half_life_format.dart", "test/app_boots_test.dart", "test/features/medicines/presentation/medicines_list_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-05; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T8 — Route the app with go_router and build SCR-01 Medicines list

## Place in the sequence

- **Blocked by:** T7 — providers · **Blocks:** T9 — SCR-02 form · **Wave:** 6.
- **Lane:** shares `lib/features/medicines/presentation/medicines_routes.dart` with T9 — serialized; shares `pubspec.yaml` with T2 and T3.

## Why (user story)

> **As a** Medicine taker
> **I want** to see all the Medicines I registered, each with its Half-life, in one list
> **So that** I can check at a glance what I track and that every Half-life is right
>
> — `spec.md §4, US-02, verbatim` · full text: [spec.md](../spec.md)

This task delivers the app's home screen and the router every later feature adds its routes to.

## Inlined context

> SCR-01 Medicines list — The app's home. Shows every registered Medicine with its Half-life, in the unit entered, sorted by name ignoring letter case. When nothing is registered, it shows an empty state with a shortcut to add the first Medicine. Entry: app launch; return from SCR-02 after a save (with a confirmation) or after leaving without saving. Exit: to SCR-02 in add mode (the add action, or the empty-state shortcut); to SCR-02 in edit mode (tapping a Medicine). […] The add action is always available on the list, and the empty state also offers its own shortcut.
>
> — `ux-flows.md §Screen inventory SCR-01 + assumption 6, abridged` · full text: [ux-flows.md](../ux-flows.md) (no `screens.md` for this feature)

> Routes: `/` → SCR-01 Medicines list; `/medicines/new` → SCR-02 in add mode; `/medicines/:id/edit` → SCR-02 in edit mode. `lib/features/medicines/presentation/` exports its `GoRoute` list. `lib/app.dart` assembles every feature's routes into one `GoRouter`, exposed through a Riverpod `Provider` so tests can override the initial location. The form returns a "saved" result when it pops: `context.push<…>()` resolves with it, and the list shows the confirmation. The `go_router` version is pinned in `pubspec.yaml` at `implement` time: the latest release compatible with Flutter 3.41.
>
> — `adr/0004-route-screens-with-go-router.md, Decision outcome «Mechanics», abridged` · full text: [ADR-0004](../adr/0004-route-screens-with-go-router.md)

> **Display formatting:** The Half-life is shown as amount plus unit, singular or plural ("1 day", "2 hours"), and drops a trailing ".0" (ADR-0001). Names are rendered as plain `Text`, never interpreted as markup. **Internationalisation:** A single UI language, English, with strings kept per screen.
>
> — `sad.md §8, «Display formatting» + «Internationalisation», abridged` · full text: [sad.md](../sad.md)

> **Reuse:** compose from Material 3 and the one `ThemeData` in `lib/app.dart`; `lib/core/widgets/` is empty; this is the first UI precedent. No `docs/design-system.md` exists.
>
> — `architecture-map.md §Frontend / UI foundation, abridged` · full text: [architecture-map.md](../../../architecture-map.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([ux-flows.md](../ux-flows.md) · [sad.md](../sad.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface. Reads `medicinesProvider` (T7). Route paths `/`, `/medicines/new`, `/medicines/:id/edit` (the last two are filled in by T9).

## Acceptance criteria

### AC-05 — happy path

> **Given** the Medicine taker has registered "paracetamol" (Half-life 2 hours), "Ibuprofen" (Half-life 2 hours) and "Amiodarone" (Half-life 58 days)
> **When** they open their list of Medicines
> **Then** they see all three, each with its Half-life in the unit they entered, sorted by name regardless of letter case: "Amiodarone", "Ibuprofen", "paracetamol"
>
> — `spec.md §5, AC-05, verbatim` · full text: [spec.md](../spec.md)

### AC-06 — happy path (empty list)

> **Given** the Medicine taker has not registered any Medicine
> **When** they open their list of Medicines
> **Then** the app tells them no Medicine is registered yet and lets them go straight to adding the first one
>
> — `spec.md §5, AC-06, verbatim` · full text: [spec.md](../spec.md)

### AC-11 — happy path

> **Given** the Medicine taker has saved Medicines
> **When** they close the app completely (or the phone restarts) and open it again
> **Then** all their Medicines are still in the list, with the same names and Half-lives
>
> — `spec.md §5, AC-11, verbatim` · full text: [spec.md](../spec.md)

This task owns the UI side of AC-11: the app opens on SCR-01 showing what the repository holds.

## Checklist

- [ ] add `go_router` to `pubspec.yaml` (latest compatible with Flutter 3.41; `flutter pub get` + `flutter analyze` clean)
- [ ] `lib/app.dart` — `routerProvider` (`Provider<GoRouter>`), `MaterialApp.router`; keep the one `ThemeData`; remove the placeholder `HomeScreen`
- [ ] `lib/features/medicines/presentation/medicines_routes.dart` — path constants + `GoRoute('/')` → `MedicinesListScreen`
- [ ] `lib/features/medicines/presentation/half_life_format.dart` — "1 day", "2 hours", "1.5 hours", no trailing ".0"
- [ ] `lib/features/medicines/presentation/medicines_list_screen.dart` — list, empty state + shortcut, always-visible add action, tap → edit path; awaits `context.push<bool>` and shows a "saved" `SnackBar` on `true`; loading / `AsyncValue.error` states
- [ ] update `test/app_boots_test.dart`; add `test/features/medicines/presentation/medicines_list_screen_test.dart` with provider overrides

## Edge cases

| Case | Behaviour |
|---|---|
| no Medicines | "No Medicine registered yet" + a shortcut to `/medicines/new` |
| 1 day / 2 hours / 1.5 hours / 58 days | rendered exactly so |
| name with `<b>`, emoji, 100 characters | shown as plain text, no overflow error |
| stream error | error message shown, no crash |

## Definition of Done

- [ ] widget tests pass for AC-05 (order + units), AC-06 (empty state + shortcut), AC-11 (list shows seeded Medicines on start); formatter unit test passes
- [ ] `app_boots_test.dart` passes with `MaterialApp.router`
- [ ] `flutter analyze`, `dart format --set-exit-if-changed .`, `flutter test`, `flutter build apk --debug` clean
