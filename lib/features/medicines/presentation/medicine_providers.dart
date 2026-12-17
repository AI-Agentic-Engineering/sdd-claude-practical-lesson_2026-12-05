import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/app_database.dart';
import '../../../core/ids/id_generator.dart';
import '../data/drift_medicine_repository.dart';
import '../domain/half_life.dart';
import '../domain/medicine.dart';
import '../domain/medicine_repository.dart';
import '../domain/save_medicine.dart';

/// The Medicines store. Tests override it, or [appDatabaseProvider].
final medicineRepositoryProvider = Provider<MedicineRepository>(
  (ref) => DriftMedicineRepository(ref.watch(appDatabaseProvider)),
);

/// Every Medicine, sorted by name ignoring case; refreshes after each save.
///
/// No automatic retry: Riverpod would keep a failed read "loading" for many
/// seconds, and the failure must show at once (estimate-view AC-06).
final medicinesProvider = StreamProvider<List<Medicine>>(
  (ref) => ref.watch(medicineRepositoryProvider).watchAll(),
  retry: (_, _) => null,
);

/// One Medicine by id (the edit form), or `null` if it no longer exists.
final medicineByIdProvider = FutureProvider.autoDispose
    .family<Medicine?, String>(
      (ref, id) => ref.watch(medicineRepositoryProvider).findById(id),
    );

final saveMedicineProvider = Provider<SaveMedicine>(
  (ref) => SaveMedicine(
    ref.watch(medicineRepositoryProvider),
    newId: ref.watch(idGeneratorProvider).next,
  ),
);

/// The Medicine form's save state: `null` before the first save, then the
/// last [SaveResult]; an unexpected error is `AsyncValue.error`.
class MedicineFormNotifier extends Notifier<AsyncValue<SaveResult?>> {
  @override
  AsyncValue<SaveResult?> build() => const AsyncData(null);

  /// Adds a Medicine, or edits the one with [id]. Returns the result, or
  /// `null` when saving failed unexpectedly (see [state]).
  Future<SaveResult?> save({
    String? id,
    required String nameText,
    required String amountText,
    required HalfLifeUnit unit,
  }) async {
    state = const AsyncLoading();
    final next = await AsyncValue.guard<SaveResult?>(
      () => ref
          .read(saveMedicineProvider)
          .call(id: id, nameText: nameText, amountText: amountText, unit: unit),
    );
    if (ref.mounted) state = next;
    return next.value;
  }
}

final medicineFormProvider =
    NotifierProvider.autoDispose<MedicineFormNotifier, AsyncValue<SaveResult?>>(
      MedicineFormNotifier.new,
    );
