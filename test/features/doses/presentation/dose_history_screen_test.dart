import 'dart:async';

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

/// Holds every Doses count open until [release] completes.
class _HeldCountDoseRepository extends FakeDoseRepository {
  _HeldCountDoseRepository(super.seed);

  final release = Completer<void>();

  @override
  Future<int> countForMedicine(String medicineId) async {
    await release.future;
    return super.countForMedicine(medicineId);
  }
}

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

  // The spec's outcome, not the conversion code: 08:00 Kyiv time (06:00
  // UTC) is shown as 07:00 in Warsaw time. Runs when the host's offset on
  // 1 March 2026 is +1h, e.g. TZ=Europe/Warsaw (release check DL-5).
  final warsawOffset =
      DateTime.utc(2026, 3, 1, 6).toLocal().timeZoneOffset ==
      const Duration(hours: 1);
  testWidgets(
    'AC-06b: 08:00 Kyiv time is shown as 7:00 AM on 1 March in Warsaw time',
    (tester) async {
      doses = FakeDoseRepository([
        dose(medicineId: ibuprofen.id, takenAt: DateTime.utc(2026, 3, 1, 6)),
      ]);

      await pumpHistory(tester, ibuprofen.id);

      expect(listedDoses(tester), [('250 mg', 'Mar 1, 2026 · 7:00 AM')]);
    },
    // Skipped elsewhere: run with TZ=Europe/Warsaw to execute it.
    skip: !warsawOffset,
  );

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

  group('AC-12: Delete Medicine', () {
    Finder inDialog(String text) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(text),
    );

    Future<void> openWarning(WidgetTester tester) async {
      await pumpHistory(tester, ibuprofen.id);
      await tester.tap(find.byTooltip('Delete Medicine'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
    }

    void seedIbuprofenDoses(int count) {
      doses = FakeDoseRepository([
        for (var i = 1; i <= count; i++)
          dose(
            id: doseIdFor(i),
            medicineId: ibuprofen.id,
            takenAt: DateTime.utc(2026, 3, 1, 7 + i),
          ),
        dose(id: doseIdFor(9), medicineId: paracetamol.id),
      ]);
    }

    testWidgets('the warning names how many Doses will also be deleted', (
      tester,
    ) async {
      seedIbuprofenDoses(3);
      await openWarning(tester);

      expect(inDialog('Delete Ibuprofen?'), findsOneWidget);
      expect(inDialog('Its 3 Doses will also be deleted.'), findsOneWidget);
    });

    testWidgets('one Dose is named in the singular', (tester) async {
      seedIbuprofenDoses(1);
      await openWarning(tester);

      expect(inDialog('Its 1 Dose will also be deleted.'), findsOneWidget);
    });

    testWidgets('with no Doses it still asks to confirm', (tester) async {
      await openWarning(tester);

      expect(inDialog('Delete Ibuprofen?'), findsOneWidget);
      expect(inDialog('It has no Doses.'), findsOneWidget);
      expect(medicines.deletes, isEmpty);
    });

    testWidgets('cancel changes nothing and stays on the history', (
      tester,
    ) async {
      seedIbuprofenDoses(3);
      await openWarning(tester);

      await tester.tap(inDialog('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(DoseHistoryScreen), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(3));
      expect(medicines.deletes, isEmpty);
      expect(medicines.all, [ibuprofen, paracetamol]);
    });

    testWidgets('AC-13: confirm deletes the Medicine and lands on the list, '
        'Paracetamol\'s Doses unchanged', (tester) async {
      seedIbuprofenDoses(3);
      await openWarning(tester);

      await tester.tap(inDialog('Delete'));
      await tester.pumpAndSettle();

      expect(medicines.deletes, [ibuprofen.id]);
      expect(medicines.all, [paracetamol]);
      expect(find.text('stand-in list'), findsOneWidget);
      expect(await doses.countForMedicine(paracetamol.id), 1);
    });

    testWidgets('review R5: a storage failure says so and stays on the '
        'history with the Medicine and its Doses', (tester) async {
      seedIbuprofenDoses(3);
      medicines.failWith = StateError('disk full');
      await openWarning(tester);

      await tester.tap(inDialog('Delete'));
      await tester.pumpAndSettle();

      expect(
        find.text("Couldn't delete the Medicine. Try again."),
        findsOneWidget,
      );
      expect(find.byType(DoseHistoryScreen), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(3));
      expect(medicines.all, [ibuprofen, paracetamol]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('review r2 N1: a failed Doses count shows no warning, says '
        'so, and keeps the Medicine and its Doses', (tester) async {
      seedIbuprofenDoses(3);
      doses.failWith = StateError('disk full');
      await pumpHistory(tester, ibuprofen.id);

      await tester.tap(find.byTooltip('Delete Medicine'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.text("Couldn't delete the Medicine. Try again."),
        findsOneWidget,
      );
      expect(find.byType(DoseHistoryScreen), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(3));
      expect(medicines.deletes, isEmpty);
      expect(medicines.all, [ibuprofen, paracetamol]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('review r2 N2: Delete Medicine is disabled while it runs, so '
        'a second tap opens no second warning', (tester) async {
      final held = _HeldCountDoseRepository([
        dose(id: doseIdFor(1), medicineId: ibuprofen.id),
      ]);
      doses = held;
      await pumpHistory(tester, ibuprofen.id);
      final button = find.widgetWithIcon(IconButton, Icons.delete_outline);

      await tester.tap(button);
      await tester.pump();

      expect(tester.widget<IconButton>(button).onPressed, isNull);
      await tester.tap(button, warnIfMissed: false);
      held.release.complete();
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(inDialog('Its 1 Dose will also be deleted.'), findsOneWidget);
    });
  });
}
