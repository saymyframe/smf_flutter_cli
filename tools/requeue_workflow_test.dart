// Checks that CI queues again the jobs that got no runner of GitHub.
//
// GitHub has fewer macOS runners than the jobs that ask for them, and
// cancels a job that got none, although none of its steps ran. The run then
// fails, so CI is red without a failed test. A workflow that runs once a run
// is completed, .github/workflows/requeue.yml, queues such jobs again:
// - it listens to every workflow that runs jobs on macOS, itself or through
//   a reusable workflow, by a name that a workflow has, but not to mac.yml,
//   whose runs tools/mac_runner.dart starts, waits for and starts again;
// - its script takes what the event says from the environment, as the
//   branch of a pull request from a fork may have any name.
//
// The tests run its step with a stand-in for gh, which answers as GitHub
// does. When each job of a run that did not pass got no runner, but for CI,
// which sums up the others, the step queues these jobs again: at once the
// first time, half an hour later each further time, until the run had eight
// attempts. So it does when the job SMF Mac Runner says that no test failed,
// but that a task has no result. A run stays as it is when a job failed on a
// runner, when a newer run or cancel.yml cancelled it, when a newer run of
// the branch took its place, whose run the queued jobs would cancel, when its
// pull request is closed, and when someone ran the jobs again in the
// meantime.
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'mac_runner.dart' show noResult;
import 'workflow_runners.dart';

/// The endpoint that queues the jobs of a run again that did not pass.
const _rerun = '/rerun-failed-jobs';

/// The workflows whose runs a job of another workflow starts and waits for,
/// with the command of that job. It starts a run again that got no runner, so
/// a second one, which queued its jobs again, would do the same work on a Mac
/// once more.
const _waitedFor = {'mac.yml': 'dart tools/mac_runner.dart'};

/// The problems of the requeueing in [workflows], the texts of the workflows
/// of GitHub Actions by the names of their files.
List<String> requeueProblemsOf(Map<String, String> workflows) {
  final roots = {
    for (final MapEntry(:key, :value) in workflows.entries)
      key: loadYaml(value) as YamlMap,
  };
  final names = {
    for (final MapEntry(:key, :value) in roots.entries)
      key: '${value['name'] ?? key}',
  };
  final problems = <String>[];
  final heard = <String>{};
  for (final MapEntry(key: file, value: root) in roots.entries) {
    if (!_stepsOf(root).any(_requeues)) continue;
    final event = switch (root['on']) {
      {'workflow_run': final YamlMap event} => event,
      _ => YamlMap(),
    };
    final types = event['types'];
    if (types is! YamlList || types.length != 1 || types[0] != 'completed') {
      problems.add(_notOnCompleted(file));
      continue;
    }
    for (final name in event['workflows'] as YamlList? ?? YamlList()) {
      heard.add('$name');
      if (!names.containsValue('$name')) problems.add(_unknown(file, '$name'));
    }
    if (_stepsOf(root).any((step) => '${step['run']}'.contains(r'${{'))) {
      problems.add(_expression(file));
    }
  }
  return [
    ...problems,
    for (final MapEntry(key: file, value: root) in roots.entries)
      if (_startsByItself(root) && _runsOnMac(file, roots))
        if (_isWaitedFor(file, roots)) ...[
          if (heard.contains(names[file])) _twice(file),
        ] else if (!heard.contains(names[file]))
          _unheard(file),
  ];
}

/// Whether [file], one of [workflows], is one of [_waitedFor]: a job of
/// another workflow runs the command, and nothing else than a workflow or a
/// run by hand starts it.
bool _isWaitedFor(String file, Map<String, YamlMap> workflows) {
  final on = workflows[file]!['on'];
  return on is YamlMap &&
      on.keys.every(const {'workflow_call', 'workflow_dispatch'}.contains) &&
      workflows.entries.any(
        (other) =>
            other.key != file &&
            _stepsOf(other.value)
                .any((step) => '${step['run']}'.trim() == _waitedFor[file]),
      );
}

/// The steps of the jobs of [workflow].
List<YamlMap> _stepsOf(YamlMap workflow) => [
      for (final job in (workflow['jobs'] as YamlMap? ?? YamlMap()).values)
        ...((job as YamlMap)['steps'] as YamlList? ?? YamlList())
            .cast<YamlMap>(),
    ];

