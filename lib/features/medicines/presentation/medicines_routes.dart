import 'package:go_router/go_router.dart';

import 'medicines_list_screen.dart';

/// Paths of the Medicines screens (ADR-0004).
abstract final class MedicinesRoutes {
  static const list = '/';
  static const add = '/medicines/new';
  static String edit(String id) => '/medicines/$id/edit';
}

/// The Medicines feature's routes; `lib/app.dart` assembles them.
final medicinesRoutes = <RouteBase>[
  GoRoute(
    path: MedicinesRoutes.list,
    builder: (_, _) => const MedicinesListScreen(),
  ),
];
