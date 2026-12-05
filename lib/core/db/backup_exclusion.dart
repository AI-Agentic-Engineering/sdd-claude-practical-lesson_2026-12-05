import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The one platform call that keeps the database out of iCloud backups
/// (ADR-0003). Implemented in `ios/Runner/AppDelegate.swift`.
const backupExclusionChannel = MethodChannel(
  'medicine_level_tracker/backup_exclusion',
);

/// What happened to the database directory's backup exclusion at launch.
enum BackupExclusion {
  /// Not a platform that needs the call (Android: the manifest rules cover it).
  notNeeded,

  /// iOS marked the directory as excluded from backups.
  excluded,

  /// iOS could not mark it (native error or no native side). The app still
  /// starts and warns the Medicine taker (ADR-0003, failure policy).
  failed,
}

/// The launch's [BackupExclusion] result. `main()` overrides it with the
/// value [excludeFromBackup] returned; screens read it to warn on [failed].
final backupExclusionProvider = Provider<BackupExclusion>(
  (ref) => BackupExclusion.notNeeded,
);

/// Marks [directory] (the database directory) as excluded from iOS backups,
/// which covers the database and its `-wal`/`-shm` files.
///
/// Android excludes everything through the manifest's backup rules, so this
/// is a no-op there. On iOS a native error or a missing channel is reported
/// as [BackupExclusion.failed] and never thrown, so the app always starts.
Future<BackupExclusion> excludeFromBackup(Directory directory) async {
  if (defaultTargetPlatform != TargetPlatform.iOS) {
    return BackupExclusion.notNeeded;
  }
  try {
    await backupExclusionChannel.invokeMethod<void>(
      'excludeFromBackup',
      directory.path,
    );
    return BackupExclusion.excluded;
  } on PlatformException {
    return BackupExclusion.failed;
  } on MissingPluginException {
    return BackupExclusion.failed;
  }
}
