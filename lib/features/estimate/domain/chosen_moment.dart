/// The moment the estimate is for (CONTEXT.md, Chosen moment).
sealed class ChosenMoment {
  const ChosenMoment();

  /// The UTC instant this moment stands for while it is [currentMinute].
  DateTime resolve(DateTime currentMinute) => switch (this) {
    Now() => currentMinute,
    Picked(:final utc) => utc,
  };
}

/// The current minute: it follows the clock (AC-04).
final class Now extends ChosenMoment {
  const Now();

  @override
  bool operator ==(Object other) => other is Now;

  @override
  int get hashCode => (Now).hashCode;

  @override
  String toString() => 'Now()';
}

/// A fixed moment the Medicine taker picked (AC-07).
///
/// [utc] is not asserted to be a whole UTC minute: in 1900 some zones had an
/// offset with seconds, so a whole local minute there is not one in UTC.
final class Picked extends ChosenMoment {
  Picked(this.utc) : assert(utc.isUtc, 'a picked moment must be UTC');

  final DateTime utc;

  @override
  bool operator ==(Object other) => other is Picked && other.utc == utc;

  @override
  int get hashCode => utc.hashCode;

  @override
  String toString() => 'Picked($utc)';
}
