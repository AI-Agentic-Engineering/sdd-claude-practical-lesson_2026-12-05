import 'package:flutter/material.dart';

/// Says that the amounts are approximations, not advice (AC-15). It has no
/// control to dismiss it, and the screen keeps it in view with the amounts.
class ApproximationNotice extends StatefulWidget {
  const ApproximationNotice({super.key});

  @override
  State<ApproximationNotice> createState() => _ApproximationNoticeState();
}

class _ApproximationNoticeState extends State<ApproximationNotice> {
  /// The most of the screen it may take, so the amounts keep the rest.
  static const _maxShareOfScreen = 0.4;

  static const _text = Text(
    'These amounts are approximations from a simple half-life model, '
    'not measured values and not medical advice.',
  );

  /// At an enlarged text size the safety clause comes first, so that it is in
  /// view even when the rest has to scroll (review R-5).
  static const _enlargedText = Text(
    'Not medical advice. These amounts are approximations from a simple '
    'half-life model, not measured values.',
  );

  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enlarged = MediaQuery.textScalerOf(context).scale(1) > 1;
    return Material(
      color: theme.colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * _maxShareOfScreen,
          ),
          // Only at a very large text size is there anything to scroll; the
          // scrollbar then shows that the text goes on.
          child: Scrollbar(
            controller: _scroll,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _scroll,
              child: enlarged
                  ? const EnlargedText(child: _enlargedText)
                  : const ListTile(
                      leading: Icon(Icons.info_outline),
                      title: _text,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A sentence of the estimate at an enlarged text size: the full width and no
/// icon, so that it needs as few lines as possible.
class EnlargedText extends StatelessWidget {
  const EnlargedText({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: DefaultTextStyle(
      style: Theme.of(context).textTheme.bodyMedium!,
      child: child,
    ),
  );
}
