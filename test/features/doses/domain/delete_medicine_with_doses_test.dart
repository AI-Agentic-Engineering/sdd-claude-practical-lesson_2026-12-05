import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/doses/domain/delete_medicine_with_doses.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_amount.dart';

import '../../medicines/fake_medicine_repository.dart';
import '../../medicines/medicine_fixtures.dart';
import '../fake_dose_repository.dart';

void main() {
  final ibuprofen = medicine(id: fixtureIdFor(1), name: 'Ibuprofen');
  final paracetamol = medicine(id: fixtureIdFor(2), name: 'Paracetamol');

  Dose dose(String id, String medicineId, int hour) => Dose(
    id: id,
    medicineId: medicineId,
    amount: DoseAmount(250),
    takenAt: DateTime.utc(2026, 3, 1, hour),
  );

  late FakeMedicineRepository medicines;
  late FakeDoseRepository doses;
  late DeleteMedicineWithDoses deleteMedicine;

  setUp(() {
    medicines = FakeMedicineRepository([ibuprofen, paracetamol]);
    doses = FakeDoseRepository([
      dose('i1', ibuprofen.id, 8),
      dose('i2', ibuprofen.id, 9),
      dose('i3', ibuprofen.id, 10),
      dose('p1', paracetamol.id, 8),
    ]);
    deleteMedicine = DeleteMedicineWithDoses(medicines, doses);
  });

  test('AC-12: countDoses gives the warning count', () async {
    expect(await deleteMedicine.countDoses(ibuprofen.id), 3);
    expect(await deleteMedicine.countDoses(paracetamol.id), 1);
  });

  test('AC-12: a Medicine with no Doses counts 0', () async {
    expect(await deleteMedicine.countDoses(fixtureIdFor(3)), 0);
  });

  test(
    'AC-12: call deletes the Medicine through MedicineRepository.delete',
    () async {
      await deleteMedicine(ibuprofen.id);

      expect(medicines.deletes, [ibuprofen.id]);
      expect(medicines.all, [paracetamol]);
    },
  );

  test('counting writes nothing', () async {
    await deleteMedicine.countDoses(ibuprofen.id);

    expect(medicines.deletes, isEmpty);
    expect(doses.deletes, isEmpty);
  });
}
