import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The one platform call that keeps the database out of iCloud backups
/// (ADR-0003). Implemented in `ios/Runner/AppDelegate.swift`.
const backupExclusionChannel = MethodChannel(
  'medicine_level_tracker/backup_exclusion',
);

/// Marks [directory] (the database directory) as excluded from iOS backups,
/// which covers the database and its `-wal`/`-shm` files.
///
/// Android excludes everything through the manifest's backup rules, so this
/// is a no-op there. A missing channel (tests) never stops the app.
Future<void> excludeFromBackup(Directory directory) async {
  if (defaultTargetPlatform != TargetPlatform.iOS) return;
  try {
    await backupExclusionChannel.invokeMethod<void>(
      'excludeFromBackup',
      directory.path,
    );
  } on MissingPluginException {
    // No native side (widget tests): nothing to exclude.
  }
}
