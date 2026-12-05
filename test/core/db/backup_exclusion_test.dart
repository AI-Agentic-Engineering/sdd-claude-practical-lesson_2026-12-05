import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medicine_level_tracker/core/db/backup_exclusion.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final dir = Directory('/app/Library/Application Support');

  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(backupExclusionChannel, (call) async {
      calls.add(call);
      return null;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(backupExclusionChannel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('on iOS, asks the platform once to exclude the directory and reports '
      'it excluded', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    final result = await excludeFromBackup(dir);

    expect(result, BackupExclusion.excluded);
    expect(calls, hasLength(1));
    expect(calls.single.method, 'excludeFromBackup');
    expect(calls.single.arguments, dir.path);
  });

  test('on Android it is a no-op (the manifest rules cover it)', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    final result = await excludeFromBackup(dir);

    expect(result, BackupExclusion.notNeeded);
    expect(calls, isEmpty);
  });

  test('review R-1: a native failure is reported as failed, not thrown, so '
      'the app still starts', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(backupExclusionChannel, (call) async {
      throw PlatformException(
        code: 'backup_exclusion_failed',
        message: 'disk full',
      );
    });

    expect(await excludeFromBackup(dir), BackupExclusion.failed);
  });

  test('review R-1: a missing platform channel on iOS is reported as failed, '
      'not skipped silently', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(backupExclusionChannel, null);

    expect(await excludeFromBackup(dir), BackupExclusion.failed);
  });

  test('the provider defaults to notNeeded until main() overrides it', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(backupExclusionProvider), BackupExclusion.notNeeded);
  });
}
