import '../domain/half_life.dart';

/// The amount as typed, without a trailing ".0" ("2", "1.5") (ADR-0001).
String formatAmount(double amount) => amount == amount.truncateToDouble()
    ? amount.toInt().toString()
    : amount.toString();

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
