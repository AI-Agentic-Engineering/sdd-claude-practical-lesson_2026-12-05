import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/time/local_minute.dart';
import 'package:medicine_level_tracker/features/estimate/presentation/approximation_notice.dart';
import 'package:medicine_level_tracker/features/estimate/presentation/estimate_providers.dart';
import 'package:medicine_level_tracker/features/estimate/presentation/estimate_screen.dart';
import 'package:medicine_level_tracker/features/medicines/domain/half_life.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine.dart';

import '../../doses/dose_fixtures.dart';
import '../../doses/fake_dose_repository.dart';
import '../../medicines/fake_medicine_repository.dart';
import '../../medicines/medicine_fixtures.dart';
import 'estimate_harness.dart';

/// Medicines that are still being read.
class _LoadingMedicineRepository extends FakeMedicineRepository {
  @override
  Stream<List<Medicine>> watchAll() =>
      StreamController<List<Medicine>>().stream;
}

void main() {
  final ibuprofen = medicine(id: fixtureIdFor(1), amount: 4);
  final paracetamol = medicine(id: fixtureIdFor(2), name: 'paracetamol');
  // A storage failure is an Exception, which Riverpod would retry.
  final failure = Exception('disk I/O error');

  DateTime march14(int hour, [int minute = 0]) =>
      localMinuteToUtc(2026, 3, 14, hour, minute);

  /// AC-01: Ibuprofen with 100 mg at 08:00, Paracetamol with no Doses.
  EstimateHarness ac01(WidgetTester tester, {DateTime? now}) =>
      EstimateHarness(tester, now: now)
        ..medicines = FakeMedicineRepository([paracetamol, ibuprofen])
        ..doses = FakeDoseRepository([
          dose(medicineId: ibuprofen.id, amountMg: 100, takenAt: march14(8)),
        ]);

  void expectNoAmounts(WidgetTester tester) {
    expect(shownRows(tester), isEmpty);
    expect(find.textContaining('mg'), findsNothing);
    expect(find.text('Now'), findsNothing);
    expect(find.byIcon(Icons.edit_calendar), findsNothing);
    expect(find.byType(ApproximationNotice), findsNothing);
  }

  void expectCouldNotLoad(WidgetTester tester) {
    expectNoAmounts(tester);
    expect(find.text(couldNotLoad), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Try again'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  }

  testWidgets('loading: only a spinner', (tester) async {
    final h = ac01(tester)..medicines = _LoadingMedicineRepository();
    await h.pumpScreen();
    await tester.pump();
    await tester.pump();

    expect(find.text('Remaining amounts'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expectNoAmounts(tester);
  });

  group('default: amounts at now', () {
    testWidgets('AC-01: now, and one row per Medicine in the list\'s order', (
      tester,
    ) async {
      final h = ac01(tester);
      await h.open();

      expect(find.text('Now'), findsOneWidget);
      expect(find.text(shownTime(march14(16))), findsOneWidget);
      expect(h.rows, [
        ('Ibuprofen', '25 mg', 'Half-life 4 hours · 1 Dose counted'),
        ('paracetamol', '0 mg', 'Half-life 2 hours · 0 Doses counted'),
      ]);
      expect(find.text(noticeText), findsOneWidget);
    });

    testWidgets('AC-03: every row shows its rounded amount text', (
      tester,
    ) async {
      final at = march14(16);
      final names = ['A', 'B', 'C', 'D', 'E'];
      final meds = [
        for (final (i, name) in names.indexed)
          medicine(
            id: fixtureIdFor(i + 1),
            name: name,
            amount: name == 'D' ? 0.000001 : 4,
          ),
      ];
      final h = EstimateHarness(tester)
        ..medicines = FakeMedicineRepository(meds)
        ..doses = FakeDoseRepository([
          for (final (i, mg) in [12.5, 0.374, 0.004].indexed)
            dose(
              id: doseIdFor(i + 1),
              medicineId: meds[i].id,
              amountMg: mg,
              takenAt: at,
            ),
          dose(
            id: doseIdFor(4),
            medicineId: meds[3].id,
            amountMg: 100,
            takenAt: march14(8),
          ),
        ]);
      await h.open();

      expect(
        [for (final (name, amount, _) in h.rows) (name, amount)],
        [
          ('A', '12.5 mg'),
          ('B', '0.37 mg'),
          ('C', 'less than 0.01 mg'),
          ('D', 'less than 0.01 mg'),
          ('E', '0 mg'),
        ],
      );
    });

    testWidgets('AC-10: the Half-life as entered, and a tap opens that '
        'Medicine\'s Dose history', (tester) async {
      final amiodarone = medicine(
        id: fixtureIdFor(3),
        name: 'Amiodarone',
        amount: 58,
        unit: HalfLifeUnit.days,
      );
      final h = EstimateHarness(tester)
        ..medicines = FakeMedicineRepository([ibuprofen, amiodarone])
        ..doses = FakeDoseRepository([
          for (final (i, id) in [
            ibuprofen.id,
            amiodarone.id,
            amiodarone.id,
          ].indexed)
            dose(id: doseIdFor(i), medicineId: id, takenAt: march14(8)),
        ]);
      await h.open();

      expect(
        [for (final (name, _, basis) in h.rows) (name, basis)],
        [
          ('Amiodarone', 'Half-life 58 days · 2 Doses counted'),
          ('Ibuprofen', 'Half-life 4 hours · 1 Dose counted'),
        ],
      );
      await h.tap(find.text('Ibuprofen'));
      expect(
        find.text('stand-in dose history ${ibuprofen.id}'),
        findsOneWidget,
      );

      await h.tap(find.text('pop without saving'));
      expect(find.text('Now'), findsOneWidget);
    });

    testWidgets('AC-15: with 20 Medicines scrolled to the end, the notice is '
        'still in view and has no control', (tester) async {
      final meds = [
        for (var i = 1; i <= 20; i++)
          medicine(
            id: fixtureIdFor(i),
            name: 'Medicine ${'$i'.padLeft(2, '0')}',
          ),
      ];
      final h = EstimateHarness(tester)
        ..medicines = FakeMedicineRepository(meds)
        ..doses = FakeDoseRepository([dose(medicineId: meds.first.id)]);
      await h.open();
      await tester.drag(find.text('Medicine 02'), const Offset(0, -5000));
      await tester.pumpAndSettle();

      expect(h.rows.last.$1, 'Medicine 20');
      expect(find.text(noticeText).hitTestable(), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ApproximationNotice),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(ApproximationNotice),
          matching: find.byType(IconButton),
        ),
        findsNothing,
      );
    });

    testWidgets('long or odd content is plain text with no layout error, '
        'also at text scale 2', (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final long = 'N' * 100;
      final h = EstimateHarness(tester)
        ..medicines = FakeMedicineRepository([
          medicine(id: fixtureIdFor(1), name: '<b>Bold</b>'),
          medicine(id: fixtureIdFor(2), name: long),
        ])
        ..doses = FakeDoseRepository([
          dose(
            medicineId: fixtureIdFor(1),
            amountMg: 1e308,
            takenAt: march14(16),
          ),
        ]);
      await h.open();

      expect(tester.takeException(), isNull);
      expect(h.rows.first.$1, '<b>Bold</b>');
      expect(h.rows.first.$2, 'more than 1,000,000 mg');
      await tester.scrollUntilVisible(
        find.text(long),
        100,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('AC-06: the records cannot be read', () {
    for (final source in ['Medicines', 'Doses']) {
      void fail(EstimateHarness h) => source == 'Medicines'
          ? h.medicines.failLists(failure)
          : h.doses.failLists(failure);

      testWidgets('only the $source fail on opening: no amounts at all', (
        tester,
      ) async {
        final h = ac01(tester);
        fail(h);
        await h.open();

        expectCouldNotLoad(tester);
      });

      testWidgets('only the $source fail after amounts were shown: the amounts '
          'disappear, and trying again brings them back', (tester) async {
        final h = ac01(tester);
        await h.open();
        final before = h.rows;
        expect(before, hasLength(2));

        fail(h);
        await tester.pumpAndSettle();
        expectCouldNotLoad(tester);

        h.medicines.listError = null;
        h.doses.listError = null;
        await h.tap(find.text('Try again'));
        expect(find.text(couldNotLoad), findsNothing);
        expect(h.rows, before);
        expect(find.text(noticeText), findsOneWidget);
      });
    }
  });

  group('picked and future moments', () {
    const futureText =
        'No future Doses are assumed. Only Doses already logged are counted.';

    testWidgets('AC-07: picking only another date keeps the time and fixes the '
        'moment; one tap goes back to now', (tester) async {
      final h = ac01(tester, now: march14(10, 30));
      await h.open();
      expect(find.text('Back to now'), findsNothing);

      await pickMomentInUi(tester, '03/01/2026');

      final picked = localMinuteToUtc(2026, 3, 1, 10, 30);
      expect(find.text(shownTime(picked)), findsOneWidget);
      expect(find.text('Picked moment'), findsOneWidget);
      expect(find.text('Now'), findsNothing);
      // AC-08: before every Dose; one is logged, so there is no prompt.
      expect(h.rows.first, (
        'Ibuprofen',
        '0 mg',
        'Half-life 4 hours · 0 Doses counted',
      ));
      expect(find.text('No Dose logged yet'), findsNothing);
      expect(find.text(futureText), findsNothing);
      expect(find.text(noticeText), findsOneWidget);

      await h.elapse(const Duration(minutes: 5));
      expect(find.text(shownTime(picked)), findsOneWidget);

      await h.tap(find.text('Back to now'));
      expect(find.text('Now'), findsOneWidget);
      expect(find.text(shownTime(march14(10, 35))), findsOneWidget);
      expect(find.text('Back to now'), findsNothing);
    });

    testWidgets('AC-07: OK twice fixes the current minute', (tester) async {
      final h = ac01(tester);
      await h.open();

      await h.tap(find.byIcon(Icons.edit_calendar));
      await h.tap(find.text('OK'));
      await h.tap(find.text('OK'));
      await h.elapse(const Duration(hours: 4));

      expect(find.text('Picked moment'), findsOneWidget);
      expect(find.text(shownTime(march14(16))), findsOneWidget);
      expect(h.rows.first.$2, '25 mg');
    });

    testWidgets('cancelling on the date or on the time changes nothing', (
      tester,
    ) async {
      final h = ac01(tester);
      await h.open();
      final before = h.rows;

      await h.tap(find.byIcon(Icons.edit_calendar));
      await h.tap(find.text('Cancel'));
      expect(find.text('Now'), findsOneWidget);

      await h.tap(find.byIcon(Icons.edit_calendar));
      await typeDate(tester, '03/01/2026');
      await h.tap(find.text('Cancel'));
      expect(find.text('Now'), findsOneWidget);
      expect(h.rows, before);
    });

    testWidgets('AC-09: a future moment says that no future Doses are assumed, '
        'until the clock reaches it', (tester) async {
      final h = ac01(tester, now: march14(15, 58));
      await h.open();

      await pickMomentInUi(tester, '03/14/2026', time: (16, 0));
      expect(find.text(futureText), findsOneWidget);
      expect(h.rows.first, (
        'Ibuprofen',
        '25 mg',
        'Half-life 4 hours · 1 Dose counted',
      ));

      await h.elapse(const Duration(minutes: 1));
      expect(find.text(futureText), findsOneWidget);

      await h.elapse(const Duration(minutes: 1));
      expect(find.text(futureText), findsNothing);
      expect(find.text('Picked moment'), findsOneWidget);
      expect(h.rows.first.$2, '25 mg');
    });

    testWidgets('AC-10: the picked moment is kept on a visit to a Dose '
        'history', (tester) async {
      final h = ac01(tester);
      await h.open();
      await pickMomentInUi(tester, '03/14/2026', time: (12, 0));
      expect(h.rows.first.$2, '50 mg');

      await h.tap(find.text('Ibuprofen'));
      await h.tap(find.text('pop without saving'));

      expect(find.text(shownTime(march14(12))), findsOneWidget);
      expect(h.rows.first.$2, '50 mg');
    });

    testWidgets('AC-06: trying again keeps the picked moment', (tester) async {
      final h = ac01(tester);
      await h.open();
      await pickMomentInUi(tester, '03/14/2026', time: (12, 0));
      h.doses.failLists(failure);
      await tester.pumpAndSettle();
      expectCouldNotLoad(tester);

      h.doses.listError = null;
      await h.tap(find.text('Try again'));

      expect(find.text(shownTime(march14(12))), findsOneWidget);
      expect(h.rows.first.$2, '50 mg');
    });

    testWidgets('a picked moment fits a phone at text scale 2', (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final h = ac01(tester);
      await h.open();

      ProviderScope.containerOf(tester.element(find.byType(EstimateScreen)))
          .read(chosenMomentProvider.notifier)
          .pick(localMinuteToUtc(2026, 3, 20, 16, 0));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Picked moment'), findsOneWidget);
    });
  });

  group('no Dose logged (AC-05b)', () {
    const prompt = 'No Dose logged yet';

    EstimateHarness noDose(WidgetTester tester) =>
        EstimateHarness(tester)
          ..medicines = FakeMedicineRepository([ibuprofen, paracetamol]);

    testWidgets('every row shows 0 mg, with a prompt above them', (
      tester,
    ) async {
      // One column; estimate_layout_test.dart covers the two panes.
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = noDose(tester);
      await h.open();

      expect(h.rows, [
        ('Ibuprofen', '0 mg', 'Half-life 4 hours · 0 Doses counted'),
        ('paracetamol', '0 mg', 'Half-life 2 hours · 0 Doses counted'),
      ]);
      expect(find.text('Now'), findsOneWidget);
      expect(find.text(noticeText), findsOneWidget);
      expect(
        tester.getBottomLeft(find.text('Log the first Dose')).dy,
        lessThan(tester.getTopLeft(find.text('Ibuprofen')).dy),
      );
    });

    testWidgets('once any Medicine has a Dose the prompt is gone, even at a '
        'moment before that Dose', (tester) async {
      final h = noDose(tester);
      await h.open();
      expect(find.text(prompt), findsOneWidget);
      await pickMomentInUi(tester, '03/01/2026');
      expect(find.text(prompt), findsOneWidget);

      await h.doses.insert(
        dose(medicineId: paracetamol.id, takenAt: march14(8)),
      );
      await tester.pumpAndSettle();

      expect(find.text(prompt), findsNothing);
      expect(h.rows.map((row) => row.$2), ['0 mg', '0 mg']);
    });

    testWidgets('logging the first Dose confirms it and opens that '
        'Medicine\'s history; back keeps the picked moment (AC-10)', (
      tester,
    ) async {
      final h = noDose(tester);
      await h.open();
      await pickMomentInUi(tester, '03/14/2026', time: (12, 0));

      await h.tap(find.text('Log the first Dose'));
      expect(find.text('stand-in dose form'), findsOneWidget);
      await h.tap(find.text('pop saved'));
      expect(find.text('Dose saved'), findsOneWidget);
      expect(find.text('stand-in dose history saved-for'), findsOneWidget);

      await h.tap(find.text('pop without saving'));
      expect(find.text(shownTime(march14(12))), findsOneWidget);
    });

    testWidgets('leaving the Dose form without saving changes nothing', (
      tester,
    ) async {
      final h = noDose(tester);
      await h.open();
      await pickMomentInUi(tester, '03/14/2026', time: (12, 0));

      await h.tap(find.text('Log the first Dose'));
      await h.tap(find.text('pop without saving'));

      expect(find.text('Dose saved'), findsNothing);
      expect(find.text(prompt), findsOneWidget);
      expect(find.text(shownTime(march14(12))), findsOneWidget);
    });
  });

  group('no Medicine left (AC-05)', () {
    const nothing = 'Nothing to estimate until you register a Medicine.';

    /// The last Medicine disappears while a picked moment is shown.
    Future<EstimateHarness> emptied(WidgetTester tester) async {
      final h = EstimateHarness(tester)
        ..medicines = FakeMedicineRepository([ibuprofen]);
      await h.open();
      await pickMomentInUi(tester, '03/14/2026', time: (12, 0));
      await h.medicines.delete(ibuprofen.id);
      await tester.pumpAndSettle();
      return h;
    }

    testWidgets('no moment, row, notice or empty list, only what to do', (
      tester,
    ) async {
      await emptied(tester);

      expectNoAmounts(tester);
      expect(find.text('Picked moment'), findsNothing);
      expect(find.byType(ListView), findsNothing);
      expect(find.text('No Dose logged yet'), findsNothing);
      expect(find.text(nothing), findsOneWidget);
    });

    testWidgets('adding a Medicine confirms it and keeps the picked moment '
        '(AC-10)', (tester) async {
      final h = await emptied(tester);

      await h.tap(find.text('Add a Medicine'));
      expect(find.text('stand-in add form'), findsOneWidget);
      await h.medicines.insert(paracetamol);
      await h.tap(find.text('pop saved'));

      expect(find.text('Medicine saved'), findsOneWidget);
      expect(h.rows.single.$1, 'paracetamol');
      expect(find.text(shownTime(march14(12))), findsOneWidget);
    });

    testWidgets('leaving the Medicine form without saving changes nothing', (
      tester,
    ) async {
      final h = await emptied(tester);

      await h.tap(find.text('Add a Medicine'));
      await h.tap(find.text('pop without saving'));

      expect(find.text('Medicine saved'), findsNothing);
      expect(find.text(nothing), findsOneWidget);
    });
  });
}
