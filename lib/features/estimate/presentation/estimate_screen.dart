import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_paths.dart';
import '../../../core/time/local_date_time_format.dart';
import '../../../core/widgets/empty_state_message.dart';
import '../../../core/widgets/load_failure_message.dart';
import '../../../l10n/l10n.dart';
import '../../medicines/domain/medicine.dart';
import '../../medicines/presentation/half_life_format.dart';
import '../../medicines/presentation/medicine_providers.dart';
import '../domain/chosen_moment.dart';
import '../domain/estimate.dart';
import 'approximation_notice.dart';
import 'estimate_providers.dart';
import 'moment_picker.dart';
import 'remaining_amount_format.dart';

/// SCR-07 Estimate view: the Remaining amount of every Medicine at the
/// Chosen moment (ux-flows Flow US-01).
class EstimateScreen extends ConsumerStatefulWidget {
  const EstimateScreen({super.key});

  @override
  ConsumerState<EstimateScreen> createState() => _EstimateScreenState();
}

class _EstimateScreenState extends ConsumerState<EstimateScreen> {
  @override
  void initState() {
    super.initState();
    // Not unused: Riverpod pauses what `ref.watch` listens to while another
    // screen covers this one, so the first frame back would show the old
    // amounts. This subscription is not paused and keeps them current
    // (spec §6, Freshness). It closes with the screen.
    ref.listenManual(estimateProvider, (_, _) {});
  }

  /// Opens SCR-08 on the moment shown. It uses this screen's context, not the
  /// header's: the header is rebuilt when the phone is turned.
  Future<void> _pickMoment() async {
    final shown = ref
        .read(chosenMomentProvider)
        .resolve(ref.read(currentMinuteProvider));
    final picked = await pickMoment(context, shown);
    if (picked == null || !mounted) return;
    ref.read(chosenMomentProvider.notifier).pick(picked);
  }

  void _confirm(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  /// Opens the Medicine form; a result (the saved id) means it saved.
  Future<void> _addMedicine() async {
    final savedId = await context.push<String>(AppPaths.addMedicine);
    if (savedId != null && mounted) _confirm(context.l10n.medicineSaved);
  }

  /// Opens the Dose form. A save pops the saved Dose's Medicine id: show that
  /// Medicine's Dose history with a saved confirmation, as SCR-01 does.
  Future<void> _logDose() async {
    final savedFor = await context.push<String>(AppPaths.logDose());
    if (savedFor == null || !mounted) return;
    _confirm(context.l10n.doseSaved);
    await context.push(AppPaths.doseHistory(savedFor));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Error first, and never `.value`: a failure shows no amounts (AC-06).
    return switch (ref.watch(estimateProvider)) {
      AsyncError() => _scaffold(
        LoadFailureMessage(
          message: l10n.couldNotLoadRecords,
          onTryAgain: () => ref
            ..invalidate(medicinesProvider)
            ..invalidate(allDosesProvider),
        ),
      ),
      AsyncData(value: Estimate(rows: [])) => _scaffold(
        EmptyStateMessage(
          message: l10n.nothingToEstimate,
          actionLabel: l10n.addAMedicine,
          onAction: _addMedicine,
        ),
      ),
      AsyncData(value: final estimate) => _scaffold(
        _Amounts(
          rows: estimate.rows,
          onPick: _pickMoment,
          // Depends only on whether any Dose exists, not on the Chosen
          // moment (AC-05b).
          prompt: estimate.anyDoseLogged
              ? null
              : EmptyStateMessage(
                  message: l10n.noDoseYet,
                  actionLabel: l10n.logFirstDose,
                  onAction: _logDose,
                ),
        ),
        // Outside the scrolling body, so it is always in view (AC-15).
        notice: const ApproximationNotice(),
      ),
      _ => _scaffold(const Center(child: CircularProgressIndicator())),
    };
  }

  Widget _scaffold(Widget body, {Widget? notice}) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.remainingAmountsTitle)),
    body: body,
    bottomNavigationBar: notice,
  );
}

/// The moment and the rows: one column, or two panes from [_wideFrom].
class _Amounts extends StatelessWidget {
  const _Amounts({required this.rows, required this.onPick, this.prompt});

  static const _wideFrom = 600.0;
  static const _leftPaneWidth = 280.0;

  /// A shorter body has no room for a header that stays above the rows.
  static const _fixedHeaderFrom = 320.0;

  final List<EstimateRow> rows;
  final VoidCallback onPick;

  /// The no-Dose prompt, when no Dose is logged.
  final Widget? prompt;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth >= _wideFrom
            ? _twoPanes()
            : _oneColumn(
                fixedHeader:
                    constraints.maxHeight >= _fixedHeaderFrom &&
                    !_isTextEnlarged(context),
              ),
      ),
    );
  }

  /// The header stays above the rows. Without room for that, it scrolls away
  /// with them, so that neither is squeezed out of view (review R-1).
  Widget _oneColumn({required bool fixedHeader}) {
    final header = _MomentHeader(onPick: onPick);
    const divider = Divider(height: 1);
    if (!fixedHeader) {
      return _Rows(rows: rows, before: [header, divider, ?prompt]);
    }
    return Column(
      children: [
        header,
        divider,
        Expanded(
          child: _Rows(rows: rows, before: [?prompt]),
        ),
      ],
    );
  }

  Widget _twoPanes() => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        width: _leftPaneWidth,
        child: SingleChildScrollView(
          child: Column(
            children: [
              _MomentHeader(onPick: onPick, narrow: true),
              ?prompt,
            ],
          ),
        ),
      ),
      const VerticalDivider(width: 1),
      Expanded(child: _Rows(rows: rows)),
    ],
  );
}

