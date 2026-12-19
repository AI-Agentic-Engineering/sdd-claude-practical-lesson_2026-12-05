import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_paths.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/local_date_time_format.dart';
import '../../../core/time/local_minute.dart';
import '../../../core/widgets/empty_state_message.dart';
import '../../../l10n/l10n.dart';
import '../../medicines/domain/medicine.dart';
import '../../medicines/presentation/medicine_providers.dart';
import '../domain/dose.dart';
import '../domain/dose_failure.dart';
import '../domain/save_dose.dart';
import 'dose_failure_text.dart';
import 'dose_format.dart';
import 'dose_providers.dart';

/// What correct mode pops with.
enum DoseFormResult { saved, deleted }

/// SCR-04 Dose form: log mode, or correct mode for [doseId] (ux-flows Flows
/// US-01 and US-03).
///
/// Log mode starts at the minute the form was opened, with [medicineId]
/// chosen, or the only Medicine when exactly one is registered (AC-02,
/// AC-05); a save pops the saved Dose's Medicine id. Correct mode starts
/// filled with the Dose, shows its Medicine read-only and holds Delete Dose;
/// it pops a [DoseFormResult]. Back or cancel pops nothing and asks nothing
/// (AC-16).
class DoseFormScreen extends ConsumerStatefulWidget {
  const DoseFormScreen({super.key, this.medicineId, this.doseId});

  /// The Medicine chosen up front (opened from its Dose history).
  final String? medicineId;

  /// The Dose being corrected; `null` in log mode.
  final String? doseId;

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

  /// The Dose as stored, in correct mode.
  Dose? _stored;

  bool get _prefilled => _stored != null;
  List<DoseFailure> _failures = const [];
  bool _couldNotSave = false;
  bool _couldNotDelete = false;

  bool get _isCorrect => widget.doseId != null;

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

  void _prefill(Dose dose) {
    _amount.text = context.l10n.decimal(dose.amount.mg);
    _takenAt = dose.takenAt;
    _medicineId = dose.medicineId;
    _medicineResolved = true;
    _stored = dose;
  }

  /// Clears the failure messages of an earlier save or delete.
  void _clearFailures() => setState(() {
    _failures = const [];
    _couldNotSave = false;
    _couldNotDelete = false;
  });

  /// SCR-05: asks first; a confirmed delete returns to the history (AC-11).
  Future<void> _delete() async {
    _clearFailures();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.deleteDoseTitle),
        content: Text(
          '${formatDoseAmount(context.l10n, _stored!.amount)}, '
          '${formatLocalDateTime(context, _stored!.takenAt)}',
        ),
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
    if (confirmed != true || !mounted) return;
    final deleted = await ref
        .read(doseFormProvider.notifier)
        .delete(widget.doseId!);
    if (!mounted) return;
    if (deleted) {
      context.pop(DoseFormResult.deleted);
    } else {
      setState(() => _couldNotDelete = true);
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
    _clearFailures();
    final result = await ref
        .read(doseFormProvider.notifier)
        .save(
          id: widget.doseId,
          medicineId: _medicineId,
          amountText: _amount.text,
          takenAt: _takenAt,
        );
    if (!mounted) return;
    switch (result) {
      case DoseSaved(:final dose):
        if (_isCorrect) {
          context.pop(DoseFormResult.saved);
        } else {
          context.pop(dose.medicineId);
        }
      case DoseRejected(:final failures):
        setState(() => _failures = failures);
      case null:
        setState(() => _couldNotSave = true);
    }
  }

