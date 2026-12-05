import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/ids/id_generator.dart';
import 'package:medicine_level_tracker/core/time/clock.dart';
import 'package:uuid/uuid.dart';

void main() {
  test('generates valid, unique UUID v7 strings', () {
    final generator = IdGenerator(const SystemClock());
    final ids = List.generate(100, (_) => generator.next());

    for (final id in ids) {
      expect(Uuid.isValidUUID(fromString: id), isTrue, reason: id);
      expect(id[14], '7', reason: 'version nibble of $id');
    }
    expect(ids.toSet(), hasLength(ids.length));
  });

  test('ids are ordered by the clock time they were created at', () {
    final earlier = IdGenerator(FixedClock(DateTime.utc(2026, 3, 1, 8))).next();
    final later = IdGenerator(FixedClock(DateTime.utc(2026, 3, 1, 9))).next();

    expect(earlier.compareTo(later), lessThan(0));
  });

  test('idGeneratorProvider uses the overridden clock', () {
    final instant = DateTime.utc(2026, 3, 1, 8);
    final container = ProviderContainer(
      overrides: [clockProvider.overrideWithValue(FixedClock(instant))],
    );
    addTearDown(container.dispose);

    final id = container.read(idGeneratorProvider).next();
    final millis = int.parse(
      id.replaceAll('-', '').substring(0, 12),
      radix: 16,
    );
    expect(millis, instant.millisecondsSinceEpoch);
  });
}
