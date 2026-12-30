// Tests .github/scripts/mac_task.sh, which runs the tests of the job macOS
// of apps.yml in a virtual machine on our own Mac.
//
// When the tests passed there, the job on a Mac of GitHub is skipped, so the
// script has to run what the job runs. And its exit code is the verdict: 0
// when all tests passed, 1 when some failed, and any other when they could
// not run, for which a Mac of GitHub runs them. Commands in place of curl,
// dart and the others note their calls and fail when the test says.
@TestOn('!windows')
library;

import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// A command in place of each tool that the script calls: it notes the call
/// and fails when the call contains `$FAILS`. In place of unzip, it leaves
/// the Flutter that the archive has.
const _command = r'''
#!/usr/bin/env bash
call="$(basename "$0") $*"
echo "$call" >> "$LOG"
if [ -n "$FAILS" ] && [[ "$call" = *"$FAILS"* ]]; then exit 7; fi
case "$call" in
  curl*) touch "$RUNNER_TEMP/flutter.zip" ;;
  unzip*) mkdir -p "$RUNNER_TEMP/flutter/bin" ;;
  "flutter --version --machine") echo '{"frameworkVersion": "3.44.9", "dartSdkVersion": "3.12.2"}' ;;
  shasum*) cat > "$LOG.sum" ;;
esac
''';

void main() {
  final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
  final root = '${top.stdout}'.trim();
  final script = '$root/.github/scripts/mac_task.sh';
  final apps = loadYaml(
    File('$root/.github/workflows/apps.yml').readAsStringSync(),
  ) as YamlMap;
  final steps =
      (((apps['jobs'] as YamlMap)['macos'] as YamlMap)['steps'] as YamlList)
          .cast<YamlMap>();

  /// The commands of the step [name] of the job macOS.
  String commandsOf(String name) =>
      '${steps.singleWhere((step) => step['name'] == name)['run']}'.trim();

  /// Runs the script for [task], where the calls that contain [fails] fail.
  ({int exitCode, String output, List<String> calls}) run({
    String task = 'macos',
    String fails = '',
    String flutter = '3.44.9',
  }) {
    final temp = Directory.systemTemp.createTempSync('mac_task_');
    try {
      for (final name in [
        'curl',
        'dart',
        'flutter',
        'gem',
        'ruby',
        'shasum',
        'sw_vers',
        'unzip',
      ]) {
        final file = File('${temp.path}/bin/$name')
          ..createSync(recursive: true)
          ..writeAsStringSync(_command.trimLeft());
        Process.runSync('chmod', ['+x', file.path]);
      }
      final flutterOfArchive = File('${temp.path}/work/flutter/bin/flutter')
        ..createSync(recursive: true)
        ..writeAsStringSync(_command.trimLeft());
      Process.runSync('chmod', ['+x', flutterOfArchive.path]);
      final log = File('${temp.path}/log')..createSync();
      final result = Process.runSync(
        'bash',
        [script, task],
        environment: {
          'PATH': '${temp.path}/bin:${Platform.environment['PATH']}',
          'LOG': log.path,
          'FAILS': fails,
          'RUNNER_TEMP': '${temp.path}/work',
          'FLUTTER_VERSION': flutter,
          'FLUTTER_SHA256': 'abc',
          'DART_SDK': '3.12.2',
        },
      );
      return (
        exitCode: result.exitCode,
        output: '${result.stdout}${result.stderr}',
        calls: log.readAsLinesSync(),
      );
    } finally {
      temp.deleteSync(recursive: true);
    }
  }

  test('the job macOS has no step that the script does not know', () {
    // The job is skipped once the script passed, so what a new step or a
    // value for a step checks has to go into mac_task.sh too.
    expect([
      for (final step in steps) step['name'] ?? step['uses'],
    ], [
      'actions/checkout@v7',
      'Setup Flutter',
      'Check the versions of the tools',
      // Of the image of GitHub, which this checks; that of our Mac is ours.
      'Check that Xcode is a final version',
      'Get the packages of the workspace',
      'Test the packages',
      'Test the tools',
      'Annotate the failed tests',
    ]);
    for (final name in ['Test the packages', 'Test the tools']) {
      final step = steps.singleWhere((step) => step['name'] == name);
      expect(step['env'], isNull, reason: name);
    }
    expect(
      ((apps['jobs'] as YamlMap)['macos'] as YamlMap)['env'],
      {
        'FLUTTER_SHA256': r'${{ inputs.macos_sha256 }}',
        'DEVELOPER_DIR': anything,
      },
    );
  });

  test('runs the tests of the job macOS, and then their annotations', () {
    final result = run();
    expect(result.exitCode, 0, reason: result.output);
    final calls = result.calls;
    expect(calls.sublist(calls.indexOf('dart pub get')), [
      'dart pub get',
      commandsOf('Test the packages'),
      commandsOf('Test the tools'),
      'dart tools/test_annotations.dart',
    ]);
  });

  test('takes the Flutter of the job, from the archive that the job takes', () {
    final text = File(script).readAsStringSync();
    for (final part in [
      r'flutter_infra_release/releases/stable/macos/flutter_macos_arm64_${FLUTTER_VERSION}-stable.zip',
      r'"$FLUTTER_SHA256  $archive" | shasum -a 256 -c -',
    ]) {
      expect(commandsOf('Setup Flutter'), contains(part));
      expect(text, contains(part));
    }
    expect(run(fails: 'shasum').exitCode, 3);
    expect(run(flutter: '3.44.8').exitCode, 3);
  });

  test('ends with 1 when tests failed, and runs the others all the same', () {
    for (final fails in ['melos exec', 'dart test tools']) {
      final result = run(fails: fails);
      expect(result.exitCode, 1, reason: fails);
      expect(result.calls, contains(commandsOf('Test the tools')));
      expect(result.calls.last, 'dart tools/test_annotations.dart');
    }
  });

  test('does not take a failure before the tests for a failed test', () {
    for (final fails in [
      'curl',
      'unzip',
      'flutter --version',
      // The tests that need the gem would skip themselves without it.
      'ruby -e',
      'pub get',
    ]) {
      final result = run(fails: fails);
      expect(result.exitCode, 3, reason: fails);
      expect(result.output, contains('The tests could not run'));
      expect(result.calls, isNot(contains(commandsOf('Test the tools'))));
    }
    expect(run(task: 'windows').exitCode, 3);
    expect(run(task: '').exitCode, 3);
  });
}
