import 'package:go_router/go_router.dart';

import 'dose_form_screen.dart';
import 'dose_history_screen.dart';

/// The doses feature's routes (paths in `AppPaths`); `lib/app.dart`
/// assembles them. Screens are pushed, so back returns to the caller.
final dosesRoutes = <RouteBase>[
  GoRoute(
    path: '/medicines/:id/doses',
    builder: (_, state) =>
        DoseHistoryScreen(medicineId: state.pathParameters['id']!),
  ),
  GoRoute(
    path: '/doses/new',
    builder: (_, state) =>
        DoseFormScreen(medicineId: state.uri.queryParameters['medicine']),
  ),
  GoRoute(
    path: '/doses/:doseId/edit',
    builder: (_, state) =>
        DoseFormScreen(doseId: state.pathParameters['doseId']),
  ),
];
