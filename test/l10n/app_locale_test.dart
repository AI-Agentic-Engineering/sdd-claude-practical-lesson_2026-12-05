import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/app.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_providers.dart';

import '../features/medicines/fake_medicine_repository.dart';

Future<void> _bootIn(WidgetTester tester, Locale locale) async {
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        medicineRepositoryProvider.overrideWithValue(FakeMedicineRepository()),
      ],
      child: const App(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('docs/adr/0004: on a phone set to Ukrainian the app is in '
      'Ukrainian', (tester) async {
    await _bootIn(tester, const Locale('uk', 'UA'));

    expect(find.text('Ліки'), findsOneWidget);
    expect(find.text('Ще не додано жодних ліків'), findsOneWidget);
    expect(find.text('Додати перші ліки'), findsOneWidget);
    expect(find.byTooltip('Записати дозу'), findsOneWidget);
    // Material's own text (dialogs, pickers) follows too.
    expect(
      MaterialLocalizations.of(
        tester.element(find.text('Ліки')),
      ).cancelButtonLabel,
      'Скасувати',
    );
  });

  testWidgets('docs/adr/0004: a language the app does not have falls back to '
      'English', (tester) async {
    await _bootIn(tester, const Locale('de', 'DE'));

    expect(find.text('Medicines'), findsOneWidget);
    expect(find.text('No Medicine registered yet'), findsOneWidget);
  });
}