bool _requeues(YamlMap step) => '${step['run']}'.contains(_rerun);

/// Whether something else than another workflow starts [workflow].
bool _startsByItself(YamlMap workflow) => switch (workflow['on']) {
      final YamlMap on => on.keys.any((event) => event != 'workflow_call'),
      final YamlList on => on.any((event) => event != 'workflow_call'),
      final on => on != 'workflow_call',
    };

/// Whether a job of [file], one of [workflows], runs on macOS, or a job of a
/// workflow of the repository that it calls.
bool _runsOnMac(String file, Map<String, YamlMap> workflows) {
  const local = './.github/workflows/';
  final jobs = workflows[file]?['jobs'] as YamlMap? ?? YamlMap();
  return jobs.values.cast<YamlMap>().any((job) {
    final uses = '${job['uses'] ?? ''}';
    return runnerSystemOf(job) == RunnerSystem.macos ||
        uses.startsWith(local) &&
            _runsOnMac(uses.substring(local.length), workflows);
  });
}

String _notOnCompleted(String file) =>
    '$file queues jobs again, but does not run on workflow_run with '
    'types: [ completed ].';

String _unknown(String file, String name) =>
    '$file waits for the runs of $name, but no workflow has this name.';

String _expression(String file) =>
    '$file has an expression in a script. It runs from main with a token '
    'that may start runs, also for a pull request from a fork, whose branch '
    'may have any name: give the script the value through env.';

String _unheard(String file) =>
    '$file runs jobs on macOS, but no workflow queues them again when GitHub '
    'has no runner for them, so its run ends red without a failed test: add '
    'its name to the workflows of requeue.yml.';

String _twice(String file) =>
    '$file is among the workflows of requeue.yml, but the job that starts its '
    'runs, with `${_waitedFor[file]}`, starts one again that got no runner: '
    'two runs would do one task.';

const _repository = 'saymyframe/smf_flutter_cli';

/// What GitHub writes on a job that got no runner.
const _noRunner = 'The job was not acquired by Runner of type hosted even '
    'after multiple attempts';

/// What GitHub writes on each job of a run that a newer one cancelled.
const _superseded =
    'Canceling since a higher priority waiting request for build-42 exists';

/// A check run of a job, as GraphQL gives it, whose [latest] tells whether
/// it is of the last attempt of its run.
Map<String, Object?> _job(
  String name,
  String conclusion, [
  List<String> messages = const [],
  bool latest = true,
]) =>
    {
      'name': name,
      'conclusion': conclusion,
      'latest': latest,
      'annotations': {
        'nodes': [
          for (final message in messages) {'message': message},
        ],
      },
    };

/// What GitHub writes on a job on macOS while it waits for a runner.
const _capacity = 'Due to capacity constraints, jobs targeting macOS arm64 '
    'runners may experience longer queue times.';

/// A job on macOS that got no runner.
Map<String, Object?> _lost(String name) =>
    _job(name, 'CANCELLED', [_noRunner, _capacity]);

/// The job CI of build.yml, which failed because another job did.
final Map<String, Object?> _ci =
    _job('CI', 'FAILURE', ['Process completed with exit code 1.']);

/// A run of a workflow as the event workflow_run and the REST API give it:
/// by default the first attempt of the run 7 of Build of the pull request
/// of the branch topic, which failed.
Map<String, Object?> _run({
  int number = 7,
  int attempt = 1,
  String event = 'pull_request',
  String status = 'completed',
  String conclusion = 'failure',
  String branch = 'topic',
  String sha = 'aaa',
  String owner = 'saymyframe',
}) =>
    {
      'id': 1000 + number,
      'run_number': number,
      'run_attempt': attempt,
      'event': event,
      'status': status,
      'conclusion': conclusion,
      'workflow_id': 5,
      'check_suite_node_id': 'CS_$number',
      'head_sha': sha,
      'head_branch': branch,
      'head_repository': {
        'full_name': '$owner/smf_flutter_cli',
        'owner': {'login': owner},
      },
      'html_url': 'https://github.com/$_repository/actions/runs/$number',
    };

