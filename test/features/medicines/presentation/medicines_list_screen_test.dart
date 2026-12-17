import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medicine_level_tracker/app.dart';
import 'package:medicine_level_tracker/core/db/backup_exclusion.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_providers.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicines_list_screen.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicines_routes.dart';

import '../fake_medicine_repository.dart';
import '../medicine_fixtures.dart';

/// Medicines that are still being read.
class _LoadingMedicineRepository extends FakeMedicineRepository {
  @override
  Stream<List<Medicine>> watchAll() =>
      StreamController<List<Medicine>>().stream;
}

/// The app's real list route plus stand-in form routes, so the list can be
/// tested before (and independently of) the form screen.
GoRouter _router() => GoRouter(
  routes: [
    GoRoute(
      path: MedicinesRoutes.list,
      builder: (_, _) => const MedicinesListScreen(),
      routes: [
        GoRoute(
          path: 'medicines/new',
          builder: (context, _) => Scaffold(
            body: Column(
              children: [
                const Text('stand-in add form'),
                TextButton(
                  // A saved add pops the new Medicine's id (dose-log AC-05).
                  onPressed: () => context.pop(fixtureIdFor(42)),
                  child: const Text('pop saved'),
                ),
                TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('pop without saving'),
                ),
              ],
            ),
          ),
        ),
        GoRoute(
          path: 'medicines/:id/edit',
          builder: (_, state) =>
              Text('stand-in edit form ${state.pathParameters['id']}'),
        ),
        GoRoute(
          path: 'estimate',
          builder: (_, _) => const Text('stand-in estimate'),
        ),
        GoRoute(
          path: 'medicines/:id/doses',
          builder: (_, state) =>
              Text('stand-in dose history ${state.pathParameters['id']}'),
        ),
      ],
    ),
  ],
);

