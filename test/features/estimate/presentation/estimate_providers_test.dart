import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/time/clock.dart';
import 'package:medicine_level_tracker/features/doses/presentation/dose_providers.dart';
import 'package:medicine_level_tracker/features/estimate/domain/chosen_moment.dart';
import 'package:medicine_level_tracker/features/estimate/domain/estimate.dart';
import 'package:medicine_level_tracker/features/estimate/presentation/estimate_providers.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_providers.dart';

import '../../../core/time/movable_clock.dart';
import '../../doses/dose_fixtures.dart';
import '../../doses/fake_dose_repository.dart';
import '../../medicines/fake_medicine_repository.dart';
import '../../medicines/medicine_fixtures.dart';

/// The providers on fakes, with a listener as the open estimate screen has.
class _Harness {
  _Harness(this.tester, {DateTime? openedAt})
    : clock = MovableClock(openedAt ?? DateTime.utc(2026, 3, 14, 9)) {
    container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(clock),
        medicineRepositoryProvider.overrideWithValue(medicines),
        doseRepositoryProvider.overrideWithValue(doses),
      ],
    );
  }

  final WidgetTester tester;
  final MovableClock clock;
  final medicines = FakeMedicineRepository([
    medicine(id: fixtureIdFor(1), amount: 4),
  ]);
  final doses = FakeDoseRepository([
    dose(
      medicineId: fixtureIdFor(1),
      amountMg: 100,
      takenAt: DateTime.utc(2026, 3, 14, 5),
    ),
  ]);
  late final ProviderContainer container;

  /// Every state since opening, in order.
  final states = <AsyncValue<Estimate>>[];
  ProviderSubscription<AsyncValue<Estimate>>? _open;

  Future<void> open() async {
    _open = container.listen(
      estimateProvider,
      (_, next) => states.add(next),
      fireImmediately: true,
    );
    await settle();
  }

  Future<void> close() async {
    _open?.close();
    _open = null;
    await settle();
  }

  /// Runs what is due now, letting no time pass.
  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(Duration.zero);
    }
  }

  /// Lets real time pass: both the clock and the timers.
  Future<void> elapse(Duration duration) async {
    clock.advance(duration);
    await tester.pump(duration);
    await settle();
  }

  AsyncValue<Estimate> get state => container.read(estimateProvider);

  DateTime get minute => container.read(currentMinuteProvider);

  ChosenMoment get moment => container.read(chosenMomentProvider);

  ChosenMomentNotifier get chosen =>
      container.read(chosenMomentProvider.notifier);

  double get remainingMg => switch (state) {
    AsyncData(:final value) => value.rows.single.remainingMg,
    final other => throw StateError('not data: $other'),
  };

  /// What "Try again" does.
  void tryAgain() => container
    ..invalidate(medicinesProvider)
    ..invalidate(allDosesProvider);
}

