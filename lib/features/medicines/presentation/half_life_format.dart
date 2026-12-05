import '../domain/half_life.dart';

/// The amount as typed, in plain decimal digits without a trailing ".0"
/// ("2", "1.5", "0.0000001", "100000000000000000000") (ADR-0001).
///
/// Uses the shortest digits that parse back to the same value, never an
/// exponent and never an integer cap, so the edit form's prefilled text
/// re-saves the stored Half-life unchanged.
String formatAmount(double amount) {
  final text = _withoutExponent(amount.toString());
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}

/// Rewrites Dart's exponent form ("1e-7", "1.5e+22") as plain digits.
String _withoutExponent(String text) {
  final e = text.indexOf('e');
  if (e < 0) return text;
  final sign = text.startsWith('-') ? '-' : '';
  final mantissa = text.substring(sign.length, e);
  final exponent = int.parse(text.substring(e + 1));
  final point = mantissa.indexOf('.');
  final digits = mantissa.replaceAll('.', '');
  final shifted = (point < 0 ? mantissa.length : point) + exponent;
  if (shifted <= 0) return '${sign}0.${'0' * -shifted}$digits';
  if (shifted >= digits.length) {
    return '$sign$digits${'0' * (shifted - digits.length)}';
  }
  return '$sign${digits.substring(0, shifted)}.${digits.substring(shifted)}';
}

/// A Half-life in the unit it was entered in: "1 day", "2 hours",
/// "1.5 hours" (sad.md §8 Display formatting).
String formatHalfLife(HalfLife halfLife) {
  final singular = switch (halfLife.unit) {
    HalfLifeUnit.hours => 'hour',
    HalfLifeUnit.days => 'day',
  };
  final unit = halfLife.amount == 1 ? singular : '${singular}s';
  return '${formatAmount(halfLife.amount)} $unit';
}
