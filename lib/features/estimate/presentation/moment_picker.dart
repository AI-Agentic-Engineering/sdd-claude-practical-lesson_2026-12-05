import 'package:flutter/material.dart';

import '../../../core/time/local_minute.dart';

/// SCR-08 Moment picker: the date, then the time, each starting at the moment
/// shown ([shownUtc]), so keeping the time is one OK (AC-07).
///
/// Returns the picked moment in UTC, or `null` when either dialog was
/// cancelled. [context] must outlive the dialogs.
Future<DateTime?> pickMoment(BuildContext context, DateTime shownUtc) async {
  final firstDate = DateTime(1900);
  final lastDate = DateTime(2100, 12, 31);
  final shown = utcToLocal(shownUtc);
  final date = await showDatePicker(
    context: context,
    // A moment picked at the edge of the range can fall outside it after a
    // time-zone change, and the picker rejects such a start date.
    initialDate: shown.isBefore(firstDate)
        ? firstDate
        : shown.isAfter(lastDate)
        ? lastDate
        : shown,
    firstDate: firstDate,
    lastDate: lastDate,
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(shown),
  );
  if (time == null) return null;
  return localMinuteToUtc(
    date.year,
    date.month,
    date.day,
    time.hour,
    time.minute,
  );
}
