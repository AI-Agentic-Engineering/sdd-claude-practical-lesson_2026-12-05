import '../../../l10n/l10n.dart';
import '../domain/medicine_failure.dart';

/// The explanation the form shows for [failure], in [l10n]'s language. The
/// domain keeps its own English `message`; the UI shows this (docs/adr/0004).
String medicineFailureText(AppLocalizations l10n, MedicineFailure failure) =>
    switch (failure) {
      InvalidName() => l10n.invalidName,
      InvalidHalfLife() => l10n.invalidHalfLife,
      DuplicateName() => l10n.duplicateName,
    };
