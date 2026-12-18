import 'package:flutter/material.dart';

import 'local_minute.dart';

/// A UTC instant in the phone's current local time, with the platform's own
/// date and time formats: "Mar 2, 2026 · 8:00 AM" (dose-log AC-06b,
/// estimate-view AC-07).
String formatLocalDateTime(BuildContext context, DateTime utc) {
  final l10n = MaterialLocalizations.of(context);
  final local = utcToLocal(utc);
  final time = l10n.formatTimeOfDay(
    TimeOfDay.fromDateTime(local),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return '${l10n.formatShortDate(local)} · $time';
}
