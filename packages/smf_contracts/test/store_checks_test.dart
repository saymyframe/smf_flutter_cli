// flutter build appbundle of the flavor for a release, a build of a generated
// app for Google Play: each check that keeps an app from Google Play while it
// is not ready to ship, those that the modules add to the Gradle file of the
// app (AppEntryRole.androidStoreChecks) and those of the app entry
// (AppEntryRole.uploadKeyFile), stops the build while Gradle configures the
// app, before anything compiles, with its message. A new app is ready for
// none of them. So the test builds the app until it saw each check: it cuts
// the check that stopped the build out of the Gradle file and builds again, up
// to that of an app without an upload key. Then it gives the app a throwaway
// key with a wrong password, which stops the build with the last one.
//
// No check may stop an app that is ready, or nobody could build it for Google
// Play. So Gradle then configures the app with a key that opens and with the
// property of a build that Android Studio signs, and only plans the tasks of
// the build (--dry-run), which compiles nothing. It puts the app back when it
// ends.
//
// It knows no module: it reads the messages of the checks from the Gradle file
// of the app. It needs Flutter, the Android SDK and keytool, so it runs only
// with an app in SMF_RELEASE_APP, with the tool arguments of the app in
// SMF_TOOL_ARGUMENTS, one on each line, as CI gives them with
// .github/scripts/each_app.sh --env SMF_RELEASE_APP --tool-arguments from the
// file that its matrix tool writes next to the app. It builds for x86_64
// alone.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';

import 'throwaway_upload_key.dart';

/// The arguments in [given], one on each line, without the empty lines.
List<String> _argumentsOf(String? given) => [
      for (final line in const LineSplitter().convert(given ?? ''))
        if (line.isNotEmpty) line,
    ];

/// What stops a build in a check: a `throw GradleException` with a string
/// literal of Kotlin. Its first group has the text of the literal up to its
/// first template, such as `${it.message}`, which has no string of its own.
final _stop = RegExp(
  r'throw GradleException\("((?:[^"\\$]|\\.)*)(?:[^"\\]|\\.)*"\)',
);

/// A check of a build for Google Play: the `statement` of the Gradle file
/// that stops the build, and its `message`, unescaped, up to what only the
/// build knows of it.
typedef _Check = ({String statement, String message});

/// The checks of a build for Google Play in [gradle], the text of the Gradle
/// file of an app, in their order: each [_stop] after the name of
/// [AppEntryRole.androidStoreBuildTask].
List<_Check> _checksOf(String gradle) {
  final at = gradle.indexOf('"${AppEntryRole.androidStoreBuildTask}"');
  if (at < 0) return const [];
  return [
    for (final stop in _stop.allMatches(gradle, at))
      (
        statement: stop[0]!,
        message: stop[1]!.replaceAllMapped(
          RegExp(r'\\(.)'),
          (escape) => escape[1]!,
        ),
      ),
  ];
}

/// [gradle], the text of the Gradle file of an app, whose [check] stops no
/// build: `Unit` is a statement of Kotlin that does nothing.
String _without(_Check check, String gradle) {
  final at = gradle.indexOf('"${AppEntryRole.androidStoreBuildTask}"');
  return gradle.replaceFirst(check.statement, 'Unit', at);
}