/// A pull request of [branch], as the REST API gives it.
Map<String, Object?> _pullRequest({
  String state = 'open',
  String branch = 'topic',
  String sha = 'aaa',
  String owner = 'saymyframe',
}) =>
    {
      'state': state,
      'head': {
        'ref': branch,
        'sha': sha,
        'repo': {
          'owner': {'login': owner},
        },
      },
    };

/// A stand-in for gh that notes each call in `$LOG` and answers `gh api`
/// from the files of `$ANSWERS` through its `--jq`, as GitHub does: a query
/// of check runs with those of its conclusions, of the last attempt with
/// `checkType: LATEST`, the pull requests of its head and state, and the
/// runs of its branch. The first `$FAILURES` calls fail with 502, and each
/// POST when `$REFUSED` is set.
const _gh = r'''
#!/usr/bin/env bash
{ printf 'gh'; printf ' %s' "$@" | tr '\n' ' '; printf '\n'; } >> "$LOG"
if [ "$(grep -c '^gh' "$LOG")" -le "$FAILURES" ]; then
  echo 'gh: Server Error (HTTP 502)' >&2
  exit 1
fi
shift
method=GET path= filter=. query= head= state=open branch=
while [ $# -gt 0 ]; do
  case "$1" in
    --method) method="$2"; shift ;;
    --jq) filter="$2"; shift ;;
    -f)
      case "$2" in
        query=*) query="${2#query=}" ;;
        head=*) head="${2#head=}" ;;
        state=*) state="${2#state=}" ;;
        branch=*) branch="${2#branch=}" ;;
      esac
      shift
      ;;
    *) path="$1" ;;
  esac
  shift
done
if [ "$method" = POST ]; then
  if [ -n "$REFUSED" ]; then
    echo 'gh: This workflow is already running (HTTP 403)' >&2
    exit 1
  fi
  exit 0
fi
case "$path" in
  graphql)
    jq --arg query "$query" '{data: {node: {checkRuns: {nodes: [.[]
      | select(.latest or ($query | contains("checkType: LATEST") | not))
      | select(.conclusion as $conclusion | $query | contains($conclusion))]}}}}' \
      "$ANSWERS/jobs.json" ;;
  */pulls)
    jq --arg head "$head" --arg state "$state" '[.[]
      | select("\(.head.repo.owner.login):\(.head.ref)" == $head)
      | select($state == "all" or .state == $state)]' \
      "$ANSWERS/pull_requests.json" ;;
  */actions/workflows/5/runs)
    jq --arg branch "$branch" '{workflow_runs: [.[]
      | select(.head_branch == $branch)] | sort_by(-.run_number)}' \
      "$ANSWERS/runs.json" ;;
  */actions/runs/1007) cat "$ANSWERS/run.json" ;;
  *) echo "gh: Not Found (HTTP 404): $path" >&2; exit 1 ;;
esac | jq -r "$filter"
''';

/// A stand-in for sleep that notes the time in `$LOG`.
const _sleep = r'''
#!/usr/bin/env bash
echo "sleep $1" >> "$LOG"
''';

/// What a workflow did once a run was completed: whether its job ran, and
/// then the exit code and the output of its step, the seconds that it slept
/// and the calls of gh with POST.
typedef _Result = ({
  bool ran,
  int exitCode,
  String output,
  List<int> slept,
  List<String> posts,
});

/// Whether [condition], the `if` of the job, holds for [run]. It reads
/// comparisons of a value of `github.event.workflow_run` with a text or a
/// number, joined by `&&`, and throws on any other.
bool _holds(String condition, Map<String, Object?> run) => condition
        .replaceFirst(r'${{', '')
        .replaceFirst(RegExp(r'\}\}$'), '')
        .split('&&')
        .every((comparison) {
      final match = RegExp(
        r"^github\.event\.workflow_run\.(\w+) (?:== '(\w+)'|< (\d+))$",
      ).firstMatch(comparison.trim());
      if (match == null) throw FormatException('Cannot read $comparison');
      final value = run[match[1]];
      return match[2] != null
          ? value == match[2]
          : (value! as int) < int.parse(match[3]!);
    });

