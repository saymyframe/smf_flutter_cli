// Checks which versions of Flutter .github/workflows/nightly.yml asks
// packages/smf_flutter_cli/tool/flutter_versions.dart for. A scheduled run
// takes those of its night, by the number of the run: with every version, it
// would hold all the runners that GitHub gives the organization until noon.
// A run by hand takes every version. Neither mistake would fail a run, so
// the test runs the step with a stand-in of dart.
import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// The step of nightly.yml with the id `versions`.
YamlMap _versionsStep() {
  final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
  final file = File(
    '${(top.stdout as String).trim()}/.github/workflows/nightly.yml',
  );
  final workflow = loadYaml(file.readAsStringSync()) as YamlMap;
  final jobs = workflow['jobs'] as YamlMap;
  final steps = (jobs['versions'] as YamlMap)['steps'] as YamlList;
  return steps.cast<YamlMap>().singleWhere((step) => step['id'] == 'versions');
}

/// Runs the step with [night] in its environment. The stand-in of dart
/// prints a matrix of two versions, or fails if [fails].
({int exitCode, List<String> arguments, Map<String, String> outputs}) _run(
  String night, {
  bool fails = false,
}) {
  final directory = Directory.systemTemp.createTempSync('nightly_workflow');
  try {
    final arguments = File('${directory.path}/arguments')..createSync();
    final output = File('${directory.path}/output')..createSync();
    final dart = File('${directory.path}/bin/dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('''
#!/bin/bash
printf '%s\\n' "\$@" > '${arguments.path}'
${fails ? 'exit 1' : ''}
echo '{"include":[{"flutter":"3.44.0"},{"flutter":"3.50.4"}]}'
''');
    Process.runSync('chmod', ['+x', dart.path]);
    final result = Process.runSync(
      'bash',
      ['-e', '-o', 'pipefail', '-c', _versionsStep()['run'] as String],
      environment: {
        'PATH': '${dart.parent.path}:${Platform.environment['PATH']}',
        'GITHUB_OUTPUT': output.path,
        'NIGHT': night,
      },
    );
    return (
      exitCode: result.exitCode,
      arguments: arguments.readAsLinesSync(),
      outputs: {
        for (final line in output.readAsLinesSync())
          line.split('=').first: line.substring(line.indexOf('=') + 1),
      },
    );
  } finally {
    directory.deleteSync(recursive: true);
  }
}

void main() {
  test('only a scheduled run has a night, the number of the run', () {
    expect(_versionsStep()['env'], {
      'NIGHT': r"${{ github.event_name == 'schedule' && github.run_number "
          "|| '' }}",
    });
  });

  test(
    'a scheduled run asks for the versions of its night, and a run by hand '
    'for every version',
    () {
      const tool = 'packages/smf_flutter_cli/tool/flutter_versions.dart';

      final scheduled = _run('93');
      final byHand = _run('');

      expect(scheduled.arguments, ['run', tool, '--night', '93']);
      expect(byHand.arguments, ['run', tool]);
      for (final run in [scheduled, byHand]) {
        expect(run.exitCode, 0);
        expect(run.outputs, {
          'matrix': '{"include":[{"flutter":"3.44.0"},{"flutter":"3.50.4"}]}',
          'latest': '3.50.4',
        });
      }
    },
    testOn: '!windows',
  );

  test(
    'the step fails, and gives no matrix, when the tool fails',
    () {
      final run = _run('93', fails: true);

      expect(run.exitCode, isNot(0));
      expect(run.outputs, isEmpty);
    },
    testOn: '!windows',
  );
}
