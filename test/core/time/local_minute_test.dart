import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/time/local_minute.dart';

/// A change of the host's UTC offset: [at] is the first UTC hour with [after].
typedef _Transition = ({DateTime at, Duration before, Duration after});

/// Scans 2026 hour by hour for the host time zone's offset changes.
List<_Transition> _hostTransitions() {
  final transitions = <_Transition>[];
  var instant = DateTime.utc(2026);
  var offset = instant.toLocal().timeZoneOffset;
  while (instant.year == 2026) {
    instant = instant.add(const Duration(hours: 1));
    final next = instant.toLocal().timeZoneOffset;
    if (next != offset) {
      transitions.add((at: instant, before: offset, after: next));
      offset = next;
    }
  }
  return transitions;
}

/// The wall-clock fields of a local instant, as a UTC value for comparison.
DateTime _wall(DateTime local) =>
    DateTime.utc(local.year, local.month, local.day, local.hour, local.minute);

DateTime _toUtcFromWall(DateTime wall) =>
    localMinuteToUtc(wall.year, wall.month, wall.day, wall.hour, wall.minute);

void main() {
  final transitions = _hostTransitions();
  final springForward = transitions
      .where((t) => t.after - t.before == const Duration(hours: 1))
      .firstOrNull;
  final fallBack = transitions
      .where((t) => t.before - t.after == const Duration(hours: 1))
      .firstOrNull;
  const noDst =
      'the host time zone has no one-hour clock change in 2026; '
      'run with TZ=Europe/Kyiv to execute this case';

  group('truncateToMinute (AC-02)', () {
    test('drops seconds and sub-seconds and stays UTC', () {
      final result = truncateToMinute(DateTime.utc(2026, 3, 1, 9, 41, 37, 500));
      expect(result, DateTime.utc(2026, 3, 1, 9, 41));
      expect(result.isUtc, isTrue);
    });

    test('a whole minute is unchanged', () {
      final minute = DateTime.utc(2026, 3, 1, 9, 41);
      expect(truncateToMinute(minute), minute);
    });
  });

  group('localMinuteToUtc (AC-02)', () {
    test('an ordinary local minute round-trips through UTC', () {
      final utc = localMinuteToUtc(2026, 1, 15, 9, 41);
      expect(utc.isUtc, isTrue);
      expect(utc.second, 0);
      final local = utcToLocal(utc);
      expect(_wall(local), DateTime.utc(2026, 1, 15, 9, 41));
    });

    test(
      'a local time skipped when the clocks go forward moves one hour later',
      () {
        final t = springForward!;
        // The first skipped local minute is t.at + before; take :30 past it.
        final skipped = t.at.add(t.before).add(const Duration(minutes: 30));
        final utc = _toUtcFromWall(skipped);
        expect(utc.isUtc, isTrue);
        expect(
          _wall(utcToLocal(utc)),
          skipped.add(const Duration(hours: 1)),
          reason: 'skipped ${skipped.hour}:30 becomes one hour later',
        );
      },
      skip: springForward == null ? noDst : false,
    );

    test(
      'a local time repeated when the clocks go back is its first occurrence',
      () {
        final t = fallBack!;
        // The repeated local hour starts at t.at + after; take :30 past it.
        final repeated = t.at.add(t.after).add(const Duration(minutes: 30));
        final first = repeated.subtract(t.before);
        final second = repeated.subtract(t.after);
        expect(first.isBefore(second), isTrue);
        expect(_toUtcFromWall(repeated), first);
      },
      skip: fallBack == null ? noDst : false,
    );

    test('the result is kept to the minute', () {
      final utc = localMinuteToUtc(2026, 3, 1, 8, 0);
      expect(utc.second, 0);
      expect(utc.millisecond, 0);
      expect(utc.microsecond, 0);
    });
  });

  group('utcToLocal (AC-06b)', () {
    test('shows the same instant in the phone\'s current zone', () {
      final utc = DateTime.utc(2026, 3, 1, 6);
      final local = utcToLocal(utc);
      expect(local.isUtc, isFalse);
      expect(local.isAtSameMomentAs(utc), isTrue);
      expect(_wall(local), utc.add(local.timeZoneOffset));
    });
  });
}
