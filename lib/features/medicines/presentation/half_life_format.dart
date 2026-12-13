import '../../../core/text/decimal_input.dart';
import '../domain/half_life.dart';

/// The Half-life amount as typed (ADR-0001) — see [formatDecimal].
String formatAmount(double amount) => formatDecimal(amount);

/// A Half-life in the unit it was entered in: "1 day", "2 hours",
/// "1.5 hours" (sad.md §8 Display formatting).
String formatHalfLife(HalfLife halfLife) {
  final singular = switch (halfLife.unit) {
    HalfLifeUnit.hours => 'hour',
    HalfLifeUnit.days => 'day',
  };
  final unit = halfLife.amount == 1 ? singular : '${singular}s';
  return '${formatDecimal(halfLife.amount)} $unit';
}
