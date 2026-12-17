import 'dart:math';

import '../../doses/domain/dose.dart';
import '../../medicines/domain/half_life.dart';
import '../../medicines/domain/medicine.dart';
import 'estimate.dart';

/// The Remaining amount of every one of [medicines] at [moment] (UTC), from
/// the simple half-life model: each Dose taken at or before the moment leaves
/// `amount × ½^(elapsed ÷ Half-life)`, and what is left adds up (AC-02).
Estimate calculateEstimate({
  required List<Medicine> medicines,
  required List<Dose> doses,
  required DateTime moment,
}) {
  assert(moment.isUtc, 'calculateEstimate expects a UTC instant');
  final dosesByMedicine = <String, List<Dose>>{};
  for (final dose in doses) {
    (dosesByMedicine[dose.medicineId] ??= []).add(dose);
  }
  return Estimate(
    rows: [
      for (final medicine in medicines)
        _rowFor(medicine, dosesByMedicine[medicine.id] ?? const [], moment),
    ],
    anyDoseLogged: doses.isNotEmpty,
  );
}

EstimateRow _rowFor(Medicine medicine, List<Dose> doses, DateTime moment) {
  var remainingMg = 0.0;
  var dosesCounted = 0;
  for (final dose in doses) {
    if (dose.takenAt.isAfter(moment)) continue;
    dosesCounted++;
    remainingMg +=
        dose.amount.mg *
        _fractionLeft(moment.difference(dose.takenAt), medicine.halfLife);
  }
  return EstimateRow(
    medicine: medicine,
    remainingMg: remainingMg,
    dosesCounted: dosesCounted,
  );
}

/// ½^(elapsed ÷ Half-life), from 1 down to 0 (ADR-0002). The division may
/// overflow to infinity for a tiny Half-life, which leaves exactly 0; an
/// infinite Half-life leaves everything. Neither gives NaN, because [elapsed]
/// is finite and a Half-life is above 0.
double _fractionLeft(Duration elapsed, HalfLife halfLife) {
  final elapsedHours = elapsed.inMicroseconds / Duration.microsecondsPerHour;
  return pow(2, -elapsedHours / halfLife.hours).toDouble();
}
