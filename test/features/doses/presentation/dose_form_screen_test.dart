import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medicine_level_tracker/app.dart';
import 'package:medicine_level_tracker/core/routing/app_paths.dart';
import 'package:medicine_level_tracker/core/time/clock.dart';
import 'package:medicine_level_tracker/core/time/local_minute.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_form_screen.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_providers.dart';
import 'package:medicine_level_tracker/features/doses/presentation/doses_routes.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_form_screen.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_providers.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicines_routes.dart';

import '../../medicines/fake_medicine_repository.dart';
import '../../medicines/medicine_fixtures.dart';
import '../dose_fixtures.dart';
import '../fake_dose_repository.dart';

final ibuprofen = medicine(id: fixtureIdFor(1), name: 'Ibuprofen');
final paracetamol = medicine(id: fixtureIdFor(2), name: 'Paracetamol');

/// A [FakeMedicineRepository] whose list stays loading until [gate] completes.
class _HeldListMedicineRepository extends FakeMedicineRepository {
  _HeldListMedicineRepository(super.seed, this.gate);

  final Future<void> gate;

  @override
  Stream<List<Medicine>> watchAll() async* {
    await gate;
    yield* super.watchAll();
  }
}

/// A clock the test can move between opening the form and saving.
class _MovableClock implements Clock {
  _MovableClock(this.instant);

  DateTime instant;

  @override
  DateTime now() => instant;
}

const amountMessage = 'The amount must be a positive number of mg.';
const medicineMessage = 'Choose a Medicine.';
const noMedicineMessage = 'Register a Medicine first to log a Dose.';
const futureMessage =
    'A Dose can only be logged for a time that has already passed.';

