// The checks of a build for a store in the native projects of an app: the
// script of the iOS app, which the shell runs, and the block of the Gradle
// file of the Android app, which only a build of Gradle runs; CI builds an
// app bundle in smf_contracts/test/store_checks_test.dart. The script runs
// with /bin/sh, which Windows lacks.
@TestOn('posix')
library;

import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_flutter_core/smf_flutter_core.dart';
import 'package:test/test.dart';

import 'support.dart';

/// The variables of the build of an archive for the App Store, which Xcode
/// signs: the build configuration of the flavor for a release, the action
/// `install` of an archive, and code signing allowed.
Map<String, String> _archive() => {
      'CONFIGURATION': AppEntryRole.iosStoreBuildConfiguration,
      'ACTION': 'install',
      'CODE_SIGNING_ALLOWED': 'YES',
    };

void main() {
  late Map<String, String> alone;
  late Map<String, String> every;
  late Directory root;

  setUpAll(() async {
    alone = (await renderedApp(const [FlutterCoreModule.id])).app!.texts;
    every = (await renderedApp(const [
      FlutterCoreModule.id,
      EverySocketModule.id,
    ]))
        .app!
        .texts;
  });

  setUp(() {
    root = Directory.systemTemp.createTempSync('store_checks_');
  });

  tearDown(() => root.deleteSync(recursive: true));

  /// Writes the script of the store checks of [texts] into the app at
  /// [root], and returns its path.
  String writeScript(Map<String, String> texts) {
    final script = File('${root.path}/${AppEntryRole.iosStoreChecksFile}')
      ..createSync(recursive: true)
      ..writeAsStringSync(texts[AppEntryRole.iosStoreChecksFile]!);
    return script.path;
  }

  /// Runs the script at [script] as the phase of Xcode does, with the
  /// directory of the iOS project as `SRCROOT` and the build [variables].
  ProcessResult run(String script, Map<String, String> variables) =>
      Process.runSync(
        '/bin/sh',
        [script],
        environment: {
          'PATH': Platform.environment['PATH'] ?? '/usr/bin:/bin',
          'SRCROOT': '${root.path}/ios',
          ...variables,
        },
        includeParentEnvironment: false,
      );

  test('the script is one that the shell reads, without checks and with one',
      () {
    for (final (name, texts) in [('alone', alone), ('every', every)]) {
      final result = Process.runSync('/bin/sh', ['-n', writeScript(texts)]);

      expect(result.exitCode, 0, reason: '$name: ${result.stderr}');
    }
    expect(
      every[AppEntryRole.iosStoreChecksFile],
      contains('echo "error: ${EverySocketModule.notReadyMessage}"'),
    );
  });

  test('an archive for the App Store passes without checks', () {
    final result = run(writeScript(alone), _archive());

    expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
    expect(result.stdout, isEmpty);
  });

  test(
      'a check stops an archive for the App Store, signed, of the flavor for '
      'a release, and no other build', () {
    final script = writeScript(every);

    // Without the file of the check, the archive passes.
    expect(run(script, _archive()).exitCode, 0);

    File('${root.path}/${EverySocketModule.notReadyFile}').createSync();
    final stopped = run(script, _archive());
    expect(stopped.exitCode, 1);
    expect(
      stopped.stdout,
      'error: ${EverySocketModule.notReadyMessage}\n',
      reason: 'Xcode shows a line that starts with "error: " as an error.',
    );

    for (final (name, change) in [
      (
        'a build of the flavor for development',
        {
          'CONFIGURATION': 'Release-${AppEntryRole.defaultFlavor.name}',
        }
      ),
      (
        'a debug build',
        {
          'CONFIGURATION': 'Debug-${AppEntryRole.releaseFlavor.name}',
        }
      ),
      ('a build that installs nothing', {'ACTION': 'build'}),
      (
        'an archive that Xcode does not sign, as flutter build ipa '
            '--no-codesign',
        {'CODE_SIGNING_ALLOWED': 'NO'},
      ),
    ]) {
      final result = run(script, {..._archive(), ...change});

      expect(result.exitCode, 0, reason: name);
      expect(result.stdout, isEmpty, reason: name);
    }
  });

  test(
      'the Gradle file runs its checks only for the app bundle of the flavor '
      'for a release, and has no variable without checks', () {
    const gradle = AppEntryRole.gradleAppFile;
    const message = EverySocketModule.notReadyMessage;
    final condition = 'if (gradle.startParameter.taskNames.any { '
        "it.substringAfterLast(':') == "
        '"${AppEntryRole.androidStoreBuildTask}" }) {';

    expect(alone[gradle], endsWith('$condition\n}\n'));
    expect(
      every[gradle],
      endsWith(
        '$condition\n'
        '    if (file("../../${EverySocketModule.notReadyFile}").exists()) {\n'
        '        throw GradleException("$message")\n'
        '    }\n'
        '}\n',
      ),
    );
    // The Kotlin compiler would warn of a variable that no check reads on
    // every build of every app without checks.
    final block = alone[gradle]!.substring(alone[gradle]!.indexOf(condition));
    expect(block, isNot(contains('val ')));
  });

  test(
      'the first build phase of the app target runs the script with /bin/sh, '
      'on every build', () {
    final project = alone[AppEntryRole.xcodeProjectFile]!;
    final runner = RegExp(
      r'/\* Runner \*/ = \{\n\t\t\tisa = PBXNativeTarget;.*?buildPhases = '
      r'\(\n\t\t\t\t(\w+) /\* ([^*]+) \*/,',
      dotAll: true,
    ).firstMatch(project)!;
    final phase = RegExp(
      '\t\t${runner[1]} /\\* [^*]+ \\*/ = \\{\n(.*?)\n\t\t\\};',
      dotAll: true,
    ).firstMatch(project)![1]!;

    expect(runner[2], 'Check a build for the App Store');
    expect(phase, contains('isa = PBXShellScriptBuildPhase;'));
    // Xcode runs a phase without outputs on every build, and warns of one
    // that does not say so.
    expect(phase, contains('alwaysOutOfDate = 1;'));
    expect(phase, contains('runOnlyForDeploymentPostprocessing = 0;'));
    // Mason keeps no executable bit, so the phase runs the script with the
    // shell.
    expect(
      phase,
      contains(
        r'shellScript = "/bin/sh \"$SRCROOT/Runner/store_checks.sh\"\n";',
      ),
    );
  });
}
