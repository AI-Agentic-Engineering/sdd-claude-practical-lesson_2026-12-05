import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/time/clock.dart';

void main() {
  test('SystemClock returns a UTC instant', () {
    expect(const SystemClock().now().isUtc, isTrue);
  });

  test('FixedClock normalises its instant to UTC', () {
    final local = DateTime(2026, 3, 1, 8);
    final clock = FixedClock(local);

    expect(clock.now().isUtc, isTrue);
    expect(clock.now(), local.toUtc());
  });

  test('clockProvider can be overridden with a fixed clock', () {
    final instant = DateTime.utc(2026, 3, 1, 8);
    final container = ProviderContainer(
      overrides: [clockProvider.overrideWithValue(FixedClock(instant))],
    );
    addTearDown(container.dispose);

    expect(container.read(clockProvider).now(), instant);
  });
}
