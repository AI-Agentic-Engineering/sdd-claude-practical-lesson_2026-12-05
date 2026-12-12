import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';

void main() {
  test(
    'opens an in-memory database at schemaVersion 3 and closes it',
    () async {
      final db = AppDatabase(NativeDatabase.memory());

      final version = await db
          .customSelect('PRAGMA user_version')
          .map((row) => row.read<int>('user_version'))
          .getSingle();
      final foreignKeys = await db
          .customSelect('PRAGMA foreign_keys')
          .map((row) => row.read<int>('foreign_keys'))
          .getSingle();

      expect(db.schemaVersion, 3);
      expect(version, 3);
      expect(foreignKeys, 1);
      await db.close();
    },
  );

  test('appDatabaseProvider can be overridden with an in-memory database', () {
    final memoryDb = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(memoryDb)],
    );
    addTearDown(() async {
      container.dispose();
      await memoryDb.close();
    });

    expect(container.read(appDatabaseProvider), same(memoryDb));
  });

  test(
    're-opening an existing database file keeps version 3 (no re-upgrade)',
    () async {
      final dir = Directory.systemTemp.createTempSync('app_db_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/app.sqlite');

      Future<int> openAndReadVersion() async {
        final db = AppDatabase(NativeDatabase(file));
        final version = await db
            .customSelect('PRAGMA user_version')
            .map((row) => row.read<int>('user_version'))
            .getSingle();
        await db.close();
        return version;
      }

      expect(await openAndReadVersion(), 3); // created
      expect(await openAndReadVersion(), 3); // re-opened, no upgrade
    },
  );
}
