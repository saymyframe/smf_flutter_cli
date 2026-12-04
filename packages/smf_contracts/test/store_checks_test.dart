// flutter build appbundle of the flavor for a release, a build of a generated
// app for Google Play: while a check that a module adds to the Gradle file of
// the app (AppEntryRole.androidStoreChecks) does not pass, the build stops
// while Gradle configures the app, before anything compiles, with the message
// of the check. It knows no module: it reads the messages of the checks from
// the Gradle file of the app. It needs Flutter and the Android SDK, so it
// runs only with an app in SMF_RELEASE_APP, with the tool arguments of the app
// in SMF_TOOL_ARGUMENTS, one on each line, as CI gives them with
// .github/scripts/each_app.sh --env SMF_RELEASE_APP --tool-arguments from the
// file that its matrix tool writes next to the app. It builds for x86_64
// alone. An app whose Gradle file has no check is skipped, since its app
// bundle would build for minutes and show nothing of the checks; so is an
// app whose checks pass, which the test cannot tell from the file.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';

/// The arguments in [given], one on each line, without the empty lines.
List<String> _argumentsOf(String? given) => [
      for (final line in const LineSplitter().convert(given ?? ''))
        if (line.isNotEmpty) line,
    ];

/// A check that stops a build: a `throw GradleException` with a string
/// literal of Kotlin without templates, whose text is in its first group.
final _stop = RegExp(r'throw GradleException\("((?:[^"\\$]|\\.)*)"\)');

/// The messages of the checks of a build for Google Play in [gradle], the
/// text of the Gradle file of an app: each message of [_stop] after the
/// name of [AppEntryRole.androidStoreBuildTask], unescaped.
List<String> _messagesOf(String gradle) {
  final at = gradle.indexOf('"${AppEntryRole.androidStoreBuildTask}"');
  if (at < 0) return const [];
  return [
    for (final check in _stop.allMatches(gradle.substring(at)))
      check[1]!.replaceAllMapped(RegExp(r'\\(.)'), (escape) => escape[1]!),
  ];
}

void main() {
  final app = Platform.environment['SMF_RELEASE_APP'];
  final gradle = File('$app/${AppEntryRole.gradleAppFile}');
  final messages = app != null && gradle.existsSync()
      ? _messagesOf(gradle.readAsStringSync())
      : const <String>[];

  test('the messages of the checks are those that the block of the task has',
      () {
    const gradle = r'''
android {
    // throw GradleException("Not a check")
}

if (gradle.startParameter.taskNames.any { it == "bundleProdRelease" }) {
    if (file("a.txt").exists()) {
        throw GradleException("a.txt says \"no\": remove it.")
    }
    if (!file("b.txt").exists()) throw GradleException("No b.txt")
    if (file("c.txt").exists()) throw GradleException("Has $name")
}
''';

    expect(_messagesOf(gradle), ['a.txt says "no": remove it.', 'No b.txt']);
    expect(_messagesOf('android {\n}\n'), isEmpty);
  });

  test(
    'an app bundle of the flavor for a release stops with the message of a '
    'check, while Gradle configures the app',
    () async {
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
      final lines = const LineSplitter().convert(output);
      final tail = lines.skip(lines.length > 40 ? lines.length - 40 : 0);

      expect(result.exitCode, isNot(0), reason: tail.join('\n'));
      expect(
        messages.where(output.contains),
        isNotEmpty,
        reason: 'The output names none of the checks $messages:\n'
            '${tail.join('\n')}',
      );
      // Gradle stopped where it evaluated the Gradle file of the app, before
      // any task of the build ran.
      expect(
        output,
        contains(
          RegExp(
            "Build file '[^']*${RegExp.escape(AppEntryRole.gradleAppFile)}' "
            r'line: \d+',
          ),
        ),
      );
    },
    timeout: const Timeout(Duration(minutes: 10)),
    skip: app == null
        ? 'Needs an app in SMF_RELEASE_APP, and Flutter with the Android SDK.'
        : messages.isEmpty
            ? 'The Gradle file of the app has no check of a build for Google '
                'Play.'
            : false,
  );
}
