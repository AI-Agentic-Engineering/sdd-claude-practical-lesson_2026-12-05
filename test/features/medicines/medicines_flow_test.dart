import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/app.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/core/time/clock.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_form_screen.dart';

import 'medicine_fixtures.dart';

/// End-to-end through the real app: real router, real providers, the drift
/// repository on a fresh in-memory database (ux-flows Flows US-01..US-03).
void main() {
  late AppDatabase db;

  Future<void> pumpApp(WidgetTester tester) async {
    db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(
            FixedClock(DateTime.utc(2026, 12, 5, 9)),
          ),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Unmounts the app (cancelling drift's stream queries) and closes the db.
  Future<void> tearDownApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.runAsync(db.close);
  }

  /// The stored rows, read on the real event loop: drift's futures don't
  /// complete inside the widget test's fake-async zone on their own.
  Future<List<Map<String, Object?>>> rows(WidgetTester tester) async =>
      (await tester.runAsync(() async {
        final result = await db
            .customSelect('SELECT * FROM medicines ORDER BY name_key')
            .get();
        return [for (final row in result) row.data];
      }))!;

  Future<void> fillAndSave(
    WidgetTester tester, {
    String? name,
    String? amount,
  }) async {
    if (name != null) {
      await tester.enterText(find.byKey(MedicineFormScreen.nameFieldKey), name);
    }
    if (amount != null) {
      await tester.enterText(
        find.byKey(MedicineFormScreen.amountFieldKey),
        amount,
      );
    }
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
  }

  /// dose-log ADR-0003: a Medicine is edited from its Dose history.
  Future<void> openEdit(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit Medicine'));
    await tester.pumpAndSettle();
  }

  /// From the Dose history back to the Medicines list.
  Future<void> backToList(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  Future<void> addIbuprofen(WidgetTester tester) async {
    await tester.tap(find.text('Add your first Medicine'));
    await tester.pumpAndSettle();
    await fillAndSave(tester, name: 'Ibuprofen', amount: '2');
  }

  testWidgets('AC-01: the user adds a Medicine and sees it listed', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('No Medicine registered yet'), findsOneWidget);

    await addIbuprofen(tester);

    expect(find.byType(MedicineFormScreen), findsNothing);
    expect(find.text('Medicine saved'), findsOneWidget);
    expect(find.text('Ibuprofen'), findsOneWidget);
    expect(find.text('2 hours'), findsOneWidget);
    final stored = await rows(tester);
    expect(stored, hasLength(1));
    expect(stored.single['name_key'], 'ibuprofen');
    await tearDownApp(tester);
  });

  testWidgets('AC-07: the user corrects a Half-life and sees it once', (
    tester,
  ) async {
    await pumpApp(tester);
    await addIbuprofen(tester);

    await openEdit(tester, 'Ibuprofen');
    await fillAndSave(tester, amount: '4');
    // Back on the Dose history, with the saved confirmation.
    expect(find.byType(MedicineFormScreen), findsNothing);
    expect(find.text('Medicine saved'), findsOneWidget);
    await backToList(tester);

    expect(find.text('Ibuprofen'), findsOneWidget);
    expect(find.text('4 hours'), findsOneWidget);
    expect(find.text('2 hours'), findsNothing);
    expect(await rows(tester), hasLength(1));
    await tearDownApp(tester);
  });

  testWidgets('AC-09: a rename updates the same Medicine: listed once under '
      'its new name, same id, nothing left under the old name', (tester) async {
    await pumpApp(tester);
    await addIbuprofen(tester);
    final id = (await rows(tester)).single['id'];

    await openEdit(tester, 'Ibuprofen');
    await fillAndSave(tester, name: 'Ibuprofen Forte', amount: '4');
    // The Dose history shows the new name, then so does the list.
    expect(find.text('Ibuprofen Forte'), findsOneWidget);
    await backToList(tester);

    expect(find.text('Ibuprofen Forte'), findsOneWidget);
    expect(find.text('Ibuprofen'), findsNothing);
    final stored = await rows(tester);
    expect(stored, hasLength(1));
    expect(stored.single['id'], id);
    expect(stored.single['name_key'], 'ibuprofen forte');
    expect(stored.single['half_life_amount'], 4.0);

    // Reopening the edit form shows the new values.
    await openEdit(tester, 'Ibuprofen Forte');
    expect(
      tester
          .widget<TextField>(find.byKey(MedicineFormScreen.nameFieldKey))
          .controller!
          .text,
      'Ibuprofen Forte',
    );
    expect(
      tester
          .widget<TextField>(find.byKey(MedicineFormScreen.amountFieldKey))
          .controller!
          .text,
      '4',
    );
    await tearDownApp(tester);
  });

  testWidgets('AC-10: leaving a started add or an edit changes nothing', (
    tester,
  ) async {
    await pumpApp(tester);
    await addIbuprofen(tester);
    final before = await rows(tester);
    ScaffoldMessenger.of(
      tester.element(find.text('Ibuprofen')),
    ).removeCurrentSnackBar();
    await tester.pumpAndSettle();

    // A started add, left with back.
    await tester.tap(find.byTooltip('Add Medicine'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(MedicineFormScreen.nameFieldKey),
      'Paracetamol',
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    // An edit of 2 to 4 hours, left with cancel.
    await openEdit(tester, 'Ibuprofen');
    await tester.enterText(find.byKey(MedicineFormScreen.amountFieldKey), '4');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await backToList(tester);

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Medicine saved'), findsNothing);
    expect(find.text('Paracetamol'), findsNothing);
    expect(find.text('2 hours'), findsOneWidget);
    expect(await rows(tester), before);
    await tearDownApp(tester);
  });

  testWidgets('50 seeded Medicines all render in order without error', (
    tester,
  ) async {
    db = AppDatabase(NativeDatabase.memory());
    final names = [
      for (var i = 1; i <= 50; i++) 'Medicine ${'$i'.padLeft(2, '0')}',
    ];
    await tester.runAsync(
      () => seedMedicines(db, [
        for (var i = 0; i < 50; i++)
          medicine(id: fixtureIdFor(i + 1), name: names[49 - i]),
      ]),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Medicine 01'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Medicine 50'), 400);
    expect(find.text('Medicine 50'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tearDownApp(tester);
  });
}
