import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/backup_exclusion.dart';
import '../../../core/routing/app_paths.dart';
import '../../../core/widgets/empty_state_message.dart';
import '../../../core/widgets/load_failure_message.dart';
import '../domain/medicine.dart';
import 'half_life_format.dart';
import 'medicine_providers.dart';
import 'medicines_routes.dart';

/// SCR-01 Medicines list: the app's home (ux-flows Flow US-02).
class MedicinesListScreen extends ConsumerWidget {
  const MedicinesListScreen({super.key});

  /// Opens the form at [location]; a result (the saved id) means it saved.
  static Future<void> _openForm(BuildContext context, String location) async {
    final savedId = await context.push<String>(location);
    if (savedId != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Medicine saved')));
    }
  }

  /// Opens the Dose form by path (no `doses` import, dose-log ADR-0003). A
  /// save pops the saved Dose's Medicine id: show that Medicine's Dose
  /// history with a saved confirmation.
  static Future<void> _logDose(BuildContext context) async {
    final savedFor = await context.push<String>(AppPaths.logDose());
    if (savedFor == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Dose saved')));
    await context.push(AppPaths.doseHistory(savedFor));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final medicines = ref.watch(medicinesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicines'),
        actions: [
          // Only once a Medicine is known to exist (estimate-view AC-05).
          if (medicines case AsyncData(value: [_, ...]))
            IconButton(
              tooltip: 'Remaining amounts',
              icon: const Icon(Icons.hourglass_bottom),
              onPressed: () => context.push(AppPaths.estimate),
            ),
          IconButton(
            tooltip: 'Log a Dose',
            icon: const Icon(Icons.medication),
            onPressed: () => _logDose(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add Medicine',
        onPressed: () => _openForm(context, MedicinesRoutes.add),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          if (ref.watch(backupExclusionProvider) == BackupExclusion.failed)
            const _BackupWarning(),
          Expanded(child: _body(context, ref, medicines)),
        ],
      ),
    );
  }

  Widget _body(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Medicine>> medicines,
  ) {
    return switch (medicines) {
      AsyncData(value: final list) when list.isEmpty => EmptyStateMessage(
        message: 'No Medicine registered yet',
        actionLabel: 'Add your first Medicine',
        onAction: () => _openForm(context, MedicinesRoutes.add),
      ),
      AsyncData(value: final list) => _MedicineList(
        medicines: list,
        // dose-log ADR-0003: a Medicine opens its Dose history, by path.
        onTap: (m) => context.push(AppPaths.doseHistory(m.id)),
      ),
      // The only way back: medicinesProvider does not retry by itself. While
      // it reads again it is still an AsyncError, but loading.
      AsyncError(isLoading: false) => LoadFailureMessage(
        message: "Couldn't load your Medicines.",
        onTryAgain: () => ref.invalidate(medicinesProvider),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

/// Shown for the rest of the launch when iOS could not exclude the database
/// from backups (ADR-0003, failure policy; review R-1).
class _BackupWarning extends StatelessWidget {
  const _BackupWarning();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.errorContainer,
      child: ListTile(
        leading: Icon(Icons.cloud_off, color: colors.onErrorContainer),
        title: Text(
          'Your Medicines may be included in iCloud backups.',
          style: TextStyle(color: colors.onErrorContainer),
        ),
      ),
    );
  }
}

class _MedicineList extends StatelessWidget {
  const _MedicineList({required this.medicines, required this.onTap});

  final List<Medicine> medicines;
  final ValueChanged<Medicine> onTap;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      // Leave room so the add button never covers the last Medicine.
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: medicines.length,
      itemBuilder: (context, index) {
        final medicine = medicines[index];
        return ListTile(
          key: ValueKey(medicine.id),
          // Plain Text: names are never interpreted as markup (spec §6.1).
          title: Text(medicine.name.value),
          subtitle: Text(formatHalfLife(medicine.halfLife)),
          onTap: () => onTap(medicine),
        );
      },
    );
  }
}
