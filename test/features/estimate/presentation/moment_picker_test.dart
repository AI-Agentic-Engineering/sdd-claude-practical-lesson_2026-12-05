import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/time/local_minute.dart';
import 'package:medicine_level_tracker/features/estimate/presentation/moment_picker.dart';

import 'estimate_harness.dart';

/// Whether the host follows Kyiv's clock changes of 2026.
bool get _hostIsOnKyivTime {
  Duration offsetAt(DateTime utc) => utc.toLocal().timeZoneOffset;
  const winter = Duration(hours: 2);
  const summer = Duration(hours: 3);
  return offsetAt(DateTime.utc(2026, 3, 29, 0, 59)) == winter &&
      offsetAt(DateTime.utc(2026, 3, 29, 1)) == summer &&
      offsetAt(DateTime.utc(2026, 10, 25, 0, 59)) == summer &&
      offsetAt(DateTime.utc(2026, 10, 25, 1)) == winter;
}

void main() {
  late bool closed;
  DateTime? result;

  /// Opens the picker as if the estimate showed [shown].
  Future<void> openPicker(WidgetTester tester, DateTime shown) async {
    closed = false;
    result = null;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await pickMoment(context, shown);
              closed = true;
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  final shown = localMinuteToUtc(2026, 3, 14, 10, 30);

  testWidgets('AC-07: changing only the date keeps the time', (tester) async {
    await openPicker(tester, shown);
    await typeDate(tester, '03/01/2026');
    await tap(tester, 'OK');

    expect(result, localMinuteToUtc(2026, 3, 1, 10, 30));
    expect(result!.isUtc, isTrue);
  });

  testWidgets('AC-07: the time can be set to the minute', (tester) async {
    await openPicker(tester, shown);
    await typeDate(tester, '03/01/2026');
    await typeTime(tester, 16, 7);

    expect(result, localMinuteToUtc(2026, 3, 1, 16, 7));
  });

  testWidgets('AC-07: OK twice returns the moment shown', (tester) async {
    await openPicker(tester, shown);
    await tap(tester, 'OK');
    expect(closed, isFalse, reason: 'the time picker follows the date picker');
    await tap(tester, 'OK');

    expect(result, shown);
  });

  testWidgets('cancelling the date, or the time after a date, picks nothing', (
    tester,
  ) async {
    await openPicker(tester, shown);
    await tap(tester, 'Cancel');
    expect((closed, result), (true, null));

    await openPicker(tester, shown);
    await typeDate(tester, '03/01/2026');
    await tap(tester, 'Cancel');
    expect((closed, result), (true, null));
  });

  for (final (date, year, month, day) in [
    ('01/01/1900', 1900, 1, 1),
    ('12/31/2100', 2100, 12, 31),
  ]) {
    testWidgets('AC-07: $date can be picked', (tester) async {
      await openPicker(tester, shown);
      await typeDate(tester, date);
      await tap(tester, 'OK');

      expect(result, localMinuteToUtc(year, month, day, 10, 30));
    });
  }

  for (final date in ['12/31/1899', '01/01/2101']) {
    testWidgets('AC-07: $date cannot be picked', (tester) async {
      await openPicker(tester, shown);
      await typeDate(tester, date);

      expect(find.text('Out of range.'), findsOneWidget);
      expect(closed, isFalse);
    });
  }

  for (final (outside, nearest) in [
    ((1899, 12, 31), (1900, 1, 1)),
    ((2101, 1, 1), (2100, 12, 31)),
  ]) {
    testWidgets('a moment shown on $outside opens the picker on $nearest', (
      tester,
    ) async {
      await openPicker(
        tester,
        localMinuteToUtc(outside.$1, outside.$2, outside.$3, 23, 30),
      );
      expect(tester.takeException(), isNull);
      await tap(tester, 'OK');
      await tap(tester, 'OK');

      expect(
        result,
        localMinuteToUtc(nearest.$1, nearest.$2, nearest.$3, 23, 30),
      );
    });
  }

  group('AC-07: a time on a clock-change day in Kyiv', () {
    final skip = !_hostIsOnKyivTime; // Run with TZ=Europe/Kyiv.

    testWidgets('03:30 on 29 March 2026 is skipped: it becomes 04:30', (
      tester,
    ) async {
      await openPicker(tester, shown);
      await typeDate(tester, '03/29/2026');
      await typeTime(tester, 3, 30);

      expect(result, DateTime.utc(2026, 3, 29, 1, 30));
      expect(result!.toLocal().hour, 4);
    }, skip: skip);

    testWidgets('03:30 on 25 October 2026 is repeated: its first '
        'occurrence', (tester) async {
      await openPicker(tester, shown);
      await typeDate(tester, '10/25/2026');
      await typeTime(tester, 3, 30);

      expect(result, DateTime.utc(2026, 10, 25, 0, 30));
    }, skip: skip);
  });
}
