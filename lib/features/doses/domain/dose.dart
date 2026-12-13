import 'dose_amount.dart';

/// One logged intake of a Medicine. Its [id] (UUID v7) never changes: a
/// correction updates the same Dose in place (AC-09).
///
/// [takenAt] is a UTC instant, a whole minute (ADR-0003, AC-02).
final class Dose {
  Dose({
    required this.id,
    required this.medicineId,
    required this.amount,
    required this.takenAt,
  }) : assert(takenAt.isUtc, 'takenAt must be UTC'),
       assert(
         takenAt.second == 0 &&
             takenAt.millisecond == 0 &&
             takenAt.microsecond == 0,
         'takenAt must be a whole minute',
       );

  final String id;
  final String medicineId;
  final DoseAmount amount;
  final DateTime takenAt;

  /// A correction: the id and the Medicine stay (AC-09).
  Dose copyWith({DoseAmount? amount, DateTime? takenAt}) => Dose(
    id: id,
    medicineId: medicineId,
    amount: amount ?? this.amount,
    takenAt: takenAt ?? this.takenAt,
  );

  @override
  bool operator ==(Object other) =>
      other is Dose &&
      other.id == id &&
      other.medicineId == medicineId &&
      other.amount == amount &&
      other.takenAt == takenAt;

  @override
  int get hashCode => Object.hash(id, medicineId, amount, takenAt);

  @override
  String toString() => 'Dose($id, $medicineId, $amount, $takenAt)';
}
