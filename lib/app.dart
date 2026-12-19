import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/doses/presentation/doses_routes.dart';
import 'features/estimate/presentation/estimate_routes.dart';
import 'features/medicines/presentation/medicines_routes.dart';
import 'l10n/l10n.dart';

/// The app's one router: every feature's routes (ADR-0004). Tests override
/// it to start at another location.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [...medicinesRoutes, ...dosesRoutes, ...estimateRoutes],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Root widget: the single Material 3 theme, the router, and the text in the
/// phone's language — English or Ukrainian, else English (docs/adr/0004).
class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
