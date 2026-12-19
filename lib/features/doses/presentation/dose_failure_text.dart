import '../../../l10n/l10n.dart';
import '../domain/dose_failure.dart';

/// The explanation the form shows for [failure], in [l10n]'s language. The
/// domain keeps its own English `message`; the UI shows this (docs/adr/0004).
String doseFailureText(AppLocalizations l10n, DoseFailure failure) =>
    switch (failure) {
      NoMedicineChosen() => l10n.noMedicineChosen,
      InvalidAmount() => l10n.invalidAmount,
      FutureTime() => l10n.futureTime,
    };
