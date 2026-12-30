@TestOn('vm')
library;

import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_github_actions/src/workflow.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'support/apps.dart';
import 'support/workflows.dart';

/// What stands for the choice of the developer where GitHub reads an
/// expression.
const _chosen = r'${{ inputs.environment }}';

/// [commands] of the role, each as its name and its command.
List<(String, String)> _commandsOf(List<CiCommand> commands) => [
      for (final command in commands) (command.name, command.command),
    ];

void main() {
  final apps = {
    'without the env role': withoutEnv,
    'with the env role and no keys': withEnv,
    'with the env role and keys': withKeys,
  };

  for (final MapEntry(key: name, value: modules) in apps.entries) {
    group('the workflow of an app $name', () {
      late String text;
      late YamlMap workflow;
      late CiPipeline pipeline;

      setUpAll(() async {
        final result = await renderedApp(modules);
        text = workflowTextOf(result);
        workflow = parsedWorkflow(text);
        pipeline = pipelineOf(result);
      });

      test('runs the checks of the role, in their order, on a push', () {
        final job = jobOf(workflow, 'checks');

        expect(job['if'], "github.event_name == 'push'");
        expect(
          runsOf(stepsOf(workflow, 'checks')),
          _commandsOf(pipeline.checks),
        );
      });

      test(
          'runs the preparation and the build of the role, in their order, '
          'on request, for the environment that the developer chose', () {
        final job = jobOf(workflow, 'build');
        final build = pipeline.build;

        expect(job['if'], "github.event_name == 'workflow_dispatch'");
        expect(job['environment'], _chosen);
        expect(runsOf(stepsOf(workflow, 'build')), [
          ..._commandsOf(build.prepare),
          (build.name, build.command.of(r'"$APP_ENVIRONMENT"')),
        ]);
      });

      test(
          'names a skipped job without an expression, which GitHub would '
          'show as it is on every push, and a run by its environment', () {
        final job = jobOf(workflow, 'build');

        expect(job['name'], 'Build for Android');
        expect(
          workflow['run-name'],
          r"${{ inputs.environment && format('Build for Android ({0})', "
          "inputs.environment) || '' }}",
        );
      });

      test('offers the environments of the role, the first by default', () {
        final on = workflow['on'] as YamlMap;
        final dispatch = on['workflow_dispatch'] as YamlMap;
        final input = (dispatch['inputs'] as YamlMap)['environment'] as YamlMap;
        final environments = pipeline.build.environments;

        expect(on['push'], {
          'branches': ['**'],
        });
        expect(input['type'], 'choice');
        expect(input['options'], environments);
        expect(input['default'], environments.first);
      });

      test(
          'gives the step of each command exactly the variables that it reads, '
          'and no other step or job any', () {
        final build = pipeline.build;

        expect(
          envsOf(stepsOf(workflow, 'checks')),
          envsFor(pipeline.checks),
        );
        expect(envsOf(stepsOf(workflow, 'build')), {
          ...envsFor(build.prepare),
          build.name: {'APP_ENVIRONMENT': _chosen},
        });
        expect(workflow.containsKey('env'), isFalse);
        for (final job in (workflow['jobs'] as YamlMap).values) {
          expect((job as YamlMap).containsKey('env'), isFalse);
        }
      });

      test('has no expression in a command, so that no value runs as code', () {
        for (final job in ['checks', 'build']) {
          for (final (name, command) in runsOf(stepsOf(workflow, job))) {
            expect(command, isNot(contains(r'${{')), reason: name);
          }
        }
      });

      test('pins each action to a full commit, with its tag in a comment', () {
        final lines = usesLinesOf(text);

        expect(lines, isNotEmpty);
        for (final line in lines) {
          expect(line, matches(pinnedAction));
        }
      });

      test('can do nothing but read the repository', () {
        expect(workflow['permissions'], {'contents': 'read'});
      });

      test('checks out and sets up what each job needs, before its commands',
          () {
        for (final job in ['checks', 'build']) {
          final steps = stepsOf(workflow, job);
          expect(stepOfAction(steps, 'actions/checkout'), steps.first);
          final flutter = stepOfAction(steps, 'subosito/flutter-action');
          expect(flutter['with'], {'channel': 'stable', 'cache': true});
          final firstRun = steps.indexWhere((s) => s.containsKey('run'));
          expect(steps.indexOf(flutter), lessThan(firstRun));
        }
        final java =
            stepOfAction(stepsOf(workflow, 'build'), 'actions/setup-java');
        expect(java['with'], {
          'distribution': 'temurin',
          'java-version': '17',
          'cache': 'gradle',
        });
      });

      test('keeps the file of the build, and fails when there is none', () {
        final steps = stepsOf(workflow, 'build');
        final upload = stepOfAction(steps, 'actions/upload-artifact');

        expect(steps.last, upload);
        expect(upload['with'], {
          'name': 'app-$_chosen-release',
          'path': pipeline.build.artifact.of(_chosen),
          'if-no-files-found': 'error',
        });
      });

      test(
          'cancels the run of an older push, and keeps a build from taking '
          'the place of a build of another environment that waits', () {
        final concurrency = workflow['concurrency'] as YamlMap;

        expect(concurrency['group'], contains(r'${{ github.ref }}'));
        expect(concurrency['group'], contains(r'${{ github.event_name }}'));
        expect(concurrency['group'], contains(_chosen));
        expect(
          concurrency['cancel-in-progress'],
          r"${{ github.event_name == 'push' }}",
        );
      });
    });
  }

  test(
      'gives the step that writes .env the keys of the modules of the app, '
      'and no other step a key', () async {
    final result = await renderedApp(withKeys);
    final workflow = parsedWorkflow(workflowTextOf(result));

    expect(envsOf(stepsOf(workflow, 'build')), {
      'Write .env from the variables of the environment': {
        'SHOP_APPLE_KEY': r'${{ vars.SHOP_APPLE_KEY }}',
        'SHOP_TERMS_URL': r'${{ vars.SHOP_TERMS_URL }}',
      },
      'Build the Android app': {'APP_ENVIRONMENT': _chosen},
    });
    expect(envsOf(stepsOf(workflow, 'checks')), isEmpty);
  });

  group('a command that YAML would read as something else', () {
    /// The commands of [pipeline] as the workflow has them, after YAML read
    /// the workflow, with what the job of the build puts in place of the
    /// environment.
    List<String> commandsRead(CiPipeline pipeline) {
      final workflow = parsedWorkflow(workflowOf(pipeline));
      return [
        for (final job in ['checks', 'build'])
          for (final (_, command) in runsOf(stepsOf(workflow, job))) command,
      ];
    }

    /// The commands of [pipeline], each as it has to run.
    List<String> commandsOf(CiPipeline pipeline) => [
          for (final command in pipeline.checks) command.command,
          for (final command in pipeline.build.prepare) command.command,
          pipeline.build.command.of(r'"$APP_ENVIRONMENT"'),
        ];

    for (final (what, arguments) in const [
      ('a word with a colon and a space', ['--note=a: b']),
      ('a word with a space and a hash', ['--note=a #b']),
      ('a word that ends with a colon', ['--note=a:']),
      ('two words and a quote', ['--dart-define-from-file', ".env's"]),
    ]) {
      test('stays as it is with $what among the tool arguments', () {
        final pipeline = pipelineWith(arguments);

        expect(commandsRead(pipeline), commandsOf(pipeline));
      });
    }

    test('keeps the command that starts with a bracket from being a list', () {
      final pipeline = pipelineWith(const []);
      final command = pipeline.checks.first.command;

      expect(command, startsWith('['));
      expect(commandsRead(pipeline), contains(command));
    });
  });
}
