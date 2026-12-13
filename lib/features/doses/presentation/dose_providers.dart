import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/ids/id_generator.dart';
import '../../../core/time/clock.dart';
import '../../medicines/presentation/medicine_providers.dart';
import '../data/drift_dose_repository.dart';
import '../domain/delete_medicine_with_doses.dart';
import '../domain/dose.dart';
import '../domain/dose_repository.dart';
import '../domain/save_dose.dart';

/// The Doses store. Tests override it, or [appDatabaseProvider].
final doseRepositoryProvider = Provider<DoseRepository>(
  (ref) => DriftDoseRepository(ref.watch(appDatabaseProvider)),
);

/// The Dose history of one Medicine, newest first. Re-emits after every
/// save, correction, deletion and Medicine deletion (dose-log ADR-0001).
final doseHistoryProvider = StreamProvider.autoDispose
    .family<List<Dose>, String>(
      (ref, medicineId) =>
          ref.watch(doseRepositoryProvider).watchForMedicine(medicineId),
    );

/// One Dose by id (the correct form), or `null` if it no longer exists.
final doseByIdProvider = FutureProvider.autoDispose.family<Dose?, String>(
  (ref, id) => ref.watch(doseRepositoryProvider).findById(id),
);

final saveDoseProvider = Provider<SaveDose>(
  (ref) => SaveDose(
    ref.watch(doseRepositoryProvider),
    newId: ref.watch(idGeneratorProvider).next,
    now: ref.watch(clockProvider).now,
  ),
);

/// Deletes a Medicine with its Doses after the warning (dose-log ADR-0002).
final deleteMedicineWithDosesProvider = Provider<DeleteMedicineWithDoses>(
  (ref) => DeleteMedicineWithDoses(
    ref.watch(medicineRepositoryProvider),
    ref.watch(doseRepositoryProvider),
  ),
);

/// The Dose form's save state: `null` before the first save, then the last
/// [DoseSaveResult]; an unexpected error is `AsyncValue.error`.
class DoseFormNotifier extends Notifier<AsyncValue<DoseSaveResult?>> {
  @override
  AsyncValue<DoseSaveResult?> build() => const AsyncData(null);

  /// Logs a Dose, or corrects the one with [id]. [takenAt] is a UTC instant.
  /// Returns the result, or `null` when saving failed unexpectedly (see
  /// [state]).
  Future<DoseSaveResult?> save({
    String? id,
    required String? medicineId,
    required String amountText,
    required DateTime takenAt,
  }) async {
    state = const AsyncLoading();
    final next = await AsyncValue.guard<DoseSaveResult?>(
      () => ref
          .read(saveDoseProvider)
          .call(
            id: id,
            medicineId: medicineId,
            amountText: amountText,
            takenAt: takenAt,
          ),
    );
    if (ref.mounted) state = next;
    return next.value;
  }

  /// Deletes the Dose with [doseId] (AC-11). Returns `false` when deleting
  /// failed unexpectedly (see [state]).
  Future<bool> delete(String doseId) async {
    state = const AsyncLoading();
    final next = await AsyncValue.guard<DoseSaveResult?>(() async {
      await ref.read(doseRepositoryProvider).delete(doseId);
      return null;
    });
    if (ref.mounted) state = next;
    return !next.hasError;
  }
}

final doseFormProvider =
    NotifierProvider.autoDispose<DoseFormNotifier, AsyncValue<DoseSaveResult?>>(
      DoseFormNotifier.new,
    );

/// Delete Medicine on the Dose history (AC-12, dose-log ADR-0002): its
/// state is loading while counting or deleting runs, and `AsyncValue.error`
/// when either failed unexpectedly.
class DeleteMedicineNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// How many Doses go with the Medicine, or `null` when counting failed
  /// (see [state]).
  Future<int?> countDoses(String medicineId) async {
    state = const AsyncLoading();
    final next = await AsyncValue.guard(
      () => ref.read(deleteMedicineWithDosesProvider).countDoses(medicineId),
    );
    if (!ref.mounted) return next.value;
    state = switch (next) {
      AsyncError(:final error, :final stackTrace) => AsyncError(
        error,
        stackTrace,
      ),
      _ => const AsyncData(null),
    };
    return next.value;
  }

  /// Deletes the Medicine and its Doses. Returns `false` when deleting failed
  /// unexpectedly (see [state]).
  Future<bool> delete(String medicineId) async {
    state = const AsyncLoading();
    final next = await AsyncValue.guard(
      () => ref.read(deleteMedicineWithDosesProvider).call(medicineId),
    );
    if (ref.mounted) state = next;
    return !next.hasError;
  }
}

final deleteMedicineProvider =
    NotifierProvider.autoDispose<DeleteMedicineNotifier, AsyncValue<void>>(
      DeleteMedicineNotifier.new,
    );