  String? _messageFor<T extends DoseFailure>() {
    for (final failure in _failures) {
      if (failure is T) return doseFailureText(context.l10n, failure);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final medicines = ref.watch(medicinesProvider);
    if (medicines case AsyncData(value: final list)) _resolveMedicine(list);
    final saving = ref.watch(doseFormProvider).isLoading;
    final l10n = context.l10n;
    final title = Text(_isCorrect ? l10n.correctDose : l10n.logDose);
    if (_isCorrect && !_prefilled) {
      switch (ref.watch(doseByIdProvider(widget.doseId!))) {
        case AsyncData(value: final Dose dose):
          _prefill(dose);
        case AsyncData():
          // The Dose no longer exists: back to the history.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) context.pop();
          });
          return Scaffold(appBar: AppBar(title: title));
        case AsyncError():
          return Scaffold(
            appBar: AppBar(title: title),
            body: Center(child: Text(l10n.couldNotLoadDose)),
          );
        default:
          return Scaffold(
            appBar: AppBar(title: title),
            body: const Center(child: CircularProgressIndicator()),
          );
      }
    }

    if (medicines case AsyncData(value: final list) when list.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: title),
        body: EmptyStateMessage(
          message: l10n.registerMedicineFirst,
          actionLabel: l10n.addAMedicine,
          onAction: _addMedicine,
        ),
      );
    }

    if (!_isCorrect && medicines is AsyncError) {
      // Like SCR-01: never an empty picker that blames the Medicine taker.
      // Correct mode needs no picker, so a Dose can still be corrected.
      return Scaffold(
        appBar: AppBar(title: title),
        body: Center(child: Text(l10n.couldNotLoadMedicines)),
      );
    }

    final list = medicines.value ?? const <Medicine>[];
    return Scaffold(
      appBar: AppBar(
        title: title,
        actions: [
          if (_isCorrect)
            IconButton(
              tooltip: l10n.deleteDoseTooltip,
              icon: const Icon(Icons.delete_outline),
              onPressed: saving ? null : _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_isCorrect)
            // The Medicine of a Dose cannot be changed (spec §3).
            InputDecorator(
              key: DoseFormScreen.medicineFieldKey,
              decoration: InputDecoration(
                labelText: l10n.medicineLabel,
                border: const OutlineInputBorder(),
              ),
              child: Text(
                list
                        .where((m) => m.id == _medicineId)
                        .firstOrNull
                        ?.name
                        .value ??
                    // Still loading: blank until the name arrives. Failed,
                    // or no such Medicine: never leave the field blank.
                    (medicines.hasValue || medicines.hasError
                        ? l10n.medicineUnavailable
                        : ''),
              ),
            )
          else
            InputDecorator(
              decoration: InputDecoration(
                labelText: l10n.medicineLabel,
                border: const OutlineInputBorder(),
                errorText: _messageFor<NoMedicineChosen>(),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  key: DoseFormScreen.medicineFieldKey,
                  value: _medicineId,
                  isExpanded: true,
                  isDense: true,
                  hint: Text(l10n.chooseMedicineHint),
                  items: [
                    for (final m in list)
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
            autofocus: !_isCorrect,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.amountLabel,
              suffixText: l10n.unitMg,
              border: const OutlineInputBorder(),
              errorText: _messageFor<InvalidAmount>(),
            ),
          ),
          const SizedBox(height: 16),
          InputDecorator(
            decoration: InputDecoration(
              labelText: l10n.dateTimeLabel,
              border: const OutlineInputBorder(),
              errorText: _messageFor<FutureTime>(),
            ),
            child: Row(
              children: [
                Expanded(child: Text(formatLocalDateTime(context, _takenAt))),
                IconButton(
                  tooltip: l10n.changeDate,
                  icon: const Icon(Icons.calendar_today),
                  onPressed: _pickDate,
                ),
                IconButton(
                  tooltip: l10n.changeTime,
                  icon: const Icon(Icons.schedule),
                  onPressed: _pickTime,
                ),
              ],
            ),
          ),
          if (_couldNotDelete) ...[
            const SizedBox(height: 16),
            Text(
              l10n.couldNotDeleteDose,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (_couldNotSave) ...[
            const SizedBox(height: 16),
            Text(
              l10n.couldNotSaveDose,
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
