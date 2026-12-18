import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medicine_level_tracker/app.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:medicine_level_tracker/core/time/clock.dart';

import 'estimate_perf_seed.dart';

/// The app on 20 Medicines and 10,000 invented Doses, to measure the
/// estimate's time target on a phone (estimate-view spec §6):
///
/// ```sh
/// flutter run --profile -t tool/estimate_perf_main.dart
/// ```
///
/// It installs over the normal app, so it opens its own database file and
/// never the one with the owner's real records. It lives outside `lib/`, so a
/// released app cannot contain it.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase(
    driftDatabase(
      name: 'estimate_perf',
      native: const DriftNativeOptions(
        databaseDirectory: AppDatabase.defaultDatabaseDirectory,
      ),
    ),
  );
  await seedEstimatePerf(db, now: const SystemClock().now());
  runApp(
    ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
      child: const App(),
    ),
  );
}
