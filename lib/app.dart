import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/doses/presentation/doses_routes.dart';
import 'features/estimate/presentation/estimate_routes.dart';
import 'features/medicines/presentation/medicines_routes.dart';

/// The app's one router: every feature's routes (ADR-0004). Tests override
/// it to start at another location.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [...medicinesRoutes, ...dosesRoutes, ...estimateRoutes],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Root widget: the single Material 3 theme and the router.
class App extends ConsumerWidget {
  const App({super.key});

  static const title = 'Medicine level tracker';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: title,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
