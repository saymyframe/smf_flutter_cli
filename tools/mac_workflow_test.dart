// Checks how .github/workflows/apps.yml has its jobs on macOS done.
//
// The jobs are in mac.yml, which runs in one of two ways:
// - the job SMF Mac Runner starts a run of it for each task of the plan, with
//   tools/mac_runner.dart, and asks our own Mac for the same task;
// - the job mac calls it for all tasks at once, when a run cannot ask our own
//   Mac, such as that of a pull request from a fork.
//
// Nobody sees a difference between the two in a green run. So the tests run
// the step of the plan and the script for each of its tasks, with a stand-in
// for gh, and compare what mac.yml gets from both. They also hold the two
// things that a mistake would cost most: a run that passes although no Mac did
// a task, and a token that may start and cancel runs, or the key of our own
// Mac, in a job that runs the code of dependencies. tools/mac_runner_test.dart
// tests the script itself.
@TestOn('!windows')
library;

import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'mac_runner.dart';
import 'workflow_runners.dart';

/// The command of the step that hands the tasks over.
const _command = 'dart tools/mac_runner.dart';

/// The key of our own Mac.
const _key = r'${{ secrets.MAC_CI_TOKEN }}';

/// The apps of the plan: three to build, two to start, and one for each of two
/// providers of the app entry. A name has what the shell would change.
const Map<String, Object> _plan = {
  'combinations': 'pairwise',
  'shards': ['1/1'],
  'apps': [r'every module (bloc, "a" $b)', 'every module (riverpod)', 'c'],
  'start': ['start (bloc)', "start (it's riverpod)"],
  'entries': ['entry (a)', 'entry (b)'],
};

/// The commit that shows the tasks of a run: the last one of the branch of a
/// pull request, or that of main, or none.
const _statusSha = 'github.event.pull_request.head.sha || '
    "(github.event_name == 'push' || github.event.inputs.pull_request) && "
    "github.sha || ''";

/// What the expressions of apps.yml are in a run of a pull request, but for
/// [_flags] and the outputs of its plan.
const Map<String, String> _run = {
  'inputs.flutter_version': '3.44.9',
  'inputs.dart_version': '3.12.2',
  'inputs.macos_sha256': 'cafe',
  'github.token': 'the token of the run',
  'secrets.MAC_CI_TOKEN': 'the key',
  'github.head_ref || github.ref_name': 'feat/topic',
  'github.sha': 'the merge',
  _statusSha: 'the head',
  'github.event.pull_request.number': '7',
  'github.run_id': '42',
  'github.run_attempt': '1',
};

/// The inputs of apps.yml that turn something on.
Map<String, String> _flags({required bool on, bool night = false}) => {
      'inputs.save_native_caches': '$on',
      'inputs.register_firebase_apps': '$on',
      'inputs.default_output': '$on',
      'inputs.night': '$night',
    };

/// The variables that run.yml of saymyframe/mac-ci gives
/// .github/scripts/mac_task.sh, by the inputs of a run that they come from.
/// That repository is private, so the names are here too.
const _variablesOfOwnMac = {
  'flutter_version': 'FLUTTER_VERSION',
  'flutter_sha256': 'FLUTTER_SHA256',
  'dart_version': 'DART_SDK',
  'app': 'APP',
  'start': 'START',
  'default_output': 'DEFAULT_OUTPUT',
  'register_firebase_apps': 'REGISTER_FIREBASE_APPS',
};

/// The keys that run.yml writes into the input of the script for a task, in
/// this order and each with a zero byte at its end.
const _keysOfOwnMac = {
  'ios': ['CI_APP_ENV', 'REVENUECAT_SECRET_KEY'],
  'ios-firebase': ['FIREBASE_SERVICE_ACCOUNT'],
};

/// The inputs of run.yml that no variable of the script has: which task it
/// runs, which commit the machine takes and whether that is one of ours, and
/// how long someone waits for the run, which has the request as its name.
const _otherInputsOfOwnMac = {
  'task',
  'sha',
  'pull_request',
  'start_before',
  'request',
};

/// An environment that notes which variables were asked for.
final class _Noted extends MapBase<String, String> {
  _Noted(this._variables);

  final Map<String, String> _variables;
  final asked = <String>{};

  @override
  String? operator [](Object? key) {
    asked.add('$key');
    return _variables[key];
  }

  @override
  Iterable<String> get keys => throw UnsupportedError('Asks for all.');

  @override
  void operator []=(String key, String value) => throw UnsupportedError(key);

  @override
  void clear() => throw UnsupportedError('clear');

  @override
  String? remove(Object? key) => throw UnsupportedError('$key');
}

