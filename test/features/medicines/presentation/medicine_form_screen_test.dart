import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medicine_level_tracker/app.dart';
import 'package:medicine_level_tracker/core/time/clock.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_form_screen.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_providers.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicines_list_screen.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicines_routes.dart';

import '../fake_medicine_repository.dart';
import '../medicine_fixtures.dart';

const halfLifeMessage =
    'The Half-life must be a positive number of hours or days.';
const nameMessage = 'The name is required and can be at most 100 characters.';
const duplicateMessage = 'A Medicine with that name already exists.';

final nameField = find.byKey(MedicineFormScreen.nameFieldKey);
final amountField = find.byKey(MedicineFormScreen.amountFieldKey);

String fieldText(WidgetTester tester, Finder field) =>
    tester.widget<TextField>(field).controller!.text;

void main() {
  late FakeMedicineRepository repository;
  late GoRouter router;

  /// What the edit form popped with: the saved Medicine's id after a save.
  late Future<String?> editResult;

  /// Pumps the real app (real routes) starting on the list.
  Future<void> pumpApp(WidgetTester tester, {String? initialLocation}) async {
    router = GoRouter(
      initialLocation: initialLocation ?? MedicinesRoutes.list,
      routes: medicinesRoutes,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          medicineRepositoryProvider.overrideWithValue(repository),
          clockProvider.overrideWithValue(
            FixedClock(DateTime.utc(2026, 12, 5, 9)),
          ),
          routerProvider.overrideWithValue(router),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openAdd(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Add Medicine'));
    await tester.pumpAndSettle();
    expect(find.text('Add Medicine'), findsWidgets);
  }

  /// Opens the edit form over the list by its path, as SCR-03's "Edit
  /// Medicine" does (dose-log ADR-0003; that screen lives in `doses`).
  Future<void> openEdit(WidgetTester tester, String name) async {
    final id = repository.all.firstWhere((m) => m.name.value == name).id;
    editResult = router.push<String>(MedicinesRoutes.edit(id));
    await tester.pumpAndSettle();
    expect(find.text('Edit Medicine'), findsOneWidget);
  }

  Future<void> fill(
    WidgetTester tester, {
    String? name,
    String? amount,
    HalfLifeUnit? unit,
  }) async {
    if (name != null) await tester.enterText(nameField, name);
    if (amount != null) await tester.enterText(amountField, amount);
    if (unit == HalfLifeUnit.days) await tester.tap(find.text('Days'));
    if (unit == HalfLifeUnit.hours) await tester.tap(find.text('Hours'));
    await tester.pump();
  }

  Future<void> tapSave(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
  }

  bool onForm() => find.byType(MedicineFormScreen).evaluate().isNotEmpty;

  group('add mode', () {
    setUp(() => repository = FakeMedicineRepository());

    testWidgets('AC-01: saving "Ibuprofen" with 2 hours makes one save with '
        'those values, returns to the list and confirms it', (tester) async {
      await pumpApp(tester);
      await openAdd(tester);
      expect(fieldText(tester, nameField), isEmpty);
      expect(fieldText(tester, amountField), isEmpty);

      await fill(tester, name: 'Ibuprofen', amount: '2');
      await tapSave(tester);

      expect(repository.writes, hasLength(1));
      expect(repository.writes.single.name.value, 'Ibuprofen');
      expect(
        repository.writes.single.halfLife,
        const HalfLife(2, HalfLifeUnit.hours),
      );
      expect(onForm(), isFalse);
      expect(find.byType(MedicinesListScreen), findsOneWidget);
      expect(find.text('Medicine saved'), findsOneWidget);
      expect(find.text('Ibuprofen'), findsOneWidget);
      expect(find.text('2 hours'), findsOneWidget);
    });

    testWidgets('dose-log ADR-0003: a saved add pops the new Medicine\'s id', (
      tester,
    ) async {
      await pumpApp(tester);
      final added = router.push<String>(MedicinesRoutes.add);
      await tester.pumpAndSettle();

      await fill(tester, name: 'Ibuprofen', amount: '2');
      await tapSave(tester);

      expect(await added, repository.writes.single.id);
    });

    testWidgets('a Half-life in days with a comma is saved as entered', (
      tester,
    ) async {
      await pumpApp(tester);
      await openAdd(tester);

      await fill(
        tester,
        name: 'Amiodarone',
        amount: '1,5',
        unit: HalfLifeUnit.days,
      );
      await tapSave(tester);

      expect(
        repository.writes.single.halfLife,
        const HalfLife(1.5, HalfLifeUnit.days),
      );
    });

    for (final amount in ['', '0', '-1', 'abc']) {
      testWidgets('AC-02: Half-life "$amount" is explained, the input is kept '
          'and nothing is saved', (tester) async {
        await pumpApp(tester);
        await openAdd(tester);

        await fill(tester, name: 'Ibuprofen', amount: amount);
        await tapSave(tester);

        expect(find.text(halfLifeMessage), findsOneWidget);
        expect(fieldText(tester, nameField), 'Ibuprofen');
        expect(fieldText(tester, amountField), amount);
        expect(repository.writes, isEmpty);
        expect(onForm(), isTrue);
      });
    }

    testWidgets('AC-03: an empty name and an invalid Half-life are explained '
        'together, the input is kept and nothing is saved', (tester) async {
      await pumpApp(tester);
      await openAdd(tester);

      await fill(tester, name: '   ', amount: '0');
      await tapSave(tester);

      expect(find.text(nameMessage), findsOneWidget);
      expect(find.text(halfLifeMessage), findsOneWidget);
      expect(fieldText(tester, nameField), '   ');
      expect(fieldText(tester, amountField), '0');
      expect(repository.writes, isEmpty);
    });

    testWidgets('AC-03: a 101-character name is explained and kept', (
      tester,
    ) async {
      await pumpApp(tester);
      await openAdd(tester);

      await fill(tester, name: 'a' * 101, amount: '2');
      await tapSave(tester);

      expect(find.text(nameMessage), findsOneWidget);
      expect(fieldText(tester, nameField), 'a' * 101);
      expect(repository.writes, isEmpty);
    });

    testWidgets('AC-04: "ibuprofen " is refused as a duplicate of '
        '"Ibuprofen", and the input is kept', (tester) async {
      repository = FakeMedicineRepository([medicine()]);
      await pumpApp(tester);
      await openAdd(tester);

      await fill(tester, name: 'ibuprofen ', amount: '2');
      await tapSave(tester);

      expect(find.text(duplicateMessage), findsOneWidget);
      expect(fieldText(tester, nameField), 'ibuprofen ');
      expect(repository.writes, isEmpty);
      expect(onForm(), isTrue);
    });

    testWidgets('an unexpected storage failure shows "couldn\'t save", keeps '
        'the input and stays on the form', (tester) async {
      repository.failWith = StateError('disk full');
      await pumpApp(tester);
      await openAdd(tester);

      await fill(tester, name: 'Ibuprofen', amount: '2');
      await tapSave(tester);

      expect(find.textContaining("Couldn't save"), findsOneWidget);
      expect(fieldText(tester, nameField), 'Ibuprofen');
      expect(fieldText(tester, amountField), '2');
      expect(onForm(), isTrue);
    });

    testWidgets('AC-10: cancelling a started add discards it without asking', (
      tester,
    ) async {
      await pumpApp(tester);
      await openAdd(tester);
      await fill(tester, name: 'Ibuprofen', amount: '2');

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(onForm(), isFalse);
      expect(find.text('No Medicine registered yet'), findsOneWidget);
      expect(find.text('Medicine saved'), findsNothing);
      expect(repository.writes, isEmpty);
    });

    testWidgets('AC-10: going back from a started add discards it', (
      tester,
    ) async {
      await pumpApp(tester);
      await openAdd(tester);
      await fill(tester, name: 'Ibuprofen', amount: '2');

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(onForm(), isFalse);
      expect(repository.writes, isEmpty);
    });
  });

  group('edit mode', () {
    final ibuprofen = medicine(id: fixtureIdFor(1));
    final paracetamol = medicine(id: fixtureIdFor(2), name: 'Paracetamol');

    setUp(() => repository = FakeMedicineRepository([ibuprofen, paracetamol]));

    testWidgets('the form is filled with the Medicine\'s current values', (
      tester,
    ) async {
      await pumpApp(tester);
      await openEdit(tester, 'Ibuprofen');

      expect(fieldText(tester, nameField), 'Ibuprofen');
      expect(fieldText(tester, amountField), '2');
      final units = tester.widget<SegmentedButton<HalfLifeUnit>>(
        find.byType(SegmentedButton<HalfLifeUnit>),
      );
      expect(units.selected, {HalfLifeUnit.hours});
    });

    testWidgets('AC-07: changing 2 to 4 hours updates the same Medicine, '
        'listed once with 4 hours', (tester) async {
      await pumpApp(tester);
      await openEdit(tester, 'Ibuprofen');

      await fill(tester, amount: '4');
      await tapSave(tester);

      expect(repository.writes.single.id, ibuprofen.id);
      expect(find.text('Ibuprofen'), findsOneWidget);
      expect(find.text('4 hours'), findsOneWidget);
      // The caller (SCR-03) shows the saved confirmation for a saved id.
      expect(await editResult, ibuprofen.id);
    });

    testWidgets('AC-08: renaming "Paracetamol" to "IBUPROFEN" is refused and '
        'the edit is kept', (tester) async {
      await pumpApp(tester);
      await openEdit(tester, 'Paracetamol');

      await fill(tester, name: 'IBUPROFEN');
      await tapSave(tester);

      expect(find.text(duplicateMessage), findsOneWidget);
      expect(fieldText(tester, nameField), 'IBUPROFEN');
      expect(repository.writes, isEmpty);
    });

    testWidgets('AC-08: renaming "Ibuprofen" to "IBUPROFEN" (its own name) is '
        'saved', (tester) async {
      await pumpApp(tester);
      await openEdit(tester, 'Ibuprofen');

      await fill(tester, name: 'IBUPROFEN');
      await tapSave(tester);

      expect(repository.writes.single.id, ibuprofen.id);
      expect(find.text('IBUPROFEN'), findsOneWidget);
      expect(find.text('Ibuprofen'), findsNothing);
    });

    for (final (field, name, amount, message) in [
      ('Half-life', 'Ibuprofen', '0', halfLifeMessage),
      ('name', ' ', '4', nameMessage),
    ]) {
      testWidgets('AC-08b: an invalid $field gives the same explanation as '
          'when adding; the edit stays and 2 hours stays stored', (
        tester,
      ) async {
        await pumpApp(tester);
        await openEdit(tester, 'Ibuprofen');

        await fill(tester, name: name, amount: amount);
        await tapSave(tester);

        expect(find.text(message), findsOneWidget);
        expect(fieldText(tester, nameField), name);
        expect(fieldText(tester, amountField), amount);
        expect(repository.writes, isEmpty);
        expect(
          (await repository.findById(ibuprofen.id))!.halfLife,
          const HalfLife(2, HalfLifeUnit.hours),
        );
      });
    }

    testWidgets('AC-10: leaving an edit (2 changed to 4) keeps 2 hours', (
      tester,
    ) async {
      await pumpApp(tester);
      await openEdit(tester, 'Ibuprofen');
      await fill(tester, amount: '4');

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(onForm(), isFalse);
      expect(repository.writes, isEmpty);
      expect(find.text('2 hours'), findsNWidgets(2));
      expect(find.text('4 hours'), findsNothing);
    });

    testWidgets('an edit route whose id no longer exists returns to the list', (
      tester,
    ) async {
      await pumpApp(
        tester,
        initialLocation: MedicinesRoutes.edit(fixtureIdFor(99)),
      );

      expect(onForm(), isFalse);
      expect(find.byType(MedicinesListScreen), findsOneWidget);
    });
  });
}
