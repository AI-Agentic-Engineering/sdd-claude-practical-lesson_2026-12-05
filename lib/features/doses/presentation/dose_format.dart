import 'package:flutter/material.dart';

import '../../../core/text/decimal_input.dart';
import '../../../core/time/local_minute.dart';
import '../domain/dose_amount.dart';

/// A Dose amount as entered, without trailing zeros: "250 mg", "0.5 mg"
/// (sad.md §8 Display formatting).
String formatDoseAmount(DoseAmount amount) => '${formatDecimal(amount.mg)} mg';

/// A stored UTC instant in the phone's current local time, with the
/// platform's own date and time formats: "Mar 2, 2026 · 8:00 AM" (AC-06b).
String formatDoseTime(BuildContext context, DateTime utc) {
  final l10n = MaterialLocalizations.of(context);
  final local = utcToLocal(utc);
  final time = l10n.formatTimeOfDay(
    TimeOfDay.fromDateTime(local),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return '${l10n.formatShortDate(local)} · $time';
}