bool _isTextEnlarged(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > 1;

/// The Chosen moment, above the amounts, and for a future one the statement
/// that no future Doses are assumed (AC-07, AC-09).
class _MomentHeader extends ConsumerWidget {
  const _MomentHeader({required this.onPick, this.narrow = false});

  final VoidCallback onPick;

  /// Too narrow for "Back to now" beside the moment: it goes below.
  final bool narrow;

  /// What a [ListTile] with a leading icon and a trailing [TextButton] takes
  /// besides the two texts: Material 3's start padding (16), icon (24), gap
  /// (16), gap before the trailing widget (16), end padding (24) and the
  /// button's own padding (2 × 12).
  static const _tileChrome = 16 + 24 + 16 + 16 + 24 + 2 * 12;

  /// Whether [moment] and the [button] label fit on one line of a [ListTile]
  /// [width] wide, at the current text size.
  static bool _fitBeside(
    BuildContext context,
    double width,
    String moment,
    String button,
  ) {
    final textTheme = Theme.of(context).textTheme;
    double widthOf(String text, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final result = painter.width;
      painter.dispose();
      return result;
    }

    return widthOf(moment, textTheme.bodyLarge) +
            widthOf(button, textTheme.labelLarge) +
            _tileChrome <=
        width;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => LayoutBuilder(
    builder: (context, constraints) =>
        _build(context, ref, constraints.maxWidth),
  );

  Widget _build(BuildContext context, WidgetRef ref, double width) {
    final currentMinute = ref.watch(currentMinuteProvider);
    final moment = ref.watch(chosenMomentProvider);
    final shown = moment.resolve(currentMinute);
    final shownLabel = formatLocalDateTime(context, shown);
    final shownText = Text(shownLabel);
    final backToNowLabel = context.l10n.backToNow;
    final backToNow = TextButton(
      onPressed: ref.read(chosenMomentProvider.notifier).backToNow,
      child: Text(backToNowLabel),
    );
    // Below the moment when the two would not fit on one line: a long label
    // (Ukrainian) or a large text size would squeeze the moment into a
    // broken wrap (docs/adr/0004). Much enlarged, always below.
    final stacked =
        narrow ||
        MediaQuery.textScalerOf(context).scale(1) > 1.5 ||
        !_fitBeside(context, width, shownLabel, backToNowLabel);
    final enlarged = _isTextEnlarged(context);
    final isFuture = shown.isAfter(currentMinute);
    final statement = Text(context.l10n.noFutureDoses);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // First when enlarged: below the moment it could start out of view.
        if (isFuture && enlarged)
          SizedBox(
            width: double.infinity,
            child: EnlargedText(child: statement),
          ),
        switch (moment) {
          Now() => ListTile(
            leading: const Icon(Icons.edit_calendar),
            title: Text(context.l10n.now),
            subtitle: shownText,
            onTap: onPick,
          ),
          Picked() => ListTile(
            leading: const Icon(Icons.edit_calendar),
            title: shownText,
            subtitle: Text(context.l10n.pickedMoment),
            trailing: stacked ? null : backToNow,
            onTap: onPick,
          ),
        },
        if (moment is Picked && stacked) backToNow,
        if (isFuture && !enlarged)
          ListTile(leading: const Icon(Icons.update), title: statement),
      ],
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows({required this.rows, this.before = const []});

  final List<EstimateRow> rows;

  /// Shown above the rows and scroll with them.
  final List<Widget> before;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: before.length + rows.length,
      itemBuilder: (context, index) => index < before.length
          ? before[index]
          : _Row(row: rows[index - before.length]),
    );
  }
}

/// One Medicine: its name, its Remaining amount and what that is based on. A
/// tap opens its Dose history, by path (AC-10).
class _Row extends StatelessWidget {
  _Row({required this.row}) : super(key: ValueKey(row.medicine.id));

  final EstimateRow row;

  @override
  Widget build(BuildContext context) {
    final Medicine medicine = row.medicine;
    final l10n = context.l10n;
    return ListTile(
      // Plain Text: names are never interpreted as markup.
      title: Text(medicine.name.value),
      // The amount is not in the trailing slot: a long one at a large text
      // size would leave no room for the name.
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            formatRemainingAmount(
              l10n,
              row.remainingMg,
              dosesCounted: row.dosesCounted,
            ),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            l10n.estimateRowDetails(
              formatHalfLife(l10n, medicine.halfLife),
              row.dosesCounted,
            ),
          ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(AppPaths.doseHistory(medicine.id)),
    );
  }
}
