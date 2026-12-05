---
status: Accepted
owner: "MykhailoYarushevskyi"
reviewers: ["Tech Lead"]
updated_at: "2026-12-05"
feature_size: "S"
ticket: "roadmap step 2 — medicines-register"
---

# 0002 — Enforce unique names with a normalised name key and a unique index

- **Status:** Accepted
- **Date:** 2026-12-05
- **Deciders:** MykhailoYarushevskyi (owner) with Claude during the `design` pass

## Context

The glossary invariant says that a Medicine name is unique among the Medicine taker's Medicines, regardless of letter case (CONTEXT.md). Surrounding spaces are ignored: "ibuprofen " collides with "Ibuprofen" (AC-04). A Medicine may still change the letter case of its own name: renaming "Ibuprofen" to "IBUPROFEN" is allowed, while renaming "Paracetamol" to "IBUPROFEN" is refused (AC-08). The owner writes in Ukrainian, so names may be in Cyrillic ("Ібупрофен"). The enforcement mechanism shapes the `medicines` table, so changing it later is a migration (sad.md §4, choice 2).

## Decision drivers

- CONTEXT.md invariant: names are unique regardless of letter case.
- AC-04, AC-08: a friendly "already exists" explanation, while allowing a Medicine to change the case of its own name.
- spec §6 NFR: 100% of the validation reference cases pass.
- AC-05: the list is sorted by name regardless of letter case.
- Quality goal 1 (sad.md §1): data integrity.

## Considered options

1. **A normalised name key with a UNIQUE index.** The domain computes `nameKey = name.trim().toLowerCase()` (Unicode-aware Dart lowercasing) and stores it in its own column with a UNIQUE index. The domain checks the key through the repository before saving, and the index is the backstop.
2. **`COLLATE NOCASE` UNIQUE index on `name`.** SQLite's built-in case-insensitive comparison on the name column, with no extra column.
3. **Domain check only.** The domain compares the new key with the existing names, and the database has no constraint.

## Decision outcome

**Chosen:** option 1, a normalised name key with a UNIQUE index. Option 2 fails the invariant for Cyrillic names, because SQLite `NOCASE` folds only ASCII A–Z, so "Ібупрофен" and "ібупрофен" would both be accepted. Option 3 leaves the invariant guarded only by code, so any future write path (an import, or step 3's code) could bypass it unnoticed. With option 1 both the domain and the database hold the invariant, for any alphabet.

Mechanics:
- The stored `name` is the **trimmed** name, with inner spaces as typed. This answers ux-flows assumption 7.
- **Add:** a duplicate exists when any Medicine has the same key. **Edit:** a duplicate exists when a *different* Medicine (another id) has the key, so an own-case rename passes (AC-08).
- The domain's check returns a typed `sealed` failure (`duplicateName`). If the index still rejects a write, the repository maps the UNIQUE violation to the same failure instead of throwing. This should not happen for a single user.
- The list is ordered by `name_key`.

## Consequences

**Positive**
- The invariant holds for Latin and Cyrillic names alike, and is enforced twice: the domain check and the database index.
- The list sort and the duplicate check use the same normalisation, so they cannot disagree.

**Negative**
- `name_key` is derived from `name` and must be rewritten on every name change. This happens in one place, the `data/` repository mapper, and a repository test covers it.
- Sorting by the lowercase key uses Unicode code-point order, not Ukrainian alphabetical order: "і", "ї", "є" and "ґ" sort after "я". This is accepted debt (sad.md §11).

**Neutral**
- Unicode normalisation (for example a precomposed "é" vs "e" plus an accent) is not applied, so two such spellings count as different names. This is acceptable for typed medicine names. Adding NFC normalisation later means recomputing the key for existing rows.
- `data-model` names the column and the index. This ADR fixes the mechanism.

## Links

- Spec: [[../spec.md]] US-01, US-03, AC-03, AC-04, AC-05, AC-08
- SAD: [[../sad.md]] §4 (choice 2), §11
- Related ADR: [[0001-store-half-life-as-entered-amount-and-unit]] (same `medicines` table)
