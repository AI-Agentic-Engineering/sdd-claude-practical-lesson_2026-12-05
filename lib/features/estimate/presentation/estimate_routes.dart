import 'package:go_router/go_router.dart';

import '../../../core/routing/app_paths.dart';
import 'estimate_screen.dart';

/// The estimate feature's routes (paths in [AppPaths]); `lib/app.dart`
/// assembles them. The screen is pushed, so back returns to the caller.
final estimateRoutes = <RouteBase>[
  GoRoute(path: AppPaths.estimate, builder: (_, _) => const EstimateScreen()),
];