void main() {
  late FakeMedicineRepository repository;
  late GoRouter router;

  Future<void> pumpApp(
    WidgetTester tester, {
    BackupExclusion backupExclusion = BackupExclusion.notNeeded,
  }) async {
    router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          medicineRepositoryProvider.overrideWithValue(repository),
          routerProvider.overrideWithValue(router),
          backupExclusionProvider.overrideWithValue(backupExclusion),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<String> listedTitles(WidgetTester tester) => [
    for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
      ((tile.title! as Text).data!),
  ];

  String halfLifeOf(WidgetTester tester, String name) {
    final tile = tester.widget<ListTile>(
      find.ancestor(of: find.text(name), matching: find.byType(ListTile)),
    );
    return (tile.subtitle! as Text).data!;
  }

  testWidgets('AC-05 / AC-11: the list shows the stored Medicines on start, '
      'sorted by name ignoring case, each with its Half-life as entered', (
    tester,
  ) async {
    repository = FakeMedicineRepository([
      medicine(id: fixtureIdFor(1), name: 'paracetamol'),
      medicine(id: fixtureIdFor(2), name: 'Ibuprofen'),
      medicine(
        id: fixtureIdFor(3),
        name: 'Amiodarone',
        amount: 58,
        unit: HalfLifeUnit.days,
      ),
    ]);

    await pumpApp(tester);

    expect(listedTitles(tester), ['Amiodarone', 'Ibuprofen', 'paracetamol']);
    expect(halfLifeOf(tester, 'Amiodarone'), '58 days');
    expect(halfLifeOf(tester, 'Ibuprofen'), '2 hours');
    expect(halfLifeOf(tester, 'paracetamol'), '2 hours');
    expect(find.text('No Medicine registered yet'), findsNothing);
  });

  testWidgets('AC-06: with no Medicines the list says so, and the shortcut '
      'opens the form in add mode', (tester) async {
    repository = FakeMedicineRepository();

    await pumpApp(tester);

    expect(find.text('No Medicine registered yet'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);

    await tester.tap(find.text('Add your first Medicine'));
    await tester.pumpAndSettle();

    expect(find.text('stand-in add form'), findsOneWidget);
  });

  testWidgets('the add action is always available on a filled list', (
    tester,
  ) async {
    repository = FakeMedicineRepository([medicine()]);

    await pumpApp(tester);
    await tester.tap(find.byTooltip('Add Medicine'));
    await tester.pumpAndSettle();

    expect(find.text('stand-in add form'), findsOneWidget);
  });

  testWidgets('dose-log ADR-0003: tapping a Medicine opens its Dose history', (
    tester,
  ) async {
    repository = FakeMedicineRepository([medicine(id: fixtureIdFor(7))]);

    await pumpApp(tester);
    await tester.tap(find.text('Ibuprofen'));
    await tester.pumpAndSettle();

    expect(
      find.text('stand-in dose history ${fixtureIdFor(7)}'),
      findsOneWidget,
    );
  });

  testWidgets('returning from a saved form shows a saved confirmation; '
      'leaving without saving shows none', (tester) async {
    repository = FakeMedicineRepository();
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Add Medicine'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('pop without saving'));
    await tester.pumpAndSettle();
    expect(find.text('Medicine saved'), findsNothing);

    await tester.tap(find.byTooltip('Add Medicine'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('pop saved'));
    await tester.pumpAndSettle();
    expect(find.text('Medicine saved'), findsOneWidget);
  });

  testWidgets('names are plain text: markup, emoji and 100 characters render '
      'without interpretation or overflow', (tester) async {
    final long = 'Ibuprofen ${'x' * 90}';
    repository = FakeMedicineRepository([
      medicine(id: fixtureIdFor(1), name: '<b>Bold</b>'),
      medicine(id: fixtureIdFor(2), name: '💊' * 100),
      medicine(id: fixtureIdFor(3), name: long),
    ]);

    await pumpApp(tester);

    expect(find.text('<b>Bold</b>'), findsOneWidget);
    expect(find.text('💊' * 100), findsOneWidget);
    expect(find.text(long), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('review R-4: after a failed read, Try again reads the Medicines '
      'again', (tester) async {
    repository = FakeMedicineRepository([medicine()])
      ..listError = Exception('disk I/O error');
    await pumpApp(tester);
    final tryAgain = find.widgetWithText(FilledButton, 'Try again');
    expect(tryAgain, findsOneWidget);

    // Still failing: the same message, and another try.
    await tester.tap(tryAgain);
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load your Medicines."), findsOneWidget);

    repository.listError = null;
    await tester.tap(tryAgain);
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load your Medicines."), findsNothing);
    expect(tryAgain, findsNothing);
    expect(listedTitles(tester), ['Ibuprofen']);
    expect(find.byTooltip('Remaining amounts'), findsOneWidget);
  });

  testWidgets('a list that cannot be loaded shows an error, not a crash', (
    tester,
  ) async {
    repository = FakeMedicineRepository()..listError = StateError('broken');

    await pumpApp(tester);

    expect(find.text("Couldn't load your Medicines."), findsOneWidget);
  });

  group('review R-1: backup exclusion warning', () {
    const warning = 'Your Medicines may be included in iCloud backups.';

    testWidgets('AC-12: when the backup exclusion failed, the list warns that '
        'the Medicines may be backed up', (tester) async {
      repository = FakeMedicineRepository([
        medicine(id: fixtureIdFor(1), name: 'Ibuprofen'),
      ]);

      await pumpApp(tester, backupExclusion: BackupExclusion.failed);

      expect(find.text(warning), findsOneWidget);
      expect(find.text('Ibuprofen'), findsOneWidget);
      // spec Test plan, AC-12 component row: the warning sits above the list.
      expect(
        tester.getTopLeft(find.text(warning)).dy,
        lessThan(tester.getTopLeft(find.text('Ibuprofen')).dy),
      );
    });

    testWidgets('the warning also shows on the empty list', (tester) async {
      repository = FakeMedicineRepository();

      await pumpApp(tester, backupExclusion: BackupExclusion.failed);

      expect(find.text(warning), findsOneWidget);
      expect(find.text('No Medicine registered yet'), findsOneWidget);
      // ...and above the empty state.
      expect(
        tester.getTopLeft(find.text(warning)).dy,
        lessThan(tester.getTopLeft(find.text('No Medicine registered yet')).dy),
      );
    });

    for (final ok in [BackupExclusion.excluded, BackupExclusion.notNeeded]) {
      testWidgets('no warning when the exclusion is ${ok.name}', (
        tester,
      ) async {
        repository = FakeMedicineRepository();

        await pumpApp(tester, backupExclusion: ok);

        expect(find.text(warning), findsNothing);
      });
    }
  });

  group('AC-05 (estimate-view): the list offers the estimate only with a '
      'Medicine', () {
    final action = find.byTooltip('Remaining amounts');

    testWidgets('with a Medicine it opens the estimate, left of Log a Dose', (
      tester,
    ) async {
      repository = FakeMedicineRepository([medicine()]);
      await pumpApp(tester);

      expect(
        tester.getCenter(action).dx,
        lessThan(tester.getCenter(find.byTooltip('Log a Dose')).dx),
      );
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.text('stand-in estimate'), findsOneWidget);
    });

    testWidgets('it appears with the first Medicine and disappears with the '
        'last', (tester) async {
      repository = FakeMedicineRepository();
      await pumpApp(tester);
      expect(action, findsNothing);
      expect(find.byTooltip('Log a Dose'), findsOneWidget);
      expect(find.text('Add your first Medicine'), findsOneWidget);

      await repository.insert(medicine());
      await tester.pumpAndSettle();
      expect(action, findsOneWidget);

      await repository.delete(fixtureId);
      await tester.pumpAndSettle();
      expect(action, findsNothing);
    });

    testWidgets('not while the Medicines are loading', (tester) async {
      repository = _LoadingMedicineRepository();
      router = _router();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            medicineRepositoryProvider.overrideWithValue(repository),
            routerProvider.overrideWithValue(router),
          ],
          child: const App(),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(action, findsNothing);
      expect(find.byTooltip('Log a Dose'), findsOneWidget);
    });

    testWidgets('not when the Medicines cannot be read, also after they were '
        'shown', (tester) async {
      repository = FakeMedicineRepository([medicine()]);
      await pumpApp(tester);
      expect(action, findsOneWidget);

      repository.failLists(Exception('disk I/O error'));
      await tester.pumpAndSettle();

      expect(find.text("Couldn't load your Medicines."), findsOneWidget);
      expect(action, findsNothing);
      expect(find.byTooltip('Log a Dose'), findsOneWidget);
    });
  });
}
