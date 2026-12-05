import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Source of "now" for the domain. Always returns a UTC instant (ADR-0003).
///
/// Tests override [clockProvider] with a [FixedClock] to control time.
abstract interface class Clock {
  DateTime now();
}

/// The real clock: the phone's current time, in UTC.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now().toUtc();
}

/// A clock frozen at one instant, for tests.
class FixedClock implements Clock {
  FixedClock(DateTime instant) : _instant = instant.toUtc();

  final DateTime _instant;

  @override
  DateTime now() => _instant;
}

final clockProvider = Provider<Clock>((ref) => const SystemClock());
