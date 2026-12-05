/// Why a Medicine could not be saved. Each failure carries the
/// human-readable explanation the form shows (spec AC-02, AC-03, AC-04).
///
/// Validation never throws for user input; it returns one of these instead.
sealed class MedicineFailure {
  const MedicineFailure();

  String get message;
}

/// The name is empty, only spaces, or longer than 100 characters (AC-03).
final class InvalidName extends MedicineFailure {
  const InvalidName();

  @override
  String get message =>
      'The name is required and can be at most 100 characters.';

  @override
  bool operator ==(Object other) => other is InvalidName;

  @override
  int get hashCode => (InvalidName).hashCode;
}

/// The Half-life is not a finite number above 0 (AC-02).
final class InvalidHalfLife extends MedicineFailure {
  const InvalidHalfLife();

  @override
  String get message =>
      'The Half-life must be a positive number of hours or days.';

  @override
  bool operator ==(Object other) => other is InvalidHalfLife;

  @override
  int get hashCode => (InvalidHalfLife).hashCode;
}

/// Another Medicine already has this name, ignoring letter case and
/// surrounding spaces (AC-04, AC-08, ADR-0002).
final class DuplicateName extends MedicineFailure {
  const DuplicateName();

  @override
  String get message => 'A Medicine with that name already exists.';

  @override
  bool operator ==(Object other) => other is DuplicateName;

  @override
  int get hashCode => (DuplicateName).hashCode;
}

/// The typed result of parsing user input into a value object:
/// either [Valid] with the value, or [Invalid] with the failure.
sealed class Validated<T> {
  const Validated();
}

final class Valid<T> extends Validated<T> {
  const Valid(this.value);

  final T value;

  @override
  bool operator ==(Object other) => other is Valid<T> && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'Valid($value)';
}

final class Invalid<T> extends Validated<T> {
  const Invalid(this.failure);

  final MedicineFailure failure;

  @override
  bool operator ==(Object other) =>
      other is Invalid<T> && other.failure == failure;

  @override
  int get hashCode => failure.hashCode;

  @override
  String toString() => 'Invalid(${failure.runtimeType})';
}
