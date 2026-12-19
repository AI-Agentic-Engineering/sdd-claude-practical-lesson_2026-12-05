import '../../../l10n/l10n.dart';

/// A Remaining amount as the Medicine taker reads it (AC-03, AC-11), in
/// [l10n]'s language (docs/adr/0004): two decimals without trailing zeros,
/// "0 mg" only when no Dose is counted, and words instead of a number below
/// 0.01 mg and above 1,000,000 mg.
///
/// [mg] is the exact sum; the limits apply before rounding.
String formatRemainingAmount(
  AppLocalizations l10n,
  double mg, {
  required int dosesCounted,
}) {
  if (dosesCounted == 0) return l10n.amountMg('0');
  if (mg > 1000000) return l10n.remainingMoreThanMax;
  if (mg < 0.01) return l10n.remainingLessThanMin;
  return l10n.amountMg(l10n.decimal(double.parse(mg.toStringAsFixed(2))));
}
