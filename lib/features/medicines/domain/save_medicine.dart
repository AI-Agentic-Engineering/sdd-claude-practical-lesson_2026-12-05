import 'half_life.dart';
import 'medicine.dart';
import 'medicine_failure.dart';
import 'medicine_name.dart';
import 'medicine_repository.dart';

/// The outcome of [SaveMedicine]: the saved Medicine, or every reason it
/// was not saved.
sealed class SaveResult {
  const SaveResult();

  const factory SaveResult.saved(Medicine medicine) = Saved;
  const factory SaveResult.rejected(List<MedicineFailure> failures) = Rejected;
}

final class Saved extends SaveResult {
  const Saved(this.medicine);

  final Medicine medicine;

  @override
  bool operator ==(Object other) =>
      other is Saved && other.medicine == medicine;

  @override
  int get hashCode => medicine.hashCode;

  @override
  String toString() => 'Saved($medicine)';
}

final class Rejected extends SaveResult {
  const Rejected(this.failures);

  final List<MedicineFailure> failures;

  @override
  bool operator ==(Object other) =>
      other is Rejected &&
      other.failures.length == failures.length &&
      Iterable.generate(
        failures.length,
      ).every((i) => other.failures[i] == failures[i]);

  @override
  int get hashCode => Object.hashAll(failures);

  @override
  String toString() =>
      'Rejected(${failures.map((f) => f.runtimeType).join(', ')})';
}

/// Adds a Medicine, or edits one in place when [call] gets its `id`
/// (sad.md §6 flows 1 and 3).
///
/// Field failures are collected, not fail-fast. Nothing is written on any
/// failure. Unexpected storage errors propagate to the caller.
class SaveMedicine {
  SaveMedicine(this._repository, {required String Function() newId})
    : _newId = newId;

  final MedicineRepository _repository;
  final String Function() _newId;

  Future<SaveResult> call({
    String? id,
    required String nameText,
    required String amountText,
    required HalfLifeUnit unit,
  }) async {
    final name = MedicineName.parse(nameText);
    final halfLife = HalfLife.parse(amountText, unit);

    final failures = [
      if (name case Invalid(:final failure)) failure,
      if (halfLife case Invalid(:final failure)) failure,
    ];
    if (name is! Valid<MedicineName> || halfLife is! Valid<HalfLife>) {
      return SaveResult.rejected(failures);
    }

    final holder = await _repository.findIdByNameKey(name.value.key);
    if (holder != null && holder != id) {
      return const SaveResult.rejected([DuplicateName()]);
    }

    final medicine = Medicine(
      id: id ?? _newId(),
      name: name.value,
      halfLife: halfLife.value,
    );
    final duplicate = id == null
        ? await _repository.insert(medicine)
        : await _repository.update(medicine);
    if (duplicate != null) return SaveResult.rejected([duplicate]);
    return SaveResult.saved(medicine);
  }
}
