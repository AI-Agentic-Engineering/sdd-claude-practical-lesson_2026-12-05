/// Why a Dose could not be saved. Each failure carries the human-readable
/// explanation the form shows (spec AC-03, AC-04).
///
/// Validation never throws for user input; it returns one of these instead.
sealed class DoseFailure {
  const DoseFailure();

  String get message;
}

/// No Medicine was chosen for the Dose (AC-03).
final class NoMedicineChosen extends DoseFailure {
  const NoMedicineChosen();

  @override
  String get message => 'Choose a Medicine.';

  @override
  bool operator ==(Object other) => other is NoMedicineChosen;

  @override
  int get hashCode => (NoMedicineChosen).hashCode;
}

/// The amount is empty, zero, negative or not a number (AC-03).
final class InvalidAmount extends DoseFailure {
  const InvalidAmount();

  @override
  String get message => 'The amount must be a positive number of mg.';

  @override
  bool operator ==(Object other) => other is InvalidAmount;

  @override
  int get hashCode => (InvalidAmount).hashCode;
}

/// The Dose time is after the current time (AC-04).
final class FutureTime extends DoseFailure {
  const FutureTime();

  @override
  String get message =>
      'A Dose can only be logged for a time that has already passed.';

  @override
  bool operator ==(Object other) => other is FutureTime;

  @override
  int get hashCode => (FutureTime).hashCode;
}

/// The typed result of parsing Dose input into a value object: either
/// [DoseValid] with the value, or [DoseInvalid] with the failure.
sealed class DoseValidated<T> {
  const DoseValidated();
}

final class DoseValid<T> extends DoseValidated<T> {
  const DoseValid(this.value);

  final T value;

  @override
  bool operator ==(Object other) =>
      other is DoseValid<T> && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'DoseValid($value)';
}

final class DoseInvalid<T> extends DoseValidated<T> {
  const DoseInvalid(this.failure);

  final DoseFailure failure;

  @override
  bool operator ==(Object other) =>
      other is DoseInvalid<T> && other.failure == failure;

  @override
  int get hashCode => failure.hashCode;

  @override
  String toString() => 'DoseInvalid(${failure.runtimeType})';
}
