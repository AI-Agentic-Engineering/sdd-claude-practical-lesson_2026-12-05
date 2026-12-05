---
id: T9
title: "Build SCR-02 Medicine form (add and edit modes) and its routes"
layer: "ui"
deps: ["T7", "T8"]
blocks: ["T10"]
acs: ["AC-01", "AC-02", "AC-03", "AC-04", "AC-07", "AC-08", "AC-08b", "AC-10"]
files_hint: ["lib/features/medicines/presentation/medicine_form_screen.dart", "lib/features/medicines/presentation/medicines_routes.dart", "test/features/medicines/presentation/medicine_form_screen_test.dart"]
owner: "MykhailoYarushevskyi"
estimate: "M"
context_budget: "M"
status: "done"
step: "COMMIT"
---

<!-- Inline is a snapshot taken 2026-12-05; the source always wins. To the executing agent: work from
what is inlined here. If a slice is insufficient, ambiguous, or contradicts the code, open the named
file for the full text and follow that. Do not invent the missing part. -->

# T9 — Build SCR-02 Medicine form (add and edit modes)

## Place in the sequence

- **Blocked by:** T7 — providers, T8 — router + SCR-01 · **Blocks:** T10 — end-to-end flow tests · **Wave:** 7.
- **Lane:** shares `medicines_routes.dart` with T8 — serialized after it.

## Why (user story)

> **As a** Medicine taker
> **I want** to add a Medicine with its name and Half-life
> **So that** the app can later estimate how much of it stays in my body
>
> — `spec.md §4, US-01, verbatim` · full text: [spec.md](../spec.md) (the same screen serves US-03 «Correct a medicine»)

This task delivers the one form through which Medicines are added and corrected.

## Inlined context

> SCR-02 Medicine form — Enter a new Medicine (add mode) or change an existing one (edit mode): the name and the Half-life, a positive number of hours or days. Explains a rejected save on the form and keeps the input. […] **One form, two modes:** add mode starts empty. Edit mode starts filled with the Medicine's current values. Both modes run the same checks and give the same explanations. **Leaving without saving:** the phone's back gesture or button, or the form's own cancel, returns to the list and discards what was typed. The app does not ask "discard changes?" first. **Errors stay on the form.** **After a successful save**, the app returns to SCR-01, shows a short "saved" confirmation. Full-screen form, not a dialog.
>
> — `ux-flows.md §Screen inventory SCR-02 + §Platform decisions, abridged` · full text: [ux-flows.md](../ux-flows.md) (no `screens.md` for this feature)

> `/medicines/new` → SCR-02 in add mode; `/medicines/:id/edit` → SCR-02 in edit mode, loading the Medicine by id. The form returns a "saved" result when it pops […]. Leaving with back or cancel pops without a result, and nothing is saved (AC-10). An edit route whose id no longer exists returns to the list.
>
> — `adr/0004-route-screens-with-go-router.md, Decision outcome «Mechanics», abridged` · full text: [ADR-0004](../adr/0004-route-screens-with-go-router.md)

> Field failures are **collected, not fail-fast**, so the name and Half-life explanations can show together. A duplicate is its own failure. An unexpected exception becomes `AsyncValue.error`: the form shows a generic "couldn't save" message and keeps the input. The Half-life amount accepts either `.` or `,` as the decimal separator.
>
> — `sad.md §8, «Validation and errors» + «Input parsing», abridged` · full text: [sad.md](../sad.md)

> **Reuse:** Material 3 widgets (`TextFormField`, `SegmentedButton` or radio for hours/days, `FilledButton`) under the one `ThemeData`; no new styling system; `lib/core/widgets/` is empty.
>
> — `architecture-map.md §Frontend / UI foundation, abridged` · full text: [architecture-map.md](../../../architecture-map.md)

**Fallback:** insufficient or contradicted by the code → read the named file in full ([ux-flows.md](../ux-flows.md) · [sad.md](../sad.md) · [adr/](../adr/)) and follow it. Do not guess.

## Data delta

No DB changes.

## API contract

Internal — no API surface. Reads `medicineByIdProvider(id)` and the form notifier from T7; pops with `true` on a successful save.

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

### AC-10 — happy path (leaving without saving)

> **Given** the Medicine taker has started adding a Medicine or changing "Ibuprofen"
> **When** they leave the form without saving
> **Then** nothing is added and "Ibuprofen" keeps its previous values
>
> — `spec.md §5, AC-10, verbatim` · full text: [spec.md](../spec.md)

## Checklist

- [ ] `lib/features/medicines/presentation/medicine_form_screen.dart` — name field, Half-life amount field (decimal keyboard), hours/days selector, save + cancel; edit mode prefilled from `medicineByIdProvider`; per-field error text from the failure list; `DuplicateName` shown on the name field; generic "Couldn't save" on `AsyncValue.error`; pop `true` on success, pop without result on cancel/back
- [ ] `lib/features/medicines/presentation/medicines_routes.dart` — add `/medicines/new` and `/medicines/:id/edit` (unknown id → redirect to `/`)
- [ ] `test/features/medicines/presentation/medicine_form_screen_test.dart` — widget tests per AC above with provider overrides (in-memory DB)

## Edge cases

| Case | Behaviour |
|---|---|
| name blank and Half-life `0` | both field errors shown at once, input kept |
| Half-life `"1,5"` | saved as 1.5 |
| edit route with an unknown id | back on `/` (SCR-01) |
| store write throws | "Couldn't save" message, input kept, no pop |
| back gesture with typed input | no prompt, pop without result, nothing written |

## Definition of Done

- [ ] `medicine_form_screen_test.dart` passes for AC-01, AC-02, AC-03, AC-04, AC-07, AC-08 (both halves), AC-08b, AC-10
- [ ] no Medicine name written to logs; names rendered as plain `Text`
- [ ] `flutter analyze`, `dart format --set-exit-if-changed .`, `flutter test`, `flutter build apk --debug` clean
