import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_paths.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/local_minute.dart';
import '../../medicines/domain/medicine.dart';
import '../../medicines/presentation/medicine_providers.dart';
import '../domain/dose_failure.dart';
import '../domain/save_dose.dart';
import 'dose_history_screen.dart';
import 'dose_providers.dart';

/// SCR-04 Dose form (ux-flows Flow US-01).
///
/// Log mode starts at the minute the form was opened, with [medicineId]
/// chosen, or the only Medicine when exactly one is registered (AC-02,
/// AC-05). A save pops the saved Dose's Medicine id; back or cancel pops
/// nothing and asks nothing (AC-16).
class DoseFormScreen extends ConsumerStatefulWidget {
  const DoseFormScreen({super.key, this.medicineId});

  /// The Medicine chosen up front (opened from its Dose history).
  final String? medicineId;

  static const medicineFieldKey = Key('dose-form-medicine');
  static const amountFieldKey = Key('dose-form-amount');

  @override
  ConsumerState<DoseFormScreen> createState() => _DoseFormScreenState();
}

class _DoseFormScreenState extends ConsumerState<DoseFormScreen> {
  final _amount = TextEditingController();

  /// The Dose time as a UTC minute; shown and picked in local time.
  late DateTime _takenAt;
  String? _medicineId;
  bool _medicineResolved = false;
  List<DoseFailure> _failures = const [];
  bool _couldNotSave = false;

  @override
  void initState() {
    super.initState();
    _takenAt = truncateToMinute(ref.read(clockProvider).now());
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  /// Chooses the Medicine once the list is known (AC-05).
  void _resolveMedicine(List<Medicine> medicines) {
    if (_medicineResolved) return;
    _medicineResolved = true;
    final wanted = widget.medicineId;
    if (wanted != null) {
      _medicineId = medicines.any((m) => m.id == wanted) ? wanted : null;
    } else if (medicines.length == 1) {
      _medicineId = medicines.single.id;
    }
  }

  /// AC-05: adds a Medicine and, when it was saved, chooses it.
  Future<void> _addMedicine() async {
    final addedId = await context.push<String>(AppPaths.addMedicine);
    if (addedId == null || !mounted) return;
    setState(() {
      _medicineId = addedId;
      _medicineResolved = true;
    });
  }

  Future<void> _pickDate() async {
    final local = utcToLocal(_takenAt);
    final today = utcToLocal(ref.read(clockProvider).now());
    final picked = await showDatePicker(
      context: context,
      initialDate: local.isAfter(today) ? today : local,
      // No earliest limit (AC-02).
      firstDate: DateTime(1900),
      lastDate: today,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _takenAt = localMinuteToUtc(
        picked.year,
        picked.month,
        picked.day,
        local.hour,
        local.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final local = utcToLocal(_takenAt);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(local),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _takenAt = localMinuteToUtc(
        local.year,
        local.month,
        local.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _save() async {
    final result = await ref
        .read(doseFormProvider.notifier)
        .save(
          medicineId: _medicineId,
          amountText: _amount.text,
          takenAt: _takenAt,
        );
    if (!mounted) return;
    switch (result) {
      case DoseSaved(:final dose):
        context.pop(dose.medicineId);
      case DoseRejected(:final failures):
        setState(() {
          _failures = failures;
          _couldNotSave = false;
        });
      case null:
        setState(() {
          _failures = const [];
          _couldNotSave = true;
        });
    }
  }

  String? _messageFor<T extends DoseFailure>() {
    for (final failure in _failures) {
      if (failure is T) return failure.message;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final medicines = ref.watch(medicinesProvider);
    if (medicines case AsyncData(value: final list)) _resolveMedicine(list);
    final saving = ref.watch(doseFormProvider).isLoading;
    const title = Text('Log a Dose');

    if (medicines case AsyncData(value: final list) when list.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: title),
        body: _NoMedicine(onAdd: _addMedicine),
      );
    }

    return Scaffold(
      appBar: AppBar(title: title),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          InputDecorator(
            decoration: InputDecoration(
              labelText: 'Medicine',
              border: const OutlineInputBorder(),
              errorText: _messageFor<NoMedicineChosen>(),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                key: DoseFormScreen.medicineFieldKey,
                value: _medicineId,
                isExpanded: true,
                isDense: true,
                hint: const Text('Choose a Medicine'),
                items: [
                  for (final m in medicines.value ?? const <Medicine>[])
                    DropdownMenuItem(
                      value: m.id,
                      // Plain Text: names are never interpreted as markup.
                      child: Text(m.name.value),
                    ),
                ],
                onChanged: (id) => setState(() => _medicineId = id),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: DoseFormScreen.amountFieldKey,
            controller: _amount,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Amount',
              suffixText: 'mg',
              border: const OutlineInputBorder(),
              errorText: _messageFor<InvalidAmount>(),
            ),
          ),
          const SizedBox(height: 16),
          InputDecorator(
            decoration: InputDecoration(
              labelText: 'Date and time',
              border: const OutlineInputBorder(),
              errorText: _messageFor<FutureTime>(),
            ),
            child: Row(
              children: [
                Expanded(child: Text(formatDoseTime(context, _takenAt))),
                IconButton(
                  tooltip: 'Change date',
                  icon: const Icon(Icons.calendar_today),
                  onPressed: _pickDate,
                ),
                IconButton(
                  tooltip: 'Change time',
                  icon: const Icon(Icons.schedule),
                  onPressed: _pickTime,
                ),
              ],
            ),
          ),
          if (_couldNotSave) ...[
            const SizedBox(height: 16),
            Text(
              "Couldn't save the Dose. Try again.",
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => context.pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: saving ? null : _save,
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// AC-05: with no Medicine registered the form is not shown.
class _NoMedicine extends StatelessWidget {
  const _NoMedicine({required this.onAdd});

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
              'Register a Medicine first to log a Dose.',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add a Medicine'),
            ),
          ],
        ),
      ),
    );
  }
}
