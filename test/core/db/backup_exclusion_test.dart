import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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

  test('on iOS, asks the platform once to exclude the directory', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    await excludeFromBackup(dir);

    expect(calls, hasLength(1));
    expect(calls.single.method, 'excludeFromBackup');
    expect(calls.single.arguments, dir.path);
  });

  test('on Android it is a no-op (the manifest rules cover it)', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    await excludeFromBackup(dir);

    expect(calls, isEmpty);
  });

  test('a missing platform channel does not stop the app', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(backupExclusionChannel, null);

    await expectLater(excludeFromBackup(dir), completes);
  });
}
