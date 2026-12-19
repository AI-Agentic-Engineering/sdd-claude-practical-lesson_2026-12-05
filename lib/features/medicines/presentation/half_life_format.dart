import '../../../core/text/decimal_input.dart';
import '../../../l10n/l10n.dart';
import '../domain/half_life.dart';

/// The Half-life amount as typed (ADR-0001) — see [formatDecimal].
String formatAmount(double amount) => formatDecimal(amount);

/// A Half-life in the unit it was entered in, in [l10n]'s language:
/// "1 day", "2 hours", "1.5 hours"; "1 день", "2 години", "1,5 години"
/// (sad.md §8 Display formatting, docs/adr/0004).
String formatHalfLife(AppLocalizations l10n, HalfLife halfLife) {
  final amount = halfLife.amount;
  final text = l10n.decimal(amount);
  final whole = amount == amount.truncateToDouble();
  return switch (halfLife.unit) {
    HalfLifeUnit.hours =>
      whole
          ? l10n.halfLifeHours(pluralCount(amount), text)
          : l10n.halfLifeHoursFraction(text),
    HalfLifeUnit.days =>
      whole
          ? l10n.halfLifeDays(pluralCount(amount), text)
          : l10n.halfLifeDaysFraction(text),
  };
}
