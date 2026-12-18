import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/app.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/core/routing/app_paths.dart';
import 'package:medicine_level_tracker/core/time/clock.dart';
import 'package:medicine_level_tracker/core/time/local_minute.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_amount.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_history_screen.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_providers.dart';
import 'package:medicine_level_tracker/features/estimate/presentation/estimate_screen.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_providers.dart';

import '../../../core/time/movable_clock.dart';
import '../../doses/dose_fixtures.dart';
import '../../medicines/medicine_fixtures.dart';
import 'estimate_harness.dart';

/// Freshness (spec §6): a change made while another screen covers the
/// estimate shows on the FIRST frame after coming back. Everything settles
/// before the pop, then exactly one frame is pumped: settling after the pop
/// would hide an old amount shown for one frame.
void main() {
  final ibuprofen = medicine(id: fixtureIdFor(1), amount: 4);
  final paracetamol = medicine(id: fixtureIdFor(2), name: 'Paracetamol');

  DateTime march14(int hour, [int minute = 0]) =>
      localMinuteToUtc(2026, 3, 14, hour, minute);

  final eight = dose(
    id: doseIdFor(1),
    medicineId: ibuprofen.id,
    amountMg: 100,
    takenAt: march14(8),
  );
  final twelve = dose(
    id: doseIdFor(2),
    medicineId: ibuprofen.id,
    amountMg: 100,
    takenAt: march14(12),
  );
  final other = dose(
    id: doseIdFor(3),
    medicineId: paracetamol.id,
    amountMg: 500,
    takenAt: march14(14),
  );

  /// The real app on a fresh in-memory database, with the estimate open.
  Future<void> freshnessTest(
    WidgetTester tester, {
    required List<Dose> doses,
    required Future<void> Function(
      ProviderContainer container,
      MovableClock clock,
    )
    body,
    DateTime? now,
  }) async {
    final db = AppDatabase(NativeDatabase.memory());
    final clock = MovableClock(now ?? march14(16));
    await tester.runAsync(() async {
      await seedMedicines(db, [ibuprofen, paracetamol]);
      await seedDoses(db, doses);
    });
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
    final container = ProviderScope.containerOf(
      tester.element(find.byType(App)),
    );
    container.read(routerProvider).push(AppPaths.estimate);
    await tester.pumpAndSettle();

    await body(container, clock);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.runAsync(db.close);
  }

  /// Covers the estimate with Ibuprofen's Dose history, runs [change] there,
  /// optionally lets time pass, goes back and renders one frame.
  Future<void> whileCovered(
    WidgetTester tester,
    ProviderContainer container,
    Future<void> Function() change, {
    (MovableClock, Duration)? thenPass,
  }) async {
    final router = container.read(routerProvider);
    router.push(AppPaths.doseHistory(ibuprofen.id));
    await tester.pumpAndSettle();
    expect(find.byType(DoseHistoryScreen), findsOneWidget);

    var done = false;
    change().then((_) => done = true);
    await tester.pumpAndSettle();
    expect(done, isTrue);
    if (thenPass case (final clock, final duration)) {
      // Both the clock and the timers move on while it is still covered.
      clock.advance(duration);
      await tester.pump(duration);
      await tester.pumpAndSettle();
    }

    router.pop();
    await tester.pump();
  }

  ShownRow ibuprofenRow(WidgetTester tester) => shownRows(tester).first;

  testWidgets('AC-12: the first frame after a Dose is corrected, then deleted, '
      'is already right', (tester) async {
    await freshnessTest(
      tester,
      doses: [
        eight.copyWith(amount: DoseAmount(2500)),
        twelve,
      ],
      body: (container, _) async {
        final repository = container.read(doseRepositoryProvider);
        expect(ibuprofenRow(tester).$2, '675 mg');

        await whileCovered(tester, container, () => repository.update(eight));
        expect(ibuprofenRow(tester), (
          'Ibuprofen',
          '75 mg',
          'Half-life 4 hours · 2 Doses counted',
        ));
        await tester.pumpAndSettle();

        await whileCovered(
          tester,
          container,
          () => repository.delete(twelve.id),
        );
        expect(ibuprofenRow(tester), (
          'Ibuprofen',
          '25 mg',
          'Half-life 4 hours · 1 Dose counted',
        ));
      },
    );
  });

  testWidgets('AC-04: a Dose logged and minutes passed while covered: the '
      'first frame is for the current minute', (tester) async {
    await freshnessTest(
      tester,
      now: march14(9),
      doses: [other.copyWith(takenAt: march14(7))],
      body: (container, clock) async {
        expect(ibuprofenRow(tester).$2, '0 mg');

        await whileCovered(
          tester,
          container,
          () => container
              .read(doseRepositoryProvider)
              .insert(eight.copyWith(takenAt: march14(9, 5))),
          thenPass: (clock, const Duration(minutes: 6)),
        );

        expect(find.text(shownTime(march14(9, 6))), findsOneWidget);
        expect(ibuprofenRow(tester), (
          'Ibuprofen',
          '99.71 mg',
          'Half-life 4 hours · 1 Dose counted',
        ));
      },
    );
  });

  testWidgets('AC-13: the first frame after a rename, then after a new '
      'Half-life', (tester) async {
    final forte = medicine(id: ibuprofen.id, name: 'Ibuprofen Forte');
    final Medicine renamed = ibuprofen.copyWith(name: forte.name);
    final Medicine changed = renamed.copyWith(
      halfLife: const HalfLife(8, HalfLifeUnit.hours),
    );
    await freshnessTest(
      tester,
      doses: [eight, twelve],
      body: (container, _) async {
        final repository = container.read(medicineRepositoryProvider);
        expect(ibuprofenRow(tester).$2, '75 mg');

        await whileCovered(tester, container, () => repository.update(renamed));
        expect(ibuprofenRow(tester), (
          'Ibuprofen Forte',
          '75 mg',
          'Half-life 4 hours · 2 Doses counted',
        ));
        expect(shownRows(tester), hasLength(2));
        expect(find.text('Ibuprofen'), findsNothing);
        await tester.pumpAndSettle();

        await whileCovered(tester, container, () => repository.update(changed));
        expect(ibuprofenRow(tester), (
          'Ibuprofen Forte',
          '120.71 mg',
          'Half-life 8 hours · 2 Doses counted',
        ));
      },
    );
  });

  testWidgets('AC-14: a Medicine deleted from its Dose history is gone from '
      'the reopened estimate; its name registered again starts at 0', (
    tester,
  ) async {
    await freshnessTest(
      tester,
      doses: [eight, other],
      body: (container, _) async {
        final router = container.read(routerProvider);
        final paracetamolBefore = shownRows(tester).last;
        router.push(AppPaths.doseHistory(ibuprofen.id));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Delete Medicine'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        // Back on the Medicines list; reopen the estimate.
        router.push(AppPaths.estimate);
        // Every frame until it settles: an old row must not show even once.
        await tester.pump();
        for (var frame = 1; frame <= 12; frame++) {
          await tester.pump(const Duration(milliseconds: 30));
          final estimate = find.byType(EstimateScreen);
          expect(estimate, findsOneWidget, reason: 'frame $frame');
          for (final old in ['Ibuprofen', '25 mg']) {
            expect(
              find.descendant(of: estimate, matching: find.text(old)),
              findsNothing,
              reason: 'frame $frame',
            );
          }
        }
        await tester.pumpAndSettle();
        expect(shownRows(tester), [paracetamolBefore]);

        container
            .read(medicineRepositoryProvider)
            .insert(medicine(id: fixtureIdFor(9), amount: 4))
            .ignore();
        await tester.pumpAndSettle();
        expect(shownRows(tester), [
          ('Ibuprofen', '0 mg', 'Half-life 4 hours · 0 Doses counted'),
          paracetamolBefore,
        ]);
      },
    );
  });
}
