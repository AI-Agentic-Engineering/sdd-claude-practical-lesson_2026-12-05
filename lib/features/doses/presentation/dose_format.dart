import '../../../l10n/l10n.dart';
import '../domain/dose_amount.dart';

/// A Dose amount as entered, without trailing zeros, in [l10n]'s language:
/// "250 mg", "0.5 mg"; "0,5 мг" (sad.md §8 Display formatting,
/// docs/adr/0004).
String formatDoseAmount(AppLocalizations l10n, DoseAmount amount) =>
    l10n.amountMg(l10n.decimal(amount.mg));
