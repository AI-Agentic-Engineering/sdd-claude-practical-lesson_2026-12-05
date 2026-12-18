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

/// The notice at an enlarged text size: the safety clause first, so that it
/// is in view even when the rest of the notice has to scroll (review R-5).
const noticeClause = 'Not medical advice.';
const enlargedNoticeText =
    '$noticeClause These amounts are approximations from a simple half-life '
    'model, not measured values.';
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

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _dialogFields() =>
    find.descendant(of: find.byType(Dialog), matching: find.byType(TextField));

/// Types [text] (mm/dd/yyyy) into the open date picker and confirms it.
Future<void> typeDate(WidgetTester tester, String text) async {
  await _tap(tester, find.byTooltip('Switch to input'));
  await tester.enterText(_dialogFields(), text);
  await _tap(tester, find.text('OK'));
}

/// Types [hour]:[minute] (24-hour) into the open time picker and confirms it.
Future<void> typeTime(WidgetTester tester, int hour, int minute) async {
  await _tap(tester, find.byTooltip('Switch to text input mode'));
  final fields = _dialogFields();
  await tester.enterText(fields.at(0), '${hour % 12 == 0 ? 12 : hour % 12}');
  await tester.enterText(fields.at(1), '$minute'.padLeft(2, '0'));
  await tester.tap(find.text(hour < 12 ? 'AM' : 'PM'));
  await _tap(tester, find.text('OK'));
}

/// Opens the moment picker from the header and picks a date, then [time] or,
/// without one, the time already shown.
Future<void> pickMomentInUi(
  WidgetTester tester,
  String date, {
  (int hour, int minute)? time,
}) async {
  await _tap(tester, find.byIcon(Icons.edit_calendar));
  await typeDate(tester, date);
  if (time case (final hour, final minute)) {
    await typeTime(tester, hour, minute);
  } else {
    await _tap(tester, find.text('OK'));
  }
}
