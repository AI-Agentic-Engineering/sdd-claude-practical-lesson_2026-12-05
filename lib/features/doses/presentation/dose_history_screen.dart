import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_paths.dart';
import '../../../core/time/local_date_time_format.dart';
import '../../../core/widgets/empty_state_message.dart';
import '../../../l10n/l10n.dart';
import '../../medicines/domain/medicine.dart';
import '../../medicines/presentation/medicine_providers.dart';
import '../domain/dose.dart';
import 'dose_form_screen.dart';
import 'dose_format.dart';
import 'dose_providers.dart';

/// SCR-03 Dose history: one Medicine's Doses, newest first (ux-flows
/// Flow US-02).
class DoseHistoryScreen extends ConsumerWidget {
  const DoseHistoryScreen({super.key, required this.medicineId});

  final String medicineId;

  /// Opens the Medicine form; a result (the saved id) means it saved.
  Future<void> _editMedicine(BuildContext context) async {
    final savedId = await context.push<String>(
      AppPaths.editMedicine(medicineId),
    );
    if (savedId != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.medicineSaved)));
    }
  }

  /// Opens the Dose form with this Medicine chosen. A save pops the saved
  /// Dose's Medicine id: show its history with a saved confirmation.
  Future<void> _logDose(BuildContext context) async {
    final savedFor = await context.push<String>(
      AppPaths.logDose(medicineId: medicineId),
    );
    if (savedFor == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (savedFor != medicineId) {
      context.pushReplacement(AppPaths.doseHistory(savedFor));
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.doseSaved)));
  }

  /// Opens a Dose in correct mode and confirms what happened to it.
  static Future<void> _correctDose(BuildContext context, Dose dose) async {
    final result = await context.push<DoseFormResult>(
      AppPaths.correctDose(dose.id),
    );
    if (result == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(switch (result) {
            DoseFormResult.saved => context.l10n.doseSaved,
            DoseFormResult.deleted => context.l10n.doseDeleted,
          }),
        ),
      );
  }

  /// SCR-06: warns how many Doses go with the Medicine, and deletes both
  /// only after a confirmation, also with no Doses (AC-12, dose-log
  /// ADR-0002). A confirmed delete returns to the Medicines list; a failure
  /// says so and stays here.
  Future<void> _deleteMedicine(
    BuildContext context,
    WidgetRef ref,
    String name,
  ) async {
    final notifier = ref.read(deleteMedicineProvider.notifier);
    final count = await notifier.countDoses(medicineId);
    if (!context.mounted) return;
    if (count == null) return _couldNotDelete(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.deleteMedicineTitle(name)),
        content: Text(context.l10n.deleteMedicineDoses(count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final deleted = await notifier.delete(medicineId);
    if (!context.mounted) return;
    if (deleted) {
      context.go(AppPaths.list);
    } else {
      _couldNotDelete(context);
    }
  }

  static void _couldNotDelete(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(context.l10n.couldNotDeleteMedicine)),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Also keeps the Delete Medicine notifier alive across its dialog.
    final deleting = ref.watch(deleteMedicineProvider).isLoading;
    final medicines = ref.watch(medicinesProvider);
    final Medicine? medicine = switch (medicines) {
      AsyncData(value: final list) =>
        list.where((m) => m.id == medicineId).firstOrNull,
      _ => null,
    };
    if (medicines case AsyncData() when medicine == null) {
      // The Medicine no longer exists: back to the list.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(AppPaths.list);
      });
      return const Scaffold();
    }

    final name = medicine?.name.value ?? '';
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        // Plain Text: names are never interpreted as markup.
        title: Text(name),
        actions: [
          IconButton(
            tooltip: l10n.editMedicine,
            icon: const Icon(Icons.edit),
            onPressed: () => _editMedicine(context),
          ),
          IconButton(
            tooltip: l10n.deleteMedicineTooltip,
            icon: const Icon(Icons.delete_outline),
            // Disabled while a count or delete runs: one warning at a time.
            onPressed: medicine == null || deleting
                ? null
                : () => _deleteMedicine(context, ref, name),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.logDose,
        onPressed: () => _logDose(context),
        child: const Icon(Icons.add),
      ),
      body: switch (ref.watch(doseHistoryProvider(medicineId))) {
        AsyncData(value: final doses) when doses.isEmpty => EmptyStateMessage(
          message: l10n.noDoseYetFor(name),
          actionLabel: l10n.logFirstDose,
          onAction: () => _logDose(context),
        ),
        AsyncData(value: final doses) => _DoseList(
          doses: doses,
          onTap: (dose) => _correctDose(context, dose),
        ),
        AsyncError() => Center(child: Text(l10n.couldNotLoadDoses)),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _DoseList extends StatelessWidget {
  const _DoseList({required this.doses, required this.onTap});

  final List<Dose> doses;
  final ValueChanged<Dose> onTap;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      // Leave room so the log button never covers the last Dose.
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: doses.length,
      itemBuilder: (context, index) {
        final dose = doses[index];
        return ListTile(
          key: ValueKey(dose.id),
          title: Text(formatDoseAmount(context.l10n, dose.amount)),
          subtitle: Text(formatLocalDateTime(context, dose.takenAt)),
          onTap: () => onTap(dose),
        );
      },
    );
  }
}
