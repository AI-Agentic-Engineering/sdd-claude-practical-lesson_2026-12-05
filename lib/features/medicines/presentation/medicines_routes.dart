import 'package:go_router/go_router.dart';

import 'medicine_form_screen.dart';
import 'medicines_list_screen.dart';

/// Paths of the Medicines screens (ADR-0004).
abstract final class MedicinesRoutes {
  static const list = '/';
  static const add = '/medicines/new';
  static String edit(String id) => '/medicines/$id/edit';
}

/// The Medicines feature's routes; `lib/app.dart` assembles them. The form
/// routes sit under the list, so leaving the form always lands on it.
final medicinesRoutes = <RouteBase>[
  GoRoute(
    path: MedicinesRoutes.list,
    builder: (_, _) => const MedicinesListScreen(),
    routes: [
      GoRoute(
        path: 'medicines/new',
        builder: (_, _) => const MedicineFormScreen(),
      ),
      GoRoute(
        path: 'medicines/:id/edit',
        builder: (_, state) =>
            MedicineFormScreen(medicineId: state.pathParameters['id']),
      ),
    ],
  ),
];
