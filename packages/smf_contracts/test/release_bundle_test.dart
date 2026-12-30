// The build of a release of a generated app to Google Play, as CI runs it: the
// command that builds the app bundle, word for word as the README of the app
// has it (CiRole.readmeHeading), leaves the file at the path that the upload
// takes it from, signed with the upload key of the app and with the clock as
// its version code. The tests of the role run that command with a stand-in for
// flutter, and only a build shows what Flutter and Gradle make of it.
//
// A new app is not ready for Google Play, so the test cuts the checks for that
// out of the Gradle file of the app, those of the modules and that of the id,
// and puts the file back when it ends. It leaves the two on the upload key,
// which the app has.
//
// A job of CI gives the app the key with throwaway_upload_key.dart before it
// starts the app as a release app, and runs this test after it, when Gradle has
// compiled most of the app. So it runs only with that app in SMF_SIGNED_APP, as
// CI gives it with .github/scripts/each_app.sh --env SMF_SIGNED_APP, and needs
// Flutter, the Android SDK, keytool, and unzip. The command of the app has the
// tool arguments of the app already. It builds for x86_64 alone.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';

import 'role_support.dart';
import 'store_checks.dart';
import 'throwaway_upload_key.dart';

/// The release to Google Play, as every app has it, but for the tool arguments
/// of the app.
final CiStoreRelease _googlePlay =
    ciRole.pipelineIn(inputOf(ciRole)).release.stores.singleWhere(
          (store) => store.id == 'google_play',
        );

/// The line of [readme] with the command that builds the app bundle: that of
/// the role, with the tool arguments of the app after it.
String? _bundleCommandIn(String readme) => const LineSplitter()
    .convert(readme)
    .where((line) => line.startsWith(_googlePlay.build.last.command))
    .singleOrNull;

/// The value of the attribute [name] in [manifest], the manifest of an app
/// bundle, which has the XML in the format of Protocol Buffers: the name, then
/// the tag of the value, its length and its text. A letter of [manifest] is a
/// byte of the file.
String? _attributeIn(String manifest, String name) {
  final at = manifest.indexOf('$name\x1a');
  if (at < 0) return null;
  final length = at + name.length + 1;
  return manifest.substring(
    length + 1,
    length + 1 + manifest.codeUnitAt(length),
  );
}

/// The number of a build that starts now: the year, the day of the year, the
/// hour and the minute in UTC, as the command of the role has it from `date`.
int _numberNow() {
  final result = Process.runSync('date', ['-u', '+%y%j%H%M']);
  return int.parse('${result.stdout}'.trim());
}

void main() {
  test('finds the command in the README, and an attribute in the manifest', () {
    final command = _googlePlay.build.last.command;
    expect(
      _bundleCommandIn(
        'flutter build appbundle --flavor prod\n'
        '$command --dart-define-from-file=.env\n',
      ),
      '$command --dart-define-from-file=.env',
    );
    expect(_bundleCommandIn('flutter build appbundle\n'), isNull);

    final manifest = [
      '\x12\x0bversionCode\x1a\x09263631215(\x92\x12',
      '\x12\x0bversionName\x1a\x051.0.0(\x93',
    ].join();
    expect(_attributeIn(manifest, 'versionCode'), '263631215');
    expect(_attributeIn(manifest, 'versionName'), '1.0.0');
    expect(_attributeIn(manifest, 'package'), isNull);
  });

  final app = Platform.environment['SMF_SIGNED_APP'];

  test(
    'the command of a release builds the app bundle at the path of the upload, '
    'signed with the upload key, with the clock as its version code',
    () async {
      final gradle = File('$app/${AppEntryRole.gradleAppFile}');
      final original = gradle.readAsStringSync();
      addTearDown(() => gradle.writeAsStringSync(original));
      final bundle = File('$app/${_googlePlay.artifact}');
      if (bundle.existsSync()) bundle.deleteSync();

      final checks = checksOf(original);
      // The last two of the app entry are on the upload key.
      var ready = original;
      for (final check in checks.take(checks.length - 2)) {
        ready = without(check, ready);
      }
      gradle.writeAsStringSync(ready);

      final command =
          _bundleCommandIn(File('$app/README.md').readAsStringSync());
      expect(command, isNotNull, reason: 'The README has the command.');

      final before = _numberNow();
      final built = await Process.run(
        'bash',
        ['-c', '$command --target-platform android-x64'],
        workingDirectory: app,
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      final after = _numberNow();
      expect(built.exitCode, 0, reason: '${built.stdout}${built.stderr}');
      expect(bundle.existsSync(), isTrue, reason: '${built.stdout}');

      final signed = await runKeytool(
        ['-printcert', '-jarfile', bundle.path],
      );
      expect(
        certificatesIn('${signed.stdout}'),
        {await certificateOfUploadKey(app!)},
        reason: '${signed.stdout}${signed.stderr}',
      );

      final manifest = await Process.run(
        'unzip',
        ['-p', bundle.path, 'base/manifest/AndroidManifest.xml'],
        stdoutEncoding: latin1,
        stderrEncoding: utf8,
      );
      expect(manifest.exitCode, 0, reason: '${manifest.stderr}');
      final text = manifest.stdout as String;
      expect(
        int.tryParse(_attributeIn(text, 'versionCode') ?? ''),
        inInclusiveRange(before, after),
        reason: 'The clock when the build started is the version code.',
      );
      final version = RegExp(r'^version: ([^+\s]+)', multiLine: true)
          .firstMatch(File('$app/pubspec.yaml').readAsStringSync())![1];
      expect(
        _attributeIn(text, 'versionName'),
        version,
        reason: 'The version that users see is that of the pubspec.',
      );
    },
    timeout: const Timeout(Duration(minutes: 10)),
    skip: app == null
        ? 'Needs an app in SMF_SIGNED_APP with a throwaway upload key, and '
            'Flutter with the Android SDK.'
        : false,
  );
}
