import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/widgets/empty_state_message.dart';

void main() {
  testWidgets('shows the message and one action that runs on tap', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmptyStateMessage(
            message: 'Nothing here yet',
            actionLabel: 'Add one',
            onAction: () => taps++,
          ),
        ),
      ),
    );

    expect(find.text('Nothing here yet'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Add one'));
    expect(taps, 1);
  });

  test('review R9: the three empty states use the shared widget', () {
    for (final path in [
      'lib/features/doses/presentation/dose_history_screen.dart',
      'lib/features/doses/presentation/dose_form_screen.dart',
      'lib/features/medicines/presentation/medicines_list_screen.dart',
    ]) {
      final source = File(path).readAsStringSync();
      expect(source, contains('EmptyStateMessage('), reason: path);
      expect(source, isNot(contains('class _EmptyState')), reason: path);
      expect(source, isNot(contains('class _NoMedicine')), reason: path);
    }
  });
}
