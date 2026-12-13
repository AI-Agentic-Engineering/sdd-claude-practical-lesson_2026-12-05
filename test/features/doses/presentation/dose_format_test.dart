import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/time/local_minute.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_amount.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_format.dart';

void main() {
  const amounts = [
    (250.0, '250 mg'),
    (0.5, '0.5 mg'),
    (2.0, '2 mg'),
    (12.25, '12.25 mg'),
  ];

  for (final (mg, text) in amounts) {
    test('a $mg mg Dose amount is shown as "$text"', () {
      expect(formatDoseAmount(DoseAmount(mg)), text);
    });
  }

  testWidgets('a Dose time is shown in local time with the platform '
      'formats', (tester) async {
    late String shown;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            shown = formatDoseTime(context, localMinuteToUtc(2026, 3, 2, 8, 0));
            return const SizedBox();
          },
        ),
      ),
    );

    expect(shown, 'Mar 2, 2026 · 8:00 AM');
  });

  test('review R8: the two doses screens do not import each other', () {
    const dir = 'lib/features/doses/presentation';
    final form = File('$dir/dose_form_screen.dart').readAsStringSync();
    final history = File('$dir/dose_history_screen.dart').readAsStringSync();

    expect(form, isNot(contains("import 'dose_history_screen.dart'")));
    expect(history, isNot(contains('String formatDose')));
  });
}
