import '../../../core/time/local_minute.dart';
import 'dose.dart';
import 'dose_amount.dart';
import 'dose_failure.dart';
import 'dose_repository.dart';

/// The outcome of [SaveDose]: the saved Dose, or every reason it was not
/// saved.
sealed class DoseSaveResult {
  const DoseSaveResult();
}

final class DoseSaved extends DoseSaveResult {
  const DoseSaved(this.dose);

  final Dose dose;

  @override
  bool operator ==(Object other) => other is DoseSaved && other.dose == dose;

  @override
  int get hashCode => dose.hashCode;

  @override
  String toString() => 'DoseSaved($dose)';
}

final class DoseRejected extends DoseSaveResult {
  const DoseRejected(this.failures);

  final List<DoseFailure> failures;

  @override
  bool operator ==(Object other) =>
      other is DoseRejected &&
      other.failures.length == failures.length &&
      Iterable.generate(
        failures.length,
      ).every((i) => other.failures[i] == failures[i]);

  @override
  int get hashCode => Object.hashAll(failures);

  @override
  String toString() =>
      'DoseRejected(${failures.map((f) => f.runtimeType).join(', ')})';
}

/// Logs a Dose, or corrects one in place when [call] gets its `id`
/// (dose-log sad.md §6 flows 1, 4 and 5).
///
/// Failures are collected, not fail-fast; nothing is written on any failure.
/// A correction changes only the amount and the taken-at, never the
/// Medicine. Unexpected storage errors propagate to the caller.
class SaveDose {
  SaveDose(
    this._repository, {
    required String Function() newId,
    required DateTime Function() now,
  }) : _newId = newId,
       _now = now;

  final DoseRepository _repository;
  final String Function() _newId;
  final DateTime Function() _now;

  /// [takenAt] is a UTC instant; it is kept to the minute (AC-02).
  Future<DoseSaveResult> call({
    String? id,
    required String? medicineId,
    required String amountText,
    required DateTime takenAt,
  }) async {
    final minute = truncateToMinute(takenAt.toUtc());
    final amount = DoseAmount.parse(amountText);
    final correcting = id != null;

    final failures = <DoseFailure>[
      if (!correcting && medicineId == null) const NoMedicineChosen(),
      if (amount case DoseInvalid(:final failure)) failure,
      if (minute.isAfter(_now())) const FutureTime(),
    ];
    if (failures.isNotEmpty || amount is! DoseValid<DoseAmount>) {
      return DoseRejected(failures);
    }

    if (correcting) {
      final existing = await _repository.findById(id);
      if (existing == null) throw StateError('Dose $id no longer exists');
      final corrected = existing.copyWith(
        amount: amount.value,
        takenAt: minute,
      );
      await _repository.update(corrected);
      return DoseSaved(corrected);
    }

    final dose = Dose(
      id: _newId(),
      medicineId: medicineId!,
      amount: amount.value,
      takenAt: minute,
    );
    await _repository.insert(dose);
    return DoseSaved(dose);
  }
}
