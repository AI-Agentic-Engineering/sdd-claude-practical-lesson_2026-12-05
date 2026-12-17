import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/estimate/domain/chosen_moment.dart';

void main() {
  final utc = DateTime.utc(2026, 3, 1, 10, 30);

  test('Now equals Now', () {
    expect(const Now(), const Now());
    expect(const Now(), isNot(Picked(utc)));
  });

  test('Picked has value equality on its instant', () {
    expect(Picked(utc), Picked(DateTime.utc(2026, 3, 1, 10, 30)));
    expect(Picked(utc).hashCode, Picked(utc).hashCode);
    expect(Picked(utc), isNot(Picked(utc.add(const Duration(minutes: 1)))));
  });

  test('Picked accepts only a UTC instant', () {
    expect(() => Picked(DateTime(2026, 3, 1)), throwsAssertionError);
  });

  test('Picked accepts an instant with seconds: in 1900 some zones had an '
      'offset with seconds', () {
    final instant = DateTime.utc(1900, 1, 1, 0, 0, 4);

    expect(Picked(instant).utc, instant);
  });

  test('Now resolves to the current minute, Picked to its own instant', () {
    final minute = DateTime.utc(2026, 3, 14, 16);

    expect(const Now().resolve(minute), minute);
    expect(Picked(utc).resolve(minute), utc);
  });
}
