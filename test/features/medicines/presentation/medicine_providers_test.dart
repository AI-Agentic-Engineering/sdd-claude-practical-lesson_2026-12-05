import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/core/time/clock.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_failure.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_repository.dart';
import 'package:medicine_level_tracker/features/medicines/domain/save_medicine.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_providers.dart';

import '../medicine_fixtures.dart';

/// A repository whose writes fail unexpectedly (e.g. storage full).
class _ThrowingRepository implements MedicineRepository {
  @override
  Stream<List<Medicine>> watchAll() => Stream.value(const []);
  @override
  Future<Medicine?> findById(String id) async => null;
  @override
  Future<String?> findIdByNameKey(String key) async => null;
  @override
  Future<DuplicateName?> insert(Medicine medicine) =>
      Future.error(StateError('disk full'));
  @override
  Future<DuplicateName?> update(Medicine medicine) =>
      Future.error(StateError('disk full'));
  @override
  Future<void> delete(String id) => Future.error(StateError('disk full'));
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(
          FixedClock(DateTime.utc(2026, 12, 5, 9)),
        ),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<List<Medicine>> listed() => container.read(medicinesProvider.future);

  test('AC-05: medicinesProvider lists Medicines sorted by name ignoring '
      'case', () async {
    await seedMedicines(db, [
      medicine(id: fixtureIdFor(1), name: 'paracetamol'),
      medicine(id: fixtureIdFor(2), name: 'Ibuprofen'),
      medicine(
        id: fixtureIdFor(3),
        name: 'Amiodarone',
        amount: 58,
        unit: HalfLifeUnit.days,
      ),
    ]);
    container.listen(medicinesProvider, (_, _) {});

    expect((await listed()).map((m) => m.name.value), [
      'Amiodarone',
      'Ibuprofen',
      'paracetamol',
    ]);
  });

  test('a successful add saves a Medicine with a UUID v7 id from the '
      'clock-driven generator, and the list re-emits with it', () async {
    container.listen(medicinesProvider, (_, _) {});
    container.listen(medicineFormProvider, (_, _) {});
    expect(await listed(), isEmpty);

    final result = await container
        .read(medicineFormProvider.notifier)
        .save(nameText: 'Ibuprofen', amountText: '2', unit: HalfLifeUnit.hours);

    expect(result, isA<Saved>());
    final saved = (result as Saved).medicine;
    // UUID v7: 48-bit ms timestamp of the FixedClock (2026-12-05T09:00Z), v7.
    expect(saved.id, startsWith('01a2456e-8280-7'));
    expect(
      container.read(medicineFormProvider),
      AsyncData<SaveResult?>(result),
    );
    await pumpEventQueue();
    expect(await listed(), [saved]);
  });

  test(
    'medicineByIdProvider loads one Medicine, or null for an unknown id',
    () async {
      final ibuprofen = medicine(id: fixtureIdFor(2));
      await seedMedicines(db, [ibuprofen]);

      expect(
        await container.read(medicineByIdProvider(ibuprofen.id).future),
        ibuprofen,
      );
      expect(
        await container.read(medicineByIdProvider(fixtureIdFor(9)).future),
        isNull,
      );
    },
  );

  test('AC-08b: an invalid edit returns the failures and leaves 2 hours '
      'stored', () async {
    final ibuprofen = medicine(id: fixtureIdFor(2));
    await seedMedicines(db, [ibuprofen]);
    container.listen(medicineFormProvider, (_, _) {});

    final result = await container
        .read(medicineFormProvider.notifier)
        .save(
          id: ibuprofen.id,
          nameText: 'Ibuprofen',
          amountText: '0',
          unit: HalfLifeUnit.hours,
        );

    expect(result, const SaveResult.rejected([InvalidHalfLife()]));
    expect(
      container.read(medicineFormProvider),
      const AsyncData<SaveResult?>(SaveResult.rejected([InvalidHalfLife()])),
    );
    expect(
      (await container.read(
        medicineByIdProvider(ibuprofen.id).future,
      ))!.halfLife,
      const HalfLife(2, HalfLifeUnit.hours),
    );
  });

  test('an unexpected repository error becomes AsyncValue.error, not a '
      'failure list', () async {
    final failing = ProviderContainer(
      overrides: [
        medicineRepositoryProvider.overrideWithValue(_ThrowingRepository()),
      ],
    );
    addTearDown(failing.dispose);
    failing.listen(medicineFormProvider, (_, _) {});

    final result = await failing
        .read(medicineFormProvider.notifier)
        .save(nameText: 'Ibuprofen', amountText: '2', unit: HalfLifeUnit.hours);

    expect(result, isNull);
    final state = failing.read(medicineFormProvider);
    expect(state, isA<AsyncError<SaveResult?>>());
    expect(state.error, isA<StateError>());
  });
}
