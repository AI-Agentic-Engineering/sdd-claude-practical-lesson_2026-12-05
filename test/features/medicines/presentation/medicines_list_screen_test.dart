import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medicine_level_tracker/app.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_providers.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicines_list_screen.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicines_routes.dart';

import '../fake_medicine_repository.dart';
import '../medicine_fixtures.dart';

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
                  onPressed: () => context.pop(true),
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
      ],
    ),
  ],
);

void main() {
  late FakeMedicineRepository repository;
  late GoRouter router;

  Future<void> pumpApp(WidgetTester tester) async {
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

  testWidgets('tapping a Medicine opens the form in edit mode for its id', (
    tester,
  ) async {
    repository = FakeMedicineRepository([medicine(id: fixtureIdFor(7))]);

    await pumpApp(tester);
    await tester.tap(find.text('Ibuprofen'));
    await tester.pumpAndSettle();

    expect(find.text('stand-in edit form ${fixtureIdFor(7)}'), findsOneWidget);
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

  testWidgets('a list that cannot be loaded shows an error, not a crash', (
    tester,
  ) async {
    repository = FakeMedicineRepository()..listError = StateError('broken');

    await pumpApp(tester);

    expect(find.text("Couldn't load your Medicines."), findsOneWidget);
  });
}