void main() {
  late FakeMedicineRepository medicines;
  late FakeDoseRepository doses;
  late _MovableClock clock;

  /// 10:00 local on 1 March 2026, whatever the host zone.
  final tenLocal = localMinuteToUtc(2026, 3, 1, 10, 0);

  setUp(() {
    medicines = FakeMedicineRepository([ibuprofen]);
    doses = FakeDoseRepository();
    clock = _MovableClock(tenLocal);
  });

  Future<void> pumpApp(WidgetTester tester, String initialLocation) async {
    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [...medicinesRoutes, ...dosesRoutes],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          medicineRepositoryProvider.overrideWithValue(medicines),
          doseRepositoryProvider.overrideWithValue(doses),
          clockProvider.overrideWithValue(clock),
          routerProvider.overrideWithValue(router),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Opens the Dose form from SCR-01's "Log a Dose".
  Future<void> openFromList(WidgetTester tester) async {
    await pumpApp(tester, AppPaths.list);
    await tester.tap(find.byTooltip('Log a Dose'));
    await tester.pumpAndSettle();
    expect(find.byType(DoseFormScreen), findsOneWidget);
  }

  /// Opens the Dose form from [m]'s Dose history.
  Future<void> openFromHistory(WidgetTester tester, Medicine m) async {
    await pumpApp(tester, AppPaths.list);
    await tester.tap(find.text(m.name.value));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Log a Dose'));
    await tester.pumpAndSettle();
    expect(find.byType(DoseFormScreen), findsOneWidget);
  }

  Finder chosenMedicine(String name) => find.descendant(
    of: find.byKey(DoseFormScreen.medicineFieldKey),
    matching: find.text(name),
  );

  String amountText(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(DoseFormScreen.amountFieldKey))
      .controller!
      .text;

  /// What the default (en_US, 12-hour) localizations show for [utc].
  String shown(DateTime utc) {
    const l10n = DefaultMaterialLocalizations();
    final local = utcToLocal(utc);
    return '${l10n.formatShortDate(local)} · '
        '${l10n.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }

  Future<void> enterAmount(WidgetTester tester, String text) =>
      tester.enterText(find.byKey(DoseFormScreen.amountFieldKey), text);

  Future<void> tapSave(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
  }

  /// Picks [hour]:[minute] (24-hour) through the time picker's text input.
  Future<void> pickTime(WidgetTester tester, int hour, int minute) async {
    await tester.tap(find.byTooltip('Change time'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch to text input mode'));
    await tester.pumpAndSettle();
    final fields = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    await tester.enterText(fields.at(0), '$h12');
    await tester.enterText(fields.at(1), minute.toString().padLeft(2, '0'));
    await tester.tap(find.text(hour < 12 ? 'AM' : 'PM'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  /// Picks a date through the date picker's text input (MM/DD/YYYY).
  Future<void> pickDate(WidgetTester tester, int month, int day) async {
    await tester.tap(find.byTooltip('Change date'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch to input'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      ),
      '${'$month'.padLeft(2, '0')}/${'$day'.padLeft(2, '0')}/2026',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  group('log mode opens', () {
    testWidgets('AC-02: at the minute the form was opened', (tester) async {
      clock.instant = tenLocal.add(const Duration(minutes: -19, seconds: 37));
      await openFromList(tester);

      expect(
        find.text(shown(localMinuteToUtc(2026, 3, 1, 9, 41))),
        findsOneWidget,
      );
    });

    testWidgets('AC-05: with the only Medicine chosen', (tester) async {
      await openFromList(tester);

      expect(chosenMedicine('Ibuprofen'), findsOneWidget);
    });

    testWidgets('with no Medicine chosen when two or more exist and it was '
        'opened from the list', (tester) async {
      medicines = FakeMedicineRepository([ibuprofen, paracetamol]);
      await openFromList(tester);

      expect(chosenMedicine('Ibuprofen'), findsNothing);
      expect(chosenMedicine('Paracetamol'), findsNothing);
    });

    testWidgets('AC-05: with the Medicine chosen when opened from its Dose '
        'history', (tester) async {
      medicines = FakeMedicineRepository([ibuprofen, paracetamol]);
      await openFromHistory(tester, paracetamol);

      expect(chosenMedicine('Paracetamol'), findsOneWidget);
    });

    testWidgets('AC-07: Log the first Dose opens it with the Medicine chosen', (
      tester,
    ) async {
      medicines = FakeMedicineRepository([ibuprofen, paracetamol]);
      await pumpApp(tester, AppPaths.doseHistory(paracetamol.id));
      await tester.tap(find.text('Log the first Dose'));
      await tester.pumpAndSettle();

      expect(chosenMedicine('Paracetamol'), findsOneWidget);
    });
  });

  group('a rejected save stays on the form', () {
    testWidgets('AC-03: no Medicine and an invalid amount are both explained, '
        'and the input stays', (tester) async {
      medicines = FakeMedicineRepository([ibuprofen, paracetamol]);
      await openFromList(tester);
      await enterAmount(tester, 'abc');

      await tapSave(tester);

      expect(find.byType(DoseFormScreen), findsOneWidget);
      expect(find.text(medicineMessage), findsOneWidget);
      expect(find.text(amountMessage), findsOneWidget);
      expect(amountText(tester), 'abc');
      expect(doses.writes, isEmpty);
    });

    for (final text in ['', '0', '-5']) {
      testWidgets('AC-03: amount "$text" is explained', (tester) async {
        await openFromList(tester);
        await enterAmount(tester, text);

        await tapSave(tester);

        expect(find.text(amountMessage), findsOneWidget);
        expect(doses.writes, isEmpty);
      });
    }

    testWidgets('AC-04: a time later than now is explained and kept', (
      tester,
    ) async {
      await openFromList(tester);
      await enterAmount(tester, '250');
      await pickTime(tester, 18, 0);

      await tapSave(tester);

      expect(find.text(futureMessage), findsOneWidget);
      expect(
        find.text(shown(localMinuteToUtc(2026, 3, 1, 18, 0))),
        findsOneWidget,
      );
      expect(amountText(tester), '250');
      expect(doses.writes, isEmpty);
    });

    testWidgets('an unexpected save error says so and keeps the input', (
      tester,
    ) async {
      doses.failWith = StateError('disk full');
      await openFromList(tester);
      await enterAmount(tester, '250');

      await tapSave(tester);

      expect(find.byType(DoseFormScreen), findsOneWidget);
      expect(find.text("Couldn't save the Dose. Try again."), findsOneWidget);
      expect(amountText(tester), '250');
    });
  });

  group('a successful save', () {
    testWidgets('AC-02: opened at 09:41 and saved at 09:44 logs 09:41', (
      tester,
    ) async {
      clock.instant = localMinuteToUtc(2026, 3, 1, 9, 41);
      await openFromList(tester);
      await enterAmount(tester, '250');
      clock.instant = localMinuteToUtc(2026, 3, 1, 9, 44);

      await tapSave(tester);

      expect(doses.writes.single.takenAt, localMinuteToUtc(2026, 3, 1, 9, 41));
    });

    testWidgets('AC-02: an earlier picked date and time is logged', (
      tester,
    ) async {
      await openFromList(tester);
      await enterAmount(tester, '250');
      await pickDate(tester, 2, 14);
      await pickTime(tester, 21, 5);

      await tapSave(tester);

      expect(doses.writes.single.takenAt, localMinuteToUtc(2026, 2, 14, 21, 5));
    });

    testWidgets('AC-01/AC-03: "0,5" from the history returns to it with '
        '"Dose saved" and the Dose listed', (tester) async {
      await openFromHistory(tester, ibuprofen);
      await enterAmount(tester, '0,5');

      await tapSave(tester);

      expect(find.byType(DoseFormScreen), findsNothing);
      expect(find.text('Dose saved'), findsOneWidget);
      expect(find.text('Ibuprofen'), findsOneWidget);
      expect(find.text('0.5 mg'), findsOneWidget);
      expect(doses.writes.single.medicineId, ibuprofen.id);
    });

    testWidgets('started from the list, it shows that Medicine\'s Dose '
        'history with "Dose saved"', (tester) async {
      medicines = FakeMedicineRepository([ibuprofen, paracetamol]);
      await openFromList(tester);
      await tester.tap(find.byKey(DoseFormScreen.medicineFieldKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Paracetamol').last);
      await tester.pumpAndSettle();
      await enterAmount(tester, '500');

      await tapSave(tester);

      expect(find.byType(DoseFormScreen), findsNothing);
      expect(find.text('Dose saved'), findsOneWidget);
      expect(find.text('500 mg'), findsOneWidget);
      expect(find.text('Paracetamol'), findsOneWidget);
      // Back from that history lands on the list.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Medicines'), findsOneWidget);
    });
  });

  group('AC-05: with no Medicine registered', () {
    setUp(() => medicines = FakeMedicineRepository());

    testWidgets('the form is not shown: a message offers Add a Medicine', (
      tester,
    ) async {
      await openFromList(tester);

      expect(find.text(noMedicineMessage), findsOneWidget);
      expect(find.text('Add a Medicine'), findsOneWidget);
      expect(find.byKey(DoseFormScreen.amountFieldKey), findsNothing);
      expect(find.byKey(DoseFormScreen.medicineFieldKey), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Save'), findsNothing);
    });

    testWidgets('after adding a Medicine the form shows with it chosen, and '
        'a Dose can be logged for it', (tester) async {
      await openFromList(tester);
      await tester.tap(find.text('Add a Medicine'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(MedicineFormScreen.nameFieldKey),
        'Ibuprofen',
      );
      await tester.enterText(
        find.byKey(MedicineFormScreen.amountFieldKey),
        '2',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(find.byType(DoseFormScreen), findsOneWidget);
      expect(find.text(noMedicineMessage), findsNothing);
      expect(chosenMedicine('Ibuprofen'), findsOneWidget);

      await enterAmount(tester, '250');
      await tapSave(tester);
      expect(doses.writes.single.medicineId, medicines.all.single.id);
      expect(find.text('Dose saved'), findsOneWidget);
    });

    testWidgets('leaving the add form returns to the message', (tester) async {
      await openFromList(tester);
      await tester.tap(find.text('Add a Medicine'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(DoseFormScreen), findsOneWidget);
      expect(find.text(noMedicineMessage), findsOneWidget);
      expect(medicines.writes, isEmpty);
    });
  });

  group('correct mode', () {
    final eightLocal = localMinuteToUtc(2026, 3, 1, 8, 0);
    final fourteenLocal = localMinuteToUtc(2026, 3, 1, 14, 0);
    late List<(String, String)> Function(WidgetTester) listed;

    setUp(() {
      // The 14:00 Dose is in the past once the clock reads 15:00.
      clock.instant = localMinuteToUtc(2026, 3, 1, 15, 0);
      doses = FakeDoseRepository([
        dose(
          id: doseIdFor(1),
          medicineId: ibuprofen.id,
          amountMg: 2500,
          takenAt: eightLocal,
        ),
        dose(
          id: doseIdFor(2),
          medicineId: ibuprofen.id,
          amountMg: 150,
          takenAt: fourteenLocal,
        ),
      ]);
      listed = (tester) => [
        for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
          ((tile.title! as Text).data!, (tile.subtitle! as Text).data!),
      ];
    });

    Finder inDialog(String text) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text(text),
    );

    Future<void> openCorrect(WidgetTester tester, String amount) async {
      await pumpApp(tester, AppPaths.doseHistory(ibuprofen.id));
      await tester.tap(find.text(amount));
      await tester.pumpAndSettle();
      expect(find.byType(DoseFormScreen), findsOneWidget);
    }

    testWidgets('AC-09: tapping a Dose opens it filled with its amount and '
        'time, the Medicine read-only', (tester) async {
      await openCorrect(tester, '2500 mg');

      expect(find.text('Correct Dose'), findsOneWidget);
      expect(amountText(tester), '2500');
      expect(find.text(shown(eightLocal)), findsOneWidget);
      expect(chosenMedicine('Ibuprofen'), findsOneWidget);
      expect(find.byType(DropdownButton<String>), findsNothing);
    });

    testWidgets('AC-09: 2500 mg at 08:00 corrected to 250 mg at 07:30 is '
        'listed once, in its place by time', (tester) async {
      await openCorrect(tester, '2500 mg');
      await enterAmount(tester, '250');
      await pickTime(tester, 7, 30);

      await tapSave(tester);

      expect(find.byType(DoseFormScreen), findsNothing);
      expect(find.text('Dose saved'), findsOneWidget);
      expect(listed(tester), [
        ('150 mg', shown(fourteenLocal)),
        ('250 mg', shown(localMinuteToUtc(2026, 3, 1, 7, 30))),
      ]);
      expect(doses.all, hasLength(2));
      expect(doses.writes.single.id, doseIdFor(1));
    });

    for (final (what, amount, hour, message) in [
      ('an invalid amount', '0', 8, amountMessage),
      ('a future time', '250', 18, futureMessage),
    ]) {
      testWidgets('AC-10: $what is explained like when logging and the Dose '
          'keeps 2500 mg at 08:00', (tester) async {
        await openCorrect(tester, '2500 mg');
        await enterAmount(tester, amount);
        if (hour != 8) await pickTime(tester, hour, 0);

        await tapSave(tester);

        expect(find.byType(DoseFormScreen), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(amountText(tester), amount);
        expect(doses.writes, isEmpty);
        expect((await doses.findById(doseIdFor(1)))!.amount.mg, 2500);
      });
    }

    testWidgets('AC-11: Delete Dose asks first; confirming removes only that '
        'Dose', (tester) async {
      await openCorrect(tester, '150 mg');

      await tester.tap(find.byTooltip('Delete Dose'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(inDialog('Delete'));
      await tester.pumpAndSettle();

      expect(find.byType(DoseFormScreen), findsNothing);
      expect(find.text('Dose deleted'), findsOneWidget);
      expect(listed(tester), [('2500 mg', shown(eightLocal))]);
      expect(doses.deletes, [doseIdFor(2)]);
    });

    testWidgets('AC-11: cancelling Delete Dose stays on the form and keeps '
        'the Dose', (tester) async {
      await openCorrect(tester, '150 mg');

      await tester.tap(find.byTooltip('Delete Dose'));
      await tester.pumpAndSettle();
      await tester.tap(inDialog('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(DoseFormScreen), findsOneWidget);
      expect(doses.deletes, isEmpty);
      expect(doses.all, hasLength(2));
    });

    testWidgets('review R7: a failed Delete Dose says so and stays; a later '
        'failed save shows only the save error', (tester) async {
      await openCorrect(tester, '150 mg');
      doses.failWith = StateError('disk full');

      await tester.tap(find.byTooltip('Delete Dose'));
      await tester.pumpAndSettle();
      await tester.tap(inDialog('Delete'));
      await tester.pumpAndSettle();

      const couldNotDelete = "Couldn't delete the Dose. Try again.";
      const couldNotSave = "Couldn't save the Dose. Try again.";
      expect(find.byType(DoseFormScreen), findsOneWidget);
      expect(find.text(couldNotDelete), findsOneWidget);
      expect(doses.all, hasLength(2));

      await tapSave(tester);

      expect(find.text(couldNotSave), findsOneWidget);
      expect(find.text(couldNotDelete), findsNothing);
    });

    testWidgets('AC-16: leaving a started correction keeps the Dose', (
      tester,
    ) async {
      await openCorrect(tester, '2500 mg');
      await enterAmount(tester, '250');

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(DoseFormScreen), findsNothing);
      expect(doses.writes, isEmpty);
      expect(listed(tester), [
        ('150 mg', shown(fourteenLocal)),
        ('2500 mg', shown(eightLocal)),
      ]);
    });

    group('review r2 N3: with Medicines that cannot be loaded', () {
      setUp(() => medicines.listError = StateError('disk'));

      testWidgets('AC-09: the Dose still opens filled and a correction '
          'saves', (tester) async {
        await openCorrect(tester, '2500 mg');

        expect(find.text("Couldn't load your Medicines."), findsNothing);
        // Review r3 F1: the read-only Medicine field is never blank.
        expect(chosenMedicine('Medicine unavailable'), findsOneWidget);
        expect(amountText(tester), '2500');
        expect(find.text(shown(eightLocal)), findsOneWidget);

        await enterAmount(tester, '250');
        await tapSave(tester);

        expect(find.byType(DoseFormScreen), findsNothing);
        expect(find.text('Dose saved'), findsOneWidget);
        expect(doses.writes.single.id, doseIdFor(1));
        expect(doses.writes.single.amount.mg, 250);
      });

      testWidgets('AC-11: Delete Dose still works', (tester) async {
        await openCorrect(tester, '150 mg');

        await tester.tap(find.byTooltip('Delete Dose'));
        await tester.pumpAndSettle();
        await tester.tap(inDialog('Delete'));
        await tester.pumpAndSettle();

        expect(find.byType(DoseFormScreen), findsNothing);
        expect(find.text('Dose deleted'), findsOneWidget);
        expect(doses.deletes, [doseIdFor(2)]);
      });
    });

    testWidgets('review r4 G1: while the Medicines are still loading the '
        'Medicine field does not claim they are unavailable', (tester) async {
      final gate = Completer<void>();
      medicines = _HeldListMedicineRepository([ibuprofen], gate.future);

      await pumpApp(tester, AppPaths.correctDose(doseIdFor(1)));

      expect(find.byKey(DoseFormScreen.medicineFieldKey), findsOneWidget);
      expect(chosenMedicine('Medicine unavailable'), findsNothing);
      expect(amountText(tester), '2500');

      gate.complete();
      await tester.pumpAndSettle();

      expect(chosenMedicine('Ibuprofen'), findsOneWidget);
    });

    testWidgets('a Dose that no longer exists returns to the history', (
      tester,
    ) async {
      await pumpApp(tester, AppPaths.doseHistory(ibuprofen.id));
      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.push(AppPaths.correctDose(doseIdFor(99)));
      await tester.pumpAndSettle();

      expect(find.byType(DoseFormScreen), findsNothing);
      expect(find.text('Ibuprofen'), findsOneWidget);
    });
  });

  testWidgets('AC-16: leaving with typed input asks nothing and adds no Dose', (
    tester,
  ) async {
    await openFromHistory(tester, ibuprofen);
    await enterAmount(tester, '250');

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(DoseFormScreen), findsNothing);
    expect(find.text('No Dose logged yet for Ibuprofen'), findsOneWidget);
    expect(doses.writes, isEmpty);

    // Cancel behaves the same.
    await tester.tap(find.byTooltip('Log a Dose'));
    await tester.pumpAndSettle();
    await enterAmount(tester, '250');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(DoseFormScreen), findsNothing);
    expect(doses.writes, isEmpty);
  });

  testWidgets('review R6: Medicines that cannot be loaded say so instead of '
      'an empty picker', (tester) async {
    medicines.listError = StateError('disk');

    await pumpApp(tester, AppPaths.logDose());

    expect(find.text("Couldn't load your Medicines."), findsOneWidget);
    expect(find.byKey(DoseFormScreen.medicineFieldKey), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Save'), findsNothing);
    expect(find.text(noMedicineMessage), findsNothing);
  });
}
