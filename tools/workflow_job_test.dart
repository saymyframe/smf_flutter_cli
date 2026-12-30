// Tests tools/workflow_job.dart, from which .github/scripts/mac_task.sh takes
// the commands of the steps that it runs on our own Mac.
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'workflow_job.dart';

const _workflow = r'''
on:
  workflow_call:
jobs:
  first:
    env: &env
      DEVELOPER_DIR: /Applications/Xcode.app
    steps:
      - &packages
        name: Get the packages
        run: dart pub get
  second:
    env: *env
    steps:
      - *packages
      - name: Build
        timeout-minutes: 25
        env:
          APP: ${{ matrix.app }}
        run: |
          flutter build ios
          echo "застосунки é"
''';

void main() {
  test('gives a job with the steps and the env that another job has', () {
    expect(workflowJobOf(_workflow, 'second'), {
      'env': {'DEVELOPER_DIR': '/Applications/Xcode.app'},
      'steps': [
        {'name': 'Get the packages', 'run': 'dart pub get'},
        {
          'name': 'Build',
          'timeout-minutes': 25,
          'env': {'APP': r'${{ matrix.app }}'},
          'run': 'flutter build ios\necho "застосунки é"\n',
        },
      ],
    });
    expect(workflowJobOf(_workflow, 'third'), isNull);
  });

  group('the tool', () {
    final root =
        '${Process.runSync('git', ['rev-parse', '--show-toplevel']).stdout}'
            .trim();

    ProcessResult run(List<String> arguments) => Process.runSync(
          Platform.resolvedExecutable,
          ['tools/workflow_job.dart', ...arguments],
          workingDirectory: root,
          stdoutEncoding: utf8,
        );

    test('prints a job of mac.yml as one line of JSON', () {
      final result = run(['ios']);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final lines = const LineSplitter().convert('${result.stdout}');
      expect(
        jsonDecode(lines.single),
        workflowJobOf(
          File('$root/.github/workflows/mac.yml').readAsStringSync(),
          'ios',
        ),
      );
    });

    test('fails for a job that mac.yml does not have, and without one', () {
      for (final arguments in [
        ['iso'],
        <String>[],
      ]) {
        final result = run(arguments);
        expect(result.exitCode, 64);
        expect(result.stdout, isEmpty);
        expect(result.stderr, startsWith('Usage: '));
      }
    });
  });
}
