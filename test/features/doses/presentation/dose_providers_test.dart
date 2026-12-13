import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/core/time/clock.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_amount.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_failure.dart';
import 'package:medicine_level_tracker/features/doses/domain/save_dose.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_providers.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_providers.dart';

import '../../medicines/fake_medicine_repository.dart';
import '../../medicines/medicine_fixtures.dart';
import '../dose_fixtures.dart';
import '../fake_dose_repository.dart';

void main() {
  final now = DateTime.utc(2026, 3, 1, 10);
  final ibuprofen = medicine(id: fixtureIdFor(1), name: 'Ibuprofen');

  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(now)),
      ],
    );
    await seedMedicines(db, [ibuprofen]);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<List<Dose>> history() async {
    await pumpEventQueue();
    return container.read(doseHistoryProvider(ibuprofen.id).future);
  }

  DoseFormNotifier form() => container.read(doseFormProvider.notifier);

  test(
    'AC-01: saving through the notifier makes the history re-emit',
    () async {
      container.listen(doseHistoryProvider(ibuprofen.id), (_, _) {});
      container.listen(doseFormProvider, (_, _) {});
      expect(await history(), isEmpty);

      final result = await form().save(
        medicineId: ibuprofen.id,
        amountText: '250',
        takenAt: DateTime.utc(2026, 3, 1, 8),
      );

      expect(result, isA<DoseSaved>());
      final saved = (result as DoseSaved).dose;
      // UUID v7: 48-bit ms timestamp of the FixedClock (2026-03-01T10:00Z), v7.
      expect(saved.id, startsWith('019ca8d7-2d00-7'));
      expect(
        container.read(doseFormProvider),
        AsyncData<DoseSaveResult?>(result),
      );
      expect(await history(), [saved]);
    },
  );

  test(
    'AC-04: a future time is a failure in the state, not an error',
    () async {
      container.listen(doseFormProvider, (_, _) {});

      final result = await form().save(
        medicineId: ibuprofen.id,
        amountText: '250',
        takenAt: DateTime.utc(2026, 3, 1, 18),
      );

      expect(result, const DoseRejected([FutureTime()]));
      expect(
        container.read(doseFormProvider),
        const AsyncData<DoseSaveResult?>(DoseRejected([FutureTime()])),
      );
    },
  );

  test(
    'AC-09: a correction re-emits the history with the Dose in place',
    () async {
      final original = dose(medicineId: ibuprofen.id, amountMg: 2500);
      await seedDoses(db, [original]);
      container.listen(doseHistoryProvider(ibuprofen.id), (_, _) {});
      container.listen(doseFormProvider, (_, _) {});
      expect(await history(), [original]);

      await form().save(
        id: original.id,
        medicineId: ibuprofen.id,
        amountText: '250',
        takenAt: DateTime.utc(2026, 3, 1, 7, 30),
      );

      expect(await history(), [
        original.copyWith(
          amount: DoseAmount(250),
          takenAt: DateTime.utc(2026, 3, 1, 7, 30),
        ),
      ]);
    },
  );

  test('doseByIdProvider loads one Dose, or null for an unknown id', () async {
    final logged = dose(medicineId: ibuprofen.id);
    await seedDoses(db, [logged]);

    expect(await container.read(doseByIdProvider(logged.id).future), logged);
    expect(await container.read(doseByIdProvider(doseIdFor(9)).future), isNull);
  });

  test('AC-11: delete removes one Dose and the history re-emits', () async {
    final kept = dose(id: doseIdFor(1), medicineId: ibuprofen.id);
    final removed = dose(id: doseIdFor(2), medicineId: ibuprofen.id);
    await seedDoses(db, [kept, removed]);
    container.listen(doseHistoryProvider(ibuprofen.id), (_, _) {});
    container.listen(doseFormProvider, (_, _) {});
    expect(await history(), [removed, kept]);

    final deleted = await form().delete(removed.id);

    expect(deleted, isTrue);
    expect(await history(), [kept]);
  });

  test(
    'AC-12: deleting the Medicine with its Doses re-emits an empty history',
    () async {
      await seedDoses(db, [
        dose(id: doseIdFor(1), medicineId: ibuprofen.id),
        dose(id: doseIdFor(2), medicineId: ibuprofen.id),
        dose(id: doseIdFor(3), medicineId: ibuprofen.id),
      ]);
      container.listen(doseHistoryProvider(ibuprofen.id), (_, _) {});
      expect(await history(), hasLength(3));

      final deleteMedicine = container.read(deleteMedicineWithDosesProvider);
      expect(await deleteMedicine.countDoses(ibuprofen.id), 3);
      await deleteMedicine(ibuprofen.id);

      expect(await history(), isEmpty);
    },
  );

  group('an unexpected repository error', () {
    late FakeDoseRepository failing;
    late ProviderContainer failingContainer;

    setUp(() {
      failing = FakeDoseRepository()..failWith = StateError('disk full');
      failingContainer = ProviderContainer(
        overrides: [
          doseRepositoryProvider.overrideWithValue(failing),
          clockProvider.overrideWithValue(FixedClock(now)),
        ],
      );
      failingContainer.listen(doseFormProvider, (_, _) {});
    });

    tearDown(() => failingContainer.dispose());

    test(
      'on save becomes AsyncValue.error and the notifier returns null',
      () async {
        final result = await failingContainer
            .read(doseFormProvider.notifier)
            .save(
              medicineId: ibuprofen.id,
              amountText: '250',
              takenAt: DateTime.utc(2026, 3, 1, 8),
            );

        expect(result, isNull);
        final state = failingContainer.read(doseFormProvider);
        expect(state, isA<AsyncError<DoseSaveResult?>>());
        expect(state.error, isA<StateError>());
      },
    );

    test(
      'on delete becomes AsyncValue.error and the notifier returns false',
      () async {
        final deleted = await failingContainer
            .read(doseFormProvider.notifier)
            .delete(doseIdFor(1));

        expect(deleted, isFalse);
        expect(
          failingContainer.read(doseFormProvider).error,
          isA<StateError>(),
        );
      },
    );
  });

  group('review R5: Delete Medicine through its notifier', () {
    late FakeMedicineRepository medicines;
    late FakeDoseRepository doses;
    late ProviderContainer c;

    setUp(() {
      medicines = FakeMedicineRepository([ibuprofen]);
      doses = FakeDoseRepository([dose(medicineId: ibuprofen.id)]);
      c = ProviderContainer(
        overrides: [
          medicineRepositoryProvider.overrideWithValue(medicines),
          doseRepositoryProvider.overrideWithValue(doses),
        ],
      );
      c.listen(deleteMedicineProvider, (_, _) {});
    });

    tearDown(() => c.dispose());

    test('counts the Doses and deletes the Medicine', () async {
      final notifier = c.read(deleteMedicineProvider.notifier);

      expect(await notifier.countDoses(ibuprofen.id), 1);
      expect(await notifier.delete(ibuprofen.id), isTrue);
      expect(medicines.deletes, [ibuprofen.id]);
      expect(c.read(deleteMedicineProvider), isA<AsyncData<void>>());
    });

    test('a storage failure becomes AsyncValue.error and delete returns '
        'false', () async {
      medicines.failWith = StateError('disk full');

      final deleted = await c
          .read(deleteMedicineProvider.notifier)
          .delete(ibuprofen.id);

      expect(deleted, isFalse);
      expect(c.read(deleteMedicineProvider).error, isA<StateError>());
    });

    test('review r2 N1: a failed count returns null with AsyncValue.error, '
        'and a later successful count resets the state', () async {
      final notifier = c.read(deleteMedicineProvider.notifier);
      doses.failWith = StateError('disk full');

      expect(await notifier.countDoses(ibuprofen.id), isNull);
      expect(c.read(deleteMedicineProvider).error, isA<StateError>());

      doses.failWith = null;
      expect(await notifier.countDoses(ibuprofen.id), 1);
      expect(c.read(deleteMedicineProvider), isA<AsyncData<void>>());
    });

    test('review r2 N2: the state is loading while the count runs', () async {
      final counting = c
          .read(deleteMedicineProvider.notifier)
          .countDoses(ibuprofen.id);

      expect(c.read(deleteMedicineProvider), isA<AsyncLoading<void>>());
      expect(await counting, 1);
      expect(c.read(deleteMedicineProvider), isA<AsyncData<void>>());
    });
  });
}
