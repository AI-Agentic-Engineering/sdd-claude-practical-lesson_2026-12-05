import 'half_life.dart';
import 'medicine_name.dart';

/// A registered Medicine. Its [id] (UUID v7) never changes: an edit
/// updates the same Medicine (AC-09).
final class Medicine {
  const Medicine({
    required this.id,
    required this.name,
    required this.halfLife,
  });

  final String id;
  final MedicineName name;
  final HalfLife halfLife;

  Medicine copyWith({MedicineName? name, HalfLife? halfLife}) => Medicine(
    id: id,
    name: name ?? this.name,
    halfLife: halfLife ?? this.halfLife,
  );

  @override
  bool operator ==(Object other) =>
      other is Medicine &&
      other.id == id &&
      other.name == name &&
      other.halfLife == halfLife;

  @override
  int get hashCode => Object.hash(id, name, halfLife);

  @override
  String toString() => 'Medicine($id, ${name.value}, $halfLife)';
}