void main() {
  final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
  final root = '${top.stdout}'.trim();
  final texts = {
    for (final entity in Directory('$root/.github/workflows').listSync())
      if (entity is File && entity.path.endsWith('.yml'))
        entity.uri.pathSegments.last: entity.readAsStringSync(),
  };
  final workflows = {
    for (final MapEntry(:key, :value) in texts.entries)
      key: loadYaml(value) as YamlMap,
  };
  final apps = workflows['apps.yml']!;
  final mac = workflows['mac.yml']!;
  final appsJobs = apps['jobs'] as YamlMap;
  final macJobs = mac['jobs'] as YamlMap;
  final runner = appsJobs['mac-runner'] as YamlMap;
  final call = appsJobs['mac'] as YamlMap;
  final race = _stepsOf(runner).singleWhere((step) => step['run'] == _command);
  final called = (mac['on'] as YamlMap)['workflow_call'] as YamlMap;
  final inputs = called['inputs'] as YamlMap;

  /// Runs the step of the plan for [plan], and returns its exit code, what it
  /// printed and what it wrote as its outputs.
  ({int exitCode, String printed, List<String> outputs}) runPlan(
    Map<String, Object> plan,
  ) {
    final temp = Directory.systemTemp.createTempSync('mac_workflow_');
    addTearDown(() => temp.deleteSync(recursive: true));
    final dart = File('${temp.path}/dart')
      ..writeAsStringSync('#!/usr/bin/env bash\nprintf "%s" "\$PLAN"\n');
    expect(Process.runSync('chmod', ['+x', dart.path]).exitCode, 0);
    final output = File('${temp.path}/output')..writeAsStringSync('');
    final step = _stepsOf(appsJobs['plan'] as YamlMap)
        .singleWhere((step) => step['id'] == 'plan');
    final result = Process.runSync(
      'bash',
      ['-e', '-c', '${step['run']}'],
      environment: {
        'PATH': '${temp.path}:${Platform.environment['PATH']}',
        'EVERY_COMBINATION': 'false',
        'GITHUB_OUTPUT': output.path,
        'PLAN': jsonEncode(plan),
      },
    );
    return (
      exitCode: result.exitCode,
      printed: '${result.stdout}${result.stderr}',
      outputs: output.readAsLinesSync(),
    );
  }

  /// The outputs of the plan for the apps of [_plan].
  Map<String, String> planned() {
    final (:exitCode, :printed, :outputs) = runPlan(_plan);
    expect(exitCode, 0, reason: printed);
    final written = {
      for (final line in outputs)
        line.substring(0, line.indexOf('=')):
            line.substring(line.indexOf('=') + 1),
    };
    // As the jobs that need the plan read them.
    return {
      for (final MapEntry(key: name, :value)
          in ((appsJobs['plan'] as YamlMap)['outputs'] as YamlMap).entries)
        'needs.plan.outputs.$name': _resolve('$value', {
          for (final MapEntry(:key, :value) in written.entries)
            'steps.plan.outputs.$key': value,
        }),
    };
  }

  /// What the step of the job SMF Mac Runner gives the script.
  Map<String, String> environmentIn(Map<String, String> context) => {
        for (final env in [apps['env'], race['env']])
          for (final MapEntry(:key, :value) in (env as YamlMap).entries)
            '$key': _resolve('$value', context),
        // GitHub itself gives each step this one.
        'GITHUB_REPOSITORY': 'saymyframe/smf_flutter_cli',
      };

  /// The name of the job of mac.yml that does [task], an item of the plan.
  String nameOf(Object? task) {
    final fields = task! as Map<String, Object?>;
    return '${(macJobs[fields['task']]! as YamlMap)['name']}'
        .replaceAll(
          r'${{ matrix.app || matrix.start }}',
          '${fields['app'] ?? fields['start']}',
        )
        .replaceAll(r'${{ matrix.app }}', '${fields['app']}');
  }

  /// The inputs of the runs that the step asks for with [context], of mac.yml
  /// and of run.yml for our own Mac, and the variables that the script read.
  /// Our own Mac does what it gets at once, and GitHub the rest.
  Future<
      ({
        List<Map<String, Object?>> github,
        List<Map<String, Object?>> ownMac,
        Set<String> read,
      })> raced(Map<String, String> context) async {
    final tasks =
        jsonDecode(context['needs.plan.outputs.mac_tasks']!) as List<Object?>;
    final github = <Map<String, Object?>>[];
    final ownMac = <Map<String, Object?>>[];
    final environment = _Noted(environmentIn(context));
    final said = <String>[];
    final exitCode = await runMacRunner(
      const [],
      Outside(
        environment: environment,
        workflow: () => texts['mac.yml']!,
        gh: (arguments, {required token, input}) async {
          final isOwnMac = arguments.any((word) => word.contains('/mac-ci/'));
          final runs = isOwnMac ? ownMac : github;
          expect(
            token,
            context[isOwnMac ? 'secrets.MAC_CI_TOKEN' : 'github.token'],
          );
          final path = arguments.lastWhere((word) => word.startsWith('repos/'));
          final Object answer;
          if (path.contains('/contents/')) {
            return (exitCode: 0, stdout: texts['mac.yml']!, stderr: '');
          }
          if (path.contains('/statuses/')) {
            return (exitCode: 0, stdout: '{}', stderr: '');
          }
          if (path.endsWith('/dispatches')) {
            final body = jsonDecode(input!) as Map<String, Object?>;
            runs.add(body['inputs']! as Map<String, Object?>);
            answer = {'workflow_run_id': runs.length};
          } else if (path.contains('/runs?')) {
            answer = {
              'workflow_runs': [
                for (final (index, run) in runs.indexed)
                  {
                    'id': index + 1,
                    'event': 'workflow_dispatch',
                    'display_title': '${run['request']}',
                    'status': 'completed',
                    'conclusion': 'success',
                  },
              ],
            };
          } else {
            // mac.yml got the tasks in their order.
            final run = int.parse(path.split('/').reversed.elementAt(1));
            answer = {
              'jobs': [
                {
                  'id': 1,
                  'name': isOwnMac ? 'Run the task' : nameOf(tasks[run - 1]),
                  'runner_name': 'a-mac',
                  'conclusion': 'success',
                  'steps': [
                    {'name': 'Tests passed', 'conclusion': 'success'},
                  ],
                },
              ],
            };
          }
          return (exitCode: 0, stdout: jsonEncode(answer), stderr: '');
        },
        now: DateTime.now,
        pause: (_) async {},
        say: said.add,
        output: (_, __) {},
        summarize: (_) {},
        isCancelled: () => false,
        markCancelled: () {},
      ),
    );
    expect(exitCode, 0, reason: said.join('\n'));
    return (github: github, ownMac: ownMac, read: environment.asked);
  }

  /// The runs of mac.yml that the step of the job SMF Mac Runner asks for, for
  /// each of the tasks [tasks] on its own, with what it says. The stand-in for
  /// gh refuses each, so that the script ends at once.
  Future<List<({YamlMap inputs, String ref, String said})>> handedOver(
    Map<String, String> context,
    List<Object?> tasks,
  ) async {
    final asked = <({YamlMap inputs, String ref, String said})>[];
    for (final task in tasks) {
      final environment = {
        ...environmentIn(context),
        'TASKS': jsonEncode([task]),
      };
      final bodies = <YamlMap>[];
      final said = <String>[];
      final outputs = <String>[];
      final exitCode = await runMacRunner(
        const [],
        Outside(
          environment: environment,
          workflow: () => texts['mac.yml']!,
          gh: (arguments, {required token, input}) async {
            if (arguments.any((word) => word.contains('/contents/'))) {
              return (exitCode: 0, stdout: texts['mac.yml']!, stderr: '');
            }
            if (arguments.any((word) => word.endsWith('mac.yml/dispatches'))) {
              expect(token, context['github.token']);
              bodies.add(loadYaml(input!) as YamlMap);
            }
            return (exitCode: 1, stdout: '', stderr: 'gh: No (HTTP 404)');
          },
          now: DateTime.now,
          pause: (_) async {},
          say: said.add,
          output: (name, value) => outputs.add('$name=$value'),
          summarize: (_) {},
          isCancelled: () => false,
          markCancelled: () {},
        ),
      );
      // GitHub took nothing, so the job mac has to do the tasks.
      expect(exitCode, 0, reason: said.join('\n'));
      expect(outputs, isEmpty);
      expect(bodies, hasLength(1), reason: said.join('\n'));
      asked.add(
        (
          inputs: bodies.single['inputs'] as YamlMap,
          ref: '${bodies.single['ref']}',
          said: said.join('\n'),
        ),
      );
    }
    return asked;
  }

  group('mac.yml', () {
    test('has the same inputs when a run is started as when it is called', () {
      final started = (mac['on'] as YamlMap)['workflow_dispatch'] as YamlMap;

      expect((mac['on'] as YamlMap).keys, {
        'workflow_call',
        'workflow_dispatch',
      });
      expect(started['inputs'], inputs);
      // What a run may do beyond its checks, only when it is told to.
      for (final MapEntry(key: name, value: input) in inputs.entries) {
        if ((input as YamlMap)['type'] == 'boolean') {
          expect(input['default'], isFalse, reason: '$name');
        }
      }
    });

    test('checks the commit that it is given, and reads nothing else of a run',
        () {
      const commit = r'${{ inputs.sha || github.sha }}';
      for (final MapEntry(key: job, :value) in macJobs.entries) {
        if (runnerSystemOf(value as YamlMap) != RunnerSystem.macos) continue;
        final checkout = _stepsOf(value).first;
        expect('${checkout['uses']}', startsWith('actions/checkout@'));
        expect(checkout['with'], {'ref': commit}, reason: '$job');
      }
      // The event, the ref and the commit of a run that SMF Mac Runner starts
      // are others than those of the run that calls the workflow.
      expect(
        [
          for (final text in _textsOf(mac))
            if (text != commit &&
                (RegExp(r'\bgithub\.').hasMatch(text) ||
                    RegExp(r'\bGITHUB_(SHA|REF|HEAD_REF|BASE_REF|EVENT)')
                        .hasMatch(text)))
              text,
        ],
        isEmpty,
      );
    });

    group('refuses a run without a task for a Mac:', () {
      final tasks = macJobs['tasks'] as YamlMap;
      final check = _stepsOf(tasks).first;
      final onMac = [
        for (final MapEntry(key: job, :value) in macJobs.entries)
          if (runnerSystemOf(value as YamlMap) == RunnerSystem.macos) '$job',
      ];

      int run(String tasks, {String ios = '[]', String entries = '[]'}) {
        final given = {
          'inputs.tasks': tasks,
          'inputs.apps_and_start': ios,
          'inputs.entries': entries,
        };
        final result = Process.runSync(
          'bash',
          ['-e', '-c', '${check['run']}'],
          environment: {
            for (final MapEntry(:key, :value)
                in (check['env'] as YamlMap).entries)
              '$key': _resolve('$value', given),
          },
        );
        final output = '${result.stdout}';
        expect(output.contains('::error::'), result.exitCode != 0);
        return result.exitCode;
      }

      test('the jobs on macOS run by the tasks, after the check', () {
        expect(onMac, ['macos', 'ios', 'ios-firebase']);
        for (final job in onMac) {
          final definition = macJobs[job] as YamlMap;
          expect(definition['needs'], 'tasks');
          expect(
            definition['if'],
            "contains(fromJSON(inputs.tasks), '$job')",
          );
        }
        // Nothing lets the run go on after the check failed.
        expect(runnerSystemOf(tasks), RunnerSystem.linux);
        expect(tasks.keys, isNot(contains('if')));
        expect(check.keys, isNot(contains('if')));
        expect(check.keys, isNot(contains('continue-on-error')));
      });

      test('it passes each task with its apps, and all of them', () {
        expect(run('["macos"]'), 0);
        expect(run('["ios"]', ios: '[{"app": "a"}, {"start": "b"}]'), 0);
        expect(run('["ios-firebase"]', entries: '["a"]'), 0);
        expect(
          run(jsonEncode(onMac), ios: '[{"start": "b"}]', entries: '["a"]'),
          0,
        );
      });

      test('it fails for no task, an unknown one, and one without an app', () {
        for (final tasks in [
          '',
          '[]',
          'macos',
          '"macos"',
          '{"macos": true}',
          '["macOS"]',
          '["macos", "tasks"]',
        ]) {
          expect(
            run(tasks, ios: '[{"app": "a"}]', entries: '["a"]'),
            isNot(0),
            reason: tasks,
          );
        }
        for (final apps in ['', '[]', '[{}]', '[{"app": ""}]']) {
          expect(
            run('["ios"]', ios: apps, entries: '["a"]'),
            isNot(0),
            reason: apps,
          );
        }
        for (final entries in ['', '[]', '[""]', '[null]']) {
          expect(
            run(
              '["macos", "ios-firebase"]',
              ios: '[{"app": "a"}]',
              entries: entries,
            ),
            isNot(0),
            reason: entries,
          );
        }
      });
    });

    group('checks the keys of a task that SMF Mac Runner hands over:', () {
      final step = _stepsOf(macJobs['tasks'] as YamlMap)
          .singleWhere((step) => '${step['if']}'.contains('inputs.request'));

      /// Runs the step for [tasks] in a repository that lacks [missing].
      ({int exitCode, String output}) run(String tasks, String missing) {
        final result = Process.runSync(
          'bash',
          ['-e', '-c', '${step['run']}'],
          environment: {
            for (final MapEntry(:key, :value)
                in (step['env'] as YamlMap).entries)
              '$key': _resolve('$value', {
                'inputs.tasks': tasks,
                for (final secret in _secretsIn(mac))
                  "secrets.$secret != ''": '${secret != missing}',
              }),
          },
        );
        return (exitCode: result.exitCode, output: '${result.stdout}');
      }

      test('it runs for these tasks alone', () {
        // The job mac calls the workflow for a fork, which has no key.
        expect(step['if'], "inputs.request != ''");
        expect((call['with'] as YamlMap).keys, isNot(contains('request')));
        expect(step.keys, isNot(contains('continue-on-error')));
      });

      test('it fails without a key that a job of the task reads', () {
        for (final task in ['macos', 'ios', 'ios-firebase']) {
          final keys = _secretsIn(macJobs[task]);
          expect(run('["$task"]', '').exitCode, 0, reason: task);
          for (final key in _secretsIn(mac)) {
            final (:exitCode, :output) = run('["$task"]', key);
            expect(
              exitCode,
              keys.contains(key) ? isNot(0) : 0,
              reason: '$task without $key',
            );
            expect(
              output,
              keys.contains(key) ? contains('no secret $key,') : isEmpty,
            );
          }
        }
        expect(run('["macos", "ios"]', 'CI_APP_ENV').exitCode, isNot(0));
      });
    });

    test('has the steps that apps.yml has too as they are there', () {
      // A YAML anchor holds within one file.
      Map<String, Set<String>> stepsOf(YamlMap workflow) {
        final steps = <String, Set<String>>{};
        for (final job in (workflow['jobs'] as YamlMap).values) {
          for (final step in _stepsOf(job as YamlMap)) {
            (steps['${step['name']}'] ??= {}).add(jsonEncode(step));
          }
        }
        return steps;
      }

      final (here, there) = (stepsOf(mac), stepsOf(apps));
      for (final name in [
        'Get the packages of the workspace',
        'Annotate the failed tests',
        'Delete the secret key of RevenueCat',
        'Delete the key of the service account',
      ]) {
        expect(here[name], hasLength(1), reason: name);
        expect(here[name], there[name], reason: name);
      }
      // The job here also has to go on after its first app failed.
      const install = 'Install the Firebase CLI and the FlutterFire CLI';
      Object? runOf(Set<String>? steps) =>
          (jsonDecode(steps!.single) as Map<String, Object?>)['run'];
      expect(runOf(here[install]), runOf(there[install]));
    });
  });

  group('SMF Mac Runner and the job mac', () {
    test(
        'give mac.yml the same inputs and secrets, and between them the tasks '
        'of SMF Mac Runner are all jobs on macOS of the plan', () async {
      final context = {..._run, ..._flags(on: true), ...planned()};
      final given = {
        for (final MapEntry(:key, :value) in (call['with'] as YamlMap).entries)
          '$key': _resolve('$value', context),
      };
      final tasks = jsonDecode(context['needs.plan.outputs.mac_tasks']!);
      expect(tasks, [
        {'task': 'macos'},
        {
          'task': 'ios',
          'app': r'every module (bloc, "a" $b)',
          'start': 'start (bloc)',
        },
        {
          'task': 'ios',
          'app': 'every module (riverpod)',
          'start': "start (it's riverpod)",
        },
        {'task': 'ios', 'app': 'c'},
        {'task': 'ios-firebase', 'app': 'entry (a)'},
        {'task': 'ios-firebase', 'app': 'entry (b)'},
      ]);
      expect(race['env'], containsPair('TASKS', _outputOf('mac_tasks')));

      final runs = await handedOver(context, tasks as List<Object?>);

      // The apps of all runs together are those of the call.
      List<Object?> all(String input) => [
            for (final run in runs)
              ...jsonDecode('${run.inputs[input]}') as List<Object?>,
          ];
      expect(all('tasks').toSet(), {...jsonDecode(given['tasks']!) as List});
      for (final list in ['apps_and_start', 'entries']) {
        expect(all(list), jsonDecode(given[list]!), reason: list);
      }
      // Every other input is the same, but for the name of the run, and both
      // give each input.
      const own = {'tasks', 'apps_and_start', 'entries', 'request'};
      expect({...given.keys, 'request'}, inputs.keys.toSet());
      for (final run in runs) {
        expect(run.inputs.keys.toSet(), inputs.keys.toSet());
        for (final input in inputs.keys.toSet().difference(own)) {
          expect(run.inputs[input], given[input], reason: '$input');
        }
        // GitHub takes the workflow from the branch of the pull request.
        expect(run.ref, 'feat/topic');
      }
      expect(given['sha'], 'the merge');
      // The script finds a run by the request in its name.
      expect(mac['run-name'], r'Mac: ${{ inputs.request }}');
      expect(runs.first.inputs['request'], '42/3.44.9/macos/1');
      // Each run asks for the job that the script looks for in it: it takes a
      // task as passed only by the name of that job.
      for (final (index, run) in runs.indexed) {
        expect(
          run.said,
          contains('${nameOf(tasks[index])}: GitHub does not start a run'),
        );
      }

      // A run of its own reads the secrets of the repository by their names.
      final secrets = (called['secrets'] as YamlMap).keys.toSet();
      expect(call['uses'], './.github/workflows/mac.yml');
      expect(call['secrets'], {
        for (final secret in secrets) secret: '\${{ secrets.$secret }}',
      });
      expect(_secretsIn(mac), secrets);
    });

    test('get no plan that leaves out a task for a Mac', () {
      for (final list in ['apps', 'start', 'entries']) {
        final (:exitCode, :printed, :outputs) =
            runPlan({..._plan, list: <String>[]});
        expect(exitCode, isNot(0), reason: list);
        expect(printed, contains('::error::The plan has no app'));
        expect(outputs, isEmpty);
      }
    });

    test('run in each Build, and in the nights that ask for Macs', () {
      final given = {
        for (final file in ['build.yml', 'nightly.yml'])
          file: ((workflows[file]!['jobs'] as YamlMap)['apps']
              as YamlMap)['with'] as YamlMap,
      };
      final input = (((apps['on'] as YamlMap)['workflow_call']
          as YamlMap)['inputs'] as YamlMap)['macos_and_windows'] as YamlMap;
      // Without them, CI would pass, and no Mac would have run anything.
      expect(input['default'], isTrue);
      expect(given['build.yml']!.keys, isNot(contains('macos_and_windows')));
      expect(
        given['nightly.yml']!['macos_and_windows'],
        r'${{ matrix.macos_and_windows }}',
      );
    });

    test('do what a run says, whatever it turns on', () async {
      for (final on in [true, false]) {
        final context = {..._run, ..._flags(on: on), ...planned()};
        final [run, ...] = (await raced(context)).github;
        for (final input in [
          'save_native_caches',
          'register_firebase_apps',
          'default_output',
        ]) {
          expect(run[input], '$on', reason: input);
          expect(
            _resolve('${(call['with'] as YamlMap)[input]}', context),
            '$on',
            reason: input,
          );
        }
      }
    });

    test('give the script what it reads, and nothing else', () async {
      final context = {..._run, ..._flags(on: true), ...planned()};
      final given = environmentIn(context).keys.toSet()
        // Of the whole workflow, for the jobs that take packages.
        ..remove('PUB_ENVIRONMENT');
      // A variable that is not there stops the script, or it turns something
      // off or sends less, which nobody would see.
      expect((await raced(context)).read, given);
    });

    test('leave to the job mac what SMF Mac Runner did not hand over', () {
      expect(call['needs'], ['plan', 'mac-runner']);
      expect(runner['outputs'], {
        'raced': '\${{ steps.${race['id']}.outputs.raced }}',
      });
      bool runs({
        String raced = '',
        String plan = 'success',
        String result = 'success',
        bool cancelled = false,
        bool systems = true,
      }) =>
          _holds('${call['if']}', {
            'cancelled()': cancelled,
            'inputs.macos_and_windows': systems,
            'needs.plan.result': plan,
            'needs.mac-runner.result': result,
            'needs.mac-runner.outputs.raced': raced,
          });
      expect(runs(), isTrue);
      expect(runs(raced: 'true'), isFalse);
      expect(runs(cancelled: true), isFalse);
      expect(runs(systems: false), isFalse);
      expect(runs(plan: 'failure'), isFalse);
      // When SMF Mac Runner failed, or got no runner, the run fails whatever
      // the job mac does. Once SMF Mac Runner runs again, it hands every task
      // over, also those that the job mac did.
      for (final result in ['failure', 'cancelled', 'skipped']) {
        expect(runs(result: result), isFalse, reason: result);
      }
    });

    test('wait for the plan, and SMF Mac Runner has the time for its limits',
        () {
      expect(runner['name'], 'SMF Mac Runner');
      expect(runner['needs'], 'plan');
      expect(runner['if'], 'inputs.macos_and_windows');
      expect(runnerSystemOf(runner), RunnerSystem.linux);
      final script = File('$root/tools/mac_runner.dart').readAsStringSync();
      final limit =
          RegExp(r'const _limit = Duration\(hours: (\d+), minutes: (\d+)\);')
              .firstMatch(script)!;
      final sweep = RegExp(r'const _sweepLimit = Duration\(minutes: (\d+)\);')
          .firstMatch(script)!;
      final last = RegExp(
        r'const _sweepWaitsUntil = Duration\(hours: (\d+), minutes: (\d+)\);',
      ).firstMatch(script)!;
      int minutesOf(Match time) =>
          int.parse(time[1]!) * 60 + int.parse(time[2]!);
      final minutes =
          max(minutesOf(limit), minutesOf(last)) + int.parse(sweep[1]!);
      // 10 minutes for the steps before, and for the requests that GitHub
      // leaves unanswered. GitHub ends a job after 6 hours, without the step
      // that cancels the runs.
      expect(
        runner['timeout-minutes'],
        allOf(greaterThanOrEqualTo(minutes + 10), lessThan(360)),
      );
    });

    test('cancel the open runs when the run is cancelled', () {
      final [checkout, dart, hand, cancel] = _stepsOf(runner);

      // A checkout or a Dart that failed is no failed test: without the output
      // raced, the job mac does the tasks.
      expect('${checkout['uses']}', startsWith('actions/checkout@'));
      expect('${dart['uses']}', startsWith('dart-lang/setup-dart@'));
      expect(dart['with'], {'sdk': r'${{ inputs.dart_version }}'});
      expect(checkout['continue-on-error'], isTrue);
      expect(dart['continue-on-error'], isTrue);
      expect(
        hand['if'],
        "steps.${checkout['id']}.outcome == 'success' && "
        "steps.${dart['id']}.outcome == 'success'",
      );
      expect(hand, race);
      expect(cancel['if'], 'cancelled()');
      expect(cancel['run'], '$_command cancel');
      expect(cancel['env'], race['env']);
    });

    test('of a nightly run alone let the runs of Build go first', () {
      YamlMap givenBy(String file) =>
          ((workflows[file]!['jobs'] as YamlMap)['apps'] as YamlMap)['with']
              as YamlMap;
      final input = (((apps['on'] as YamlMap)['workflow_call']
          as YamlMap)['inputs'] as YamlMap)['night'] as YamlMap;

      expect(race['env'], containsPair('NIGHT', r'${{ inputs.night }}'));
      expect(input['default'], isFalse);
      expect(givenBy('nightly.yml')['night'], isTrue);
      expect(givenBy('build.yml').keys, isNot(contains('night')));
    });

    test('show their statuses at the commit that a pull request shows', () {
      // Not at the merge, whose statuses nobody sees. A nightly run and a
      // Build by hand for no pull request give none.
      expect((race['env'] as YamlMap)['STATUS_SHA'], '\${{ $_statusSha }}');
    });
  });

  group('our own Mac', () {
    final script = '$root/.github/scripts/mac_task.sh';

    test('gets the tasks that mac_task.sh knows, as a Mac of GitHub gets them',
        () async {
      // The names in the last case of the script.
      final known = {
        for (final match
            in RegExp(r'^  ([a-z-]+)\)', multiLine: true).allMatches(
          File(script).readAsStringSync().split('\ncase "\$task" in\n').last,
        ))
          match[1]!,
      };
      expect(known, isNotEmpty);
      for (final (on, night) in [(true, false), (false, true)]) {
        final context = {
          ..._run,
          ..._flags(on: on, night: night),
          ...planned(),
        };
        final (:github, :ownMac, read: _) = await raced(context);

        final tasks = jsonDecode(context['needs.plan.outputs.mac_tasks']!)
            as List<Object?>;
        expect(
          [
            for (final run in ownMac)
              {
                for (final name in ['task', 'app', 'start'])
                  if (run[name] case final Object value) name: value,
              },
          ],
          tasks.where((task) => known.contains((task! as Map)['task'])),
        );
        for (final run in ownMac) {
          // GitHub refuses a run with an input that run.yml does not have.
          expect(
            {..._variablesOfOwnMac.keys, ..._otherInputsOfOwnMac},
            containsAll(run.keys),
          );
          final same =
              github.singleWhere((other) => other['request'] == run['request']);
          expect(run['sha'], same['sha']);
          expect(run['flutter_version'], same['flutter_version']);
          expect(run['flutter_sha256'], same['macos_sha256']);
          expect(run['dart_version'], same['dart_version']);
          // Only a task that needs one of these has it, so that a run.yml
          // without a new input still takes the others.
          expect(
            run['default_output'],
            run['task'] == 'ios' ? same['default_output'] : null,
          );
          expect(same['register_firebase_apps'], '$on');
          expect(
            run['register_firebase_apps'],
            run['task'] == 'ios-firebase' ? (on ? '1' : '0') : null,
          );
          // It tells run.yml that the commit is the merge of a branch of ours.
          expect(run['pull_request'], '7');
          // run.yml refuses a request of another form.
          expect(
            run['request'],
            matches(
              '^42/3\\.44\\.9/${run['task']}/[0-9]+${night ? '/night' : ''}\$',
            ),
          );
        }
      }
    });

    test('gives mac_task.sh what it needs, with each key of the job', () async {
      final temp = Directory.systemTemp.createTempSync('mac_workflow_');
      addTearDown(() => temp.deleteSync(recursive: true));
      final curl = File('${temp.path}/bin/curl')
        ..createSync(recursive: true)
        ..writeAsStringSync('#!/usr/bin/env bash\nexit 7\n');
      expect(Process.runSync('chmod', ['+x', curl.path]).exitCode, 0);

      // The last line of the script, which gets no further than to the
      // download of Flutter, since curl fails.
      String run(
        String task,
        Map<String, String> variables,
        List<String> keys,
      ) {
        final result = Process.runSync(
          'bash',
          [
            '-c',
            r'printf "%s\0" "${@:3}" | bash "$1" "$2"',
            'run',
            script,
            task,
            ...keys,
          ],
          environment: {
            'PATH': '${temp.path}/bin:${Platform.environment['PATH']}',
            'HOME': temp.path,
            'RUNNER_TEMP': temp.path,
            for (final name in _variablesOfOwnMac.values) name: '',
            ...variables,
          },
        );
        // None of this is a failed test.
        expect(result.exitCode, 3, reason: '${result.stderr}');
        return '${result.stdout}'.trim().split('\n').last;
      }

      const ready = 'The tests could not run: Flutter could not be set up.';
      final context = {..._run, ..._flags(on: true), ...planned()};
      for (final inputs in (await raced(context)).ownMac) {
        final task = '${inputs['task']}';
        final keys = _keysOfOwnMac[task] ?? const [];
        expect(_secretsIn(macJobs[task]), keys.toSet(), reason: task);
        final variables = {
          for (final MapEntry(key: input, value: name)
              in _variablesOfOwnMac.entries)
            if (inputs[input] case final Object value) name: '$value',
        };
        List<String> given({String? without}) => [
              for (final key in keys) key == without ? '' : 'no-key',
            ];
        expect(run(task, variables, given()), ready);
        // Without a secret that the job has, the task would test less.
        for (final key in keys) {
          expect(
            run(task, variables, given(without: key)),
            'The tests could not run: the task $task got no key $key.',
          );
        }
      }
    });
  });

  test('no job or step may fail unseen, but for those with a reason', () {
    // With continue-on-error, a failed test would leave CI green.
    const known = {
      'apps.yml, android, Build the app with every module as a release app '
          'for the emulator, for the cache of Gradle': 'It only fills a cache.',
      'apps.yml, mac-runner, actions/checkout@v7':
          'The job mac does the tasks then.',
      'apps.yml, mac-runner, dart-lang/setup-dart@v1':
          'The job mac does the tasks then.',
    };
    expect(
      [
        for (final file in ['apps.yml', 'mac.yml', 'build.yml', 'nightly.yml'])
          for (final MapEntry(key: job, :value)
              in (workflows[file]!['jobs'] as YamlMap).entries) ...[
            if ((value as YamlMap).containsKey('continue-on-error'))
              '$file, $job',
            for (final step in _stepsOf(value))
              if (step.containsKey('continue-on-error'))
                '$file, $job, ${step['name'] ?? step['uses']}',
          ],
      ],
      known.keys,
    );
  });

  group('the tokens', () {
    test('of SMF Mac Runner are the two that it needs, in its two steps', () {
      expect(_secretsIn(runner), {'MAC_CI_TOKEN'});
      for (final step in _stepsOf(runner)) {
        final env = step['env'] as YamlMap?;
        expect(
          [env?['GH_TOKEN'], env?['MAC_CI_TOKEN']],
          step.containsKey('run')
              ? [r'${{ github.token }}', _key]
              : [null, null],
        );
      }
      // Without these steps, no token is left.
      final others = [
        for (final MapEntry(:key, :value) in runner.entries)
          if (key != 'steps') ..._textsOf(value),
      ];
      expect(others.where((text) => text.contains('secrets.')), isEmpty);
      expect(others.where((text) => text.contains('.token')), isEmpty);
    });

    test('of our own Mac reach no other job', () {
      final uses = [
        for (final MapEntry(key: file, value: workflow) in workflows.entries)
          for (final MapEntry(key: job, :value)
              in (workflow['jobs'] as YamlMap).entries)
            if (_secretsIn(value).contains('MAC_CI_TOKEN')) '$file, $job',
      ]..sort();
      expect(uses, [
        'apps.yml, mac-runner',
        'build.yml, apps',
        'nightly.yml, apps',
      ]);
      // These two only pass it on to apps.yml.
      for (final file in ['build.yml', 'nightly.yml']) {
        final job = (workflows[file]!['jobs'] as YamlMap)['apps'] as YamlMap;
        expect(job['uses'], './.github/workflows/apps.yml');
        expect(job['secrets'], containsPair('MAC_CI_TOKEN', _key));
      }
      // Nothing hands over secrets without their names.
      for (final MapEntry(key: file, value: workflow) in workflows.entries) {
        for (final text in _textsOf(workflow)) {
          expect(text, isNot('inherit'), reason: file);
          expect(
            RegExp(r'\bsecrets\b(?!\.)').hasMatch(
              RegExp(r'\$\{\{.*?\}\}')
                  .allMatches(text)
                  .map((match) => match[0])
                  .join(),
            ),
            isFalse,
            reason: '$file: $text',
          );
        }
      }
    });

    test('may start and cancel runs in the jobs that do so alone', () {
      final writing = {
        for (final MapEntry(key: file, value: workflow) in workflows.entries)
          for (final MapEntry(key: job, :value)
              in (workflow['jobs'] as YamlMap).entries)
            if ((value as YamlMap)['permissions'] case final Object permissions
                when '$permissions'.contains('write'))
              '$file, $job': permissions,
      };
      const all = {
        'contents': 'read',
        'actions': 'write',
        'statuses': 'write',
      };
      const alone = {'actions': 'write'};
      expect(writing, {
        'apps.yml, mac-runner': all,
        // They give apps.yml what its job asks for, and the top of apps.yml
        // gives each other job there contents: read.
        'build.yml, apps': all,
        'nightly.yml, apps': all,
        'build.yml, native-caches': alone,
        'requeue.yml, requeue': alone,
        'retarget.yml, build': alone,
      });
      for (final file in ['apps.yml', 'mac.yml']) {
        expect(
          workflows[file]!['permissions'],
          {'contents': 'read'},
          reason: file,
        );
      }
    });
  });
}

