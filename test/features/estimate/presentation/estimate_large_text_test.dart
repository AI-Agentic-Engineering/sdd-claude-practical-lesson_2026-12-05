import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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

/// Review R-1: with enlarged text the future statement (AC-09) and the notice
/// (AC-15) are still in view, and the rows can be reached. It uses the real
/// Roboto, because every letter of the default test font is a full em wide.
void main() {
  final meds = [
    for (var i = 1; i <= 20; i++)
      medicine(id: fixtureIdFor(i), name: 'Medicine ${'$i'.padLeft(2, '0')}'),
  ];
  final statement = find.text(
    'No future Doses are assumed. Only Doses already logged are counted.',
  );
  final notice = find.byType(ApproximationNotice);

  setUpAll(() async {
    final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
    final font = File(
      '$flutterRoot/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
    ).readAsBytesSync();
    final loader = FontLoader('Roboto')
      ..addFont(Future.value(ByteData.sublistView(font)));
    await loader.load();
  });

  Future<void> openFuture(
    WidgetTester tester,
    Size size,
    double textScale, {
    FakeViewPadding padding = FakeViewPadding.zero,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size
      ..padding = padding
      ..viewPadding = padding;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final h = EstimateHarness(tester)
      ..medicines = FakeMedicineRepository(meds)
      ..doses = FakeDoseRepository([dose(medicineId: meds.first.id)]);
    await h.open();
    ProviderScope.containerOf(tester.element(find.byType(EstimateScreen)))
        .read(chosenMomentProvider.notifier)
        .pick(localMinuteToUtc(2026, 3, 20, 16, 0));
    await tester.pumpAndSettle();
  }

  /// [finder] is whole between the app bar and the notice, and no scroll
  /// view cuts it off.
  void expectWholeInBody(WidgetTester tester, Finder finder) {
    final rect = tester.getRect(finder);
    final viewports = find.ancestor(
      of: finder,
      matching: find.byType(Scrollable),
    );
    final bounds = [
      tester.getRect(find.byType(AppBar)).bottom,
      for (final e in viewports.evaluate())
        tester.getRect(find.byWidget(e.widget)).top,
    ];
    final ends = [
      tester.getRect(notice).top,
      for (final e in viewports.evaluate())
        tester.getRect(find.byWidget(e.widget)).bottom,
    ];
    for (final top in bounds) {
      expect(rect.top, greaterThanOrEqualTo(top));
    }
    for (final bottom in ends) {
      expect(rect.bottom, lessThanOrEqualTo(bottom));
    }
  }

  // Review R-5: however large the text, the safety clause is whole inside
  // the part of the notice that can be seen, without scrolling it.
  for (final size in const [Size(390, 844), Size(360, 640)]) {
    for (final scale in const [2.5, 3.0, 3.2]) {
      testWidgets('${size.width.round()}x${size.height.round()} at text scale '
          '$scale: the notice starts with its safety clause', (tester) async {
        await openFuture(tester, size, scale);
        expect(tester.takeException(), isNull);

        final text = find.descendant(
          of: notice,
          matching: find.text(enlargedNoticeText),
        );
        expect(text, findsOneWidget);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: text, matching: find.byType(RichText)),
        );
        final clause = paragraph
            .getBoxesForSelection(
              const TextSelection(
                baseOffset: 0,
                extentOffset: noticeClause.length,
              ),
            )
            .map((b) => b.toRect())
            .reduce((a, b) => a.expandToInclude(b))
            .shift(paragraph.localToGlobal(Offset.zero));
        final shown = tester.getRect(
          find.descendant(of: notice, matching: find.byType(Scrollable)),
        );
        expect(clause.top, greaterThanOrEqualTo(shown.top));
        expect(clause.bottom, lessThanOrEqualTo(shown.bottom));
        expect(clause.bottom, lessThanOrEqualTo(size.height));
      });
    }
  }

  const bars = FakeViewPadding(top: 24, bottom: 48);
  for (final (size, scale, padding) in [
    for (final size in const [Size(390, 844), Size(360, 640)])
      for (final scale in const [1.0, 1.3, 1.5, 2.0, 3.0, 3.2])
        (size, scale, FakeViewPadding.zero),
    for (final scale in const [1.0, 1.3, 2.0])
      (const Size(360, 640), scale, bars),
    (const Size(844, 390), 2.0, FakeViewPadding.zero),
  ]) {
    final name =
        '${size.width.round()}x${size.height.round()} at text scale $scale'
        '${padding == bars ? ' with system bars' : ''}';
    testWidgets('$name: the statement, the notice and the last row', (
      tester,
    ) async {
      await openFuture(tester, size, scale, padding: padding);
      expect(tester.takeException(), isNull);
      expectWholeInBody(tester, statement);

      // Up to text scale 2 the notice is whole; beyond that at least its
      // start is in view, and the rest scrolls into view.
      final text = find.text(scale > 1 ? enlargedNoticeText : noticeText);
      expect(tester.getRect(notice).bottom, size.height);
      expect(
        tester.getRect(text).top,
        greaterThanOrEqualTo(tester.getRect(notice).top),
      );
      if (scale <= 2) {
        expect(
          tester.getRect(text).bottom,
          lessThanOrEqualTo(size.height - padding.bottom),
        );
        for (final e
            in find
                .ancestor(of: text, matching: find.byType(Scrollable))
                .evaluate()) {
          expect(
            tester.getRect(text).bottom,
            lessThanOrEqualTo(tester.getRect(find.byWidget(e.widget)).bottom),
          );
        }
      } else {
        // From the part of the notice in view: the centre of the whole text
        // can be below the screen (review R-6).
        await tester.dragFrom(
          tester.getRect(notice).center,
          const Offset(0, -2000),
        );
        await tester.pumpAndSettle();
        expect(tester.getRect(text).bottom, lessThanOrEqualTo(size.height));
      }

      // Twice: the length of a lazy list is an estimate until its end is built.
      for (var i = 0; i < 2; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -20000));
        await tester.pumpAndSettle();
      }
      // At text scale 3 one row can be taller than the space for the rows.
      await tester.ensureVisible(find.text('Medicine 20'));
      await tester.pumpAndSettle();
      expect(find.text('Medicine 20').hitTestable(), findsOneWidget);
      expectWholeInBody(tester, find.text('Medicine 20'));
      expect(tester.takeException(), isNull);
    });
  }
}
