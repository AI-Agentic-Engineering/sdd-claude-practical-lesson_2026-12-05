import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_amount.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_format.dart';
import 'package:medicine_level_tracker/l10n/l10n.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final uk = lookupAppLocalizations(const Locale('uk'));

  const amounts = [
    (250.0, '250 mg'),
    (0.5, '0.5 mg'),
    (2.0, '2 mg'),
    (12.25, '12.25 mg'),
  ];

  for (final (mg, text) in amounts) {
    test('a $mg mg Dose amount is shown as "$text"', () {
      expect(formatDoseAmount(en, DoseAmount(mg)), text);
    });
  }

  test(
    'docs/adr/0004: in Ukrainian a Dose amount uses мг and a decimal comma',
    () {
      expect(formatDoseAmount(uk, DoseAmount(250)), '250 мг');
      expect(formatDoseAmount(uk, DoseAmount(12.25)), '12,25 мг');
    },
  );

  test('review R8: the two doses screens do not import each other', () {
    const dir = 'lib/features/doses/presentation';
    final form = File('$dir/dose_form_screen.dart').readAsStringSync();
    final history = File('$dir/dose_history_screen.dart').readAsStringSync();

    expect(form, isNot(contains("import 'dose_history_screen.dart'")));
    expect(history, isNot(contains('String formatDose')));
  });
}
