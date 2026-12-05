import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/app.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicine_providers.dart';
import 'package:medicine_level_tracker/features/medicines/presentation/medicines_list_screen.dart';

import 'features/medicines/fake_medicine_repository.dart';

void main() {
  testWidgets('app boots inside a ProviderScope with the router and shows '
      'the Medicines list as home', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          medicineRepositoryProvider.overrideWithValue(
            FakeMedicineRepository(),
          ),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MedicinesListScreen), findsOneWidget);
    expect(find.text('Medicines'), findsOneWidget);
  });
}
