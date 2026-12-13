import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/app.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/core/time/clock.dart';
import 'package:medicine_level_tracker/core/time/local_minute.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_form_screen.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_history_screen.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_form_screen.dart';

import '../medicines/medicine_fixtures.dart';
import 'dose_fixtures.dart';

/// A clock the test moves between saves, so real UUID v7 ids differ in
/// their timestamp part.
class _MovableClock implements Clock {
  _MovableClock(this.instant);

  DateTime instant;

  @override
  DateTime now() => instant;
}

/// End-to-end through the real app: real router, real providers, the drift
/// repositories on a fresh in-memory database (ux-flows Flows US-01..US-04).
void main() {
  late AppDatabase db;

  /// 10:00 local on 1 March 2026, whatever the host zone.
  final now = localMinuteToUtc(2026, 3, 1, 10, 0);

  Future<void> pumpApp(WidgetTester tester, {Clock? clock}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(clock ?? FixedClock(now)),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() => db = AppDatabase(NativeDatabase.memory()));

  /// Unmounts the app (cancelling drift's stream queries) and closes the db.
  Future<void> tearDownApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.runAsync(db.close);
  }

  /// Stored Dose rows, read on the real event loop.
  Future<List<Map<String, Object?>>> doseRows(WidgetTester tester) async =>
      (await tester.runAsync(() async {
        final result = await db
            .customSelect('SELECT * FROM doses ORDER BY taken_at, id')
            .get();
        return [for (final row in result) row.data];
      }))!;

  /// What the default (en_US, 12-hour) localizations show for [utc].
  String shown(DateTime utc) {
    const l10n = DefaultMaterialLocalizations();
    final local = utcToLocal(utc);
    return '${l10n.formatShortDate(local)} · '
        '${l10n.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }

  List<(String, String)> history(WidgetTester tester) => [
    for (final tile in tester.widgetList<ListTile>(
      find.descendant(
        of: find.byType(DoseHistoryScreen),
        matching: find.byType(ListTile),
      ),
    ))
      ((tile.title! as Text).data!, (tile.subtitle! as Text).data!),
  ];

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapSave(WidgetTester tester) =>
      tap(tester, find.widgetWithText(FilledButton, 'Save'));

  Future<void> enterAmount(WidgetTester tester, String text) =>
      tester.enterText(find.byKey(DoseFormScreen.amountFieldKey), text);

  Finder inDialog(String text) =>
      find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

  /// Picks [hour]:[minute] (24-hour) through the time picker's text input.
  Future<void> pickTime(WidgetTester tester, int hour, int minute) async {
    await tap(tester, find.byTooltip('Change time'));
    await tap(tester, find.byTooltip('Switch to text input mode'));
    final fields = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), '${hour % 12 == 0 ? 12 : hour % 12}');
    await tester.enterText(fields.at(1), '$minute'.padLeft(2, '0'));
    await tester.tap(find.text(hour < 12 ? 'AM' : 'PM'));
    await tap(tester, find.text('OK'));
  }

  testWidgets('Flow US-01 / AC-05: with no Medicine, Log a Dose leads to '
      'adding one, then logs a Dose for it and shows its history', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('No Medicine registered yet'), findsOneWidget);

    await tap(tester, find.byTooltip('Log a Dose'));
    expect(
      find.text('Register a Medicine first to log a Dose.'),
      findsOneWidget,
    );
    await tap(tester, find.text('Add a Medicine'));
    await tester.enterText(
      find.byKey(MedicineFormScreen.nameFieldKey),
      'Ibuprofen',
    );
    await tester.enterText(find.byKey(MedicineFormScreen.amountFieldKey), '2');
    await tapSave(tester);

    expect(find.byType(DoseFormScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(DoseFormScreen.medicineFieldKey),
        matching: find.text('Ibuprofen'),
      ),
      findsOneWidget,
    );
    await enterAmount(tester, '250');
    await tapSave(tester);

    expect(find.byType(DoseHistoryScreen), findsOneWidget);
    expect(find.text('Dose saved'), findsOneWidget);
    expect(history(tester), [('250 mg', shown(now))]);
    final rows = await doseRows(tester);
    expect(rows.single['amount_mg'], 250.0);
    expect(rows.single['taken_at'], now.millisecondsSinceEpoch ~/ 1000);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Medicines'), findsOneWidget);
    await tearDownApp(tester);
  });

  testWidgets('Flows US-01..US-03 / AC-01, AC-07..AC-11: log from the empty '
      'history, correct, delete a Dose, rename the Medicine, change its '
      'Half-life', (tester) async {
    await tester.runAsync(
      () => seedMedicines(db, [medicine(id: fixtureIdFor(1))]),
    );
    await pumpApp(tester);
    await tap(tester, find.text('Ibuprofen'));
    expect(find.text('No Dose logged yet for Ibuprofen'), findsOneWidget);

    // AC-07: the first Dose, with Ibuprofen already chosen; 08:00.
    await tap(tester, find.text('Log the first Dose'));
    await enterAmount(tester, '2500');
    await pickTime(tester, 8, 0);
    await tapSave(tester);
    // AC-01: another one at the opening time, 10:00.
    await tap(tester, find.byTooltip('Log a Dose'));
    await enterAmount(tester, '250');
    await tapSave(tester);
    final eight = localMinuteToUtc(2026, 3, 1, 8, 0);
    expect(history(tester), [
      ('250 mg', shown(now)),
      ('2500 mg', shown(eight)),
    ]);

    // AC-09: 2500 mg at 08:00 should have been 250 mg at 07:30.
    await tap(tester, find.text('2500 mg'));
    await enterAmount(tester, '250');
    await pickTime(tester, 7, 30);
    await tapSave(tester);
    final sevenThirty = localMinuteToUtc(2026, 3, 1, 7, 30);
    expect(history(tester), [
      ('250 mg', shown(now)),
      ('250 mg', shown(sevenThirty)),
    ]);
    expect(await doseRows(tester), hasLength(2));

    // AC-11: delete the 10:00 Dose.
    await tap(tester, find.text(shown(now)));
    await tap(tester, find.byTooltip('Delete Dose'));
    await tap(tester, inDialog('Delete'));
    expect(find.text('Dose deleted'), findsOneWidget);
    expect(history(tester), [('250 mg', shown(sevenThirty))]);

    // AC-08: renaming keeps the same Doses under the new name.
    await tap(tester, find.byTooltip('Edit Medicine'));
    await tester.enterText(
      find.byKey(MedicineFormScreen.nameFieldKey),
      'Ibuprofen Forte',
    );
    await tapSave(tester);
    expect(find.text('Ibuprofen Forte'), findsOneWidget);
    expect(history(tester), [('250 mg', shown(sevenThirty))]);

    // AC-08: changing the Half-life (2 hours → 1.5 days) keeps them too.
    await tap(tester, find.byTooltip('Edit Medicine'));
    await tester.enterText(
      find.byKey(MedicineFormScreen.amountFieldKey),
      '1.5',
    );
    await tap(tester, find.text('Days'));
    await tapSave(tester);
    expect(find.text('Medicine saved'), findsOneWidget);
    final medicineRows = (await tester.runAsync(
      () => db
          .customSelect(
            'SELECT half_life_amount, half_life_unit FROM medicines',
          )
          .get(),
    ))!;
    expect(medicineRows.single.data, {
      'half_life_amount': 1.5,
      'half_life_unit': 'days',
    });
    expect(find.byType(DoseHistoryScreen), findsOneWidget);
    expect(history(tester), [('250 mg', shown(sevenThirty))]);

    final rows = await doseRows(tester);
    expect(rows, hasLength(1));
    expect(rows.single['medicine_id'], fixtureIdFor(1));
    expect(rows.single['taken_at'], sevenThirty.millisecondsSinceEpoch ~/ 1000);
    await tearDownApp(tester);
  });

  testWidgets('AC-02b: two 250 mg Doses at 08:00 save without a warning and '
      'list separately, the one logged last first', (tester) async {
    final clock = _MovableClock(now);
    await tester.runAsync(
      () => seedMedicines(db, [medicine(id: fixtureIdFor(1))]),
    );
    await pumpApp(tester, clock: clock);
    await tap(tester, find.text('Ibuprofen'));

    Future<String> logEightOClock() async {
      final before = {for (final r in await doseRows(tester)) r['id']};
      await tap(tester, find.byTooltip('Log a Dose'));
      await enterAmount(tester, '250');
      await pickTime(tester, 8, 0);
      await tapSave(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Dose saved'), findsOneWidget);
      final added = (await doseRows(
        tester,
      )).map((r) => r['id']! as String).where((id) => !before.contains(id));
      return added.single;
    }

    final first = await logEightOClock();
    clock.instant = now.add(const Duration(seconds: 5));
    final second = await logEightOClock();

    final eight = shown(localMinuteToUtc(2026, 3, 1, 8, 0));
    expect(history(tester), [('250 mg', eight), ('250 mg', eight)]);
    final tiles = tester.widgetList<ListTile>(
      find.descendant(
        of: find.byType(DoseHistoryScreen),
        matching: find.byType(ListTile),
      ),
    );
    expect([for (final t in tiles) t.key], [ValueKey(second), ValueKey(first)]);
    await tearDownApp(tester);
  });

  testWidgets('Flow US-04 / AC-12, AC-13: deleting a Medicine warns, removes '
      'its Doses only, and a re-added name starts empty', (tester) async {
    final ibuprofen = medicine(id: fixtureIdFor(1));
    final paracetamol = medicine(id: fixtureIdFor(2), name: 'Paracetamol');
    await tester.runAsync(() async {
      await seedMedicines(db, [ibuprofen, paracetamol]);
      await seedDoses(db, [
        for (var i = 1; i <= 3; i++)
          dose(
            id: doseIdFor(i),
            medicineId: ibuprofen.id,
            takenAt: DateTime.utc(2026, 3, 1, i),
          ),
        dose(id: doseIdFor(4), medicineId: paracetamol.id, amountMg: 500),
      ]);
    });
    await pumpApp(tester);

    await tap(tester, find.text('Ibuprofen'));
    expect(history(tester), hasLength(3));
    await tap(tester, find.byTooltip('Delete Medicine'));
    expect(inDialog('Its 3 Doses will also be deleted.'), findsOneWidget);

    // Cancel first: nothing changes.
    await tap(tester, inDialog('Cancel'));
    expect(history(tester), hasLength(3));

    await tap(tester, find.byTooltip('Delete Medicine'));
    await tap(tester, inDialog('Delete'));
    expect(find.text('Medicines'), findsOneWidget);
    expect(find.text('Ibuprofen'), findsNothing);
    expect(find.text('Paracetamol'), findsOneWidget);
    final rows = await doseRows(tester);
    expect(rows.map((r) => r['id']), [doseIdFor(4)]);

    // AC-13: a new "Ibuprofen" has none of the old Doses.
    await tap(tester, find.byTooltip('Add Medicine'));
    await tester.enterText(
      find.byKey(MedicineFormScreen.nameFieldKey),
      'Ibuprofen',
    );
    await tester.enterText(find.byKey(MedicineFormScreen.amountFieldKey), '2');
    await tapSave(tester);
    await tap(tester, find.text('Ibuprofen'));
    expect(find.text('No Dose logged yet for Ibuprofen'), findsOneWidget);
    await tearDownApp(tester);
  });

  testWidgets('AC-16: leaving the Dose form opened from the list asks '
      'nothing and adds nothing', (tester) async {
    await tester.runAsync(
      () => seedMedicines(db, [medicine(id: fixtureIdFor(1))]),
    );
    await pumpApp(tester);

    await tap(tester, find.byTooltip('Log a Dose'));
    await enterAmount(tester, '250');
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Medicines'), findsOneWidget);
    expect(find.text('Dose saved'), findsNothing);
    expect(await doseRows(tester), isEmpty);
    await tearDownApp(tester);
  });
}
