// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $MedicinesTable extends Medicines
    with TableInfo<$MedicinesTable, MedicineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MedicinesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    check: () => ComparableExpr(name.length).isBiggerThanValue(0),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameKeyMeta = const VerificationMeta(
    'nameKey',
  );
  @override
  late final GeneratedColumn<String> nameKey = GeneratedColumn<String>(
    'name_key',
    aliasedName,
    false,
    check: () => ComparableExpr(nameKey.length).isBiggerThanValue(0),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _halfLifeAmountMeta = const VerificationMeta(
    'halfLifeAmount',
  );
  @override
  late final GeneratedColumn<double> halfLifeAmount = GeneratedColumn<double>(
    'half_life_amount',
    aliasedName,
    false,
    check: () => ComparableExpr(halfLifeAmount).isBiggerThanValue(0),
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<HalfLifeUnit, String>
  halfLifeUnit = GeneratedColumn<String>(
    'half_life_unit',
    aliasedName,
    false,
    check: () => halfLifeUnit.isIn(HalfLifeUnit.values.map((u) => u.name)),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<HalfLifeUnit>($MedicinesTable.$converterhalfLifeUnit);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    nameKey,
    halfLifeAmount,
    halfLifeUnit,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'medicines';
  @override
  VerificationContext validateIntegrity(
    Insertable<MedicineRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('name_key')) {
      context.handle(
        _nameKeyMeta,
        nameKey.isAcceptableOrUnknown(data['name_key']!, _nameKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_nameKeyMeta);
    }
    if (data.containsKey('half_life_amount')) {
      context.handle(
        _halfLifeAmountMeta,
        halfLifeAmount.isAcceptableOrUnknown(
          data['half_life_amount']!,
          _halfLifeAmountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_halfLifeAmountMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MedicineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MedicineRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      nameKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_key'],
      )!,
      halfLifeAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}half_life_amount'],
      )!,
      halfLifeUnit: $MedicinesTable.$converterhalfLifeUnit.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}half_life_unit'],
        )!,
      ),
    );
  }

  @override
  $MedicinesTable createAlias(String alias) {
    return $MedicinesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<HalfLifeUnit, String, String>
  $converterhalfLifeUnit = const EnumNameConverter<HalfLifeUnit>(
    HalfLifeUnit.values,
  );
}

class MedicineRow extends DataClass implements Insertable<MedicineRow> {
  final String id;
  final String name;
  final String nameKey;
  final double halfLifeAmount;
  final HalfLifeUnit halfLifeUnit;
  const MedicineRow({
    required this.id,
    required this.name,
    required this.nameKey,
    required this.halfLifeAmount,
    required this.halfLifeUnit,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['name_key'] = Variable<String>(nameKey);
    map['half_life_amount'] = Variable<double>(halfLifeAmount);
    {
      map['half_life_unit'] = Variable<String>(
        $MedicinesTable.$converterhalfLifeUnit.toSql(halfLifeUnit),
      );
    }
    return map;
  }

  MedicinesCompanion toCompanion(bool nullToAbsent) {
    return MedicinesCompanion(
      id: Value(id),
      name: Value(name),
      nameKey: Value(nameKey),
      halfLifeAmount: Value(halfLifeAmount),
      halfLifeUnit: Value(halfLifeUnit),
    );
  }

  factory MedicineRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MedicineRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      nameKey: serializer.fromJson<String>(json['nameKey']),
      halfLifeAmount: serializer.fromJson<double>(json['halfLifeAmount']),
      halfLifeUnit: $MedicinesTable.$converterhalfLifeUnit.fromJson(
        serializer.fromJson<String>(json['halfLifeUnit']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'nameKey': serializer.toJson<String>(nameKey),
      'halfLifeAmount': serializer.toJson<double>(halfLifeAmount),
      'halfLifeUnit': serializer.toJson<String>(
        $MedicinesTable.$converterhalfLifeUnit.toJson(halfLifeUnit),
      ),
    };
  }

  MedicineRow copyWith({
    String? id,
    String? name,
    String? nameKey,
    double? halfLifeAmount,
    HalfLifeUnit? halfLifeUnit,
  }) => MedicineRow(
    id: id ?? this.id,
    name: name ?? this.name,
    nameKey: nameKey ?? this.nameKey,
    halfLifeAmount: halfLifeAmount ?? this.halfLifeAmount,
    halfLifeUnit: halfLifeUnit ?? this.halfLifeUnit,
  );
  MedicineRow copyWithCompanion(MedicinesCompanion data) {
    return MedicineRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      nameKey: data.nameKey.present ? data.nameKey.value : this.nameKey,
      halfLifeAmount: data.halfLifeAmount.present
          ? data.halfLifeAmount.value
          : this.halfLifeAmount,
      halfLifeUnit: data.halfLifeUnit.present
          ? data.halfLifeUnit.value
          : this.halfLifeUnit,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MedicineRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('nameKey: $nameKey, ')
          ..write('halfLifeAmount: $halfLifeAmount, ')
          ..write('halfLifeUnit: $halfLifeUnit')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, nameKey, halfLifeAmount, halfLifeUnit);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MedicineRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.nameKey == this.nameKey &&
          other.halfLifeAmount == this.halfLifeAmount &&
          other.halfLifeUnit == this.halfLifeUnit);
}

