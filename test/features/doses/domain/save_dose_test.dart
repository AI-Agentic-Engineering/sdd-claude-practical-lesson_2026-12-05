import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_amount.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_failure.dart';
import 'package:medicine_level_tracker/features/doses/domain/save_dose.dart';

import '../fake_dose_repository.dart';

const ibuprofenId = '01938f6e-0000-7000-8000-000000000001';
const paracetamolId = '01938f6e-0000-7000-8000-000000000002';
const doseId = '01938f6e-0000-7000-8000-0000000000d1';

DateTime at(int hour, [int minute = 0, int second = 0]) =>
    DateTime.utc(2026, 3, 1, hour, minute, second);

void main() {
  late FakeDoseRepository repo;
  late DateTime now;
  late List<String> ids;

  SaveDose saveDose() {
    var next = 0;
    return SaveDose(repo, newId: () => ids[next++], now: () => now);
  }

  setUp(() {
    repo = FakeDoseRepository();
    now = at(10);
    ids = ['id-1', 'id-2', 'id-3'];
  });

  group('log a Dose', () {
    test('AC-01: a valid Dose is inserted with a new id', () async {
      final result = await saveDose()(
        medicineId: ibuprofenId,
        amountText: '250',
        takenAt: at(8),
      );

      final expected = Dose(
        id: 'id-1',
        medicineId: ibuprofenId,
        amount: DoseAmount(250),
        takenAt: at(8),
      );
      expect(result, DoseSaved(expected));
      expect(repo.writes, [expected]);
    });

    test('AC-02: taken-at is kept to the minute, without seconds', () async {
      await saveDose()(
        medicineId: ibuprofenId,
        amountText: '250',
        takenAt: at(9, 41, 37),
      );
      expect(repo.writes.single.takenAt, at(9, 41));
    });

    test('AC-02: 09:41 is accepted when saving at 09:44', () async {
      now = at(9, 44, 12);
      final result = await saveDose()(
        medicineId: ibuprofenId,
        amountText: '250',
        takenAt: at(9, 41),
      );
      expect(result, isA<DoseSaved>());
    });

    test('a taken-at in the current minute is accepted', () async {
      now = at(9, 44, 30);
      final result = await saveDose()(
        medicineId: ibuprofenId,
        amountText: '250',
        takenAt: at(9, 44, 50),
      );
      expect(result, isA<DoseSaved>());
      expect(repo.writes.single.takenAt, at(9, 44));
    });

    test('AC-04: a time after now is rejected with FutureTime', () async {
      final result = await saveDose()(
        medicineId: ibuprofenId,
        amountText: '250',
        takenAt: at(18),
      );
      expect(result, const DoseRejected([FutureTime()]));
      expect(repo.writes, isEmpty);
    });

    test('AC-03: no Medicine, an invalid amount and a future time are all '
        'reported at once; nothing is written', () async {
      final result = await saveDose()(
        medicineId: null,
        amountText: '',
        takenAt: at(18),
      );
      expect(
        result,
        const DoseRejected([NoMedicineChosen(), InvalidAmount(), FutureTime()]),
      );
      expect(repo.writes, isEmpty);
    });

    for (final text in ['0', '-1', 'abc']) {
      test('AC-03: amount "$text" is rejected with InvalidAmount', () async {
        final result = await saveDose()(
          medicineId: ibuprofenId,
          amountText: text,
          takenAt: at(8),
        );
        expect(result, const DoseRejected([InvalidAmount()]));
        expect(repo.writes, isEmpty);
      });
    }

    test('AC-03: amounts 0,5 and 2500 are accepted', () async {
      final save = saveDose();
      await save(medicineId: ibuprofenId, amountText: '0,5', takenAt: at(7));
      await save(medicineId: ibuprofenId, amountText: '2500', takenAt: at(8));
      expect(repo.writes.map((d) => d.amount.mg), [0.5, 2500]);
    });

    test('AC-02b: two Doses in the same minute are both inserted', () async {
      final save = saveDose();
      await save(medicineId: ibuprofenId, amountText: '250', takenAt: at(8));
      await save(medicineId: ibuprofenId, amountText: '250', takenAt: at(8));
      expect(repo.all.map((d) => d.id), ['id-2', 'id-1']);
    });

    test('an unexpected storage failure propagates', () {
      repo.failWith = StateError('disk full');
      expect(
        saveDose()(medicineId: ibuprofenId, amountText: '250', takenAt: at(8)),
        throwsStateError,
      );
    });
  });

  group('correct a Dose', () {
    final original = Dose(
      id: doseId,
      medicineId: ibuprofenId,
      amount: DoseAmount(2500),
      takenAt: at(8),
    );

    setUp(() => repo = FakeDoseRepository([original]));

    test('AC-09: a valid correction updates the same Dose in place', () async {
      final result = await saveDose()(
        id: doseId,
        medicineId: ibuprofenId,
        amountText: '250',
        takenAt: at(7, 30),
      );

      final expected = original.copyWith(
        amount: DoseAmount(250),
        takenAt: at(7, 30),
      );
      expect(result, DoseSaved(expected));
      expect(repo.all, [expected]);
      expect(ids, ['id-1', 'id-2', 'id-3'], reason: 'no new id is used');
    });

    test('a correction keeps its Medicine even if another is passed', () async {
      final result = await saveDose()(
        id: doseId,
        medicineId: paracetamolId,
        amountText: '250',
        takenAt: at(7, 30),
      );
      expect((result as DoseSaved).dose.medicineId, ibuprofenId);
      expect(repo.all.single.medicineId, ibuprofenId);
    });

    test('AC-10: an invalid correction writes nothing', () async {
      final result = await saveDose()(
        id: doseId,
        medicineId: ibuprofenId,
        amountText: '0',
        takenAt: at(18),
      );
      expect(result, const DoseRejected([InvalidAmount(), FutureTime()]));
      expect(repo.writes, isEmpty);
      expect(repo.all, [original]);
    });

    test('correcting a Dose that no longer exists is unexpected', () {
      expect(
        saveDose()(
          id: 'gone',
          medicineId: ibuprofenId,
          amountText: '250',
          takenAt: at(7),
        ),
        throwsStateError,
      );
    });
  });
}
