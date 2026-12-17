import '../../../core/text/decimal_input.dart';
import '../domain/dose_amount.dart';

/// A Dose amount as entered, without trailing zeros: "250 mg", "0.5 mg"
/// (sad.md §8 Display formatting).
String formatDoseAmount(DoseAmount amount) => '${formatDecimal(amount.mg)} mg';
