import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';

/// A centred message for a screen whose records cannot be read, and the
/// button that reads them again (the error states of SCR-01 and SCR-07).
class LoadFailureMessage extends StatelessWidget {
  const LoadFailureMessage({
    super.key,
    required this.message,
    required this.onTryAgain,
  });

  final String message;
  final VoidCallback onTryAgain;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onTryAgain,
              child: Text(context.l10n.tryAgain),
            ),
          ],
        ),
      ),
    );
  }
}
