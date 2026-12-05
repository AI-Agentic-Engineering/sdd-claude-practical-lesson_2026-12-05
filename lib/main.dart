import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/db/app_database.dart';
import 'core/db/backup_exclusion.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Before any Medicine is stored: keep the database out of OS backups.
  // A failure never stops the app; the Medicines list warns instead.
  final backupExclusion = await excludeFromBackup(
    await AppDatabase.defaultDatabaseDirectory(),
  );
  runApp(
    ProviderScope(
      overrides: [backupExclusionProvider.overrideWithValue(backupExclusion)],
      child: const App(),
    ),
  );
}