/// Runs the job of [workflow], the text of requeue.yml, for the event that
/// [run] is completed, with stand-ins for gh and sleep: GitHub has [jobs],
/// the check runs of the run, [pullRequests], [others], the runs of the
/// workflow next to [run], and gives [now] for the run once the script asks
/// for it, by default the run as it was. The first [failures] calls of gh
/// fail, and with [refused] GitHub refuses to queue the jobs.
_Result _runRequeue(
  String workflow, {
  required List<Map<String, Object?>> jobs,
  Map<String, Object?>? run,
  Map<String, Object?>? now,
  List<Map<String, Object?>>? pullRequests,
  List<Map<String, Object?>> others = const [],
  int failures = 0,
  bool refused = false,
}) {
  final completed = run ?? _run();
  final job = ((loadYaml(workflow) as YamlMap)['jobs'] as YamlMap).values.single
      as YamlMap;
  if (!_holds('${job['if']}', completed)) {
    return (ran: false, exitCode: 0, output: '', slept: [], posts: []);
  }
  final step = (job['steps'] as YamlList).single as YamlMap;
  Object? valueOf(String expression) {
    if (expression == 'github.token') return 'token';
    const event = 'github.event.workflow_run.';
    if (!expression.startsWith(event)) {
      throw FormatException('Cannot read $expression');
    }
    return expression.substring(event.length).split('.').fold<Object?>(
          completed,
          (value, key) => (value! as Map<String, Object?>)[key],
        );
  }

  final directory = Directory.systemTemp.createTempSync('requeue_');
  try {
    for (final (name, text) in [('gh', _gh), ('sleep', _sleep)]) {
      final file = File('${directory.path}/bin/$name')
        ..createSync(recursive: true)
        ..writeAsStringSync(text);
      Process.runSync('chmod', ['+x', file.path]);
    }
    for (final MapEntry(:key, :value) in {
      'jobs': jobs,
      'run': now ?? completed,
      'runs': [completed, ...others],
      'pull_requests': pullRequests ?? [_pullRequest()],
    }.entries) {
      File('${directory.path}/$key.json').writeAsStringSync(jsonEncode(value));
    }
    final log = File('${directory.path}/log')..createSync();
    // As GitHub runs a script on Linux.
    final result = Process.runSync(
      'bash',
      ['-e', '-c', step['run'] as String],
      environment: {
        'PATH': '${directory.path}/bin:${Platform.environment['PATH']}',
        'LOG': log.path,
        'ANSWERS': directory.path,
        'FAILURES': '$failures',
        'REFUSED': refused ? '1' : '',
        'GITHUB_REPOSITORY': _repository,
        for (final MapEntry(:key, :value) in (step['env'] as YamlMap).entries)
          '$key': '$value'.replaceAllMapped(
            RegExp(r'\$\{\{ (.*?) \}\}'),
            (match) => '${valueOf(match[1]!) ?? ''}',
          ),
      },
    );
    final lines = log.readAsLinesSync();
    return (
      ran: true,
      exitCode: result.exitCode,
      output: '${result.stdout}${result.stderr}',
      slept: [
        for (final line in lines)
          if (line.startsWith('sleep ')) int.parse(line.substring(6)),
      ],
      posts: [
        for (final line in lines)
          if (line.contains('--method POST')) line,
      ],
    );
  } finally {
    directory.deleteSync(recursive: true);
  }
}

/// Matches a result that queued the jobs of the run 1007 again, once.
final Matcher _queued = isA<_Result>()
    .having((result) => result.exitCode, 'exit code', 0)
    .having((result) => result.posts, 'posts', [
  'gh api --method POST repos/$_repository/actions/runs/1007$_rerun',
]);

/// Matches a result that left the run as it is and said [why].
Matcher _left(String why) => isA<_Result>()
    .having((result) => result.exitCode, 'exit code', 0)
    .having((result) => result.output, 'output', contains(why))
    .having((result) => result.posts, 'posts', isEmpty);

/// Matches a result without a run of the job.
final Matcher _notRun =
    isA<_Result>().having((result) => result.ran, 'ran', isFalse);

