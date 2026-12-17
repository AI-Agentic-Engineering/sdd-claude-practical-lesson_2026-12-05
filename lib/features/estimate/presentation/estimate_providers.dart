import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/clock.dart';
import '../../../core/time/local_minute.dart';
import '../../doses/domain/dose.dart';
import '../../doses/presentation/dose_providers.dart';
import '../../medicines/presentation/medicine_providers.dart';
import '../domain/chosen_moment.dart';
import '../domain/estimate.dart';
import '../domain/remaining_amount.dart';

/// Every Dose of every Medicine, re-emitted on each change (ADR-0001).
///
/// No automatic retry: Riverpod would keep a failed read "loading" for many
/// seconds, and the failure must show at once (AC-06).
final allDosesProvider = StreamProvider.autoDispose<List<Dose>>(
  (ref) => ref.watch(doseRepositoryProvider).watchAll(),
  retry: (_, _) => null,
);

/// The current minute in UTC, re-read at every minute boundary and when the
/// app resumes, because timers may not run in the background (AC-04).
class CurrentMinuteNotifier extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    ref.watch(clockProvider);
    final lifecycle = AppLifecycleListener(onResume: _refresh);
    ref.onDispose(() {
      _timer?.cancel();
      lifecycle.dispose();
    });
    return _readAndSchedule();
  }

  void _refresh() => state = _readAndSchedule();

  /// Reads the clock once and schedules the next read at the boundary.
  DateTime _readAndSchedule() {
    final now = ref.read(clockProvider).now();
    final minute = truncateToMinute(now);
    final left = minute.add(const Duration(minutes: 1)).difference(now);
    _timer?.cancel();
    _timer = Timer(
      // Rounded up to a whole millisecond, the timer's resolution: a zero
      // delay just before the boundary would fire again and again.
      Duration(
        milliseconds:
            (left.inMicroseconds / Duration.microsecondsPerMillisecond).ceil(),
      ),
      _refresh,
    );
    return minute;
  }

  /// Also an unchanged minute refreshes the screen: on resume the phone's
  /// time zone, and so the local time shown, may have changed (AC-07).
  @override
  bool updateShouldNotify(DateTime previous, DateTime next) => true;
}

final currentMinuteProvider =
    NotifierProvider.autoDispose<CurrentMinuteNotifier, DateTime>(
      CurrentMinuteNotifier.new,
    );

/// The Chosen moment: now, or the one picked. It lives as long as the
/// estimate is open, so the next opening starts at now (AC-10).
class ChosenMomentNotifier extends Notifier<ChosenMoment> {
  @override
  ChosenMoment build() => const Now();

  /// Fixes the moment at [utc], even if that is the current minute (AC-07).
  void pick(DateTime utc) => state = Picked(utc);

  void backToNow() => state = const Now();
}

final chosenMomentProvider =
    NotifierProvider.autoDispose<ChosenMomentNotifier, ChosenMoment>(
      ChosenMomentNotifier.new,
    );

/// The estimate for the Chosen moment from the current records.
///
/// Built fresh each time, never from a previous value: a failure of either
/// source carries no earlier amounts (AC-06). To try again, invalidate
/// [medicinesProvider] and [allDosesProvider].
final estimateProvider = Provider.autoDispose<AsyncValue<Estimate>>((ref) {
  // Watched before any early return, so the Chosen moment is kept while the
  // records are loading or have failed.
  final moment = ref
      .watch(chosenMomentProvider)
      .resolve(ref.watch(currentMinuteProvider));
  final medicines = ref.watch(medicinesProvider);
  final doses = ref.watch(allDosesProvider);

  for (final source in [medicines, doses]) {
    if (source case AsyncError(
      isLoading: false,
      :final error,
      :final stackTrace,
    )) {
      return AsyncError(error, stackTrace);
    }
  }
  return switch ((medicines, doses)) {
    (
      AsyncData(isLoading: false, value: final medicines),
      AsyncData(isLoading: false, value: final doses),
    ) =>
      AsyncData(
        calculateEstimate(medicines: medicines, doses: doses, moment: moment),
      ),
    _ => const AsyncLoading(),
  };
});
