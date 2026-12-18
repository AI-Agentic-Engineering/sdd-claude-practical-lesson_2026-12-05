import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/time/local_date_time_format.dart';
import 'package:medicine_level_tracker/core/time/local_minute.dart';

void main() {
  Future<String> shown(
    WidgetTester tester,
    DateTime utc, {
    bool use24Hour = false,
  }) async {
    late String text;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(alwaysUse24HourFormat: use24Hour),
          child: Builder(
            builder: (context) {
              text = formatLocalDateTime(context, utc);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    return text;
  }

  testWidgets('a UTC instant is shown in local time with the platform '
      'formats', (tester) async {
    expect(
      await shown(tester, localMinuteToUtc(2026, 3, 2, 8, 0)),
      'Mar 2, 2026 · 8:00 AM',
    );
  });

  testWidgets('the 24-hour phone setting is followed', (tester) async {
    expect(
      await shown(tester, localMinuteToUtc(2026, 3, 2, 16, 5), use24Hour: true),
      'Mar 2, 2026 · 16:05',
    );
  });
}
