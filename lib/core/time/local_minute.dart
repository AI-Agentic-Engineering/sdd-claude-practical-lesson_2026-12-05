/// Pure-Dart conversions between the phone's local wall-clock minute and the
/// UTC minute that is stored (ADR-0003, dose-log sad.md §8 «Time»).
///
/// Local time exists only at the UI boundary: presentation code calls these
/// when it reads what the Medicine taker picked and when it displays a stored
/// instant. Domain and data code only ever see UTC.
library;

/// [instant] (UTC) with its seconds and sub-seconds dropped.
DateTime truncateToMinute(DateTime instant) {
  assert(instant.isUtc, 'truncateToMinute expects a UTC instant');
  return DateTime.utc(
    instant.year,
    instant.month,
    instant.day,
    instant.hour,
    instant.minute,
  );
}

/// The UTC minute for a local wall-clock minute in the phone's time zone.
///
/// Dart's local constructor resolves clock changes in a platform-dependent
/// way, so both cases are checked explicitly (AC-02):
/// - a local time **skipped** when the clocks go forward moves one hour later
///   (03:30 becomes 04:30);
/// - a local time **repeated** when the clocks go back is taken as its first
///   (earlier) occurrence.
DateTime localMinuteToUtc(int year, int month, int day, int hour, int minute) {
  final wanted = DateTime.utc(year, month, day, hour, minute);
  var local = DateTime(year, month, day, hour, minute);
  if (!_showsWall(local, wanted)) {
    final later = wanted.add(const Duration(hours: 1));
    local = DateTime(
      later.year,
      later.month,
      later.day,
      later.hour,
      later.minute,
    );
  } else {
    final earlier = local.subtract(const Duration(hours: 1));
    if (_showsWall(earlier, wanted)) local = earlier;
  }
  return local.toUtc();
}

/// A stored UTC instant in the phone's current time zone, for display.
DateTime utcToLocal(DateTime utc) {
  assert(utc.isUtc, 'utcToLocal expects a UTC instant');
  return utc.toLocal();
}

bool _showsWall(DateTime local, DateTime wall) =>
    local.year == wall.year &&
    local.month == wall.month &&
    local.day == wall.day &&
    local.hour == wall.hour &&
    local.minute == wall.minute;
