// Runs actionlint over the workflows of the module, for what GitHub refuses and
// a parse of its YAML does not see, such as a key that a job does not have or a
// context that does not exist where an expression reads it. A developer meets
// such a mistake only as an invalid workflow on the first push of the app, and
// one in the release only when it is time to release.
//
// It needs the binary of actionlint, so it runs only where SMF_ACTIONLINT has
// its path, as in the job of the checks of CI, which downloads the version that
// the workflow pins.
@TestOn('vm')
library;

import 'dart:io';

import 'package:smf_github_actions/smf_github_actions.dart';
import 'package:test/test.dart';

import 'support/apps.dart';

/// The settings of actionlint for the workflows of an app: the label of a
/// machine of GitHub that it does not know. It has a list of the labels in its
/// code, and takes any other for a mistake. An app gets no such file, since
/// GitHub knows its own labels.
const _config = '''
self-hosted-runner:
  labels:
    - xcode-27
''';

/// What actionlint says of [workflows], the texts of workflows by their paths
/// in an app, in a directory of its own, with [_config]. It checks with its own
/// rules alone, on every machine: it would also run shellcheck and pyflakes
/// when it finds them on the `PATH`, and the versions of those are not pinned.
/// The commands of the checks and of the build run for real in the jobs of the
/// apps.
Future<ProcessResult> _actionlint(
  String actionlint,
  Map<String, String> workflows,
) async {
  final directory = await Directory.systemTemp.createTemp('smf_actionlint');
  addTearDown(() => directory.delete(recursive: true));
  for (final MapEntry(key: path, value: text) in workflows.entries) {
    final file = await File('${directory.path}/$path').create(recursive: true);
    await file.writeAsString(text);
  }
  final config = File('${directory.path}/actionlint.yaml');
  await config.writeAsString(_config);
  return Process.run(
    actionlint,
    [
      '-no-color',
      '-config-file=${config.path}',
      '-shellcheck=',
      '-pyflakes=',
      ...workflows.keys,
    ],
    workingDirectory: directory.path,
  );
}

void main() {
  final actionlint = Platform.environment['SMF_ACTIONLINT'];

  group(
    'actionlint',
    skip: actionlint == null ? 'Set SMF_ACTIONLINT to its binary.' : null,
    () {
      final apps = {
        'without the env role': withoutEnv,
        'with the env role and no keys': withEnv,
        'with the env role and keys': withKeys,
      };
      for (final MapEntry(key: name, value: modules) in apps.entries) {
        test('takes the workflows of the app $name', () async {
          final app = await renderedApp(modules);
          final result = await _actionlint(actionlint!, {
            GithubActionsModule.workflowFile: workflowTextOf(app),
            GithubActionsModule.releaseWorkflowFile: releaseWorkflowTextOf(app),
          });

          expect(
            result.exitCode,
            0,
            reason: '${result.stdout}${result.stderr}',
          );
        });
      }

      // So that the tests above do not pass for want of a check, as with a
      // binary that runs and looks at nothing.
      test('refuses a key that a job of a workflow does not have', () async {
        final app = await renderedApp(withKeys);
        for (final (path, workflow) in [
          (GithubActionsModule.workflowFile, workflowTextOf(app)),
          (GithubActionsModule.releaseWorkflowFile, releaseWorkflowTextOf(app)),
        ]) {
          expect(workflow, contains('timeout-minutes:'));

          final result = await _actionlint(actionlint!, {
            path: workflow.replaceFirst('timeout-minutes:', 'timeout-minute:'),
          });

          expect(result.exitCode, 1, reason: '$path: ${result.stderr}');
          expect(result.stdout, contains('timeout-minute'), reason: path);
        }
      });
    },
  );
}
