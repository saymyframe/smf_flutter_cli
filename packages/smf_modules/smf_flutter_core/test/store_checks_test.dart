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

  /// Writes the script of the store checks of [texts] and the `Info.plist`
  /// next to it into the app at [root], and returns the path of the script.
  String writeScript(Map<String, String> texts) {
    for (final path in [
      AppEntryRole.iosStoreChecksFile,
      AppEntryRole.infoPlistFile,
    ]) {
      File('${root.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync(texts[path]!);
    }
    return '${root.path}/${AppEntryRole.iosStoreChecksFile}';
  }

  /// Runs the script at [script] as the phase of Xcode does, with [srcRoot] as
  /// `SRCROOT`, the directory of the iOS project unless a test says
  /// otherwise and none when it is empty, and the build [variables].
  ProcessResult run(
    String script,
    Map<String, String> variables, {
    String? srcRoot,
  }) =>
      Process.runSync(
        '/bin/sh',
        [script],
        environment: {
          'PATH': Platform.environment['PATH'] ?? '/usr/bin:/bin',
          if (srcRoot != '') 'SRCROOT': srcRoot ?? '${root.path}/ios',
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
      'an archive for the App Store stops when SRCROOT does not name the iOS '
      'project, where a check would find nothing wrong', () {
    const message = 'error: The checks of a build for the App Store find no '
        'app: set SRCROOT to the path of its directory ios.\n';
    final script = writeScript(every);

    for (final (name, srcRoot) in [
      ('not set', ''),
      ('the directory of the app', root.path),
    ]) {
      final result = run(script, _archive(), srcRoot: srcRoot);

      expect((result.exitCode, result.stdout), (1, message), reason: name);
      // A build that runs no check needs no SRCROOT.
      expect(
        run(script, {..._archive(), 'ACTION': 'build'}, srcRoot: srcRoot)
            .exitCode,
        0,
        reason: name,
      );
    }
  });

  test('the script says how to run it by hand', () {
    File('${root.path}/${EverySocketModule.notReadyFile}').createSync();
    writeScript(every);
    final command = RegExp(r'^#   (.*/bin/sh .*)$', multiLine: true)
        .firstMatch(every[AppEntryRole.iosStoreChecksFile]!)![1]!;
    final result = Process.runSync(
      '/bin/sh',
      ['-c', command],
      workingDirectory: root.path,
    );

    expect(result.stdout, 'error: ${EverySocketModule.notReadyMessage}\n');
    expect(result.exitCode, 1);
  });

  group('the Gradle file', () {
    const gradle = AppEntryRole.gradleAppFile;

    /// The block of the checks of a build for Google Play in the Gradle file
    /// [text], which is the last of the file.
    String blockOf(String text) {
      final condition = 'if (gradle.startParameter.taskNames.any { '
          "it.substringAfterLast(':') == "
          '"${AppEntryRole.androidStoreBuildTask}" }) {\n';
      final start = text.indexOf(condition);
      expect(start, isNot(-1), reason: 'The Gradle file has the block.');
      final block = text.substring(start + condition.length);
      expect(block, endsWith('\n}\n'));
      expect(
        RegExp(r'^\}', multiLine: true).allMatches(block),
        hasLength(1),
        reason: 'Nothing follows the block.',
      );
      return block;
    }

    /// The messages with which [code] stops a build, in their order.
    List<String> messagesOf(String code) => [
          for (final stop in RegExp(
            r'throw GradleException\("((?:[^"\\]|\\.)*)"\)',
          ).allMatches(code))
            stop[1]!,
        ];

    test(
        'checks the id of an app bundle of the flavor for a release before '
        'the modules check what may depend on it, and then that its upload '
        'key is there and opens', () {
      final own = messagesOf(blockOf(alone[gradle]!));
      final [id, ...uploadKey] = own;
      expect(messagesOf(blockOf(every[gradle]!)), [
        id,
        EverySocketModule.notReadyMessage,
        ...uploadKey,
      ]);
      expect(own, [
        startsWith('The id of the app is under ${AppIdentity.exampleOrg}'),
        allOf(
          contains(AppEntryRole.uploadKeyFile),
          contains('(${AppEntryRole.storeFileProperty})'),
        ),
        startsWith(AppEntryRole.uploadKeyDoesNotOpen),
      ]);
      // The Kotlin compiler would warn of a variable that nothing reads on
      // every build of every app without checks of modules.
      final block = blockOf(alone[gradle]!);
      for (final variable in RegExp(r'\bval (\w+)').allMatches(block)) {
        expect(
          RegExp('\\b${variable[1]}\\b').allMatches(block).length,
          greaterThan(1),
          reason: variable[1],
        );
      }
    });

    test(
        'keeps the variables of its own checks from those of the modules, '
        'which stand in the same block', () {
      final block = blockOf(alone[gradle]!);

      final variables = RegExp(r'\bval (\w+)').allMatches(block);
      expect(variables, isNotEmpty);
      for (final variable in variables) {
        final before = block.substring(0, variable.start);
        expect(
          '{'.allMatches(before).length - '}'.allMatches(before).length,
          greaterThan(0),
          reason: 'Kotlin takes no second ${variable[1]} in one block.',
        );
      }
    });

    test(
        'names in each message of its own the section of the README that '
        'helps, and in none a password', () {
      final own = messagesOf(alone[gradle]!);

      // That the file with the names of the key does not load stops every
      // build.
      expect(own, hasLength(4));
      expect(own.first, startsWith('${AppEntryRole.uploadKeyFile} does not '));
      expect(own.first, contains('with / in place of a backslash'));
      for (final message in own) {
        expect(
          message,
          contains('the section ${AppEntryRole.signingHeading} of '
              '${AppEntryRole.readmeFile}.'),
        );
        expect(message.toLowerCase(), isNot(contains('password}')));
      }
      expect(
        alone[AppEntryRole.readmeFile],
        contains('\n## ${AppEntryRole.signingHeading}\n'),
      );
    });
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
