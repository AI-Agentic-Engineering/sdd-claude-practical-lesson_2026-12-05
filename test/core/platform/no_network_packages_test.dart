import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// AC-15 / dose-log sad.md §8 «Privacy and transmission»: nothing leaves the
/// phone, so no direct dependency may be a network, crash-reporting or
/// analytics package. (The manifest side is `android_manifest_test.dart`.)
bool _isNetworkPackage(String name) =>
    const {
      'http',
      'dio',
      'web_socket_channel',
      'grpc',
      'chopper',
    }.contains(name) ||
    name.startsWith('firebase_') ||
    name.startsWith('cloud_') ||
    name.startsWith('sentry') ||
    name.contains('analytics') ||
    name.contains('crashlytics');

/// The package names under `dependencies:` and `dev_dependencies:`.
List<String> _directDependencies(String pubspec) {
  final names = <String>[];
  var inDependencies = false;
  for (final line in pubspec.split('\n')) {
    if (RegExp(r'^\S').hasMatch(line)) {
      inDependencies =
          line.startsWith('dependencies:') ||
          line.startsWith('dev_dependencies:');
      continue;
    }
    final match = RegExp(r'^  ([a-z0-9_]+):').firstMatch(line);
    if (inDependencies && match != null) names.add(match.group(1)!);
  }
  return names;
}

void main() {
  test('the guard recognises network packages in a pubspec', () {
    const pubspec = '''
name: x
dependencies:
  flutter:
    sdk: flutter
  http: ^1.0.0
  firebase_core: ^3.0.0
dev_dependencies:
  sentry_flutter: ^8.0.0
  firebase_analytics: ^11.0.0
flutter:
  uses-material-design: true
''';
    final flagged = _directDependencies(pubspec).where(_isNetworkPackage);
    expect(flagged, [
      'http',
      'firebase_core',
      'sentry_flutter',
      'firebase_analytics',
    ]);
  });

  test('AC-15: pubspec.yaml has no network, crash-reporting or analytics '
      'package', () {
    final dependencies = _directDependencies(
      File('pubspec.yaml').readAsStringSync(),
    );

    expect(dependencies, containsAll(['drift', 'flutter_riverpod']));
    expect(dependencies.where(_isNetworkPackage), isEmpty);
  });
}
