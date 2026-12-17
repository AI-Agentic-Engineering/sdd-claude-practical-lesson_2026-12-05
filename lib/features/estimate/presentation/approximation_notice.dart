import 'package:flutter/material.dart';

/// Says that the amounts are approximations, not advice (AC-15). It has no
/// control to dismiss it, and the screen keeps it in view with the amounts.
class ApproximationNotice extends StatelessWidget {
  const ApproximationNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: const SafeArea(
        top: false,
        child: ListTile(
          leading: Icon(Icons.info_outline),
          title: Text(
            'These amounts are approximations from a simple half-life model, '
            'not measured values and not medical advice.',
          ),
        ),
      ),
    );
  }
}