class MedicinesCompanion extends UpdateCompanion<MedicineRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> nameKey;
  final Value<double> halfLifeAmount;
  final Value<HalfLifeUnit> halfLifeUnit;
  final Value<int> rowid;
  const MedicinesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.nameKey = const Value.absent(),
    this.halfLifeAmount = const Value.absent(),
    this.halfLifeUnit = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MedicinesCompanion.insert({
    required String id,
    required String name,
    required String nameKey,
    required double halfLifeAmount,
    required HalfLifeUnit halfLifeUnit,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       nameKey = Value(nameKey),
       halfLifeAmount = Value(halfLifeAmount),
       halfLifeUnit = Value(halfLifeUnit);
  static Insertable<MedicineRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? nameKey,
    Expression<double>? halfLifeAmount,
    Expression<String>? halfLifeUnit,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (nameKey != null) 'name_key': nameKey,
      if (halfLifeAmount != null) 'half_life_amount': halfLifeAmount,
      if (halfLifeUnit != null) 'half_life_unit': halfLifeUnit,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MedicinesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? nameKey,
    Value<double>? halfLifeAmount,
    Value<HalfLifeUnit>? halfLifeUnit,
    Value<int>? rowid,
  }) {
    return MedicinesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      nameKey: nameKey ?? this.nameKey,
      halfLifeAmount: halfLifeAmount ?? this.halfLifeAmount,
      halfLifeUnit: halfLifeUnit ?? this.halfLifeUnit,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (nameKey.present) {
      map['name_key'] = Variable<String>(nameKey.value);
    }
    if (halfLifeAmount.present) {
      map['half_life_amount'] = Variable<double>(halfLifeAmount.value);
    }
    if (halfLifeUnit.present) {
      map['half_life_unit'] = Variable<String>(
        $MedicinesTable.$converterhalfLifeUnit.toSql(halfLifeUnit.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MedicinesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('nameKey: $nameKey, ')
          ..write('halfLifeAmount: $halfLifeAmount, ')
          ..write('halfLifeUnit: $halfLifeUnit, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $MedicinesTable medicines = $MedicinesTable(this);
  late final Index medicinesNameKey = Index(
    'medicines_name_key',
    'CREATE UNIQUE INDEX medicines_name_key ON medicines (name_key)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    medicines,
    medicinesNameKey,
  ];
}

typedef $$MedicinesTableCreateCompanionBuilder =
    MedicinesCompanion Function({
      required String id,
      required String name,
      required String nameKey,
      required double halfLifeAmount,
      required HalfLifeUnit halfLifeUnit,
      Value<int> rowid,
    });
typedef $$MedicinesTableUpdateCompanionBuilder =
    MedicinesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> nameKey,
      Value<double> halfLifeAmount,
      Value<HalfLifeUnit> halfLifeUnit,
      Value<int> rowid,
    });

class $$MedicinesTableFilterComposer
    extends Composer<_$AppDatabase, $MedicinesTable> {
  $$MedicinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameKey => $composableBuilder(
    column: $table.nameKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get halfLifeAmount => $composableBuilder(
    column: $table.halfLifeAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<HalfLifeUnit, HalfLifeUnit, String>
  get halfLifeUnit => $composableBuilder(
    column: $table.halfLifeUnit,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );
}

class $$MedicinesTableOrderingComposer
    extends Composer<_$AppDatabase, $MedicinesTable> {
  $$MedicinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameKey => $composableBuilder(
    column: $table.nameKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get halfLifeAmount => $composableBuilder(
    column: $table.halfLifeAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get halfLifeUnit => $composableBuilder(
    column: $table.halfLifeUnit,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MedicinesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MedicinesTable> {
  $$MedicinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get nameKey =>
      $composableBuilder(column: $table.nameKey, builder: (column) => column);

  GeneratedColumn<double> get halfLifeAmount => $composableBuilder(
    column: $table.halfLifeAmount,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<HalfLifeUnit, String> get halfLifeUnit =>
      $composableBuilder(
        column: $table.halfLifeUnit,
        builder: (column) => column,
      );
}

class $$MedicinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MedicinesTable,
          MedicineRow,
          $$MedicinesTableFilterComposer,
          $$MedicinesTableOrderingComposer,
          $$MedicinesTableAnnotationComposer,
          $$MedicinesTableCreateCompanionBuilder,
          $$MedicinesTableUpdateCompanionBuilder,
          (
            MedicineRow,
            BaseReferences<_$AppDatabase, $MedicinesTable, MedicineRow>,
          ),
          MedicineRow,
          PrefetchHooks Function()
        > {
  $$MedicinesTableTableManager(_$AppDatabase db, $MedicinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MedicinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MedicinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MedicinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> nameKey = const Value.absent(),
                Value<double> halfLifeAmount = const Value.absent(),
                Value<HalfLifeUnit> halfLifeUnit = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MedicinesCompanion(
                id: id,
                name: name,
                nameKey: nameKey,
                halfLifeAmount: halfLifeAmount,
                halfLifeUnit: halfLifeUnit,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String nameKey,
                required double halfLifeAmount,
                required HalfLifeUnit halfLifeUnit,
                Value<int> rowid = const Value.absent(),
              }) => MedicinesCompanion.insert(
                id: id,
                name: name,
                nameKey: nameKey,
                halfLifeAmount: halfLifeAmount,
                halfLifeUnit: halfLifeUnit,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MedicinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MedicinesTable,
      MedicineRow,
      $$MedicinesTableFilterComposer,
      $$MedicinesTableOrderingComposer,
      $$MedicinesTableAnnotationComposer,
      $$MedicinesTableCreateCompanionBuilder,
      $$MedicinesTableUpdateCompanionBuilder,
      (
        MedicineRow,
        BaseReferences<_$AppDatabase, $MedicinesTable, MedicineRow>,
      ),
      MedicineRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$MedicinesTableTableManager get medicines =>
      $$MedicinesTableTableManager(_db, _db.medicines);
}