void main() {
  test('reads the checks from the block of the task, and cuts one out', () {
    const gradle = r'''
android {
    // throw GradleException("Not a check")
}

if (gradle.startParameter.taskNames.any { it == "bundleProdRelease" }) {
    if (file("a.txt").exists()) {
        throw GradleException("a.txt says \"no\": remove it.")
    }
    if (!file("b.txt").exists()) throw GradleException("No b.txt")
    runCatching { key() }.onFailure { throw GradleException("No key: ${it.message}. Sorry.") }
}
''';

    final checks = _checksOf(gradle);
    expect(
      [for (final check in checks) check.message],
      ['a.txt says "no": remove it.', 'No b.txt', 'No key: '],
    );
    expect(_checksOf('android {\n}\n'), isEmpty);

    expect(
      _without(checks[1], gradle),
      gradle.replaceFirst('throw GradleException("No b.txt")', 'Unit'),
    );
    expect(
      _checksOf(_without(checks.first, gradle)),
      checks.skip(1),
    );
  });

  final app = Platform.environment['SMF_RELEASE_APP'];

  test(
    'an app bundle of the flavor for a release stops with the message of each '
    'check in turn, while Gradle configures the app, and at none with a key '
    'that opens or in Android Studio',
    () async {
      final gradle = File('$app/${AppEntryRole.gradleAppFile}');
      final keyFile = File('$app/${AppEntryRole.uploadKeyFile}');
      final original = gradle.readAsStringSync();
      final directory = Directory.systemTemp.createTempSync('smf_upload_key_');
      expect(keyFile.existsSync(), isFalse, reason: 'A new app has no key.');
      addTearDown(() {
        gradle.writeAsStringSync(original);
        if (keyFile.existsSync()) keyFile.deleteSync();
        directory.deleteSync(recursive: true);
      });

      /// Builds the app, which has to stop with one of [checks] where Gradle
      /// evaluates the Gradle file, before any task runs, and returns that
      /// check. The output has none of [secrets].
      Future<_Check> stopOf(
        List<_Check> checks, {
        List<String> secrets = const [],
      }) async {
        final result = await Process.run(
          'flutter',
          [
            'build',
            'appbundle',
            '--release',
            '--flavor',
            AppEntryRole.releaseFlavor.name,
            '--target-platform',
            'android-x64',
            ..._argumentsOf(Platform.environment['SMF_TOOL_ARGUMENTS']),
          ],
          workingDirectory: app,
          stdoutEncoding: utf8,
          stderrEncoding: utf8,
        );
        final output = '${result.stdout}\n${result.stderr}';
        for (final secret in secrets) {
          // Not as the value of a matcher, which a failure would print.
          expect(
            output.contains(secret),
            isFalse,
            reason: 'The output shows a password.',
          );
        }
        final lines = const LineSplitter().convert(output);
        final tail =
            lines.skip(lines.length > 40 ? lines.length - 40 : 0).join('\n');

        expect(result.exitCode, isNot(0), reason: tail);
        final stopped = [
          for (final check in checks)
            if (output.contains(check.message)) check,
        ];
        expect(
          stopped,
          hasLength(1),
          reason: 'The build stops with one of the checks '
              '${[for (final check in checks) check.message]}:\n$tail',
        );
        expect(
          output,
          contains(
            RegExp(
              "Build file '[^']*${RegExp.escape(AppEntryRole.gradleAppFile)}' "
              r'line: \d+',
            ),
          ),
        );
        return stopped.single;
      }

      final checks = _checksOf(original);
      expect(
        checks,
        hasLength(greaterThanOrEqualTo(3)),
        reason: 'The app entry checks the id, that there is a key, and that '
            'it opens.',
      );
      // The last two of the app entry, in the order of its contract.
      final [noKey, doesNotOpen] = checks.sublist(checks.length - 2);
      expect(
        doesNotOpen.message,
        startsWith(AppEntryRole.uploadKeyDoesNotOpen),
      );

      final seen = <_Check>[];
      while (!seen.contains(noKey)) {
        final stopped = await stopOf(_checksOf(gradle.readAsStringSync()));
        seen.add(stopped);
        if (stopped != noKey) {
          gradle.writeAsStringSync(
            _without(stopped, gradle.readAsStringSync()),
          );
        }
      }

      const wrong = 'wrongpassword';
      final password = await writeUploadKey(
        app!,
        directory: directory,
        password: wrong,
      );
      seen.add(
        await stopOf(
          _checksOf(gradle.readAsStringSync()),
          secrets: [password, wrong],
        ),
      );

      expect(
        [for (final check in seen) check.message],
        [for (final check in checks) check.message],
        reason: 'Each check stopped the build once, in the order of the file.',
      );

      /// Lets Gradle configure the app for an app bundle with [arguments] and
      /// plan its tasks, without running one, and returns whether it did so
      /// and what it says of its failure.
      Future<({bool planned, String problem})> plan([
        List<String> arguments = const [],
      ]) async {
        final result = await Process.run(
          '$app/android/gradlew',
          [
            ':app:${AppEntryRole.androidStoreBuildTask}',
            '--dry-run',
            ...arguments,
          ],
          workingDirectory: '$app/android',
          stdoutEncoding: utf8,
          stderrEncoding: utf8,
        );
        return (planned: result.exitCode == 0, problem: '${result.stderr}');
      }

      // The path has letters beyond ASCII, which the file has in UTF-8, and
      // the empty password of the key counts as none, so that it is that of
      // the keystore.
      keyFile.deleteSync();
      await writeUploadKey(
        app,
        directory: Directory('${directory.path}/ключ é')..createSync(),
        keyPassword: '',
      );
      final withKey = await plan();
      expect(withKey.planned, isTrue, reason: withKey.problem);

      // A path of Windows as it is, whose \u starts an escape in the file.
      keyFile.writeAsStringSync(
        '${AppEntryRole.storeFileProperty}='
        r'C:\Users\me\upload-keystore.jks',
      );
      final unreadable = await plan();
      expect(unreadable.planned, isFalse);
      expect(
        unreadable.problem,
        allOf(
          contains(AppEntryRole.uploadKeyFile),
          contains(' with / '),
          contains(AppEntryRole.signingHeading),
        ),
      );

      // Without a key, for which the build stopped above, but with the
      // property that Android Studio gives Gradle for the key of its wizard.
      keyFile.deleteSync();
      final inAndroidStudio = await plan(
        ['-Pandroid.injected.signing.store.file=/upload.jks'],
      );
      expect(inAndroidStudio.planned, isTrue, reason: inAndroidStudio.problem);
    },
    timeout: const Timeout(Duration(minutes: 10)),
    skip: app == null
        ? 'Needs an app in SMF_RELEASE_APP, and Flutter with the Android SDK.'
        : false,
  );
}
