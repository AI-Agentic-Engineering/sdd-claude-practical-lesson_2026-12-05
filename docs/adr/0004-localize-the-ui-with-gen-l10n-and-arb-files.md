---
status: Accepted
owner: "MykhailoYarushevskyi"
reviewers: []
updated_at: "2026-12-19"
feature_size: "S"
ticket: "owner request, 2026-12-19: translate the app into Ukrainian, following the phone's language"
---

# 0004 — Localize the UI with gen-l10n and ARB files; English and Ukrainian

- **Status:** Accepted
- **Date:** 2026-12-19
- **Deciders:** MykhailoYarushevskyi (owner), with Claude

## Context

Every screen was written with English text in the widgets. The owner asked for the whole UI (buttons, messages and the approximation notice) in Ukrainian, chosen by the phone's language. Some text is more than a fixed string: Ukrainian nouns change form with the number (1 година, 2 години, 5 годин; 1 дозу, 2 дози, 5 доз), and Ukrainian writes decimals with a comma ("1,5 мг"). The validation messages are produced in `domain/`, which must stay pure Dart (ADR-0002).

## Decision drivers

- The app follows the phone's language with no setting of its own, and falls back to English.
- Plurals and decimals are correct in Ukrainian, not just the words.
- `domain/` stays free of Flutter imports (ADR-0002).
- Adding a third language later should mean adding one file.

## Considered options

1. **`flutter_localizations` + `gen-l10n` with ARB files.** This is Flutter's own tooling: ICU plurals, typed getters, and Material/Cupertino text (dialogs, date pickers) in the same language.
2. **A hand-written `Map<String, String>` per language.** It needs no code generation, but has no plural rules, no compile-time check of keys and no Material integration.
3. **A third-party package (easy_localization, slang).** Also works, but adds a dependency for what the SDK already does.

## Decision outcome

**Chosen: option 1.**

- The ARB files are in `lib/l10n/`: `app_en.arb` is the template and `app_uk.arb` the translation. `l10n.yaml` configures `flutter gen-l10n`. The generated `app_localizations*.dart` files are committed, like drift's `*.g.dart`.
- `App` uses `AppLocalizations.localizationsDelegates` and `supportedLocales` (English first, so English is the fallback). iOS lists `en` and `uk` in `CFBundleLocalizations`, so that it reports Ukrainian to the app.
- Presentation code imports `lib/l10n/l10n.dart`, which provides `context.l10n`, `AppLocalizations.decimal(value)` (`formatDecimal` with the language's separator) and `pluralCount`.
- **Validation messages:** the domain failures keep their English `message`, which stays the domain's own wording. Screens show `medicineFailureText` / `doseFailureText` from `presentation/`, an exhaustive `switch` over the sealed failure.
- **Numbers:** shown with the language's decimal separator and unit ("1,5 мг"). Input already accepts `.` and `,` (`parseDecimal`), so a prefilled field shown as "1,5" saves the same value.
- **Plurals:** a whole-number Half-life uses an ICU plural, and a fractional one has its own message (Ukrainian takes the genitive singular, "1,5 години"; English the plural, "0.5 hours"). For amounts of 1000 and above, `pluralCount` passes a number with the same last two digits, so amounts past the `int` range still get the right form.

## Consequences

**Positive**
- The whole UI, including Material's dialogs and date/time pickers, follows the phone's language.
- A missing translation is caught by a test (`test/l10n/l10n_test.dart` compares the ARB keys) and by the analyzer.

**Negative**
- Every new user-visible string needs an entry in both ARB files.
- The English failure texts exist twice: in the domain `message` and in `app_en.arb`. A test checks that they match.
- The launcher name (Android `android:label`, iOS `CFBundleDisplayName`) is still English only. Localizing it is a separate, platform-specific change.
