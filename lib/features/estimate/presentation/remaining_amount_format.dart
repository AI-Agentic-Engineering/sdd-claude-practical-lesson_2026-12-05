import '../../../core/text/decimal_input.dart';

/// A Remaining amount as the Medicine taker reads it (AC-03, AC-11): two
/// decimals without trailing zeros, "0 mg" only when no Dose is counted, and
/// words instead of a number below 0.01 mg and above 1,000,000 mg.
///
/// [mg] is the exact sum; the limits apply before rounding.
String formatRemainingAmount(double mg, {required int dosesCounted}) {
  if (dosesCounted == 0) return '0 mg';
  if (mg > 1000000) return 'more than 1,000,000 mg';
  if (mg < 0.01) return 'less than 0.01 mg';
  return '${formatDecimal(double.parse(mg.toStringAsFixed(2)))} mg';
}
