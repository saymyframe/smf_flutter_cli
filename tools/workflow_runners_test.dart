// Checks that the tests of the workflows know the system of the runner of
// each job, whatever GitHub calls its image: an image of macOS may have the
// name of its Xcode, such as xcode-27, and a check of the jobs on macOS that
// reads only the labels with `macos` leaves such a job out without a word.
import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'workflow_runners.dart';

/// The system of the runner of a job with the line [runsOn].
RunnerSystem? _systemOf(String runsOn) =>
    runnerSystemOf(loadYaml('$runsOn\ntimeout-minutes: 5') as YamlMap);

/// The error of a runner that the tests of the workflows do not know, which
/// names it as [runner].
Matcher _unknown(String runner) => throwsA(
      isA<FormatException>().having(
        (error) => error.message,
        'message',
        allOf(
          startsWith('A job runs on $runner, and the tests of the workflows '),
          contains('runnerSystemOf in tools/workflow_runners.dart'),
        ),
      ),
    );

void main() {
  test('reads the system from the labels of the images of GitHub', () {
    for (final (label, system) in [
      ('ubuntu-latest', RunnerSystem.linux),
      ('ubuntu-26.04-arm', RunnerSystem.linux),
      ('windows-latest', RunnerSystem.windows),
      ('macos-latest', RunnerSystem.macos),
      ('macos-26', RunnerSystem.macos),
      ('xcode-27', RunnerSystem.macos),
      ('xcode-27-xlarge', RunnerSystem.macos),
    ]) {
      expect(_systemOf('runs-on: $label'), system, reason: label);
    }
  });

  test('finds no runner in a job that calls another workflow', () {
    expect(_systemOf('uses: ./.github/workflows/apps.yml'), isNull);
  });

  test('refuses a runner that it does not know rather than leave out its job',
      () {
    expect(() => _systemOf('runs-on: ios-28'), _unknown('ios-28'));
    expect(
      () => _systemOf(r'runs-on: ${{ matrix.os }}'),
      _unknown(r'${{ matrix.os }}'),
    );
    expect(
      () => _systemOf('runs-on: [ self-hosted, macOS ]'),
      _unknown('[self-hosted, macOS]'),
    );
  });

  test('knows the runner of each job of the workflows', () {
    final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
    final workflows = Directory('${'${top.stdout}'.trim()}/.github/workflows')
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.yml'));
    expect(workflows, isNotEmpty);

    for (final file in workflows) {
      final jobs =
          (loadYaml(file.readAsStringSync()) as YamlMap)['jobs'] as YamlMap;
      for (final MapEntry(:key, :value) in jobs.entries) {
        final job = value as YamlMap;
        expect(
          runnerSystemOf(job) == null,
          job.containsKey('uses'),
          reason: '${file.uri.pathSegments.last}, job $key',
        );
      }
    }
  });
}
