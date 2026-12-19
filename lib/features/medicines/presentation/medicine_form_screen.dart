import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/l10n.dart';
import '../domain/half_life.dart';
import '../domain/medicine.dart';
import '../domain/medicine_failure.dart';
import '../domain/save_medicine.dart';
import 'medicine_providers.dart';
import 'medicine_failure_text.dart';
import 'medicines_routes.dart';

/// SCR-02 Medicine form: add mode, or edit mode for [medicineId]
/// (ux-flows Flows US-01 and US-03).
///
/// A save pops the saved Medicine's id (dose-log ADR-0003: the Dose form
/// chooses a Medicine added from it); cancel or back pops without a result and discards
/// what was typed, without asking (AC-10). A rejected save stays on the form
/// with every explanation and the input kept.
class MedicineFormScreen extends ConsumerStatefulWidget {
  const MedicineFormScreen({super.key, this.medicineId});

  final String? medicineId;

  static const nameFieldKey = Key('medicine-form-name');
  static const amountFieldKey = Key('medicine-form-amount');

  @override
  ConsumerState<MedicineFormScreen> createState() => _MedicineFormScreenState();
}

class _MedicineFormScreenState extends ConsumerState<MedicineFormScreen> {
  final _name = TextEditingController();
  final _amount = TextEditingController();
  HalfLifeUnit _unit = HalfLifeUnit.hours;
  bool _prefilled = false;
  List<MedicineFailure> _failures = const [];
  bool _couldNotSave = false;

  bool get _isEdit => widget.medicineId != null;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _prefill(Medicine medicine) {
    _name.text = medicine.name.value;
    _amount.text = context.l10n.decimal(medicine.halfLife.amount);
    _unit = medicine.halfLife.unit;
    _prefilled = true;
  }

  Future<void> _save() async {
    final result = await ref
        .read(medicineFormProvider.notifier)
        .save(
          id: widget.medicineId,
          nameText: _name.text,
          amountText: _amount.text,
          unit: _unit,
        );
    if (!mounted) return;
    switch (result) {
      case Saved(:final medicine):
        context.pop(medicine.id);
      case Rejected(:final failures):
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

  String? _messageFor(bool Function(MedicineFailure) matches) {
    for (final failure in _failures) {
      if (matches(failure)) return medicineFailureText(context.l10n, failure);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = Text(_isEdit ? l10n.editMedicine : l10n.addMedicine);
    if (_isEdit && !_prefilled) {
      final loaded = ref.watch(medicineByIdProvider(widget.medicineId!));
      switch (loaded) {
        case AsyncData(value: final Medicine medicine):
          _prefill(medicine);
        case AsyncData():
          // The Medicine no longer exists: back to the list (ADR-0004).
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) context.go(MedicinesRoutes.list);
          });
          return Scaffold(appBar: AppBar(title: title));
        case AsyncError():
          return Scaffold(
            appBar: AppBar(title: title),
            body: Center(child: Text(l10n.couldNotLoadMedicine)),
          );
        default:
          return Scaffold(
            appBar: AppBar(title: title),
            body: const Center(child: CircularProgressIndicator()),
          );
      }
    }

    final saving = ref.watch(medicineFormProvider).isLoading;
    return Scaffold(
      appBar: AppBar(title: title),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            key: MedicineFormScreen.nameFieldKey,
            controller: _name,
            autofocus: !_isEdit,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.nameLabel,
              border: const OutlineInputBorder(),
              errorText: _messageFor(
                (f) => f is InvalidName || f is DuplicateName,
              ),
              errorMaxLines: 3,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: MedicineFormScreen.amountFieldKey,
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.halfLifeLabel,
              border: const OutlineInputBorder(),
              errorText: _messageFor((f) => f is InvalidHalfLife),
              errorMaxLines: 3,
            ),
          ),
          const SizedBox(height: 12),
          SegmentedButton<HalfLifeUnit>(
            segments: [
              ButtonSegment(value: HalfLifeUnit.hours, label: Text(l10n.hours)),
              ButtonSegment(value: HalfLifeUnit.days, label: Text(l10n.days)),
            ],
            selected: {_unit},
            onSelectionChanged: (selection) =>
                setState(() => _unit = selection.single),
          ),
          if (_couldNotSave) ...[
            const SizedBox(height: 16),
            Text(
              l10n.couldNotSaveMedicine,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => context.pop(),
                child: Text(l10n.cancel),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: saving ? null : _save,
                child: Text(l10n.save),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