void main() {
  final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
  final root = '${top.stdout}'.trim();
  final workflows = {
    for (final entity in Directory('$root/.github/workflows').listSync())
      if (entity is File && entity.path.endsWith('.yml'))
        entity.uri.pathSegments.last: entity.readAsStringSync(),
  };

  test('a workflow queues again the jobs of each workflow that uses macOS', () {
    expect(requeueProblemsOf(workflows), isEmpty);
    expect(
      requeueProblemsOf({...workflows}..remove('requeue.yml')),
      unorderedEquals([_unheard('build.yml'), _unheard('nightly.yml')]),
    );
  });

  group('the check of the workflows', () {
    const apps = '''
on:
  workflow_call:
jobs:
  ios:
    runs-on: macos-26
''';
    const build = '''
name: Build
on: push
jobs:
  apps:
    uses: ./.github/workflows/apps.yml
''';
    const requeue = r'''
name: Requeue
on:
  workflow_run:
    workflows: [ Build ]
    types: [ completed ]
jobs:
  requeue:
    runs-on: ubuntu-latest
    steps:
      - run: gh api --method POST "repos/x/actions/runs/$RUN_ID/rerun-failed-jobs"
''';
    const all = {'apps.yml': apps, 'build.yml': build, 'requeue.yml': requeue};

    test('passes when it hears of every workflow with jobs on macOS', () {
      expect(requeueProblemsOf(all), isEmpty);
      expect(
        requeueProblemsOf({
          ...all,
          'lint.yml': 'on: push\njobs:\n  a:\n    runs-on: ubuntu-latest\n',
        }),
        isEmpty,
      );
    });

    test('finds a workflow with jobs on macOS that it does not hear of', () {
      for (final label in ['macos-26', 'xcode-27']) {
        expect(
          requeueProblemsOf({
            ...all,
            'mac.yml': 'on: [push]\njobs:\n  a:\n    runs-on: $label\n',
          }),
          [_unheard('mac.yml')],
          reason: label,
        );
      }
    });

    test('passes mac.yml only while a job starts its runs and waits', () {
      const mac = '''
name: Mac
on:
  workflow_call:
  workflow_dispatch:
jobs:
  ios:
    runs-on: macos-26
''';
      const waits = '''
  mac-runner:
    runs-on: ubuntu-latest
    steps:
      - run: dart tools/mac_runner.dart
''';
      final waited = {...all, 'apps.yml': '$apps$waits', 'mac.yml': mac};

      expect(requeueProblemsOf(waited), isEmpty);
      expect(
        requeueProblemsOf({
          ...waited,
          'requeue.yml': requeue.replaceFirst('[ Build ]', '[ Build, Mac ]'),
        }),
        [_twice('mac.yml')],
      );
      // Nobody waits for its runs.
      expect(requeueProblemsOf({...all, 'mac.yml': mac}), [
        _unheard('mac.yml'),
      ]);
      // Nobody waits for the run of a push.
      expect(
        requeueProblemsOf({
          ...waited,
          'mac.yml': mac.replaceFirst('on:', 'on:\n  push:'),
        }),
        [_unheard('mac.yml')],
      );
    });

    test('finds a name that no workflow has, as after a new name', () {
      expect(
        requeueProblemsOf({
          ...all,
          'build.yml': build.replaceFirst('Build', 'Checks'),
        }),
        [_unknown('requeue.yml', 'Build'), _unheard('build.yml')],
      );
    });

    test('finds that it does not run once a run is completed', () {
      expect(
        requeueProblemsOf({
          ...all,
          'requeue.yml': requeue.replaceFirst('completed', 'requested'),
        }),
        [_notOnCompleted('requeue.yml'), _unheard('build.yml')],
      );
    });

    test('finds an expression in the script', () {
      expect(
        requeueProblemsOf({
          ...all,
          'requeue.yml': requeue.replaceFirst(
            r'$RUN_ID',
            r'${{ github.event.workflow_run.id }}',
          ),
        }),
        [_expression('requeue.yml')],
      );
    });
  });

  group(
    'once a run is completed',
    () {
      final requeue = workflows['requeue.yml'] ?? '';
      final lost = [
        _lost('Pinned Flutter / Mac / macOS'),
        _lost(
          'Pinned Flutter / Mac / iOS build and start (every module (bloc))',
        ),
        _job('Pinned Flutter / Plan', 'SUCCESS'),
        _job('Pinned Flutter / CLI from pub.dev', 'SKIPPED'),
      ];

      test('queues the jobs that got no runner again, the first time at once',
          () {
        final result = _runRequeue(requeue, jobs: [...lost, _ci]);
        expect(result, _queued);
        expect(result.slept, isEmpty);
      });

      test('queues those of a nightly run, which has no CI and no pull request',
          () {
        final night = _run(event: 'schedule', branch: 'main');
        // An older night, and a pull request of a fork from its main.
        final others = [
          _run(number: 6, event: 'schedule', branch: 'main', sha: 'bbb'),
          _run(number: 8, branch: 'main', sha: 'ccc', owner: 'someone'),
        ];
        expect(
          _runRequeue(
            requeue,
            run: night,
            jobs: lost,
            others: others,
            pullRequests: [
              _pullRequest(state: 'closed', branch: 'main', owner: 'someone'),
            ],
          ),
          _queued,
        );
      });

      test('waits for half an hour before each attempt from the third on', () {
        for (final attempt in [2, 3, 4, 5, 6, 7]) {
          final result = _runRequeue(
            requeue,
            run: _run(attempt: attempt),
            jobs: [...lost, _ci],
          );
          expect(result, _queued, reason: 'after attempt $attempt');
          expect(result.slept, [1800], reason: 'after attempt $attempt');
        }
      });

      test('leaves a run after its eighth attempt', () {
        for (final attempt in [8, 9]) {
          expect(
            _runRequeue(
              requeue,
              run: _run(attempt: attempt),
              jobs: [...lost, _ci],
            ),
            _notRun,
          );
        }
      });

      test(
          'leaves a run that passed, or that a newer run or cancel.yml '
          'cancelled', () {
        for (final conclusion in ['success', 'cancelled']) {
          expect(
            _runRequeue(
              requeue,
              run: _run(conclusion: conclusion),
              jobs: lost,
            ),
            _notRun,
          );
        }
      });

      test('leaves a run with a job that did not pass for another reason', () {
        for (final other in [
          _job('Format, analyze, test', 'FAILURE', ['Expected: true']),
          // Out of its timeout-minutes, on a runner.
          _job('Pinned Flutter / Mac / iOS build and start (start)',
              'CANCELLED', [
            'The job has exceeded the maximum execution time of 1h15m0s',
          ]),
          _job('Pinned Flutter / Mac / macOS', 'CANCELLED', [_superseded]),
          _job('Pinned Flutter / Windows', 'TIMED_OUT'),
          // CI that did not get to its result.
          _job('CI', 'CANCELLED', ['The operation was canceled.']),
        ]) {
          final result = _runRequeue(requeue, jobs: [...lost, other]);
          expect(result, _left('for another reason than a missing runner'));
          expect(result.output, contains('failed ${other['name']} ('));
        }
      });

      group('SMF Mac Runner', () {
        final runner = ((loadYaml(workflows['apps.yml']!) as YamlMap)['jobs']
            as YamlMap)['mac-runner'] as YamlMap;
        final name = 'Pinned Flutter / ${runner['name']}';
        const exit = 'Process completed with exit code 1.';

        test('runs again when a task has no result and no test failed', () {
          for (final attempt in [1, 2]) {
            final result = _runRequeue(
              requeue,
              run: _run(attempt: attempt),
              jobs: [
                _job(name, 'FAILURE', [
                  'The tasks did not end in 5 hours and a half.',
                  '$noResult: macOS.',
                  exit,
                ]),
                _job('Pinned Flutter / Mac', 'SKIPPED'),
                _ci,
              ],
            );
            expect(result, _queued);
            expect(result.slept, attempt == 1 ? isEmpty : [1800]);
          }
        });

        test('runs again when it got no runner itself', () {
          // The job mac does not run then.
          expect(
            _runRequeue(
              requeue,
              jobs: [_lost(name), _job('Pinned Flutter / Mac', 'SKIPPED'), _ci],
            ),
            _queued,
          );
        });

        test('waits for someone to look when a test failed', () {
          for (final job in [
            _job(name, 'FAILURE', ['macOS: The tests failed.', exit]),
            // The words in the message of a failed test of another job.
            _job('Format, analyze, test', 'FAILURE', ['Expected: $noResult']),
          ]) {
            expect(
              _runRequeue(requeue, jobs: [job, _ci]),
              _left('for another reason than a missing runner'),
            );
          }
        });
      });

      test('leaves a run whose CI alone failed', () {
        expect(
          _runRequeue(requeue, jobs: [_ci]),
          _left('Every job of the run got a runner.'),
        );
      });

      test('reads only the last attempt of the jobs', () {
        expect(
          _runRequeue(
            requeue,
            run: _run(attempt: 2),
            jobs: [
              ...lost,
              _job('Format, analyze, test', 'FAILURE', ['Expected'], false),
            ],
          ),
          _queued,
        );
      });

      test('leaves a run whose jobs someone ran again in the meantime', () {
        for (final now in [
          _run(attempt: 2, status: 'in_progress'),
          _run(attempt: 2),
        ]) {
          expect(
            _runRequeue(requeue, jobs: lost, now: now),
            _left('Someone ran the jobs again already.'),
          );
        }
      });

      test('leaves a run whose pull request is merged or closed', () {
        expect(
          _runRequeue(
            requeue,
            jobs: lost,
            pullRequests: [_pullRequest(state: 'closed')],
          ),
          _left('The pull request of the run is closed.'),
        );
        // Closed, and opened again as another pull request.
        expect(
          _runRequeue(
            requeue,
            jobs: lost,
            pullRequests: [_pullRequest(state: 'closed'), _pullRequest()],
          ),
          _queued,
        );
        // A run by hand on a branch whose name a pull request had before.
        expect(
          _runRequeue(
            requeue,
            run: _run(event: 'workflow_dispatch'),
            jobs: lost,
            pullRequests: [_pullRequest(state: 'closed', sha: 'bbb')],
          ),
          _queued,
        );
      });

      test('leaves a run whose place a newer run of the branch took', () {
        for (final newer in [
          _run(number: 8, sha: 'bbb', status: 'in_progress'),
          _run(number: 8),
          // The run that retarget.yml starts for the same commit.
          _run(number: 8, event: 'workflow_dispatch'),
        ]) {
          expect(
            _runRequeue(requeue, jobs: lost, others: [newer]),
            _left(
              'A newer run took the place of this one: ${newer['html_url']}',
            ),
          );
        }
      });

      test(
          'queues the jobs of a run by hand again next to a newer run of the '
          'pull request, which may skip the jobs with Flutter', () {
        expect(
          _runRequeue(
            requeue,
            run: _run(event: 'workflow_dispatch'),
            jobs: lost,
            others: [_run(number: 8)],
          ),
          _queued,
        );
      });

      test('gives the script a branch of any name as it is', () {
        const branch = r'a"; touch "$ANSWERS/ran"; $(exit 9) `exit 9`';
        expect(
          _runRequeue(
            requeue,
            run: _run(branch: branch, owner: 'someone'),
            jobs: lost,
            pullRequests: [
              _pullRequest(branch: branch, owner: 'someone', state: 'closed'),
            ],
          ),
          _left('The pull request of the run is closed.'),
        );
      });

      test('asks GitHub again when it does not answer, three times in all', () {
        final result = _runRequeue(requeue, jobs: lost, failures: 2);
        expect(result, _queued);
        expect(result.slept, [20, 20]);
        final silent = _runRequeue(requeue, jobs: lost, failures: 3);
        expect(silent.exitCode, isNot(0));
        expect(silent.output, contains('::error::GitHub did not answer'));
        expect(silent.posts, isEmpty);
      });

      test('fails when GitHub refuses to queue the jobs', () {
        final result = _runRequeue(requeue, jobs: lost, refused: true);
        expect(result.exitCode, isNot(0));
        expect(result.output, contains('HTTP 403'));
        expect(result.output, isNot(contains('Queued them again')));
      });
    },
    testOn: '!windows',
  );
}
