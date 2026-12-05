import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// AC-12 / ADR-0003: the release app has no network access and the OS never
/// copies its data off the phone (Auto Backup, cloud backup, device transfer).
///
/// This guards the *source* manifest only. Permissions a plugin adds at
/// manifest-merge time are checked on the built release APK by release check
/// RC-8 (`docs/features/medicines-register/release-checks.md`, review R-2).
const _main = 'android/app/src/main';

String _read(String path) => File(path).readAsStringSync();

/// The value of `android:<name>` on the `<application>` element.
String? _applicationAttribute(String manifest, String name) {
  final application = RegExp(
    r'<application\b[^>]*>',
    dotAll: true,
  ).firstMatch(manifest)!.group(0)!;
  return RegExp('android:$name="([^"]*)"').firstMatch(application)?.group(1);
}

/// The `<resource>` an `@xml/<resource>` reference points to.
String _xmlResource(String reference) {
  expect(reference, startsWith('@xml/'));
  return _read('$_main/res/xml/${reference.substring('@xml/'.length)}.xml');
}

/// Every backup domain Android knows about.
const _domains = ['root', 'file', 'database', 'sharedpref', 'external'];

void _expectExcludesEverything(String rules, {required String section}) {
  final body = RegExp(
    '<$section\\b[^>]*>(.*?)</$section>',
    dotAll: true,
  ).firstMatch(rules)?.group(1);
  expect(body, isNotNull, reason: '<$section> is missing');
  expect(body, isNot(contains('<include')), reason: '<$section> includes');
  for (final domain in _domains) {
    expect(
      body,
      matches(RegExp('<exclude\\s+domain="$domain"\\s+path="\\."\\s*/>')),
      reason: '<$section> does not exclude domain "$domain"',
    );
  }
}

void main() {
  final manifest = _read('$_main/AndroidManifest.xml');

  test('the release manifest requests no INTERNET permission', () {
    expect(manifest, isNot(contains('android.permission.INTERNET')));
    expect(manifest, isNot(contains('ACCESS_NETWORK_STATE')));
  });

  test('Auto Backup is turned off', () {
    expect(_applicationAttribute(manifest, 'allowBackup'), 'false');
  });

  test('data-extraction rules (Android 12+) exclude every domain from cloud '
      'backup and device transfer', () {
    final reference = _applicationAttribute(manifest, 'dataExtractionRules');
    expect(reference, isNotNull);
    final rules = _xmlResource(reference!);
    _expectExcludesEverything(rules, section: 'cloud-backup');
    _expectExcludesEverything(rules, section: 'device-transfer');
  });

  test('full-backup rules (Android 11 and below) exclude every domain', () {
    final reference = _applicationAttribute(manifest, 'fullBackupContent');
    expect(reference, isNotNull);
    _expectExcludesEverything(
      _xmlResource(reference!),
      section: 'full-backup-content',
    );
  });
}
