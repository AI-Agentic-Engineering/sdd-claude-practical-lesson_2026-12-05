import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/db/app_database.dart';
import 'package:sqlite3/sqlite3.dart';

/// The staged reference DDL the v3 schema must match (dose-log data-model.md).
const _stagedDosesUpSql =
    'docs/features/dose-log/migrations/01_create_doses.up.sql';
const _stagedMedicinesUpSql =
    'docs/features/medicines-register/migrations/01_create_medicines.up.sql';

const _ibuprofen = '01938f6e-0000-7000-8000-000000000001';
const _paracetamol = '01938f6e-0000-7000-8000-000000000002';

/// 08:00 UTC on 1 March 2026, in unix seconds (a whole minute).
const _eight = 1772352000;

List<String> _tableInfo(Database db, String table) => [
  for (final row in db.select('PRAGMA table_info("$table")'))
    '${row['name']}|${row['type']}|notnull=${row['notnull']}|pk=${row['pk']}',
];

List<String> _foreignKeys(Database db, String table) => [
  for (final row in db.select('PRAGMA foreign_key_list("$table")'))
    '${row['from']}->${row['table']}.${row['to']}|on_delete=${row['on_delete']}',
];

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

Future<void> _insertMedicine(AppDatabase db, String id, String name) =>
    db.customInsert(
      'INSERT INTO medicines '
      '(id, name, name_key, half_life_amount, half_life_unit) '
      "VALUES (?, ?, ?, 2, 'hours')",
      variables: [Variable(id), Variable(name), Variable(name.toLowerCase())],
    );

Future<void> _insertDose(
  AppDatabase db, {
  required String id,
  String medicineId = _ibuprofen,
  double amount = 250,
  int takenAt = _eight,
}) => db.customInsert(
  'INSERT INTO doses (id, medicine_id, amount_mg, taken_at) '
  'VALUES (?, ?, ?, ?)',
  variables: [
    Variable(id),
    Variable(medicineId),
    Variable(amount),
    Variable(takenAt),
  ],
);

/// A SQLite constraint failure with the given extended result code.
Matcher _constraint(int code) => throwsA(
  isA<SqliteException>().having(
    (e) => e.extendedResultCode,
    'extendedResultCode',
    code,
  ),
);

const _foreignKey = 787; // SQLITE_CONSTRAINT_FOREIGNKEY
const _check = 275; // SQLITE_CONSTRAINT_CHECK

Future<int> _count(AppDatabase db, String where) => db
    .customSelect('SELECT count(*) AS c FROM doses WHERE $where')
    .map((r) => r.read<int>('c'))
    .getSingle();

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('doses_migration_test');
    file = File('${dir.path}/app.sqlite');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('a version-2 database with Medicines upgrades to schemaVersion 3, '
      'keeps them and adds an empty doses table', () async {
    sqlite3.open(file.path)
      ..execute(File(_stagedMedicinesUpSql).readAsStringSync())
      ..execute(
        'INSERT INTO medicines '
        '(id, name, name_key, half_life_amount, half_life_unit) '
        "VALUES ('$_ibuprofen', 'Ibuprofen', 'ibuprofen', 2, 'hours')",
      )
      ..execute('PRAGMA user_version = 2')
      ..close();

    final db = AppDatabase(NativeDatabase(file));
    final version = await db
        .customSelect('PRAGMA user_version')
        .map((row) => row.read<int>('user_version'))
        .getSingle();
    final medicines = await db
        .customSelect('SELECT name FROM medicines')
        .map((row) => row.read<String>('name'))
        .get();
    final doses = await _count(db, '1');
    final objects = await db
        .customSelect(
          "SELECT type, name FROM sqlite_master WHERE tbl_name = 'doses'",
        )
        .map((row) => '${row.read<String>('type')}:${row.read<String>('name')}')
        .get();
    await db.close();

    expect(db.schemaVersion, 3);
    expect(version, 3);
    expect(medicines, ['Ibuprofen']);
    expect(doses, 0);
    expect(objects, contains('table:doses'));
    expect(objects, contains('index:doses_medicine_id_taken_at_id'));
  });

  test('the drift schema matches the staged 01_create_doses.up.sql '
      '(columns, keys, foreign key and index)', () async {
    final db = AppDatabase(NativeDatabase(file));
    await db.customSelect('SELECT 1').get();
    await db.close();

    final drift = sqlite3.open(file.path);
    final reference = sqlite3.openInMemory()
      ..execute(File(_stagedMedicinesUpSql).readAsStringSync())
      ..execute(File(_stagedDosesUpSql).readAsStringSync());
    addTearDown(() {
      drift.close();
      reference.close();
    });

    expect(_tableInfo(drift, 'doses'), _tableInfo(reference, 'doses'));
    expect(_foreignKeys(drift, 'doses'), _foreignKeys(reference, 'doses'));
    expect(_foreignKeys(drift, 'doses'), [
      'medicine_id->medicines.id|on_delete=CASCADE',
    ]);
    expect(_indexes(drift, 'doses'), _indexes(reference, 'doses'));
    expect(_indexes(drift, 'doses'), [
      'doses_medicine_id_taken_at_id|unique=0|[medicine_id, taken_at, id]',
    ]);
  });

  group('the database backstops invalid Doses', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await _insertMedicine(db, _ibuprofen, 'Ibuprofen');
      await _insertMedicine(db, _paracetamol, 'Paracetamol');
    });
    tearDown(() => db.close());

    test('a valid Dose is accepted', () async {
      await _insertDose(db, id: 'd1');
      expect(await _count(db, '1'), 1);
    });

    test('a Dose for an unknown Medicine is refused', () {
      expect(
        _insertDose(db, id: 'd1', medicineId: 'no-such-medicine'),
        _constraint(_foreignKey),
      );
    });

    test('an amount of 0 or below is refused', () async {
      await expectLater(
        _insertDose(db, id: 'd1', amount: 0),
        _constraint(_check),
      );
      await expectLater(
        _insertDose(db, id: 'd2', amount: -1),
        _constraint(_check),
      );
    });

    test('a taken-at that is not a whole minute is refused', () {
      expect(
        _insertDose(db, id: 'd1', takenAt: _eight + 30),
        _constraint(_check),
      );
    });

    test('AC-12/AC-13: deleting a Medicine removes its Doses only', () async {
      await _insertDose(db, id: 'd1');
      await _insertDose(db, id: 'd2', takenAt: _eight + 3600);
      await _insertDose(db, id: 'd3', takenAt: _eight + 7200);
      await _insertDose(db, id: 'p1', medicineId: _paracetamol);

      await db.customStatement('DELETE FROM medicines WHERE id = ?', [
        _ibuprofen,
      ]);

      expect(await _count(db, "medicine_id = '$_ibuprofen'"), 0);
      expect(await _count(db, "medicine_id = '$_paracetamol'"), 1);
    });
  });
}