void main() {
  // A storage failure is an Exception. An Error would hide the silent-retry
  // problem, because Riverpod does not retry it.
  final failure = Exception('disk I/O error');

  void providerTest(
    String name,
    Future<void> Function(_Harness h) body, {
    DateTime? openedAt,
  }) {
    testWidgets(name, (tester) async {
      final h = _Harness(tester, openedAt: openedAt);
      await body(h);
      // Disposing must also cancel the minute timer.
      h.container.dispose();
    });
  }

  group('AC-04: now follows the clock', () {
    providerTest(
      'opened at 09:00:40, the minute becomes 09:01 after 20 s',
      openedAt: DateTime.utc(2026, 3, 14, 9, 0, 40),
      (h) async {
        await h.open();
        expect(h.minute, DateTime.utc(2026, 3, 14, 9));

        await h.elapse(const Duration(seconds: 19));
        expect(h.minute, DateTime.utc(2026, 3, 14, 9));

        await h.elapse(const Duration(seconds: 1));
        expect(h.minute, DateTime.utc(2026, 3, 14, 9, 1));
      },
    );

    providerTest('the amounts follow every minute', (h) async {
      await h.open();
      expect(h.remainingMg, closeTo(50, 0.01)); // 4 hours

      for (var i = 0; i < 240; i++) {
        await h.elapse(const Duration(minutes: 1));
      }

      expect(h.minute, DateTime.utc(2026, 3, 14, 13));
      expect(h.remainingMg, closeTo(25, 0.01)); // 8 hours
    });

    providerTest(
      'a timer that fires slightly early keeps the minute and tries again, '
      'without a busy loop',
      openedAt: DateTime.utc(2026, 3, 14, 9, 0, 40),
      (h) async {
        await h.open();
        h.clock.reads = 0;

        // Half a millisecond before the boundary, by the clock.
        h.clock.instant = DateTime.utc(2026, 3, 14, 9, 0, 59, 999, 500);
        await h.tester.pump(const Duration(seconds: 20));
        await h.settle();
        expect(h.minute, DateTime.utc(2026, 3, 14, 9));
        expect(h.clock.reads, 1);

        h.clock.instant = DateTime.utc(2026, 3, 14, 9, 1);
        await h.tester.pump(const Duration(milliseconds: 1));
        expect(h.minute, DateTime.utc(2026, 3, 14, 9, 1));
      },
    );

    providerTest('resuming after 10 minutes gives the current minute at '
        'once', (h) async {
      await h.open();
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        h.tester.binding.handleAppLifecycleStateChanged(state);
      }
      // Timers do not run in the background: only the clock moves.
      h.clock.advance(const Duration(minutes: 10, seconds: 5));

      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        h.tester.binding.handleAppLifecycleStateChanged(state);
      }

      expect(h.minute, DateTime.utc(2026, 3, 14, 9, 10));
    });

    providerTest('resuming within the same minute still refreshes: the local '
        'time shown may have changed', (h) async {
      await h.open();
      final before = h.states.length;

      h.tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.inactive,
      );
      h.tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      );
      await h.settle();

      expect(h.states.length, greaterThan(before));
    });
  });

  group('AC-07: the Chosen moment', () {
    providerTest('a picked moment stays fixed, even the current minute, until '
        'back to now', (h) async {
      await h.open();
      final picked = h.minute;
      h.chosen.pick(picked);

      await h.elapse(const Duration(hours: 4));
      expect(h.moment, Picked(picked));
      expect(h.remainingMg, closeTo(50, 0.01));

      h.chosen.backToNow();
      expect(h.moment, const Now());
      expect(h.remainingMg, closeTo(25, 0.01));
    });

    providerTest('is Now again once nobody listens any more', (h) async {
      await h.open();
      h.chosen.pick(DateTime.utc(2026, 3, 1));
      await h.close();

      await h.open();

      expect(h.moment, const Now());
    });
  });

  providerTest('AC-05b: whether any Dose is logged ignores the Chosen '
      'moment', (h) async {
    await h.open();
    h.chosen.pick(DateTime.utc(2026, 3, 1));
    expect(h.state.requireValue.anyDoseLogged, isTrue);
    expect(h.state.requireValue.rows.single.dosesCounted, 0);

    await h.doses.delete(doseFixtureId);
    await h.settle();

    expect(h.state.requireValue.anyDoseLogged, isFalse);
  });

  group('AC-06: failed records leave no amounts behind', () {
    void expectFailed(_Harness h) {
      expect(h.state, isA<AsyncError<Estimate>>());
      expect(h.state.error, failure);
      expect(h.state.hasValue, isFalse);
      expect(h.state.isLoading, isFalse);
    }

    for (final source in ['Medicines', 'Doses']) {
      void fail(_Harness h) => source == 'Medicines'
          ? h.medicines.failLists(failure)
          : h.doses.failLists(failure);

      providerTest('only the $source fail, on opening: an error at once', (
        h,
      ) async {
        fail(h);
        await h.open();

        expectFailed(h);
      });

      providerTest('only the $source fail, after data: an error at once, with '
          'no earlier result', (h) async {
        await h.open();
        expect(h.remainingMg, closeTo(50, 0.01));

        fail(h);
        await h.settle();

        expectFailed(h);
      });

      providerTest('only the $source fail: trying again gives loading, then '
          'data for the same Chosen moment', (h) async {
        await h.open();
        h.chosen.pick(DateTime.utc(2026, 3, 14, 13));
        fail(h);
        await h.settle();
        h.medicines.listError = null;
        h.doses.listError = null;
        h.states.clear();

        h.tryAgain();
        await h.settle();

        expect(h.states.first, isA<AsyncLoading<Estimate>>());
        expect(h.states.first.hasValue, isFalse);
        expect(h.states.first.hasError, isFalse);
        expect(h.states.last, isA<AsyncData<Estimate>>());
        expect(h.states.whereType<AsyncError<Estimate>>(), isEmpty);
        expect(h.moment, Picked(DateTime.utc(2026, 3, 14, 13)));
        expect(h.remainingMg, closeTo(25, 0.01));
      });
    }

    providerTest('trying again while it still fails gives the error again', (
      h,
    ) async {
      h.doses.failLists(failure);
      await h.open();

      h.tryAgain();
      await h.settle();

      expectFailed(h);
    });
  });
}
