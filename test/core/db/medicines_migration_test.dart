import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

/// The staged reference DDL this schema must match (data-model.md).
const _stagedUpSql =
    'docs/features/medicines-register/migrations/01_create_medicines.up.sql';

/// Column shape of a table, comparable across two databases.
List<String> _tableInfo(Database db, String table) => [
  for (final row in db.select('PRAGMA table_info("$table")'))
    '${row['name']}|${row['type']}|notnull=${row['notnull']}|pk=${row['pk']}',
];

/// Index shape: name, uniqueness and indexed columns.
List<String> _indexes(Database db, String table) {
  final result = <String>[];
  for (final index in db.select('PRAGMA index_list("$table")')) {
    final name = index['name'] as String;
    if (name.startsWith('sqlite_autoindex')) continue;
    final columns = [
      for (final c in db.select('PRAGMA index_info("$name")')) c['name'],
    ];
    result.add('$name|unique=${index['unique']}|$columns');
  }
  return result..sort();
}

Future<void> _insert(
  AppDatabase db, {
  String id = '01938f6e-0000-7000-8000-000000000001',
  String name = 'Ibuprofen',
  String nameKey = 'ibuprofen',
  double amount = 2,
  String unit = 'hours',
}) => db.customInsert(
  'INSERT INTO medicines '
  '(id, name, name_key, half_life_amount, half_life_unit) '
  'VALUES (?, ?, ?, ?, ?)',
  variables: [
    Variable(id),
    Variable(name),
    Variable(nameKey),
    Variable(amount),
    Variable(unit),
  ],
);

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('medicines_migration_test');
    file = File('${dir.path}/app.sqlite');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test(
    'a version-1 database file upgrades to the current schemaVersion with the '
    'medicines table and its unique name-key index',
    () async {
      // The skeleton's v1 file: no tables, user_version 1.
      sqlite3.open(file.path)
        ..execute('PRAGMA user_version = 1')
        ..close();

      final db = AppDatabase(NativeDatabase(file));
      final version = await db
          .customSelect('PRAGMA user_version')
          .map((row) => row.read<int>('user_version'))
          .getSingle();
      final objects = await db
          .customSelect(
            "SELECT type, name FROM sqlite_master WHERE tbl_name = 'medicines' "
            'ORDER BY type, name',
          )
          .map(
            (row) => '${row.read<String>('type')}:${row.read<String>('name')}',
          )
          .get();
      await db.close();

      expect(version, 3);
      expect(objects, contains('table:medicines'));
      expect(objects, contains('index:medicines_name_key'));
    },
  );

  test('the drift schema matches the staged 01_create_medicines.up.sql '
      '(columns, keys and indexes)', () async {
    // Let drift create the v2 schema in a file, then read it with sqlite3.
    final db = AppDatabase(NativeDatabase(file));
    await db.customSelect('SELECT 1').get();
    await db.close();

    final drift = sqlite3.open(file.path);
    final reference = sqlite3.openInMemory()
      ..execute(File(_stagedUpSql).readAsStringSync());
    addTearDown(() {
      drift.close();
      reference.close();
    });

    expect(_tableInfo(drift, 'medicines'), _tableInfo(reference, 'medicines'));
    expect(_indexes(drift, 'medicines'), _indexes(reference, 'medicines'));
    expect(_indexes(drift, 'medicines'), [
      'medicines_name_key|unique=1|[name_key]',
    ]);
  });

  group('the database backstops invalid rows', () {
    late AppDatabase db;

    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('a valid row is accepted', () async {
      await _insert(db);
      final count = await db
          .customSelect('SELECT count(*) AS c FROM medicines')
          .map((r) => r.read<int>('c'))
          .getSingle();
      expect(count, 1);
    });

    test('a Half-life amount of 0 is rejected', () {
      expect(_insert(db, amount: 0), throwsA(isA<SqliteException>()));
    });

    test('a Half-life unit other than hours or days is rejected', () {
      expect(_insert(db, unit: 'weeks'), throwsA(isA<SqliteException>()));
    });

    test('an empty name or name key is rejected', () async {
      await expectLater(_insert(db, name: ''), throwsA(isA<SqliteException>()));
      await expectLater(
        _insert(db, nameKey: ''),
        throwsA(isA<SqliteException>()),
      );
    });

    test('a duplicate name key is rejected', () async {
      await _insert(db);
      await expectLater(
        _insert(
          db,
          id: '01938f6e-0000-7000-8000-000000000002',
          name: 'ibuprofen ',
        ),
        throwsA(
          isA<SqliteException>().having(
            (e) => e.extendedResultCode,
            'extendedResultCode',
            2067, // SQLITE_CONSTRAINT_UNIQUE
          ),
        ),
      );
    });
  });

  test('the default database file lives in Application Support (ADR-0003)', () {
    expect(
      AppDatabase.defaultDatabaseDirectory,
      same(getApplicationSupportDirectory),
    );
  });
}
