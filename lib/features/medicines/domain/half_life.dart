import '../../../core/text/decimal_input.dart';
import 'medicine_failure.dart';

/// The unit a Half-life was entered in. Stored by name ('hours' / 'days'),
/// so the order of the values never affects stored data.
enum HalfLifeUnit {
  hours(1),
  days(24);

  const HalfLifeUnit(this.hoursPerUnit);

  final int hoursPerUnit;
}

/// A Medicine's Half-life, kept exactly as entered: an amount and its unit
/// (ADR-0001). [hours] is the only conversion to a common unit.
final class HalfLife {
  const HalfLife(this.amount, this.unit);

  final double amount;
  final HalfLifeUnit unit;

  /// Parses typed text: trimmed, `,` or `.` as the decimal separator, and
  /// a finite number above 0. Never throws for user input.
  static Validated<HalfLife> parse(String amountText, HalfLifeUnit unit) {
    final amount = parseDecimal(amountText);
    if (amount == null || amount <= 0) {
      return const Invalid(InvalidHalfLife());
    }
    return Valid(HalfLife(amount, unit));
  }

  /// The Half-life in hours (hours ×1, days ×24), never rounded, so every
  /// accepted Half-life stays above 0 (estimate-view ADR-0002). An extremely
  /// long one may overflow to infinity.
  double get hours => amount * unit.hoursPerUnit;

  @override
  bool operator ==(Object other) =>
      other is HalfLife && other.amount == amount && other.unit == unit;

  @override
  int get hashCode => Object.hash(amount, unit);

  @override
  String toString() => 'HalfLife($amount ${unit.name})';
}
