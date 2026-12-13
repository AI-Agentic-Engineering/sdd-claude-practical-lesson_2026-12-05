import 'package:go_router/go_router.dart';

import '../../../core/routing/app_paths.dart';
import 'medicine_form_screen.dart';
import 'medicines_list_screen.dart';

/// Paths of the Medicines screens (ADR-0004), kept in [AppPaths].
abstract final class MedicinesRoutes {
  static const list = AppPaths.list;
  static const add = AppPaths.addMedicine;
  static String edit(String id) => AppPaths.editMedicine(id);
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
