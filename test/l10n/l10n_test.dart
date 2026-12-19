import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_failure.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_failure_text.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_failure.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_failure_text.dart';
import 'package:medicine_level_tracker/l10n/l10n.dart';

/// The message keys of an ARB file: its entries without `@` metadata.
Set<String> _keys(String path) =>
    (jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>).keys
        .where((k) => !k.startsWith('@'))
        .toSet();

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final uk = lookupAppLocalizations(const Locale('uk'));

  test('docs/adr/0004: the app supports English (the fallback, first) and '
      'Ukrainian', () {
    expect(AppLocalizations.supportedLocales, const [
      Locale('en'),
      Locale('uk'),
    ]);
  });

  test('docs/adr/0004: the Ukrainian ARB translates every English message and '
      'adds none', () {
    expect(_keys('lib/l10n/app_uk.arb'), _keys('lib/l10n/app_en.arb'));
  });

  test('docs/adr/0004: iOS declares both languages, so it reports Ukrainian to '
      'the app', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(
      plist,
      matches(
        RegExp(
          r'<key>CFBundleLocalizations</key>\s*<array>\s*'
          r'<string>en</string>\s*<string>uk</string>\s*</array>',
        ),
      ),
    );
  });

  group('LocalizedNumbers.decimal', () {
    test('uses the language\'s decimal separator', () {
      expect(en.decimal(1.5), '1.5');
      expect(uk.decimal(1.5), '1,5');
      expect(uk.decimal(2.0), '2');
      expect(uk.decimal(1.5e-7), '0,00000015');
    });
  });

  group('pluralCount', () {
    test('is the number itself below 1000', () {
      expect(pluralCount(0), 0);
      expect(pluralCount(21), 21);
      expect(pluralCount(999), 999);
    });

    test('keeps the last two digits above it, also past the int range', () {
      expect(pluralCount(1001) % 100, 1);
      expect(pluralCount(1011) % 100, 11);
      expect(pluralCount(1e20) % 100, 0);
      expect(pluralCount(1e20), greaterThanOrEqualTo(100));
    });
  });

  group('docs/adr/0004: failure explanations follow the language', () {
    test('Medicine failures', () {
      for (final f in const [
        InvalidName(),
        InvalidHalfLife(),
        DuplicateName(),
      ]) {
        // English keeps the domain's own wording.
        expect(medicineFailureText(en, f), f.message);
      }
      expect(
        medicineFailureText(uk, const DuplicateName()),
        'Ліки з такою назвою вже є.',
      );
    });

    test('Dose failures', () {
      for (final f in const [
        NoMedicineChosen(),
        InvalidAmount(),
        FutureTime(),
      ]) {
        expect(doseFailureText(en, f), f.message);
      }
      expect(
        doseFailureText(uk, const FutureTime()),
        'Дозу можна записати лише на час, який уже минув.',
      );
    });
  });

  group('docs/adr/0004: Ukrainian plurals in sentences', () {
    test('the delete-Medicine warning', () {
      expect(uk.deleteMedicineDoses(0), 'Записаних доз немає.');
      expect(uk.deleteMedicineDoses(1), 'Разом із ними буде видалено 1 дозу.');
      expect(uk.deleteMedicineDoses(3), 'Разом із ними буде видалено 3 дози.');
      expect(uk.deleteMedicineDoses(5), 'Разом із ними буде видалено 5 доз.');
      expect(en.deleteMedicineDoses(1), 'Its 1 Dose will also be deleted.');
      expect(en.deleteMedicineDoses(2), 'Its 2 Doses will also be deleted.');
    });

    test('what an estimate row is based on', () {
      expect(
        uk.estimateRowDetails('8 годин', 21),
        'Період напіввиведення 8 годин · враховано 21 дозу',
      );
      expect(
        en.estimateRowDetails('8 hours', 1),
        'Half-life 8 hours · 1 Dose counted',
      );
    });
  });
}
