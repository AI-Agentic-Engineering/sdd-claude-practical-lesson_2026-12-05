import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/time/local_minute.dart';
import 'package:medicine_level_tracker/features/estimate/presentation/approximation_notice.dart';
import 'package:medicine_level_tracker/features/estimate/presentation/estimate_providers.dart';
import 'package:medicine_level_tracker/features/estimate/presentation/estimate_screen.dart';

import '../../doses/dose_fixtures.dart';
import '../../doses/fake_dose_repository.dart';
import '../../medicines/fake_medicine_repository.dart';
import '../../medicines/medicine_fixtures.dart';
import 'estimate_harness.dart';

const _phone = Size(390, 844);
const _wide = Size(844, 390);
const _leftPaneWidth = 280.0;

/// The states of SCR-07 that show an amount.
enum _AmountState { now, picked, future, noDose }

void main() {
  final meds = [
    for (var i = 1; i <= 20; i++)
      medicine(id: fixtureIdFor(i), name: 'Medicine ${'$i'.padLeft(2, '0')}'),
  ];
  final past = localMinuteToUtc(2026, 3, 1, 10, 30);
  final future = localMinuteToUtc(2026, 3, 20, 16, 0);

  void setSize(WidgetTester tester, Size size, {double textScale = 1}) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }

  void pick(WidgetTester tester, DateTime utc) => ProviderScope.containerOf(
    tester.element(find.byType(EstimateScreen)),
  ).read(chosenMomentProvider.notifier).pick(utc);

  Future<EstimateHarness> open(WidgetTester tester, _AmountState state) async {
    final h = EstimateHarness(tester)
      ..medicines = FakeMedicineRepository(meds)
      ..doses = FakeDoseRepository([
        if (state != _AmountState.noDose) dose(medicineId: meds.first.id),
      ]);
    await h.open();
    switch (state) {
      case _AmountState.picked:
        pick(tester, past);
      case _AmountState.future:
        pick(tester, future);
      case _AmountState.now || _AmountState.noDose:
    }
    await tester.pumpAndSettle();
    return h;
  }

  /// Whether the rows are in a pane right of the moment header.
  bool hasTwoPanes(WidgetTester tester) {
    final left = tester
        .getTopLeft(
          find
              .ancestor(
                of: find.byIcon(Icons.chevron_right).first,
                matching: find.byType(ListTile),
              )
              .first,
        )
        .dx;
    final header = tester.getTopLeft(find.byIcon(Icons.edit_calendar)).dx;
    return left - header > _leftPaneWidth / 2;
  }

  group('AC-15: the notice is in view with 20 Medicines scrolled to the '
      'end', () {
    for (final (name, size) in [('phone', _phone), ('wide', _wide)]) {
      for (final state in _AmountState.values) {
        testWidgets('${state.name}, $name', (tester) async {
          setSize(tester, size);
          await open(tester, state);
          expect(hasTwoPanes(tester), size == _wide);

          await tester.drag(find.byType(ListView), const Offset(0, -9000));
          await tester.pumpAndSettle();

          expect(find.text('Medicine 20').hitTestable(), findsOneWidget);
          final notice = find.byType(ApproximationNotice);
          final text = find.descendant(
            of: notice,
            matching: find.text(noticeText),
          );
          expect(text.hitTestable(), findsOneWidget);
          final rect = tester.getRect(text);
          expect((Offset.zero & size).contains(rect.topLeft), isTrue);
          expect((Offset.zero & size).contains(rect.bottomRight), isTrue);
          expect(
            tester.getRect(find.text('Medicine 20')).bottom,
            lessThanOrEqualTo(tester.getRect(notice).top),
          );
          // No control to dismiss it.
          expect(
            find.descendant(
              of: notice,
              matching: find.byWidgetPredicate(
                (w) =>
                    w is ButtonStyleButton ||
                    w is IconButton ||
                    w is Dismissible ||
                    (w is ListTile && w.onTap != null),
              ),
            ),
            findsNothing,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('the layout changes at a body of 600 dp', () {
    for (final (width, twoPanes) in [(599.0, false), (600.0, true)]) {
      testWidgets('$width dp: ${twoPanes ? 'two panes' : 'one column'}', (
        tester,
      ) async {
        setSize(tester, Size(width, 800));
        await open(tester, _AmountState.now);

        expect(hasTwoPanes(tester), twoPanes);
      });
    }

    testWidgets('the width counts after the safe area', (tester) async {
      setSize(tester, const Size(660, 800));
      tester.view.padding = const FakeViewPadding(left: 40, right: 40);
      await open(tester, _AmountState.now);

      expect(hasTwoPanes(tester), isFalse);
    });
  });

  testWidgets('wide: the left pane holds the moment, the future statement and '
      'the no-Dose prompt; Back to now is below the moment', (tester) async {
    setSize(tester, const Size(1000, 900));
    await open(tester, _AmountState.noDose);
    pick(tester, future);
    await tester.pumpAndSettle();

    for (final text in [
      shownTime(future),
      'Picked moment',
      'Back to now',
      'No future Doses are assumed. Only Doses already logged are counted.',
      'No Dose logged yet',
      'Log the first Dose',
    ]) {
      expect(
        tester.getRect(find.text(text)).right,
        lessThanOrEqualTo(_leftPaneWidth),
        reason: text,
      );
    }
    expect(
      tester.getRect(find.text('Back to now')).top,
      greaterThanOrEqualTo(tester.getRect(find.text('Picked moment')).bottom),
    );
  });

  group('docs/adr/0004: Back to now goes below the moment when it does not '
      'fit beside it', () {
    bool below(WidgetTester tester, String button, String subtitle) =>
        tester.getRect(find.text(button)).top >=
        tester.getRect(find.text(subtitle)).bottom;

    testWidgets('Ukrainian on a phone: the long label is below the moment', (
      tester,
    ) async {
      setSize(tester, _phone);
      tester.platformDispatcher.localesTestValue = const [Locale('uk')];
      await open(tester, _AmountState.future);

      expect(below(tester, 'Повернутися до зараз', 'Вибраний момент'), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('when both fit on one line, the button stays beside the '
        'moment', (tester) async {
      // The test font is much wider than a real one: a small text scale
      // gives the moment and the button room on one line.
      setSize(tester, _phone, textScale: 0.5);
      await open(tester, _AmountState.future);

      expect(below(tester, 'Back to now', 'Picked moment'), isFalse);
    });
  });

  testWidgets('a sideways phone with a future moment at text scale 2: the left '
      'pane scrolls, with no overflow', (tester) async {
    setSize(tester, _wide, textScale: 2);
    await open(tester, _AmountState.future);
    expect(tester.takeException(), isNull);

    final statement = find.textContaining('No future Doses are assumed.');
    await tester.scrollUntilVisible(
      statement,
      50,
      scrollable: find.ancestor(
        of: statement,
        matching: find.byType(Scrollable),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a saved confirmation is above the notice, not over it', (
    tester,
  ) async {
    setSize(tester, _phone);
    final h = EstimateHarness(tester)
      ..medicines = FakeMedicineRepository([meds.first]);
    await h.open();
    await h.medicines.delete(meds.first.id);
    await tester.pumpAndSettle();
    await h.tap(find.text('Add a Medicine'));
    await h.medicines.insert(meds.last);
    await h.tap(find.text('pop saved'));

    expect(
      tester.getRect(find.byType(SnackBar)).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(ApproximationNotice)).top),
    );
  });

  testWidgets('turning the phone keeps the Chosen moment, also while the '
      'picker is open', (tester) async {
    setSize(tester, _phone);
    final h = await open(tester, _AmountState.picked);

    tester.view.physicalSize = _wide;
    await tester.pumpAndSettle();
    expect(hasTwoPanes(tester), isTrue);
    expect(find.text(shownTime(past)), findsOneWidget);

    await h.tap(find.byIcon(Icons.edit_calendar));
    tester.view.physicalSize = const Size(500, 900);
    await tester.pumpAndSettle();
    await typeDate(tester, '03/02/2026');
    await h.tap(find.text('OK'));
    expect(
      find.text(shownTime(localMinuteToUtc(2026, 3, 2, 10, 30))),
      findsOneWidget,
    );
  });
}
