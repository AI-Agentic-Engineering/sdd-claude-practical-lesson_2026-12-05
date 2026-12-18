import 'package:medicine_level_tracker/core/time/clock.dart';

/// A clock the test moves by hand. It is independent of the timers that
/// `tester.pump(duration)` moves: advance both to let real time pass.
class MovableClock implements Clock {
  MovableClock(DateTime instant) : _instant = instant.toUtc();

  DateTime _instant;

  /// How many times the time was read, to catch a busy loop.
  int reads = 0;

  set instant(DateTime value) => _instant = value.toUtc();

  void advance(Duration duration) => _instant = _instant.add(duration);

  @override
  DateTime now() {
    reads++;
    return _instant;
  }
}
