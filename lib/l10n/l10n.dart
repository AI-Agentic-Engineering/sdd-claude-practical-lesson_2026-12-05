/// The app's localized text (docs/adr/0004): the generated [AppLocalizations]
/// for English and Ukrainian, and the helpers every screen uses with it.
///
/// Import this file, not `app_localizations.dart`, in presentation code.
library;

import 'package:flutter/widgets.dart';

import '../core/text/decimal_input.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

extension AppLocalizationsOf on BuildContext {
  /// The text in the phone's language (English when it is not supported).
  AppLocalizations get l10n => AppLocalizations.of(this);
}

extension LocalizedNumbers on AppLocalizations {
  /// [value] as [formatDecimal] writes it, with this language's decimal
  /// separator: "1.5" in English, "1,5" in Ukrainian. [parseDecimal] reads
  /// both back, so a prefilled field re-saves the same value.
  String decimal(double value) =>
      formatDecimal(value).replaceAll('.', decimalSeparator);
}

/// The whole number whose plural form a whole [amount] takes, as an `int`
/// even for amounts past the `int` range: below 1000 the number itself;
/// above it a number with the same last two digits, which is all that the
/// English and Ukrainian plural rules look at there.
int pluralCount(double amount) =>
    amount < 1000 ? amount.toInt() : (amount % 100).toInt() + 100;
