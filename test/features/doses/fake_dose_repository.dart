import 'dart:async';

import 'package:medicine_level_tracker/features/doses/domain/dose.dart';
import 'package:medicine_level_tracker/features/doses/domain/dose_repository.dart';

/// An in-memory [DoseRepository]: synchronous, no timers, ordered like the
/// drift one (newest `takenAt` first, then `id` descending). Records writes.
class FakeDoseRepository implements DoseRepository {
  FakeDoseRepository([List<Dose> seed = const []]) {
    for (final d in seed) {
      _rows[d.id] = d;
    }
  }

  final _rows = <String, Dose>{};
  final _changes = StreamController<void>.broadcast(sync: true);

  /// Every insert and update, in order.
  final writes = <Dose>[];

  /// Every deleted id, in order.
  final deletes = <String>[];

  /// When set, every write and every count throws it (an unexpected storage
  /// failure).
  Object? failWith;

  /// When set, `watchForMedicine` and `watchAll` emit this error.
  Object? listError;

  /// Makes the open `watchForMedicine` and `watchAll` streams emit [error], and every new one
  /// until [listError] is cleared: storage that stops working.
  void failLists(Object error) {
    listError = error;
    _changes.addError(error);
  }

  List<Dose> get all => _sorted(_rows.values);

  /// Drops every Dose of [medicineId], as the database cascade does.
  void removeForMedicine(String medicineId) {
    _rows.removeWhere((_, d) => d.medicineId == medicineId);
    _changes.add(null);
  }

  static List<Dose> _sorted(Iterable<Dose> doses) =>
      doses.toList()..sort((a, b) {
        final byTime = b.takenAt.compareTo(a.takenAt);
        return byTime != 0 ? byTime : b.id.compareTo(a.id);
      });

  List<Dose> _forMedicine(String medicineId) =>
      _sorted(_rows.values.where((d) => d.medicineId == medicineId));

  @override
  Stream<List<Dose>> watchForMedicine(String medicineId) async* {
    if (listError != null) throw listError!;
    yield _forMedicine(medicineId);
    await for (final _ in _changes.stream) {
      yield _forMedicine(medicineId);
    }
  }

  @override
  Stream<List<Dose>> watchAll() async* {
    if (listError != null) throw listError!;
    yield all;
    await for (final _ in _changes.stream) {
      yield all;
    }
  }

  @override
  Future<Dose?> findById(String id) async => _rows[id];

  @override
  Future<int> countForMedicine(String medicineId) async {
    if (failWith != null) throw failWith!;
    return _rows.values.where((d) => d.medicineId == medicineId).length;
  }

  @override
  Future<void> insert(Dose dose) async => _write(dose);

  @override
  Future<void> update(Dose dose) async {
    final existing = _rows[dose.id];
    if (existing == null) throw StateError('No Dose ${dose.id}');
    // Like the drift update: only the amount and the taken-at are written.
    _write(existing.copyWith(amount: dose.amount, takenAt: dose.takenAt));
  }

  @override
  Future<void> delete(String id) async {
    if (failWith != null) throw failWith!;
    deletes.add(id);
    _rows.remove(id);
    _changes.add(null);
  }

  void _write(Dose dose) {
    if (failWith != null) throw failWith!;
    writes.add(dose);
    _rows[dose.id] = dose;
    _changes.add(null);
  }
}
