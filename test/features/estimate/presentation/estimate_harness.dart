import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medicine_level_tracker/app.dart';
import 'package:medicine_level_tracker/core/routing/app_paths.dart';
import 'package:medicine_level_tracker/core/time/clock.dart';
import 'package:medicine_level_tracker/core/time/local_minute.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_providers.dart';
import 'package:medicine_level_tracker/features/estimate/presentation/estimate_routes.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_providers.dart';

import '../../../core/time/movable_clock.dart';
import '../../doses/fake_dose_repository.dart';
import '../../medicines/fake_medicine_repository.dart';

const noticeText =
    'These amounts are approximations from a simple half-life model, not '
    'measured values and not medical advice.';
const couldNotLoad = "Couldn't load your records.";

/// One row as shown: name, amount, then the Half-life and Doses counted.
typedef ShownRow = (String name, String amount, String basis);

/// The real estimate routes over stand-ins for the list and the screens it
/// leads to, on fake repositories and a clock the test moves.
class EstimateHarness {
  EstimateHarness(this.tester, {DateTime? now})
    : clock = MovableClock(now ?? localMinuteToUtc(2026, 3, 14, 16, 0));

  final WidgetTester tester;
  final MovableClock clock;
  FakeMedicineRepository medicines = FakeMedicineRepository();
  FakeDoseRepository doses = FakeDoseRepository();
  late GoRouter router;

  /// Opens the estimate without waiting for the records.
  Future<void> pumpScreen() async {
    Widget standIn(String name, {String? saved}) => Scaffold(
      body: Builder(
        builder: (context) => Column(
          children: [
            Text('stand-in $name'),
            if (saved != null)
              TextButton(
                onPressed: () => context.pop(saved),
                child: const Text('pop saved'),
              ),
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('pop without saving'),
            ),
          ],
        ),
      ),
    );
    router = GoRouter(
      initialLocation: AppPaths.estimate,
      routes: [
        GoRoute(
          path: AppPaths.list,
          builder: (_, _) => const Text('stand-in list'),
        ),
        GoRoute(
          path: AppPaths.addMedicine,
          builder: (_, _) => standIn('add form', saved: 'saved-medicine'),
        ),
        GoRoute(
          path: '/doses/new',
          builder: (_, _) => standIn('dose form', saved: 'saved-for'),
        ),
        GoRoute(
          path: '/medicines/:id/doses',
          builder: (_, state) =>
              standIn('dose history ${state.pathParameters['id']}'),
        ),
        ...estimateRoutes,
      ],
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
  }

  Future<void> open() async {
    await pumpScreen();
    await tester.pumpAndSettle();
  }

  Future<void> tap(Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Lets real time pass: both the clock and the timers.
  Future<void> elapse(Duration duration) async {
    clock.advance(duration);
    await tester.pump(duration);
    await tester.pumpAndSettle();
  }

  /// The rows built right now, top to bottom.
  List<ShownRow> get rows => shownRows(tester);
}

/// The estimate's rows built right now, top to bottom.
List<ShownRow> shownRows(WidgetTester tester) => [
  for (final tile
      in find
          .ancestor(
            of: find.byIcon(Icons.chevron_right),
            matching: find.byType(ListTile),
          )
          .evaluate())
    switch ([
      for (final text
          in find
              .descendant(
                of: find.byWidget(tile.widget),
                matching: find.byType(Text),
              )
              .evaluate())
        (text.widget as Text).data!,
    ]) {
      [final name, final amount, final basis] => (name, amount, basis),
      final other => throw StateError('not a row: $other'),
    },
];

/// What the default (en_US, 12-hour) localizations show for [utc].
String shownTime(DateTime utc) {
  const l10n = DefaultMaterialLocalizations();
  final local = utcToLocal(utc);
  return '${l10n.formatShortDate(local)} · '
      '${l10n.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
}
