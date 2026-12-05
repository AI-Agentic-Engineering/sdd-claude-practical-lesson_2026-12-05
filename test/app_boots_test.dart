import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/app.dart';

void main() {
  testWidgets('app boots inside a ProviderScope and shows the home screen', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: App()));

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text(App.title), findsOneWidget);
  });
}
