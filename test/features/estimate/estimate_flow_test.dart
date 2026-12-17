import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/app.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/core/time/clock.dart';
import 'package:medicine_level_tracker/core/time/local_minute.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_form_screen.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_history_screen.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_form_screen.dart';

import '../../core/time/movable_clock.dart';
import '../doses/dose_fixtures.dart';
import '../medicines/medicine_fixtures.dart';
import 'presentation/estimate_harness.dart';

/// End-to-end through the real app, by taps only: real router, real
/// providers, the drift repositories on a fresh in-memory database (ux-flows
/// Flows US-01..US-04).
void main() {
  late AppDatabase db;
  late MovableClock clock;

  final ibuprofen = medicine(id: fixtureIdFor(1), amount: 4);
  final paracetamol = medicine(id: fixtureIdFor(2), name: 'Paracetamol');

  DateTime march14(int hour, [int minute = 0]) =>
      localMinuteToUtc(2026, 3, 14, hour, minute);

  Dose taken(int n, Medicine of, double mg, DateTime at) =>
      dose(id: doseIdFor(n), medicineId: of.id, amountMg: mg, takenAt: at);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    clock = MovableClock(march14(16));
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(clock),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> start(
    WidgetTester tester,
    List<Medicine> medicines,
    List<Dose> doses,
  ) async {
    await tester.runAsync(() async {
      await seedMedicines(db, medicines);
      await seedDoses(db, doses);
    });
    await pumpApp(tester);
  }

  /// Unmounts the app, cancelling drift's stream queries and the timers.
  Future<void> stopApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  }

  Future<void> tearDownApp(WidgetTester tester) async {
    await stopApp(tester);
    await tester.runAsync(db.close);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  Future<void> openEstimate(WidgetTester tester) =>
      tap(tester, find.byTooltip('Remaining amounts'));

  Future<void> save(WidgetTester tester) =>
      tap(tester, find.widgetWithText(FilledButton, 'Save'));

  Future<void> confirmDelete(WidgetTester tester) => tap(
    tester,
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Delete'),
    ),
  );

  /// Lets real time pass: both the clock and the timers.
  Future<void> elapse(WidgetTester tester, Duration duration) async {
    clock.advance(duration);
    await tester.pump(duration);
    await tester.pumpAndSettle();
  }

  /// Every stored row of both tables, read on the real event loop.
  Future<List<Map<String, Object?>>> stored(WidgetTester tester) async =>
      (await tester.runAsync(() async {
        final rows = [
          ...await db.customSelect('SELECT * FROM medicines ORDER BY id').get(),
          ...await db.customSelect('SELECT * FROM doses ORDER BY id').get(),
        ];
        return [for (final row in rows) row.data];
      }))!;

  testWidgets('AC-01: the estimate opens from the Medicines list at now', (
    tester,
  ) async {
    await start(
      tester,
      [ibuprofen, paracetamol],
      [taken(1, ibuprofen, 100, march14(8))],
    );

    await openEstimate(tester);

    expect(find.text('Now'), findsOneWidget);
    expect(find.text(shownTime(march14(16))), findsOneWidget);
    expect(shownRows(tester), [
      ('Ibuprofen', '25 mg', 'Half-life 4 hours · 1 Dose counted'),
      ('Paracetamol', '0 mg', 'Half-life 2 hours · 0 Doses counted'),
    ]);
    expect(find.text(noticeText), findsOneWidget);
    await tearDownApp(tester);
  });

  testWidgets('AC-04: a Dose logged at 09:05 counts on return at 09:06; left '
      'open until 10:00, the amount is for 10:00', (tester) async {
    clock.instant = march14(9);
    await start(tester, [ibuprofen], []);
    await openEstimate(tester);
    expect(find.text(shownTime(march14(9))), findsOneWidget);

    await tap(tester, find.text('Ibuprofen'));
    await elapse(tester, const Duration(minutes: 5));
    await tap(tester, find.byTooltip('Log a Dose'));
    await tester.enterText(find.byKey(DoseFormScreen.amountFieldKey), '100');
    await save(tester);
    await elapse(tester, const Duration(minutes: 1));
    await back(tester);

    expect(find.text(shownTime(march14(9, 6))), findsOneWidget);
    expect(shownRows(tester), [
      ('Ibuprofen', '99.71 mg', 'Half-life 4 hours · 1 Dose counted'),
    ]);

    for (var minute = 7; minute <= 60; minute++) {
      await elapse(tester, const Duration(minutes: 1));
    }
    expect(find.text(shownTime(march14(10))), findsOneWidget);
    expect(shownRows(tester).single.$2, '85.31 mg');
    await tearDownApp(tester);
  });

  testWidgets('AC-10: a picked moment is kept on a visit to the Dose history '
      'and in the background, and is now again after leaving or a fresh '
      'start', (tester) async {
    await start(tester, [ibuprofen], [taken(1, ibuprofen, 100, march14(8))]);
    await openEstimate(tester);
    final noon = find.text(shownTime(march14(12)));
    await pickMomentInUi(tester, '03/14/2026', time: (12, 0));
    expect(noon, findsOneWidget);
    expect(shownRows(tester).single.$2, '50 mg');

    await tap(tester, find.text('Ibuprofen'));
    expect(find.byType(DoseHistoryScreen), findsOneWidget);
    await back(tester);
    expect(noon, findsOneWidget);
    expect(shownRows(tester).single.$2, '50 mg');

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    clock.advance(const Duration(minutes: 10));
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(noon, findsOneWidget);
    expect(shownRows(tester).single.$2, '50 mg');

    await back(tester);
    await openEstimate(tester);
    expect(find.text('Now'), findsOneWidget);
    expect(noon, findsNothing);

    await pickMomentInUi(tester, '03/14/2026', time: (12, 0));
    expect(noon, findsOneWidget);
    await stopApp(tester);
    await pumpApp(tester);
    await openEstimate(tester);
    expect(find.text('Now'), findsOneWidget);
    expect(noon, findsNothing);
    await tearDownApp(tester);
  });

  testWidgets('AC-12: a mistyped Dose is corrected, then another is deleted', (
    tester,
  ) async {
    await start(
      tester,
      [ibuprofen],
      [
        taken(1, ibuprofen, 2500, march14(8)),
        taken(2, ibuprofen, 100, march14(12)),
      ],
    );
    await openEstimate(tester);
    expect(shownRows(tester), [
      ('Ibuprofen', '675 mg', 'Half-life 4 hours · 2 Doses counted'),
    ]);

    await tap(tester, find.text('Ibuprofen'));
    await tap(tester, find.text('2500 mg'));
    await tester.enterText(find.byKey(DoseFormScreen.amountFieldKey), '100');
    await save(tester);
    await back(tester);
    expect(shownRows(tester), [
      ('Ibuprofen', '75 mg', 'Half-life 4 hours · 2 Doses counted'),
    ]);

    await tap(tester, find.text('Ibuprofen'));
    await tap(tester, find.text(shownTime(march14(12))));
    await tap(tester, find.byTooltip('Delete Dose'));
    await confirmDelete(tester);
    await back(tester);
    expect(shownRows(tester), [
      ('Ibuprofen', '25 mg', 'Half-life 4 hours · 1 Dose counted'),
    ]);
    await tearDownApp(tester);
  });

  testWidgets('AC-14: a deleted Medicine has no row; its name registered again '
      'starts at 0 mg', (tester) async {
    await start(
      tester,
      [ibuprofen, paracetamol],
      [
        taken(1, ibuprofen, 100, march14(8)),
        taken(2, paracetamol, 500, march14(14)),
      ],
    );
    const paracetamolRow = (
      'Paracetamol',
      '250 mg',
      'Half-life 2 hours · 1 Dose counted',
    );
    await openEstimate(tester);
    expect(shownRows(tester).last, paracetamolRow);

    await tap(tester, find.text('Ibuprofen'));
    await tap(tester, find.byTooltip('Delete Medicine'));
    expect(find.text('Its 1 Dose will also be deleted.'), findsOneWidget);
    await confirmDelete(tester);
    await openEstimate(tester);
    expect(shownRows(tester), [paracetamolRow]);

    await back(tester);
    await tap(tester, find.byTooltip('Add Medicine'));
    await tester.enterText(
      find.byKey(MedicineFormScreen.nameFieldKey),
      'Ibuprofen',
    );
    await tester.enterText(find.byKey(MedicineFormScreen.amountFieldKey), '4');
    await save(tester);
    await openEstimate(tester);
    expect(shownRows(tester), [
      ('Ibuprofen', '0 mg', 'Half-life 4 hours · 0 Doses counted'),
      paracetamolRow,
    ]);
    await tearDownApp(tester);
  });

  testWidgets('AC-16: looking at estimates and picking moments stores '
      'nothing', (tester) async {
    await start(
      tester,
      [ibuprofen, paracetamol],
      [taken(1, ibuprofen, 100, march14(8))],
    );
    final before = await stored(tester);
    expect(before, hasLength(3));

    await openEstimate(tester);
    await pickMomentInUi(tester, '03/14/2026', time: (12, 0));
    await pickMomentInUi(tester, '03/20/2026');
    await tap(tester, find.text('Back to now'));
    await back(tester);

    expect(await stored(tester), before);
    await tearDownApp(tester);
  });
}
