import '../../medicines/domain/medicine.dart';

/// One Medicine's line of the estimate.
final class EstimateRow {
  const EstimateRow({
    required this.medicine,
    required this.remainingMg,
    required this.dosesCounted,
  });

  final Medicine medicine;

  /// The exact sum in mg, not rounded. It may be 0 with Doses counted (all
  /// but disappeared) and infinite with extreme Doses; never NaN (AC-11).
  final double remainingMg;

  /// How many Doses were taken at or before the moment (AC-08).
  final int dosesCounted;

  @override
  String toString() => 'EstimateRow($medicine, $remainingMg, $dosesCounted)';
}

/// Every Medicine's Remaining amount at one moment.
final class Estimate {
  const Estimate({required this.rows, required this.anyDoseLogged});

  /// One row per Medicine, in the order of the Medicines list (AC-01).
  final List<EstimateRow> rows;

  /// Whether any Dose exists for any Medicine, whatever the moment (AC-05b).
  final bool anyDoseLogged;
}
