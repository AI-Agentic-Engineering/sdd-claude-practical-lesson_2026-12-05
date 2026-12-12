import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../features/medicines/domain/half_life.dart';
import 'doses_table.dart';
import 'medicines_table.dart';

part 'app_database.g.dart';

/// The single on-phone SQLite database (ADR-0003).
///
/// Tables are added by features. Each schema change bumps [schemaVersion],
/// adds a step to [migration]'s `onUpgrade`, dumps a snapshot into
/// `drift_schemas/` and adds a migration test under `test/core/db/`.
@DriftDatabase(tables: [Medicines, Doses])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'medicine_level_tracker',
              native: const DriftNativeOptions(
                databaseDirectory: defaultDatabaseDirectory,
              ),
            ),
      );

  /// Where the database file lives: Application Support, which is not
  /// exposed to the Files app and is excluded from OS backups (ADR-0003).
  static const defaultDatabaseDirectory = getApplicationSupportDirectory;

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(medicines);
        await m.createIndex(medicinesNameKey);
      }
      if (from < 3) {
        await m.createTable(doses);
        await m.createIndex(dosesMedicineIdTakenAtId);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

/// App-wide database. Tests override it with an in-memory database.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
