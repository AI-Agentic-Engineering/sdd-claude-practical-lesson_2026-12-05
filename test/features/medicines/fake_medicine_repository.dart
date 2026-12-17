import 'dart:async';

import 'package:medicine_level_tracker/features/medicines/domain/medicine.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_failure.dart';
import 'package:medicine_level_tracker/features/medicines/domain/medicine_repository.dart';

/// An in-memory [MedicineRepository] for widget tests: synchronous, no
/// timers, sorted by name key like the drift one. Records every write.
class FakeMedicineRepository implements MedicineRepository {
  FakeMedicineRepository([List<Medicine> seed = const []]) {
    for (final m in seed) {
      _rows[m.id] = m;
    }
  }

  final _rows = <String, Medicine>{};
  final _changes = StreamController<void>.broadcast(sync: true);

  /// Every insert and update, in order.
  final writes = <Medicine>[];

  /// Every deleted id, in order.
  final deletes = <String>[];

  /// When set, every write throws it (an unexpected storage failure).
  Object? failWith;

  /// When set, `watchAll` emits this error.
  Object? listError;

  /// Makes the open `watchAll` streams emit [error], and every new one
  /// until [listError] is cleared: storage that stops working.
  void failLists(Object error) {
    listError = error;
    _changes.addError(error);
  }

  List<Medicine> get all =>
      _rows.values.toList()..sort((a, b) => a.name.key.compareTo(b.name.key));

  @override
  Stream<List<Medicine>> watchAll() async* {
    if (listError != null) throw listError!;
    yield all;
    await for (final _ in _changes.stream) {
      yield all;
    }
  }

  @override
  Future<Medicine?> findById(String id) async => _rows[id];

  @override
  Future<String?> findIdByNameKey(String key) async {
    for (final m in _rows.values) {
      if (m.name.key == key) return m.id;
    }
    return null;
  }

  @override
  Future<DuplicateName?> insert(Medicine medicine) async => _write(medicine);

  @override
  Future<DuplicateName?> update(Medicine medicine) async => _write(medicine);

  @override
  Future<void> delete(String id) async {
    if (failWith != null) throw failWith!;
    deletes.add(id);
    _rows.remove(id);
    _changes.add(null);
  }

  DuplicateName? _write(Medicine medicine) {
    if (failWith != null) throw failWith!;
    writes.add(medicine);
    _rows[medicine.id] = medicine;
    _changes.add(null);
    return null;
  }
}
