import '../../../core/text/decimal_input.dart';
import 'dose_failure.dart';

/// A Dose amount in mg, kept as entered: a finite number above 0 with no
/// upper limit (sad.md §4 choice 4).
final class DoseAmount {
  DoseAmount(this.mg) : assert(mg.isFinite && mg > 0, 'mg must be > 0');

  final double mg;

  /// Parses typed text: trimmed, `,` or `.` as the decimal separator, and a
  /// finite number above 0 (AC-03). Never throws for user input.
  static DoseValidated<DoseAmount> parse(String text) {
    final mg = parseDecimal(text);
    if (mg == null || mg <= 0) return const DoseInvalid(InvalidAmount());
    return DoseValid(DoseAmount(mg));
  }

  @override
  bool operator ==(Object other) => other is DoseAmount && other.mg == mg;

  @override
  int get hashCode => mg.hashCode;

  @override
  String toString() => 'DoseAmount($mg mg)';
}
