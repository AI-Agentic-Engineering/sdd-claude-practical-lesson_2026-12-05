import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/medicine.dart';
import 'half_life_format.dart';
import 'medicine_providers.dart';
import 'medicines_routes.dart';

/// SCR-01 Medicines list: the app's home (ux-flows Flow US-02).
class MedicinesListScreen extends ConsumerWidget {
  const MedicinesListScreen({super.key});

  /// Opens the form at [location]; a `true` result means it saved.
  static Future<void> _openForm(BuildContext context, String location) async {
    final saved = await context.push<bool>(location);
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Medicine saved')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final medicines = ref.watch(medicinesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Medicines')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add Medicine',
        onPressed: () => _openForm(context, MedicinesRoutes.add),
        child: const Icon(Icons.add),
      ),
      body: switch (medicines) {
        AsyncData(value: final list) when list.isEmpty => _EmptyState(
          onAdd: () => _openForm(context, MedicinesRoutes.add),
        ),
        AsyncData(value: final list) => _MedicineList(
          medicines: list,
          onTap: (m) => _openForm(context, MedicinesRoutes.edit(m.id)),
        ),
        AsyncError() => const Center(
          child: Text("Couldn't load your Medicines."),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'No Medicine registered yet',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add your first Medicine'),
            ),
          ],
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