/// An output of the plan, as a job that needs it reads it.
String _outputOf(String name) => '\${{ needs.plan.outputs.$name }}';

List<YamlMap> _stepsOf(YamlMap job) => [
      for (final step in job['steps'] as YamlList? ?? YamlList())
        step as YamlMap,
    ];

/// Every text of [node], a part of a workflow, without its comments.
Iterable<String> _textsOf(Object? node) => switch (node) {
      final YamlMap map => map.values.expand(_textsOf),
      final YamlList list => list.expand(_textsOf),
      null => const [],
      final value => ['$value'],
    };

/// The names of the secrets that [node], a part of a workflow, reads.
Set<String> _secretsIn(Object? node) => {
      for (final text in _textsOf(node))
        for (final match in RegExp(r'\bsecrets\.(\w+)').allMatches(text))
          match[1]!,
    };

/// [text] with the value in [context] of each of its expressions. Throws on
/// an expression that is not there.
String _resolve(String text, Map<String, String> context) =>
    text.replaceAllMapped(
      RegExp(r'\$\{\{(.*?)\}\}'),
      (match) =>
          context[match[1]!.trim()] ??
          (throw FormatException('No value for ${match[0]}')),
    );

/// Whether [condition], the `if` of a job, holds with [values]: terms joined
/// by `&&`, each a value, one with a `!` before it, or a comparison with a
/// text. Throws on any other.
bool _holds(String condition, Map<String, Object> values) => condition
        .replaceFirst(r'${{', '')
        .replaceFirst(RegExp(r'\}\}$'), '')
        .split('&&')
        .every((term) {
      final match = RegExp(r"^(!?)([\w.()-]+)(?: ([!=]=) '(\w+)')?$")
          .firstMatch(term.trim());
      final value = values[match?[2]];
      if (match == null || value == null) {
        throw FormatException('Cannot read $term');
      }
      return switch (match[3]) {
        '==' => value == match[4],
        '!=' => value != match[4],
        _ => match[1] == '!' ? !(value as bool) : value as bool,
      };
    });
