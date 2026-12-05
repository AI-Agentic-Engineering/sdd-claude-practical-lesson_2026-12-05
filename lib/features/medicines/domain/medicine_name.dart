import 'package:characters/characters.dart';

import 'medicine_failure.dart';

/// A Medicine's name: trimmed, 1–100 user-perceived characters, with a
/// case-insensitive [key] that makes names unique (ADR-0002).
final class MedicineName {
  const MedicineName._(this.value);

  /// The most user-perceived characters (grapheme clusters) a name may have.
  static const maxLength = 100;

  /// The trimmed name, inner spaces as typed.
  final String value;

  /// The normalised name: what uniqueness and the list order compare.
  String get key => value.toLowerCase();

  /// Parses typed text. Never throws for user input.
  static Validated<MedicineName> parse(String text) {
    final trimmed = text.trim();
    final length = trimmed.characters.length;
    if (length == 0 || length > maxLength) {
      return const Invalid(InvalidName());
    }
    return Valid(MedicineName._(trimmed));
  }

  @override
  bool operator ==(Object other) =>
      other is MedicineName && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'MedicineName($value)';
}
