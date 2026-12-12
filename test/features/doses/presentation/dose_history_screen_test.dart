import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medicine_level_tracker/app.dart';
import 'package:medicine_level_tracker/core/routing/app_paths.dart';
import 'package:medicine_level_tracker/core/time/local_minute.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_history_screen.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_providers.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_failure.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_name.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_providers.dart';

import '../../medicines/fake_medicine_repository.dart';
import '../../medicines/medicine_fixtures.dart';
import '../dose_fixtures.dart';
import '../fake_dose_repository.dart';

final ibuprofen = medicine(id: fixtureIdFor(1), name: 'Ibuprofen');
final paracetamol = medicine(id: fixtureIdFor(2), name: 'Paracetamol');

/// The real history route plus stand-ins for the screens it leads to.
GoRouter _router(String initial) => GoRouter(
  initialLocation: initial,
  routes: [
    GoRoute(
      path: AppPaths.list,
      builder: (_, _) => const Text('stand-in list'),
    ),
    GoRoute(
      path: '/medicines/:id/edit',
      builder: (_, state) =>
          Text('stand-in edit form ${state.pathParameters['id']}'),
    ),
    GoRoute(
      path: '/medicines/:id/doses',
      builder: (_, state) =>
          DoseHistoryScreen(medicineId: state.pathParameters['id']!),
    ),
  ],
);

void main() {
  late FakeMedicineRepository medicines;
  late FakeDoseRepository doses;

  setUp(() {
    medicines = FakeMedicineRepository([ibuprofen, paracetamol]);
    doses = FakeDoseRepository();
  });

  Future<void> pumpHistory(WidgetTester tester, String medicineId) async {
    final router = _router(AppPaths.doseHistory(medicineId));
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          medicineRepositoryProvider.overrideWithValue(medicines),
          doseRepositoryProvider.overrideWithValue(doses),
          routerProvider.overrideWithValue(router),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<(String, String)> listedDoses(WidgetTester tester) => [
    for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
      ((tile.title! as Text).data!, (tile.subtitle! as Text).data!),
  ];

  /// What the default (en_US, 12-hour) localizations show for [utc].
  String shown(DateTime utc) {
    const l10n = DefaultMaterialLocalizations();
    final local = utcToLocal(utc);
    return '${l10n.formatShortDate(local)} · '
        '${l10n.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }

  testWidgets('AC-06: only this Medicine\'s Doses, newest first, amounts '
      'without trailing zeros, in local time', (tester) async {
    doses = FakeDoseRepository([
      dose(
        id: doseIdFor(1),
        medicineId: ibuprofen.id,
        takenAt: localMinuteToUtc(2026, 3, 1, 8, 0),
      ),
      dose(
        id: doseIdFor(2),
        medicineId: ibuprofen.id,
        amountMg: 150,
        takenAt: localMinuteToUtc(2026, 3, 1, 14, 0),
      ),
      dose(
        id: doseIdFor(3),
        medicineId: ibuprofen.id,
        takenAt: localMinuteToUtc(2026, 3, 2, 8, 0),
      ),
      dose(
        id: doseIdFor(4),
        medicineId: ibuprofen.id,
        amountMg: 0.5,
        takenAt: localMinuteToUtc(2026, 2, 1, 8, 0),
      ),
      dose(
        id: doseIdFor(5),
        medicineId: paracetamol.id,
        amountMg: 500,
        takenAt: localMinuteToUtc(2026, 3, 1, 9, 0),
      ),
    ]);

    await pumpHistory(tester, ibuprofen.id);

    expect(find.text('Ibuprofen'), findsOneWidget);
    expect(listedDoses(tester), [
      ('250 mg', 'Mar 2, 2026 · 8:00 AM'),
      ('150 mg', 'Mar 1, 2026 · 2:00 PM'),
      ('250 mg', 'Mar 1, 2026 · 8:00 AM'),
      ('0.5 mg', 'Feb 1, 2026 · 8:00 AM'),
    ]);
    expect(find.text('500 mg'), findsNothing);
  });

  testWidgets('AC-06b: a stored instant is shown in the phone\'s current '
      'time zone', (tester) async {
    final takenAt = DateTime.utc(2026, 3, 1, 6);
    doses = FakeDoseRepository([
      dose(medicineId: ibuprofen.id, takenAt: takenAt),
    ]);

    await pumpHistory(tester, ibuprofen.id);

    expect(listedDoses(tester), [('250 mg', shown(takenAt))]);
  });

  testWidgets('AC-07: with no Doses the history says so for this Medicine '
      'and offers to log the first one', (tester) async {
    await pumpHistory(tester, ibuprofen.id);

    expect(find.text('No Dose logged yet for Ibuprofen'), findsOneWidget);
    expect(find.text('Log the first Dose'), findsOneWidget);
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('the history holds Log a Dose, Edit Medicine and Delete '
      'Medicine', (tester) async {
    await pumpHistory(tester, ibuprofen.id);

    expect(find.byTooltip('Log a Dose'), findsOneWidget);
    expect(find.byTooltip('Edit Medicine'), findsOneWidget);
    expect(find.byTooltip('Delete Medicine'), findsOneWidget);
  });

  testWidgets('Edit Medicine opens the Medicine form for this Medicine', (
    tester,
  ) async {
    await pumpHistory(tester, ibuprofen.id);

    await tester.tap(find.byTooltip('Edit Medicine'));
    await tester.pumpAndSettle();

    expect(find.text('stand-in edit form ${ibuprofen.id}'), findsOneWidget);
  });

  testWidgets('AC-08: a rename updates the title and keeps the same Doses', (
    tester,
  ) async {
    doses = FakeDoseRepository([
      dose(id: doseIdFor(1), medicineId: ibuprofen.id),
      dose(
        id: doseIdFor(2),
        medicineId: ibuprofen.id,
        amountMg: 150,
        takenAt: DateTime.utc(2026, 3, 1, 14),
      ),
    ]);
    await pumpHistory(tester, ibuprofen.id);
    final before = listedDoses(tester);

    await medicines.update(
      ibuprofen.copyWith(
        name: (MedicineName.parse('Ibuprofen Forte') as Valid<MedicineName>)
            .value,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ibuprofen Forte'), findsOneWidget);
    expect(find.text('Ibuprofen'), findsNothing);
    expect(listedDoses(tester), before);
    expect(before, hasLength(2));
  });

  testWidgets('a Medicine that no longer exists goes back to the list', (
    tester,
  ) async {
    await pumpHistory(tester, fixtureIdFor(9));

    expect(find.text('stand-in list'), findsOneWidget);
  });

  testWidgets('a history that cannot be loaded shows an error, not a crash', (
    tester,
  ) async {
    doses.listError = StateError('disk');

    await pumpHistory(tester, ibuprofen.id);

    expect(find.text("Couldn't load the Doses."), findsOneWidget);
  });
}
