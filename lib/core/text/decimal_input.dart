/// Shared, pure-Dart decimal text handling for amounts the Medicine taker
/// types: a Half-life amount and a Dose amount (sad.md §8).
library;

/// Parses typed text to a finite number: trimmed, with either `.` or `,` as
/// the decimal separator and any number of decimal places. Returns `null`
/// when the text is not a finite number; the caller checks its own range
/// (for example `> 0`). Never throws.
double? parseDecimal(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  if (value == null || !value.isFinite) return null;
  return value;
}

/// The value in plain decimal digits without a trailing ".0"
/// ("2", "1.5", "0.0000001", "100000000000000000000").
///
/// Uses the shortest digits that parse back to the same value, never an
/// exponent and never an integer cap, so a prefilled form field re-saves the
/// stored value unchanged.
String formatDecimal(double value) {
  final text = _withoutExponent(value.toString());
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
