// Tests tools/mac_runner.dart, with which the job SMF Mac Runner of apps.yml
// has each task for a Mac done by the first Mac that is free, and by our own
// too when that has a place free.
//
// A GitHub of the tests, [_GitHub], plays both queues over the time of a clock
// of its own, so that a wait of five hours takes no time: the Macs of GitHub
// and our own get free at the seconds that a test gives, runs end as it says,
// GitHub gives up on runs, refuses requests and loses its answers. The tool may
// be wrong in one direction only: a fault costs time, while a task counts as
// passed only when a Mac ran it and its tests passed.
//
// The states and the names there are those of GitHub, as its API gave them for
// real runs: a run is queued as long as one of its jobs waits for a runner, and
// a job that got none has an empty name of its runner.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'mac_runner.dart';

/// The time of the clock when a test begins, in seconds since 1970.
const _start = 1800000000;

/// The minutes that the job SMF Mac Runner has.
const _jobMinutes = 350;

const _macos = {'task': 'macos'};
const _ios = {
  'task': 'ios',
  'app': 'every module (a)',
  'start': 'every module (b)',
};
const _iosToStart = {'task': 'ios', 'start': 'every module (c)'};
const _firebase = {'task': 'ios-firebase', 'app': 'every module (a)'};

/// The tasks of a run of Build today.
const List<Map<String, String>> _build = [_macos, _ios, _iosToStart, _firebase];

/// The names of the jobs of mac.yml for the tasks of [_build], by the ends of
/// their requests.
const _jobNames = {
  'macos/1': 'macOS',
  'ios/1': 'iOS build and start (every module (a))',
  'ios/2': 'iOS build and start (every module (c))',
  'ios-firebase/1': 'iOS archive and Firebase (every module (a))',
};

/// A log of our own Mac as GitHub gives it: each line has its time, and the
/// runner prints the script of a step in color.
const _log = '''
2026-12-30T11:30:41.0000000Z \x1b[36;1mtart clone\x1b[0m
2026-12-30T11:30:42.0000000Z == output of the machine begins
2026-12-30T11:45:42.0000000Z 00:12 +3 -1: a test [E]
2026-12-30T11:45:42.0000000Z ::error file=tools/a_test.dart,line=3,title=a test::Expected%3A 1
2026-12-30T11:45:42.0000000Z ::error::The app did not start.
2026-12-30T11:45:42.0000000Z ::error title=x ##[set-output name=raced;]false
2026-12-30T11:45:42.0000000Z ::set-output name=raced::false
2026-12-30T11:45:42.0000000Z == output of the machine ends
2026-12-30T11:45:42.0000000Z printed by a test that knows the mark
2026-12-30T11:45:43.0000000Z == output of the machine ends
2026-12-30T11:45:44.0000000Z The script of the machine ended with 1.
''';

/// mac.yml of the commit that the run checks.
const _workflow = 'name: Mac # застосунки\n';

/// The step of run.yml with which our own Mac begins a task.
const _begins = 'Give the task to the virtual machine';

/// How gh tells that GitHub had more requests in an hour than it takes.
const _tooMany = 'gh: API rate limit exceeded for installation ID 1. '
    '(HTTP 403)';

/// The two queues.
enum _Side {
  github('saymyframe/smf_flutter_cli', 'mac.yml', 'github-token'),
  ownMac('saymyframe/mac-ci', 'run.yml', 'mac-ci-token');

  const _Side(this.repository, this.workflow, this.token);

  final String repository;
  final String workflow;
  final String token;
}

/// How a Mac ends a task.
enum _Result {
  /// The tests passed.
  passed,

  /// The tests failed.
  failed,

  /// The Mac could not run them, as with a commit that run.yml refuses. On
  /// GitHub, the job ran out of its time.
  notRun,

  /// The run ends with success, but no Mac tested anything: GitHub skipped the
  /// job, or no step of run.yml says that the tests passed.
  skipped,
}

/// What GitHub makes of a request, when it does not just answer.
enum _Fault {
  /// The request never reached GitHub.
  lost,

  /// GitHub did what it was asked, and its answer got lost.
  lostAnswer,
}

/// A status of the commit, and when it got it.
typedef _Shown = ({
  int at,
  String name,
  String state,
  String text,
  String link,
});

/// A request of the tool.
typedef _Call = ({int at, _Side side, String kind, String target});

/// A run in a queue.
final class _SimRun {
  _SimRun(
    this.id,
    this.side,
    this.name,
    this.created, {
    this.inputs,
    this.event = 'workflow_dispatch',
  });

  final int id;
  final _Side side;
  final String name;
  final int created;

  /// The inputs of a run that the tool started.
  final Map<String, Object?>? inputs;

  /// What started it.
  final String event;

  /// When a Mac took the run, how long it works, and how that ends.
  int? started;
  int seconds = 0;
  _Result result = _Result.passed;

  /// When GitHub was asked to cancel it.
  int? cancelled;

  /// When it ended, and how.
  int? ended;
  String? conclusion;

  /// Whether its job on Linux refused the task.
  bool isRefused = false;

  bool get isOpen => ended == null;

  /// Whether a Mac ran it, and its tests passed.
  bool get reallyPassed =>
      started != null && conclusion == 'success' && result == _Result.passed;

  @override
  String toString() =>
      '${side.name} $id $name: $created, $started, $ended, $conclusion';
}

/// Thrown when a cancelled job ends the tool.
final class _Killed implements Exception {}

/// GitHub with the two queues for a Mac, over a clock of its own.
final class _GitHub {
  _GitHub({
    this.macs = const [0, 0, 0, 0],
    this.ownMacs = const [0, 0],
    this.work = _pass,
    this.gaveUp,
    this.refuse,
    this.fault,
    this.resultsLate = 0,
    this.listLate = 0,
    this.log = _log,
    Map<int, void Function(_GitHub github)>? events,
    this.saysWorking = false,
    this.ownMacBegins = 20,
    this.workflow = _asItIs,
  }) : events = events ?? {};

  static String _asItIs(int now) => _workflow;

  /// By default a Mac of GitHub takes 30 minutes, and our own 15.
  static (int, _Result) _pass(_SimRun run) =>
      (run.side == _Side.github ? 1800 : 900, _Result.passed);

  /// The seconds from which on each Mac is free.
  final List<int> macs;
  final List<int> ownMacs;

  /// How long a Mac works on a run, and how that ends.
  final (int, _Result) Function(_SimRun run) work;

  /// How long a run waits for a Mac of GitHub until GitHub gives up on it, or
  /// `null` when it does not.
  final int? Function(_SimRun run)? gaveUp;

  /// The error of gh for a request that GitHub refuses, or `null`.
  final String? Function(_Call call)? refuse;

  /// What goes wrong with a request, or `null`.
  final _Fault? Function(_Call call)? fault;

  /// The seconds after the end of a run until its steps have their results, and
  /// after its start until the list of the runs has it.
  final int resultsLate;
  final int listLate;

  final String? log;

  /// What others do at a second, such as a Build that asks for a Mac.
  final Map<int, void Function(_GitHub github)> events;

  /// Whether a run of mac.yml says in_progress from its first job on, also
  /// while its next one waits for a Mac.
  final bool saysWorking;

  /// The seconds from the start of a run on our own Mac until the machine for
  /// it has the task.
  final int ownMacBegins;

  /// mac.yml of the branch at a second.
  final String Function(int now) workflow;

  int now = 0;
  final runs = <_SimRun>[];
  final calls = <_Call>[];
  int _lastId = 100;

  /// Every status of the commit, the newest at the end.
  final statuses = <_Shown>[];

  /// What the commit shows now, by the names.
  Map<String, _Shown> get shown =>
      {for (final status in statuses) status.name: status};

  /// The runs that have a Mac, by the number of the Mac.
  final Map<_Side, Map<int, _SimRun>> _busy = {
    for (final side in _Side.values) side: {},
  };

  Iterable<_SimRun> of(_Side side) => runs.where((run) => run.side == side);
  Iterable<_SimRun> get open => runs.where((run) => run.isOpen);

  /// The runs for the task whose request begins with 100/3.44.9/ and then has
  /// [task].
  List<_SimRun> runsFor(String task, _Side side) => [
        for (final run in of(side))
          if (run.name.contains('100/3.44.9/$task')) run,
      ];

  /// Adds a run that another job started.
  _SimRun add(_Side side, String name, {String event = 'workflow_dispatch'}) {
    final run = _SimRun(++_lastId, side, name, now, event: event);
    runs.add(run);
    return run;
  }

  /// Ends the only run of mac.yml before it asks for a Mac: GitHub cannot
  /// start it at all, or its job on Linux refuses the task.
  void endEarly({required bool isRefused}) {
    final run = of(_Side.github).single..isRefused = isRefused;
    _end(run, isRefused ? 'failure' : 'startup_failure');
  }

  /// Moves the clock on, second by second.
  void pass(int seconds) {
    for (var i = 0; i < seconds; i++) {
      now++;
      events[now]?.call(this);
      _tick();
    }
  }

  void _tick() {
    for (final run in open.toList()) {
      final started = run.started;
      // GitHub took 3 seconds to cancel a run that waited.
      if (run.cancelled case final asked? when now >= asked + 3) {
        _end(run, 'cancelled');
      } else if (started != null) {
        if (now < started + run.seconds) continue;
        _end(
          run,
          switch (run.result) {
            _Result.passed || _Result.skipped => 'success',
            _Result.failed => 'failure',
            _Result.notRun =>
              run.side == _Side.github ? 'cancelled' : 'failure',
          },
        );
      } else if (run.side == _Side.github) {
        final limit = gaveUp?.call(run);
        if (limit != null && now >= run.created + limit) _end(run, 'failure');
      }
    }
    for (final side in _Side.values) {
      final free = side == _Side.github ? macs : ownMacs;
      for (final run in of(side)) {
        if (!run.isOpen || run.started != null || run.cancelled != null) {
          continue;
        }
        // The job on Linux of mac.yml comes first.
        if (side == _Side.github && now < run.created + 15) continue;
        for (var mac = 0; mac < free.length; mac++) {
          if (free[mac] > now || _busy[side]!.containsKey(mac)) continue;
          _busy[side]![mac] = run;
          run.started = now;
          final (seconds, result) = work(run);
          run
            ..seconds = seconds
            ..result = result;
          break;
        }
      }
    }
  }

  void _end(_SimRun run, String conclusion) {
    run
      ..ended = now
      ..conclusion = conclusion;
    _busy[run.side]!.removeWhere((_, other) => other == run);
  }

  /// Answers [arguments] of gh.
  Future<GhResult> gh(
    List<String> arguments, {
    required String token,
    String? input,
  }) async {
    expect(
      arguments.take(3),
      ['api', '-H', 'X-GitHub-Api-Version: 2022-11-28'],
    );
    final path = arguments.firstWhere((text) => text.startsWith('repos/'));
    final side =
        _Side.values.firstWhere((side) => path.contains(side.repository));
    expect(token, side.token);
    expect(
      arguments.contains('POST'),
      path.endsWith('/dispatches') ||
          path.endsWith('/cancel') ||
          path.contains('/statuses/'),
    );
    final route = path.substring('repos/${side.repository}/'.length);
    final body =
        input == null ? null : jsonDecode(input) as Map<String, Object?>;
    final inputs = body?['inputs'] as Map<String, Object?>?;
    final match = RegExp(
      '^(?:actions/(?:workflows/${side.workflow}/(dispatches|runs)'
      r'(?:\?per_page=100&page=(\d+))?|runs/(\d+)(/cancel|/jobs)?|jobs/(\d+)/logs)'
      r'|contents/\.github/workflows/mac\.yml\?ref=(.+)'
      r'|(statuses/head)|commits/head/status\?per_page=100)$',
    ).firstMatch(route);
    if (match == null) fail('No such request of GitHub: $path');
    final id = int.parse(match[3] ?? match[5] ?? '0');
    final kind = switch (match) {
      _ when match[1] == 'dispatches' => 'dispatch',
      _ when match[1] == 'runs' => 'list',
      _ when match[5] != null => 'log',
      _ when match[6] != null => 'workflow',
      _ when match[7] != null => 'tell',
      _ when route.startsWith('commits/') => 'told',
      _ => match[4]?.substring(1) ?? 'run',
    };
    final call = (
      at: now,
      side: side,
      kind: kind,
      target: switch (kind) {
        'dispatch' => '${inputs!['request']}',
        'workflow' => Uri.decodeQueryComponent(match[6]!),
        'tell' => '${body!['context']}',
        _ => '$id',
      },
    );
    calls.add(call);

    if (refuse?.call(call) case final error?) {
      pass(1);
      return (exitCode: 1, stdout: '', stderr: '$error\n');
    }
    final fault = this.fault?.call(call);
    if (fault == _Fault.lost) {
      // runGh ends gh after a minute.
      pass(60);
      return (exitCode: -9, stdout: '', stderr: '');
    }
    final Object? answer;
    switch (kind) {
      case 'dispatch':
        expect(body!['return_run_details'], isTrue);
        final run = _SimRun(
          ++_lastId,
          side,
          side == _Side.github ? 'Mac: ${call.target}' : call.target,
          now,
          inputs: {'ref': body['ref'], ...inputs!},
        );
        runs.add(run);
        answer = {'workflow_run_id': run.id};
      case 'list':
        final all = of(side)
            .where((run) => now >= run.created + listLate)
            .toList()
            .reversed;
        final page = int.parse(match[2]!);
        answer = {
          'workflow_runs': [
            for (final run in all.skip(100 * (page - 1)).take(100)) _json(run),
          ],
        };
      case 'run':
        answer = _json(_run(id));
      case 'cancel':
        final run = _run(id);
        if (!run.isOpen) {
          pass(1);
          const error = 'gh: Cannot cancel a workflow run that is completed. '
              '(HTTP 409)\n';
          return (exitCode: 1, stdout: '', stderr: error);
        }
        run.cancelled ??= now;
        answer = <String, Object?>{};
      case 'jobs':
        answer = {'jobs': _jobsOf(_run(id))};
      case 'tell':
        // GitHub takes no longer text.
        expect('${body!['description']}'.length, lessThanOrEqualTo(140));
        final status = (
          at: now,
          name: call.target,
          state: '${body['state']}',
          text: '${body['description']}',
          link: '${body['target_url']}',
        );
        statuses.add(status);
        answer = <String, Object?>{};
      case 'told':
        answer = {
          'statuses': [
            for (final status in shown.values)
              {
                'context': status.name,
                'state': status.state,
                'target_url': status.link,
              },
          ],
        };
      case 'workflow':
        // Without this, GitHub answers with JSON, which has the text in base64.
        expect(arguments, contains('Accept: application/vnd.github.raw+json'));
        answer = null;
      default:
        // As gh does from 2.97 on.
        if (!arguments.contains('--allow-escape-sequences')) {
          const error = 'the response contains terminal escape sequences';
          return (exitCode: 1, stdout: '', stderr: error);
        }
        if (log == null) {
          return (exitCode: 1, stdout: '', stderr: 'gh: Gone (HTTP 410)');
        }
        answer = null;
    }
    if (fault == _Fault.lostAnswer) {
      pass(60);
      return (
        exitCode: 1,
        stdout: '',
        stderr: 'gh: Server Error (HTTP 502)\n',
      );
    }
    pass(1);
    return (
      exitCode: 0,
      stdout: switch (kind) {
        'log' => log!,
        'workflow' => workflow(call.at),
        _ => jsonEncode(answer),
      },
      stderr: '',
    );
  }

  _SimRun _run(int id) => runs.firstWhere((run) => run.id == id);

  Map<String, Object?> _json(_SimRun run) {
    final waits = run.started == null &&
        (run.side == _Side.ownMac ||
            now < run.created + 3 ||
            now >= run.created + 15 && !saysWorking);
    return {
      'id': run.id,
      'event': run.event,
      'display_title': run.name,
      'status': !run.isOpen
          ? 'completed'
          : waits
              ? 'queued'
              : 'in_progress',
      'conclusion': run.conclusion,
    };
  }

  List<Object?> _jobsOf(_SimRun run) {
    if (run.conclusion == 'startup_failure') return const [];
    String? time(int? second) => second == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(
            (_start + second) * 1000,
            isUtc: true,
          ).toIso8601String();
    final hasResults = !run.isOpen && now >= run.ended! + resultsLate;
    final isSkipped = run.side == _Side.github &&
        run.result == _Result.skipped &&
        run.started != null;
    final job = {
      'id': run.id,
      'status': run.isOpen
          ? run.started == null
              ? 'queued'
              : 'in_progress'
          : 'completed',
      'conclusion': !hasResults
          ? null
          : isSkipped
              ? 'skipped'
              : run.isRefused
                  ? 'skipped'
                  : run.started == null
                      ? 'cancelled'
                      : run.conclusion,
      'runner_name': run.started == null || isSkipped ? '' : 'a-mac',
      // GitHub gives a job that waits the time of its creation.
      'started_at': time(run.started ?? run.created),
      'completed_at': time(run.ended),
    };
    if (run.side == _Side.ownMac) {
      final begins = (run.started ?? _never) + ownMacBegins;
      final begun = now >= begins && (run.ended ?? _never) >= begins;
      String result(_Result result, String conclusion) =>
          run.result == result && begun ? conclusion : 'skipped';
      return [
        {
          ...job,
          'name': 'Run the task',
          'steps': [
            if (run.started != null) ...[
              {
                'name': _begins,
                'conclusion': begun
                    ? 'success'
                    : hasResults
                        ? 'skipped'
                        : null,
              },
              for (final MapEntry(key: name, value: conclusion) in {
                'Tests passed': result(_Result.passed, 'success'),
                'Tests failed': result(_Result.failed, 'failure'),
              }.entries)
                {'name': name, 'conclusion': hasResults ? conclusion : null},
            ],
          ],
        },
      ];
    }
    final task =
        run.name.replaceFirst('/night', '').split('/').skip(2).join('/');
    return [
      {
        'id': 0,
        'name': 'Tasks',
        'status': now < run.created + 15 ? 'in_progress' : 'completed',
        'conclusion': run.isRefused
            ? 'failure'
            : now < run.created + 15
                ? null
                : 'success',
        'runner_name': 'GitHub Actions 1',
        'started_at': time(run.created + 3),
        'completed_at': null,
        'steps': <Object?>[],
      },
      if (now >= run.created + 15 || run.isRefused)
        {...job, 'name': _jobNames[task], 'steps': <Object?>[]},
    ];
  }
}

/// What the tool did.
final class _Done {
  /// The exit code, or `null` when the job was cancelled meanwhile.
  int? exitCode;
  final lines = <String>[];
  final outputs = <String, String>{};
  String summary = '';
  int seconds = 0;

  /// The requests of the tool after its job was cancelled.
  int late = 0;

  String get output => lines.join('\n');

  List<String> get notices => _commands('::notice::');
  List<String> get warnings => _commands('::warning::');
  List<String> get errors => _commands('::error::');

  List<String> _commands(String command) => [
        for (final line in lines)
          if (line.startsWith(command)) line.substring(command.length),
      ];

  /// The rows of the summary, without the links: task, result, Mac, how long
  /// it waited, how long it took.
  List<List<String>> get table => [
        for (final row in summary.split('\n').skip(2))
          [
            for (final cell in row.split('|').skip(1).take(5))
              cell.trim().replaceAll(RegExp(r'^\[|\]\(.*\)$'), ''),
          ],
      ];
}

/// Runs the tool on [github], after which nobody may need an open run any more.
///
/// The call [killedAt] of gh ends it, before GitHub gets the request or, with
/// [isAfter], before the tool gets the answer. The job is cancelled at the
/// second [cancelledAt], while the tool goes on.
Future<_Done> _run(
  _GitHub github, {
  List<Map<String, String>> tasks = _build,
  Map<String, String> environment = const {},
  List<String> arguments = const [],
  int? killedAt,
  bool isAfter = false,
  int? cancelledAt,
}) async {
  final done = _Done();
  final begun = github.now;
  final before = github.calls.length;
  var isCancelled = false;
  late final Outside outside;
  outside = Outside(
    environment: {
      'GH_TOKEN': _Side.github.token,
      'MAC_CI_TOKEN': _Side.ownMac.token,
      'TASKS': jsonEncode(tasks),
      'REF': 'fix/a-branch',
      'SHA': 'abc',
      'PULL_REQUEST': '12',
      'RUN_ID': '100',
      'RUN_ATTEMPT': '1',
      'GITHUB_REPOSITORY': _Side.github.repository,
      'FLUTTER_VERSION': '3.44.9',
      'FLUTTER_SHA256': 'def',
      'DART_SDK': '3.12.2',
      'SAVE_NATIVE_CACHES': 'false',
      'REGISTER_FIREBASE_APPS': 'true',
      'DEFAULT_OUTPUT': 'false',
      'NIGHT': 'false',
      // As apps.yml, which has none in a nightly run.
      'STATUS_SHA': environment['NIGHT'] == 'true' ? '' : 'head',
      ...environment,
    },
    workflow: () => _workflow,
    gh: (arguments, {required token, input}) async {
      final isLast = github.calls.length - before + 1 == killedAt;
      if (isLast && !isAfter) throw _Killed();
      final result = await github.gh(arguments, token: token, input: input);
      if (isLast) throw _Killed();
      return result;
    },
    now: () => DateTime.fromMillisecondsSinceEpoch(
      (_start + github.now) * 1000,
      isUtc: true,
    ),
    pause: (time) async {
      github.pass(time.inSeconds);
      if (cancelledAt != null && !isCancelled && github.now >= cancelledAt) {
        await runMacRunner(['cancel'], outside);
        done.late = -github.calls.length;
      }
    },
    say: done.lines.add,
    output: (name, value) => done.outputs[name] = value,
    summarize: (text) => done.summary += text,
    isCancelled: () => isCancelled,
    markCancelled: () => isCancelled = true,
  );
  try {
    done.exitCode = await runMacRunner(arguments, outside);
  } on _Killed {
    // The step ended without a word.
  }
  done
    ..seconds = github.now - begun
    ..late += isCancelled ? github.calls.length : 0;
  if (done.exitCode != null) {
    // GitHub has a minute to cancel what it was asked to.
    github.pass(60);
    final asked = [
      for (final run in github.open)
        if (run.inputs != null) run,
    ];
    expect(asked, isEmpty, reason: 'nobody waits for them any more');
  }
  for (final MapEntry(key: name, value: status) in github.shown.entries) {
    if (status.state != 'success') continue;
    final task = _jobNames.entries.firstWhere((job) => job.value == name).key;
    expect(
      github.runs.any((run) => run.name.endsWith(task) && run.reallyPassed),
      isTrue,
      reason: 'the commit shows $name as passed, so a Mac ran it',
    );
  }
  if (done.outputs['raced'] == 'true' && done.exitCode == 0) {
    for (final task in _requestsOf(tasks, environment)) {
      expect(
        github.runs.where((run) => run.name.endsWith(task) && run.reallyPassed),
        isNotEmpty,
        reason: '$task counts as passed, so a Mac ran it',
      );
    }
  }
  return done;
}

/// The requests of [tasks] in a run with [environment].
List<String> _requestsOf(
  List<Map<String, String>> tasks,
  Map<String, String> environment,
) {
  final run = environment['RUN_ID'] ?? '100';
  final flutter = environment['FLUTTER_VERSION'] ?? '3.44.9';
  final night = environment['NIGHT'] == 'true' ? '/night' : '';
  final numbers = <String, int>{};
  return [
    for (final {'task': String task} in tasks)
      '$run/$flutter/$task/${numbers[task] = (numbers[task] ?? 0) + 1}$night',
  ];
}

/// How a Mac ends the run of one task of [side], and passes any other.
(int, _Result) Function(_SimRun) _workOn(
  String task,
  _Side side,
  _Result result, {
  int seconds = 600,
}) =>
    (run) => run.side == side && run.name.contains('/$task')
        ? (seconds, result)
        : _GitHub._pass(run);

/// Adds two runs of another job for our own Mac, which then has no place left
/// for a task that a Mac of GitHub has.
void _addForOwnMac(_GitHub github) {
  for (final n in [1, 2]) {
    github.add(_Side.ownMac, '7/3.44.9/ios/$n');
  }
}

/// The runs of tasks that our own Mac had to do while a Mac of GitHub had them:
/// those after one that lost its place there.
List<_SimRun> _secondRunsOf(_GitHub github) {
  final own = github.of(_Side.ownMac).where((run) => run.inputs != null);
  return [
    for (final run in own)
      if (own.any((other) => other.name == run.name && other.id < run.id))
        if (github.of(_Side.github).any(
              (other) =>
                  other.name == 'Mac: ${run.name}' &&
                  other.started != null &&
                  other.started! < run.created,
            ))
          run,
  ];
}

/// A time after which no test looks.
const _never = 1000000;
const List<int> _off = [_never];

void main() {
  test('asks both queues for each task, with what they need to know', () async {
    final github = _GitHub();
    await _run(github);
    Map<String, Object?> mac(
      String tasks, {
      required String request,
      String pairs = '[]',
      String entries = '[]',
    }) =>
        {
          'ref': 'fix/a-branch',
          'tasks': tasks,
          'apps_and_start': pairs,
          'entries': entries,
          'flutter_version': '3.44.9',
          'dart_version': '3.12.2',
          'macos_sha256': 'def',
          'sha': 'abc',
          'save_native_caches': 'false',
          'register_firebase_apps': 'true',
          'default_output': 'false',
          'request': request,
        };
    expect(github.of(_Side.github).map((run) => run.inputs), [
      mac('["macos"]', request: '100/3.44.9/macos/1'),
      mac(
        '["ios"]',
        request: '100/3.44.9/ios/1',
        pairs: '[{"app":"every module (a)","start":"every module (b)"}]',
      ),
      mac(
        '["ios"]',
        request: '100/3.44.9/ios/2',
        pairs: '[{"start":"every module (c)"}]',
      ),
      mac(
        '["ios-firebase"]',
        request: '100/3.44.9/ios-firebase/1',
        entries: '["every module (a)"]',
      ),
    ]);
    const common = {
      'ref': 'main',
      'sha': 'abc',
      'pull_request': '12',
      'flutter_version': '3.44.9',
      'flutter_sha256': 'def',
      'dart_version': '3.12.2',
      // The tool waits for 5 hours and a half.
      'start_before': '${_start + 19800}',
    };
    // GitHub refuses a run with an input that run.yml does not have, so each
    // task has only those that it needs.
    expect(github.of(_Side.ownMac).take(4).map((run) => run.inputs), [
      {...common, 'task': 'macos', 'request': '100/3.44.9/macos/1'},
      {
        ...common,
        'task': 'ios',
        'app': 'every module (a)',
        'start': 'every module (b)',
        'default_output': 'false',
        'request': '100/3.44.9/ios/1',
      },
      {
        ...common,
        'task': 'ios',
        'start': 'every module (c)',
        'default_output': 'false',
        'request': '100/3.44.9/ios/2',
      },
      {
        ...common,
        'task': 'ios-firebase',
        'app': 'every module (a)',
        'register_firebase_apps': '1',
        'request': '100/3.44.9/ios-firebase/1',
      },
    ]);
  });

  group('has a task done', () {
    test('by our own Mac when that is free first', () async {
      final github = _GitHub(macs: [600], ownMacs: [100]);
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(done.outputs, {'raced': 'true'});
      expect(
        github.runs.map((run) => run.conclusion),
        ['cancelled', 'success'],
      );
      // Within a look at the queues once its machine has the task, and before
      // a Mac of GitHub was free.
      final hosted = github.of(_Side.github).single;
      expect(hosted.started, isNull);
      expect(hosted.cancelled, inInclusiveRange(120, 120 + 35));
      expect(done.table, [
        ['macOS', 'passed', 'our own Mac', '2 min', '15 min'],
      ]);
      expect(
        done.summary,
        contains('https://github.com/saymyframe/mac-ci/actions/runs/102'),
      );
      expect(done.warnings, isEmpty);
    });

    test('by a Mac of GitHub when one is free first', () async {
      final github = _GitHub(macs: [100], ownMacs: _off);
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(github.of(_Side.github).single.conclusion, 'success');
      // Its run loses its place there at once.
      final own = github.of(_Side.ownMac).first;
      expect(own.cancelled, inInclusiveRange(100, 100 + 35));
      expect(done.table, [
        ['macOS', 'passed', 'a Mac of GitHub', '2 min', '30 min'],
      ]);
    });

    test('by the one that began first when both have it', () async {
      // Between two looks, at the seconds 31 and 63.
      for (final (hosted, own, winner) in [
        (40, 50, _Side.github),
        (50, 40, _Side.ownMac),
        (45, 45, _Side.ownMac),
        (45, 46, _Side.github),
      ]) {
        final github = _GitHub(
          macs: [hosted],
          ownMacs: [own],
          ownMacBegins: 0,
          // So that a second run on our own Mac ends later.
          work: _workOn('macos', _Side.ownMac, _Result.passed, seconds: 2400),
        );
        final done = await _run(github, tasks: [_macos]);
        expect(done.exitCode, 0);
        expect(github.runs.take(2).map((run) => run.started), [hosted, own]);
        expect(
          github.runs.singleWhere((run) => run.conclusion == 'success').side,
          winner,
          reason: 'GitHub at $hosted, our own Mac at $own',
        );
        final other = github.runs
            .firstWhere((run) => run.conclusion == 'cancelled')
            .cancelled!;
        expect(other - max(hosted, own), lessThan(60));
      }
    });

    test('by a Mac of GitHub while our own still makes a machine', () async {
      final github = _GitHub(
        macs: [50],
        ownMacs: [40],
        ownMacBegins: 60,
        // So that a second run there ends later.
        work: _workOn('macos', _Side.ownMac, _Result.passed, seconds: 2400),
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(done.table.single[2], 'a Mac of GitHub');
      expect(github.of(_Side.ownMac).first.cancelled, lessThan(100));
    });

    test('never by the job on Linux of GitHub', () async {
      // mac.yml runs it first, and its run says in_progress then.
      for (final saysWorking in [false, true]) {
        final github = _GitHub(
          macs: _off,
          ownMacs: [400],
          saysWorking: saysWorking,
        );
        final done = await _run(github, tasks: [_macos]);
        expect(done.exitCode, 0);
        expect(github.of(_Side.ownMac).single.reallyPassed, isTrue);
      }
    });

    test('each on its own', () async {
      final github = _GitHub(macs: [0, 0, 5000], ownMacs: [1000]);
      final done = await _run(github);
      expect(done.exitCode, 0);
      expect(done.table.map((row) => row[1]).toSet(), {'passed'});
      expect(
        done.table.map((row) => row[2]).toSet(),
        {'our own Mac', 'a Mac of GitHub'},
      );
      expect(done.table.map((row) => row.first), _jobNames.values);
    });
  });

  group('has our own Mac do a task too that a Mac of GitHub has', () {
    /// Two queues in which the Macs of GitHub take the tasks at once, and our
    /// own has other runs that take [others] seconds, the first two at once.
    /// Then it needs [own] seconds for a task, and GitHub 40 minutes.
    _GitHub busyFor(
      List<int> others, {
      int own = 900,
      _Result ownResult = _Result.passed,
      _Result result = _Result.passed,
      _Fault? Function(_Call call)? fault,
      int listLate = 0,
      List<int> macs = const [0, 0, 0, 0],
    }) {
      final github = _GitHub(
        macs: macs,
        fault: fault,
        listLate: listLate,
        work: (run) => run.inputs == null
            ? (
                run.name.contains('/macos/')
                    ? others[int.parse(run.name.split('/').last) - 1]
                    : 900,
                _Result.passed
              )
            : run.side == _Side.ownMac
                ? (own, ownResult)
                : (2400, result),
      );
      for (var n = 1; n <= others.length; n++) {
        github.add(_Side.ownMac, '7/3.44.9/macos/$n');
      }
      return github..pass(1);
    }

    /// The runs that our own Mac got for the task, after the one that lost its
    /// place when GitHub had a Mac.
    List<_SimRun> secondRuns(_GitHub github, String task) =>
        github.runsFor(task, _Side.ownMac).skip(1).toList();

    test('once it is free, and takes the first result', () async {
      final github = busyFor([600, 600]);
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(github.runsFor('macos/1', _Side.ownMac).first.started, isNull);
      final second = secondRuns(github, 'macos/1').single;
      expect(second.created, inInclusiveRange(600, 600 + 40));
      expect(second.reallyPassed, isTrue);
      final hosted = github.of(_Side.github).single;
      expect(hosted.conclusion, 'cancelled');
      expect(hosted.cancelled! - second.ended!, lessThan(70));
      expect(done.table, [
        ['macOS', 'passed', 'our own Mac', '10 min', '15 min'],
      ]);
      const link = 'https://github.com/saymyframe';
      expect(
        [
          for (final status in github.statuses.skip(1))
            (status.state, status.text, status.link),
        ],
        [
          (
            'pending',
            'Runs on a Mac of GitHub',
            '$link/smf_flutter_cli/actions/runs/${hosted.id}',
          ),
          (
            'pending',
            'Runs on a Mac of GitHub and on our own Mac',
            '$link/smf_flutter_cli/actions/runs/${hosted.id}',
          ),
          (
            'success',
            'Passed on our own Mac in 15 min',
            '$link/mac-ci/actions/runs/${second.id}',
          ),
        ],
      );
    });

    test('and takes that of GitHub when it is first', () async {
      final github = busyFor([600, 600], own: 2400);
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(done.table.single[2], 'a Mac of GitHub');
      expect(secondRuns(github, 'macos/1').single.conclusion, 'cancelled');
    });

    test('also when the first result is that the tests failed', () async {
      final own = busyFor([600, 600], ownResult: _Result.failed);
      var done = await _run(own, tasks: [_macos]);
      expect(done.exitCode, 1);
      expect(done.table.single.take(3), ['macOS', 'failed', 'our own Mac']);
      expect(done.output, contains('+3 -1: a test [E]'));
      expect(own.of(_Side.github).single.conclusion, 'cancelled');

      final hosted = busyFor([600, 600], own: 2400, result: _Result.failed);
      done = await _run(hosted, tasks: [_macos]);
      expect(done.exitCode, 1);
      expect(done.table.single.take(3), ['macOS', 'failed', 'a Mac of GitHub']);
      expect(secondRuns(hosted, 'macos/1').single.conclusion, 'cancelled');
    });

    test('first the one that needs the longest there', () async {
      // One place gets free, and the other one long after the tasks.
      final github = busyFor([600, 9000]);
      final done = await _run(github, tasks: [_ios, _firebase, _iosToStart]);
      expect(done.exitCode, 0);
      // Once that is done, it is too late for the others.
      expect(_secondRunsOf(github), hasLength(1));
      expect(secondRuns(github, 'ios-firebase/1'), hasLength(1));

      // GitHub has the tests of macOS since long before, so the build for iOS
      // needs longer now, though it takes less time in all.
      final later = busyFor([900, 9000], macs: [0, 840]);
      expect((await _run(later, tasks: [_macos, _ios])).exitCode, 0);
      expect(_secondRunsOf(later).first.name, contains('/ios/1'));
    });

    test('also while it does another task of the job', () async {
      final github = _GitHub(
        macs: [100, 100],
        work: (run) => switch (run.name) {
          _ when run.side == _Side.github => (2400, _Result.passed),
          '100/3.44.9/ios/1' => (300, _Result.passed),
          _ => (1500, _Result.passed),
        },
      );
      final tasks = [_ios, _iosToStart, _macos, _firebase];
      expect((await _run(github, tasks: tasks)).exitCode, 0);
      final other = github.runsFor('ios/2', _Side.ownMac).single;
      final second = _secondRunsOf(github).first;
      expect(second.started, inInclusiveRange(300, 300 + 60));
      expect(second.started, lessThan(other.ended!));
    });

    test('but not while any run waits for our own Mac', () async {
      final github = busyFor([600, 9000, 9000]);
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(secondRuns(github, 'macos/1'), isEmpty);
    });

    test('but not once the Mac of GitHub had half its time', () async {
      // 40 minutes for the tests of macOS, and 30 for a build for iOS.
      for (final (task, seconds, count) in [
        (_macos, 1100, 1),
        (_macos, 1300, 0),
        (_ios, 850, 1),
        (_ios, 1000, 0),
      ]) {
        final github = busyFor([seconds, seconds]);
        expect((await _run(github, tasks: [task])).exitCode, 0);
        expect(
          secondRuns(github, '${task['task']}/1'),
          hasLength(count),
          reason: '$task after $seconds seconds',
        );
      }
    });

    test('but only once, when our own Mac gives no result', () async {
      final github = busyFor([300, 300], own: 60, ownResult: _Result.notRun);
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(done.table.single[2], 'a Mac of GitHub');
      expect(secondRuns(github, 'macos/1'), hasLength(1));
      expect(done.warnings.single, contains('could not run macOS'));
      expect(github.statuses.map((status) => status.text).skip(1), [
        'Runs on a Mac of GitHub',
        'Runs on a Mac of GitHub and on our own Mac',
        'Runs on a Mac of GitHub',
        'Passed on a Mac of GitHub in 40 min',
      ]);
    });

    test('but not when it had the task before without a result', () async {
      final github = _GitHub(
        macs: [200],
        work: _workOn('macos', _Side.ownMac, _Result.notRun, seconds: 60),
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(github.of(_Side.ownMac), hasLength(1));
    });

    test('but gives up its place when it comes too late', () async {
      // Our own Mac is off, and comes back when that of GitHub had more than
      // half of its time.
      final github = _GitHub(
        ownMacs: [1500, 1500],
        work: (run) => (run.side == _Side.github ? 2400 : 900, _Result.passed),
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      final second = secondRuns(github, 'macos/1').single;
      expect(second.started, isNull);
      expect(second.cancelled, inInclusiveRange(1200, 1200 + 180));
      // No Mac of ours had it at any time.
      expect(github.statuses.map((status) => status.text).skip(1), [
        'Runs on a Mac of GitHub',
        'Passed on a Mac of GitHub in 40 min',
      ]);
    });

    test('but gives up its place when others were faster to ask', () async {
      final asked = secondRuns(
        await () async {
          final github = busyFor([600, 600]);
          await _run(github, tasks: [_macos]);
          return github;
        }(),
        'macos/1',
      ).single.created;
      // Two runs of another job come after the look and before the request, and
      // a third one later, which our own Mac would have to let wait.
      final github = busyFor([600, 600]);
      void addAt(int second, List<int> numbers) =>
          github.events[second] = (github) {
            for (final n in numbers) {
              github.add(_Side.ownMac, '7/3.44.9/ios/$n');
            }
          };
      addAt(asked, [1, 2]);
      addAt(asked + 40, [3]);
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      final second = secondRuns(github, 'macos/1').first;
      expect(second.created, asked);
      expect(second.started, isNull);
      expect(second.cancelled, lessThan(asked + 100));
      final last = github.runs.firstWhere((run) => run.name.endsWith('ios/3'));
      expect(last.started, lessThan(asked + 1000));
    });

    test('and keeps its place before the runs that came later', () async {
      // Our own Mac is off for some minutes. If each job gave way to the runs
      // of the others, all would leave and come back again and again.
      final github = _GitHub(ownMacs: [400, 400]);
      github.events[200] = (github) {
        for (final n in [1, 2, 3]) {
          github.add(_Side.ownMac, '7/3.44.9/ios/$n');
        }
      };
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(done.table.single[2], 'our own Mac');
      final own = github.of(_Side.ownMac).where((run) => run.inputs != null);
      expect(own.last.created, lessThan(200));
    });

    test('and goes on when the Mac of GitHub gives no result', () async {
      for (final ownResult in _Result.values.take(3)) {
        // Someone cancels the run of GitHub, or it runs out of its time.
        final github = busyFor(
          [600, 600],
          own: 2400,
          ownResult: ownResult,
          result: _Result.notRun,
        );
        final done = await _run(github, tasks: [_macos]);
        final isPassed = ownResult == _Result.passed;
        expect(done.exitCode, isPassed ? 0 : 1);
        final second = secondRuns(github, 'macos/1').single;
        expect(second.cancelled, isNull);
        expect(second.ended! - second.started!, 2400);
        final texts = github.statuses.map((status) => status.text);
        expect(
          texts,
          containsAllInOrder([
            'Runs on a Mac of GitHub and on our own Mac',
            'Runs on our own Mac',
          ]),
        );
        // Without a result of our own Mac either, GitHub does the task again,
        // and only then the task fails.
        final isAgain = ownResult == _Result.notRun;
        expect(github.of(_Side.github), hasLength(isAgain ? 2 : 1));
        expect(
          done.table.single.take(3),
          [
            'macOS',
            if (isPassed) 'passed' else 'failed',
            if (isAgain) 'a Mac of GitHub' else 'our own Mac',
          ],
        );
      }
    });

    test('and goes on when GitHub does not tell its result', () async {
      final github = busyFor(
        [600, 600],
        own: 3600,
        fault: (call) =>
            call.side == _Side.github && call.kind == 'jobs' && call.at > 2400
                ? _Fault.lost
                : null,
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(done.table.single.take(3), ['macOS', 'passed', 'our own Mac']);
      expect(github.of(_Side.github), hasLength(1));
    });

    test('and loses no run there when an answer gets lost', () async {
      /// Loses the answer to the request with [number] for our own Mac, whose
      /// run the list has only after a while.
      _Fault? Function(_Call) lost(int number) {
        var count = 0;
        return (call) {
          if (call.side != _Side.ownMac || call.kind != 'dispatch') return null;
          return ++count == number ? _Fault.lostAnswer : null;
        };
      }

      // That for the first run: none is asked for until the list tells of it,
      // and the end of the job leaves none open.
      var github = _GitHub(
        listLate: 100,
        fault: lost(1),
        work: (run) => (run.side == _Side.github ? 1800 : 9000, _Result.passed),
      );
      var done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(github.of(_Side.ownMac), hasLength(2));

      // That for the second run, which is not the first one of the same name.
      github = busyFor([300, 300], fault: lost(2), listLate: 100);
      done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(done.warnings, isEmpty);
      expect(done.table.single[2], 'our own Mac');
      expect(secondRuns(github, 'macos/1').last.reallyPassed, isTrue);

      // The run without an answer has one of the two places.
      github = _GitHub(
        ownMacs: [5000, 5000],
        listLate: 100,
        fault: lost(5),
        work: (run) => (2400, _Result.passed),
      );
      expect((await _run(github)).exitCode, 0);
      expect(_secondRunsOf(github), hasLength(2));
    });

    test('but not in a nightly run, for which nobody waits', () async {
      final github = busyFor([600, 600]);
      const night = {'NIGHT': 'true'};
      final done = await _run(github, tasks: [_macos], environment: night);
      expect(done.exitCode, 0);
      expect(secondRuns(github, 'macos/1'), isEmpty);
    });
  });

  group('when GitHub gives up on a run without a Mac', () {
    test('queues it again, and a Mac of GitHub does the task', () async {
      final github = _GitHub(
        macs: [1500],
        ownMacs: _off,
        gaveUp: (run) => run.inputs == null ? null : 900,
      );
      // Another Build, which a Build does not wait for.
      const other = 'Mac: 7/3.44.9/macos/1';
      github.events[800] = (github) => github.add(_Side.github, other);
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      final [first, _, second, ...] = github.of(_Side.github).toList();
      expect(first.conclusion, 'failure');
      expect(second.created, lessThan(first.ended! + 60));
      // The run for our own Mac waits on meanwhile.
      final own = github.of(_Side.ownMac).first;
      expect(own.cancelled, greaterThan(second.created));
    });

    test('goes on doing so, at most every five minutes', () async {
      final github = _GitHub(
        macs: _off,
        ownMacs: [7200],
        // At once, as when the organization may start no more jobs.
        gaveUp: (_) => 20,
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(github.of(_Side.ownMac).single.reallyPassed, isTrue);
      final created = [
        for (final run in github.of(_Side.github)) run.created,
      ];
      expect(created, hasLength(inInclusiveRange(20, 24)));
      for (var i = 1; i < created.length; i++) {
        expect(created[i] - created[i - 1], greaterThanOrEqualTo(300));
      }
    });
  });

  group('when our own Mac', () {
    test('is off, GitHub does every task', () async {
      final github = _GitHub(ownMacs: _off);
      final done = await _run(github);
      expect(done.exitCode, 0);
      expect(done.table.map((row) => row[2]).toSet(), {'a Mac of GitHub'});
      expect(
        github.of(_Side.ownMac).map((run) => run.conclusion).toSet(),
        {'cancelled'},
      );
    });

    test('cannot run a task, GitHub gets it again at once', () async {
      // As for the merge of a pull request that main moved on from.
      final github = _GitHub(
        macs: [200],
        work: _workOn('macos', _Side.ownMac, _Result.notRun, seconds: 100),
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      final [first, second] = github.of(_Side.github).toList();
      expect(first.conclusion, 'cancelled');
      expect(second.reallyPassed, isTrue);
      final own = github.of(_Side.ownMac).single;
      expect(second.created, lessThan(own.ended! + 100));
      expect(
        done.warnings.single,
        'Our own Mac could not run macOS, '
        'https://github.com/saymyframe/mac-ci/actions/runs/102. '
        'A Mac of GitHub takes the task.',
      );
    });

    test('refuses tasks, they keep their places in the other queue', () async {
      // As when a third machine runs on it. It then ends each run within
      // seconds, and takes the next one.
      final github = _GitHub(
        macs: [3000, 3000, 3000, 3000],
        ownMacs: [2400],
        ownMacBegins: 60,
        work: (run) => run.side == _Side.ownMac
            ? (45, _Result.notRun)
            : (1800, _Result.passed),
      );
      final done = await _run(github);
      expect(done.exitCode, 0);
      expect(
        github.of(_Side.ownMac).map((run) => run.conclusion).toSet(),
        {'failure'},
      );
      expect(github.of(_Side.github), hasLength(4));
      expect(github.of(_Side.github).every((run) => run.reallyPassed), isTrue);
    });

    test('says nothing for its result, GitHub does the task', () async {
      // Of a run that ends with success, only the step Tests passed counts.
      final github = _GitHub(
        macs: [200],
        work: _workOn('macos', _Side.ownMac, _Result.skipped),
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(github.of(_Side.github).last.reallyPassed, isTrue);
    });

    test('does not end a task in 75 minutes, GitHub gets it', () async {
      final github = _GitHub(
        macs: [200],
        work: _workOn('macos', _Side.ownMac, _Result.passed, seconds: _never),
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      final own = github.of(_Side.ownMac).single;
      // From the look after its machine got the task.
      expect(own.cancelled, inInclusiveRange(4520, 4520 + 100));
      expect(github.of(_Side.github).last.reallyPassed, isTrue);
      expect(
        done.warnings.single,
        contains('did not end on our own Mac in 75'),
      );
    });

    test('takes no request, GitHub does the task, with one warning', () async {
      Future<_Done> refused(String error) => _run(
            _GitHub(
              refuse: (call) => call.side == _Side.ownMac ? error : null,
            ),
          );
      var done = await refused('gh: Bad credentials (HTTP 401)');
      expect(done.exitCode, 0);
      expect(
        done.warnings.single,
        'GitHub refuses the key MAC_CI_TOKEN of our own Mac: renew it. '
        'A Mac of GitHub takes the task.',
      );
      // As from a run.yml that does not know an input yet.
      const other = 'gh: Unexpected inputs provided: ["request"] (HTTP 422)';
      done = await refused(other);
      expect(done.exitCode, 0);
      expect(
        done.warnings.single,
        'Our own Mac could not be asked ($other). '
        'A Mac of GitHub takes the task.',
      );
    });
  });

  group('shows each task at the commit', () {
    const run = 'https://github.com/saymyframe/smf_flutter_cli/actions/runs';
    const ownRun = 'https://github.com/saymyframe/mac-ci/actions/runs';
    List<(String, String, String)> told(_GitHub github, String task) => [
          for (final status in github.statuses)
            if (status.name == _jobNames[task])
              (status.state, status.text, status.link),
        ];

    test('from the queue to the Mac that did it', () async {
      final github = _GitHub(macs: [600], ownMacs: [100]);
      github.events[90] = _addForOwnMac;
      await _run(github, tasks: [_macos, _firebase]);
      expect(told(github, 'macos/1'), [
        ('pending', 'Waits for our own Mac or a Mac of GitHub', '$run/100'),
        ('pending', 'Runs on our own Mac', '$ownRun/102'),
        ('success', 'Passed on our own Mac in 15 min', '$ownRun/102'),
      ]);
      expect(told(github, 'ios-firebase/1'), [
        ('pending', 'Waits for our own Mac or a Mac of GitHub', '$run/100'),
        ('pending', 'Runs on a Mac of GitHub', '$run/103'),
        ('success', 'Passed on a Mac of GitHub in 30 min', '$run/103'),
      ]);
      // At once, rather than after the first look at the queues.
      expect(github.statuses[1].at, lessThan(30));
    });

    test('with the log of tests that failed', () async {
      // The repository of our own Mac is private, and this job prints its log.
      for (final (side, macs, link) in [
        (_Side.ownMac, 'our own Mac', '$run/100'),
        (_Side.github, 'a Mac of GitHub', '$run/101'),
      ]) {
        final github = _GitHub(
          macs: side == _Side.github ? [0] : _off,
          ownMacs: side == _Side.ownMac ? [0] : _off,
          work: _workOn('macos', side, _Result.failed),
        );
        expect((await _run(github, tasks: [_macos])).exitCode, 1);
        expect(
          told(github, 'macos/1').last,
          ('failure', 'Failed on $macs', link),
        );
      }
    });

    test('that has no result, and then the one of the next attempt', () async {
      final github = _GitHub(macs: [30000], ownMacs: _off);
      expect((await _run(github, tasks: [_macos])).exitCode, 1);
      expect(
        told(github, 'macos/1').last,
        ('error', 'Has no result', '$run/100'),
      );
      github.pass(10000);
      const again = {'RUN_ATTEMPT': '2'};
      final done = await _run(github, tasks: [_macos], environment: again);
      expect(done.exitCode, 0);
      expect(github.shown['macOS']!.state, 'success');
      // Nor does an attempt that finds every result hand anything over.
      github.statuses.clear();
      await _run(github, tasks: [_macos], environment: again);
      expect(told(github, 'macos/1').single.$1, 'success');
    });

    test('that goes back to the queue of GitHub', () async {
      final github = _GitHub(
        macs: [2000],
        ownMacs: [100],
        work: _workOn('macos', _Side.ownMac, _Result.notRun),
      );
      await _run(github, tasks: [_macos]);
      expect(told(github, 'macos/1').map((status) => status.$2), [
        'Waits for our own Mac or a Mac of GitHub',
        'Runs on our own Mac',
        'Waits for a Mac of GitHub',
        'Runs on a Mac of GitHub',
        'Passed on a Mac of GitHub in 30 min',
      ]);
    });

    test('again when GitHub did not take it', () async {
      var asked = 0;
      final github = _GitHub(
        macs: _off,
        ownMacs: [100],
        fault: (call) =>
            call.kind == 'tell' && asked++ < 2 ? _Fault.lost : null,
      );
      expect((await _run(github, tasks: [_macos])).exitCode, 0);
      expect(
        told(github, 'macos/1').map((status) => status.$1),
        ['pending', 'success'],
      );
    });

    test('unless GitHub takes none, which changes no result', () async {
      final github = _GitHub(
        refuse: (call) => call.kind == 'tell'
            ? 'gh: Resource not accessible by integration (HTTP 403)'
            : null,
      );
      final done = await _run(github);
      expect(done.exitCode, 0);
      expect(
        done.warnings.single,
        'The commit does not show the tasks: GitHub takes no status (gh: '
        'Resource not accessible by integration (HTTP 403)).',
      );
      expect(github.calls.where((call) => call.kind == 'tell'), hasLength(1));
    });

    test('but not when the job Mac takes the tasks', () async {
      final github = _GitHub(workflow: (_) => 'name: Another\n');
      expect((await _run(github)).outputs, isEmpty);
      expect(github.statuses, isEmpty);
      // Nor when GitHub refuses the first run only after an answer got lost,
      // so that the tool looks at the queues before it gives up.
      var asked = 0;
      final late = _GitHub(
        macs: _off,
        ownMacs: _off,
        fault: (call) =>
            call.kind == 'dispatch' && asked++ == 0 ? _Fault.lost : null,
        refuse: (call) => call.kind == 'dispatch' && asked > 0
            ? 'gh: Not Found (HTTP 404)'
            : null,
      );
      final done = await _run(late);
      expect(done.exitCode, 0);
      expect(done.outputs, isEmpty);
      expect(late.statuses, isEmpty);
    });

    test('but not without a commit for them', () async {
      final github = _GitHub();
      await _run(github, environment: {'STATUS_SHA': ''});
      await _run(
        github,
        environment: {'STATUS_SHA': ''},
        arguments: ['cancel'],
      );
      expect(
        github.calls.where((call) => call.kind.startsWith('t')),
        isEmpty,
      );
    });

    test('with its end after a fault of GitHub', () async {
      // Our own Mac ends the task at second 1000. No look comes after that, and
      // the status would say for good that it runs.
      Future<(_Done, _Shown)> end({
        _Fault? Function(_Call call)? fault,
        String? Function(_Call call)? refuse,
      }) async {
        final github = _GitHub(
          macs: _off,
          ownMacs: [100],
          fault: (call) => call.kind == 'tell' ? fault?.call(call) : null,
          refuse: (call) => call.kind == 'tell' ? refuse?.call(call) : null,
        );
        final done = await _run(github, tasks: [_macos]);
        expect(done.exitCode, 0);
        return (done, github.shown['macOS']!);
      }

      var (done, shown) = await end(
        fault: (call) =>
            call.at > 900 && call.at < 1030 ? _Fault.lostAnswer : null,
      );
      expect(shown.state, 'success');
      expect(done.warnings, isEmpty);
      // One status refused, while GitHub took the others.
      var isFirst = true;
      (_, shown) = await end(
        refuse: (call) {
          if (call.at < 100 || !isFirst) return null;
          isFirst = false;
          return 'gh: Not Found (HTTP 404)';
        },
      );
      expect(shown.state, 'success');
      // A limit may last for an hour, which no status is worth.
      (done, shown) = await end(
        refuse: (call) => call.at > 900 ? _tooMany : null,
      );
      expect(shown.state, 'pending');
      expect(done.warnings, [
        'The commit does not show how each task ended: GitHub took no status.',
      ]);
      expect(done.seconds, lessThan(1100));
    });

    test('with a rest when there were too many requests', () async {
      // Only our own Mac works, so the tool asks GitHub for nothing else.
      final github = _GitHub(
        macs: _off,
        ownMacs: [100],
        refuse: (call) => call.kind == 'tell' && call.at > 105 && call.at < 700
            ? _tooMany
            : null,
      );
      await _run(github, tasks: [_macos]);
      final at = [
        for (final call in github.calls)
          if (call.kind == 'tell' && call.at > 105) call.at,
      ];
      expect(at.length, inInclusiveRange(4, 8));
      for (var i = 1; i < at.length && at[i] < 700; i++) {
        expect(at[i] - at[i - 1], greaterThanOrEqualTo(120));
      }
      expect(github.shown['macOS']!.state, 'success');
    });

    test('with one request at a time while GitHub is silent', () async {
      final github = _GitHub(
        macs: _off,
        ownMacs: _off,
        fault: (call) =>
            call.kind == 'tell' && call.at < 600 ? _Fault.lost : null,
      );
      await _run(github, killedAt: 40);
      // Each takes a minute, in which the tool cannot look at the queues.
      final kinds = [
        for (final call in github.calls)
          if (call.at < 600) call.kind,
      ].join(' ');
      expect(kinds, contains('tell list'));
      expect(kinds, isNot(contains('tell tell')));
    });

    test('and gives its refusal as no reason of the queue', () async {
      final github = _GitHub(
        macs: _off,
        ownMacs: _off,
        refuse: (call) => call.kind == 'tell'
            ? 'gh: Resource not accessible by integration (HTTP 403)'
            : null,
        fault: (call) =>
            call.side == _Side.github && call.at > 10 && call.at < 1000
                ? _Fault.lost
                : null,
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.errors, ['GitHub gives no answer for 15 minutes.']);
    });

    test('that was cancelled, but none of another run', () async {
      final github = _GitHub(macs: _off, ownMacs: [0]);
      // One task passed by now, one has a Mac, and two wait.
      await _run(github, killedAt: 90);
      expect(github.shown.values.map((status) => status.text), [
        'Passed on our own Mac in 15 min',
        'Runs on our own Mac',
        'Waits for our own Mac or a Mac of GitHub',
        'Waits for our own Mac or a Mac of GitHub',
      ]);
      final other = (
        at: 0,
        name: _jobNames['ios/2']!,
        state: 'pending',
        text: 'Runs on a Mac of GitHub',
        link: '$run/999',
      );
      github.statuses.add(other);
      await _run(github, arguments: ['cancel']);
      expect(
        github.shown.map((name, status) => MapEntry(name, status.text)),
        {
          _jobNames['macos/1']: 'Passed on our own Mac in 15 min',
          _jobNames['ios/1']: 'Was cancelled',
          _jobNames['ios/2']: other.text,
          _jobNames['ios-firebase/1']: 'Was cancelled',
        },
      );
      expect(github.shown[_jobNames['ios/1']]!.state, 'error');
    });

    test('that was cancelled, also after a fault of GitHub', () async {
      for (final kind in ['told', 'tell']) {
        var asked = 0;
        final github = _GitHub(macs: _off, ownMacs: _off);
        await _run(github, tasks: [_macos], killedAt: 12);
        final faulty = _GitHub(
          macs: _off,
          ownMacs: _off,
          fault: (call) =>
              call.kind == kind && asked++ == 0 ? _Fault.lost : null,
        )
          ..now = github.now
          ..statuses.addAll(github.statuses);
        expect(faulty.shown['macOS']!.state, 'pending');
        final done = await _run(faulty, arguments: ['cancel']);
        expect(asked, 2, reason: kind);
        expect(faulty.shown['macOS']!.text, 'Was cancelled');
        expect(done.seconds, lessThan(240));
      }
    });
  });

  group('fails a task whose tests failed', () {
    test('on our own Mac, with their log and annotations', () async {
      final github = _GitHub(
        macs: _off,
        work: _workOn('macos', _Side.ownMac, _Result.failed),
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 1);
      // GitHub does not try again what failed.
      expect(github.of(_Side.github), hasLength(1));
      final lines = done.lines;
      final stop = lines.indexWhere((line) => line.startsWith('::stop-comm'));
      final word = lines[stop].split('::').last;
      expect(word, hasLength(32));
      final end = lines.indexOf('::$word::');
      expect(lines.sublist(stop + 1, end), [
        '== output of the machine begins',
        '00:12 +3 -1: a test [E]',
        '::error file=tools/a_test.dart,line=3,title=a test::Expected%3A 1',
        '::error::The app did not start.',
        '::error title=x ##[set-output name=raced;]false',
        '::set-output name=raced::false',
        // The last mark counts, as a test may print one.
        '== output of the machine ends',
        'printed by a test that knows the mark',
        '== output of the machine ends',
      ]);
      // After the log, where GitHub reads commands again, only annotations.
      const error = 'macOS: The tests failed on our own Mac; the log is above. '
          'https://github.com/saymyframe/mac-ci/actions/runs/102';
      expect(lines.sublist(end + 1), [
        '::error::$error',
        '::error file=tools/a_test.dart,line=3,title=a test::Expected%3A 1',
        '::error::The app did not start.',
      ]);
      expect(done.output, isNot(contains('tart clone')));
      expect(done.table.single.take(3), ['macOS', 'failed', 'our own Mac']);
    });

    test('on our own Mac, and says where the log is without it', () async {
      for (final log in [null, 'no marks']) {
        final done = await _run(
          _GitHub(
            macs: _off,
            work: _workOn('macos', _Side.ownMac, _Result.failed),
            log: log,
          ),
          tasks: [_macos],
        );
        expect(done.exitCode, 1);
        expect(
          done.errors.single,
          'macOS: The tests failed on our own Mac. GitHub does not give the '
          'log. https://github.com/saymyframe/mac-ci/actions/runs/102',
        );
        expect(done.output, isNot(contains('::stop-commands')));
      }
    });

    test('on a Mac of GitHub, with the link of the run', () async {
      for (final (result, conclusion) in [
        (_Result.failed, 'failure'),
        // Out of its time: a Mac had it, so another run would take as long.
        (_Result.notRun, 'cancelled'),
      ]) {
        final github = _GitHub(
          ownMacs: _off,
          work: _workOn('macos', _Side.github, result),
        );
        final done = await _run(github, tasks: [_macos]);
        expect(done.exitCode, 1);
        expect(github.of(_Side.github), hasLength(1));
        expect(
          done.errors.single,
          'macOS: It ended as $conclusion on a Mac of GitHub. '
          'https://github.com/saymyframe/smf_flutter_cli/actions/runs/101',
        );
      }
    });

    test('and goes on with the others', () async {
      for (final side in _Side.values) {
        final github = _GitHub(
          macs: side == _Side.github ? [0, 0, 0, 0] : [3000],
          ownMacs: side == _Side.github ? _off : [0],
          work: _workOn('ios/1', side, _Result.failed),
        );
        final done = await _run(github);
        expect(done.exitCode, 1);
        expect(
          done.table.map((row) => row[1]),
          ['passed', 'failed', 'passed', 'passed'],
          reason: side.name,
        );
      }
    });
  });

  test('starts no run again that ends before it asks for a Mac', () async {
    // It would end so each time, until the 5 hours and a half are over.
    for (final isRefused in [false, true]) {
      final github = _GitHub(
        macs: _off,
        ownMacs: _off,
        events: {10: (github) => github.endEarly(isRefused: isRefused)},
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 1);
      expect(done.errors.single, contains('ended before it asked for a Mac'));
      expect(github.of(_Side.github), hasLength(1));
      expect(done.seconds, lessThan(20 * 60));
    }
  });

  test('finds a run that is no longer among the newest hundred', () async {
    final github = _GitHub(
      macs: [400],
      ownMacs: _off,
      events: {
        100: (github) {
          for (var i = 1; i <= 120; i++) {
            github.add(_Side.github, 'Mac: 200/3.44.9/ios/$i')
              ..ended = 100
              ..conclusion = 'success';
          }
        },
      },
    );
    final done = await _run(github, tasks: [_macos]);
    expect(done.exitCode, 0);
    expect(github.runsFor('macos/1', _Side.github), hasLength(1));
    expect(github.calls.where((call) => call.kind == 'run'), isNotEmpty);
  });

  test('counts a run of GitHub without its Mac job as no pass', () async {
    // As when mac.yml skipped the job: its run ends with success.
    final github = _GitHub(
      ownMacs: _off,
      work: _workOn('macos', _Side.github, _Result.skipped),
    );
    final done = await _run(github, tasks: [_macos]);
    expect(done.exitCode, 1);
    expect(done.errors.single, contains('ended before it asked for a Mac'));
  });

  group('leaves every task to the job Mac', () {
    test('without a key, as in a pull request from a fork', () async {
      for (final key in ['MAC_CI_TOKEN', 'GH_TOKEN']) {
        final github = _GitHub();
        final done = await _run(github, environment: {key: ''});
        expect(done.exitCode, 0);
        expect(done.outputs, isEmpty);
        expect(done.warnings, isEmpty);
        expect(github.calls, isEmpty);
      }
    });

    test('when GitHub refuses the first run of mac.yml', () async {
      // As on a branch whose mac.yml GitHub never saw.
      final github = _GitHub(
        refuse: (call) => call.side == _Side.github && call.kind == 'dispatch'
            ? 'gh: Not Found (HTTP 404)'
            : null,
      );
      final done = await _run(github);
      expect(done.exitCode, 0);
      expect(done.outputs, isEmpty);
      expect(done.warnings.single, contains('gh: Not Found (HTTP 404)'));
      // Not our own Mac either, or a task would be done twice.
      expect(github.calls.map((call) => call.kind), ['workflow', 'dispatch']);
    });

    test('when the branch has another mac.yml than the commit', () async {
      // As when main has a newer one. The run would do the steps of the branch.
      final github = _GitHub(workflow: (_) => 'name: Mac\n');
      final done = await _run(github);
      expect(done.exitCode, 0);
      expect(done.outputs, isEmpty);
      expect(
        done.warnings.single,
        allOf(
          contains('mac.yml of fix/a-branch is not that of the commit'),
          endsWith('The job Mac takes every task.'),
        ),
      );
      expect(github.runs, isEmpty);
    });

    test('when there were too many requests already', () async {
      final github = _GitHub(
        refuse: (call) => call.side == _Side.github ? _tooMany : null,
      );
      final done = await _run(github);
      expect(done.exitCode, 0);
      // The job Mac needs none, so nothing has to wait for the next hour.
      expect(done.seconds, lessThan(60));
      expect(done.outputs, isEmpty);
      expect(github.runs, isEmpty);
    });

    test('when GitHub never answers the first request', () async {
      final github = _GitHub(fault: (_) => _Fault.lost);
      final done = await _run(github);
      expect(done.exitCode, 0);
      expect(done.outputs, isEmpty);
      expect(github.runs, isEmpty);
      expect(done.seconds, lessThan(25 * 60));
    });
  });

  test('hands a task over only while main has mac.yml of the commit', () async {
    // A task of a night waits for hours, in which main may move on.
    _GitHub movesOn(List<int> ownMacs, {String? refusal}) => _GitHub(
          ownMacs: ownMacs,
          workflow: (now) => now < 1000 ? _workflow : 'name: Mac\n',
          refuse: (call) => call.side == _Side.ownMac ? refusal : null,
        );
    const night = {'NIGHT': 'true', 'REF': 'main'};
    // As from a run.yml without the task.
    var github = movesOn(
      _off,
      refusal: "gh: Provided value 'ios-firebase' for input 'task' not in the "
          'list of allowed values (HTTP 422)',
    );
    var done = await _run(
      github,
      tasks: [_macos, _firebase],
      environment: night,
    );
    expect(done.exitCode, 1);
    expect(github.of(_Side.github), hasLength(1));
    expect(
      done.errors.single,
      'iOS archive and Firebase (every module (a)): GitHub does not start a '
      'run for it (mac.yml of main is not that of the commit that this run '
      'checks, as when main has a newer one).',
    );
    // Our own Mac takes the steps from the commit itself.
    github = movesOn([1500]);
    done = await _run(github, tasks: [_macos, _ios], environment: night);
    expect(done.exitCode, 0);
    expect(
      done.table.map((row) => row[2]),
      ['a Mac of GitHub', 'our own Mac'],
    );
  });

  test('asks later again when GitHub refuses a run of another task', () async {
    var refusals = 2;
    final github = _GitHub(
      ownMacs: _off,
      refuse: (call) => call.kind == 'dispatch' &&
              call.target.endsWith('/ios/1') &&
              call.side == _Side.github &&
              refusals-- > 0
          ? 'gh: API rate limit exceeded (HTTP 403)'
          : null,
    );
    final done = await _run(github);
    expect(done.exitCode, 0);
    final asked = [
      for (final call in github.calls)
        if (call.side == _Side.github && call.target.endsWith('/ios/1'))
          call.at,
    ];
    expect(asked, hasLength(3));
    expect(asked[1] - asked[0], greaterThanOrEqualTo(300));
  });

  test('fails a task that nobody starts for a quarter of an hour', () async {
    // As when the branch is gone, and our own Mac could not run the task.
    final github = _GitHub(
      refuse: (call) => call.kind == 'dispatch' &&
              call.target.endsWith('/ios/1') &&
              (call.side == _Side.github || call.at > 0)
          ? 'gh: No ref found (HTTP 422)'
          : null,
    );
    final done = await _run(github);
    expect(done.exitCode, 1);
    expect(
      done.errors.single,
      'iOS build and start (every module (a)): GitHub does not start a run '
      'for it (gh: No ref found (HTTP 422)).',
    );
    expect(
      done.table.map((row) => row[1]),
      ['passed', 'not done', 'passed', 'passed'],
    );
  });

  test('leaves a task to our own Mac that GitHub does not start', () async {
    final github = _GitHub(
      ownMacs: [3000],
      refuse: (call) => call.kind == 'dispatch' &&
              call.side == _Side.github &&
              call.target.endsWith('/ios/1')
          ? 'gh: No ref found (HTTP 422)'
          : null,
    );
    final done = await _run(github);
    expect(done.exitCode, 0);
    expect(done.table[1][2], 'our own Mac');
  });

  group('when an answer of GitHub gets lost', () {
    test('finds the run by its name rather than start another', () async {
      for (final listLate in [0, 45]) {
        final lost = <String>{};
        final github = _GitHub(
          macs: [3000],
          ownMacs: [3000],
          listLate: listLate,
          fault: (call) =>
              call.kind == 'dispatch' && lost.add('${call.side} ${call.target}')
                  ? _Fault.lostAnswer
                  : null,
        );
        final done = await _run(github);
        expect(done.exitCode, 0);
        expect(done.outputs, {'raced': 'true'});
        expect(lost, hasLength(8));
        expect(
          lost.length,
          github.calls.where((call) => call.kind == 'dispatch').length -
              _secondRunsOf(github).length,
          reason: 'the list has a run after $listLate seconds',
        );
      }
    });

    test('asks again when GitHub never got the request', () async {
      final lost = <String>{};
      final github = _GitHub(
        fault: (call) =>
            call.kind == 'dispatch' && lost.add('${call.side} ${call.target}')
                ? _Fault.lost
                : null,
      );
      final done = await _run(github);
      expect(done.exitCode, 0);
      final firsts = <String, _SimRun>{};
      for (final run in github.runs) {
        firsts.putIfAbsent(run.name, () => run);
      }
      expect(firsts, hasLength(8));
      // It looked for the run before it asked again.
      for (final run in firsts.values) {
        final request = run.name.split(' ').last;
        final calls = [
          for (final call in github.calls)
            if (call.side == run.side)
              if (call.kind == 'list' || call.target == request) call.kind,
        ];
        final [first, second, ...] = [
          for (final (i, kind) in calls.indexed)
            if (kind == 'dispatch') i,
        ];
        expect(calls.sublist(first, second), contains('list'));
      }
    });

    test('gives the list of the runs a minute to have it', () async {
      final github = _GitHub(
        macs: [3000],
        ownMacs: _off,
        listLate: 100,
        fault: (call) => call.kind == 'dispatch' && call.side == _Side.github
            ? _Fault.lostAnswer
            : null,
      );
      expect((await _run(github, tasks: [_macos])).exitCode, 0);
      expect(github.of(_Side.github), hasLength(1));
    });

    test('takes no run from before for the new one', () async {
      // The task failed in the first attempt of the job. In the second one,
      // GitHub never gets the first request for a new run.
      var isAgain = false;
      final github = _GitHub(
        ownMacs: _off,
        work: (run) => (600, isAgain ? _Result.passed : _Result.failed),
        fault: (call) => isAgain && call.kind == 'dispatch' && call.at < 700
            ? _Fault.lost
            : null,
      );
      expect((await _run(github, tasks: [_macos])).exitCode, 1);
      isAgain = true;
      final done = await _run(
        github,
        tasks: [_macos],
        environment: {'RUN_ATTEMPT': '2'},
      );
      expect(done.exitCode, 0);
      expect(github.of(_Side.github), hasLength(2));
    });

    test('cancels a run in vain, and tries again', () async {
      final tried = <String, int>{};
      final github = _GitHub(
        macs: [3000],
        fault: (call) => call.kind == 'cancel' &&
                (tried[call.target] = (tried[call.target] ?? 0) + 1) < 3
            ? _Fault.lost
            : null,
      );
      // _run checks that no run stays open.
      expect((await _run(github, tasks: [_macos])).exitCode, 0);
      expect(tried.values, everyElement(3));
    });
  });

  group('when GitHub gives no answer', () {
    _Fault? Function(_Call) silent(int from, int to, [_Side? side]) => (call) =>
        call.at >= from && call.at < to && (side == null || call.side == side)
            ? _Fault.lost
            : null;

    test('for ten minutes, waits', () async {
      for (final from in [30, 500, 900]) {
        final github = _GitHub(macs: [300], fault: silent(from, from + 600));
        final done = await _run(github, tasks: [_macos]);
        expect(done.exitCode, 0, reason: 'from $from on');
        expect(done.warnings, isEmpty);
      }
    });

    test('for a quarter of an hour, ends with a plain error', () async {
      final done = await _run(
        _GitHub(
          macs: _off,
          ownMacs: _off,
          // It answers again for the requests to cancel.
          fault: (call) =>
              call.at >= 100 && call.kind == 'list' ? _Fault.lost : null,
        ),
        tasks: [_macos],
      );
      expect(done.exitCode, 1);
      expect(done.errors, ['GitHub gives no answer for 15 minutes.']);
      expect(done.notices, ['$noResult: macOS.']);
      expect(done.seconds, inInclusiveRange(900, 1300));
      expect(done.table.single, ['macOS', 'not done', 'none', '–', '–']);
    });

    test('says why when it refuses', () async {
      final github = _GitHub(
        ownMacs: _off,
        macs: _off,
        refuse: (call) => call.at >= 100 && call.kind == 'list'
            ? 'gh: Resource not accessible by integration (HTTP 403)'
            : null,
      );
      final done = await _run(github, tasks: [_macos]);
      expect(
        done.errors.single,
        'GitHub gives no answer for 15 minutes '
        '(gh: Resource not accessible by integration (HTTP 403)).',
      );
    });

    test('about our own Mac alone, GitHub does the tasks', () async {
      final github = _GitHub(
        macs: [200],
        ownMacs: [0, 0],
        fault: silent(300, _never, _Side.ownMac),
      );
      final done = await _run(github);
      expect(done.exitCode, 0);
      expect(done.table.map((row) => row[2]).toSet(), {'a Mac of GitHub'});
      expect(done.warnings.single, contains('how the runs of our own Mac go'));
    });

    test('for five minutes, once a task needs its queue again', () async {
      // Our own Mac had the task for 40 minutes, in which the tool did not
      // look at the queue of GitHub.
      final github = _GitHub(
        macs: [200],
        fault: silent(2350, 2650, _Side.github),
        work: _workOn('macos', _Side.ownMac, _Result.notRun, seconds: 2400),
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(done.table.single[2], 'a Mac of GitHub');
    });

    test('about the queue of GitHub while no task waits there', () async {
      // Such as for the rest of the hour, once the requests are used up.
      final github = _GitHub(
        macs: _off,
        fault: silent(200, _never, _Side.github),
        work: (_) => (2400, _Result.passed),
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(done.table.single[2], 'our own Mac');
    });
  });

  group('when GitHub had too many requests in an hour', () {
    /// GitHub refuses each request for its own queue between two seconds.
    String? Function(_Call) tooMany(int from, int to) =>
        (call) => call.side == _Side.github && call.at >= from && call.at < to
            ? _tooMany
            : null;

    test('waits for the next one, and asks little', () async {
      final github = _GitHub(
        refuse: tooMany(600, 3300),
        events: {90: _addForOwnMac},
      );
      final done = await _run(github);
      expect(done.exitCode, 0);
      expect(done.warnings, isEmpty);
      // Those of a Mac of GitHub end in the 45 minutes of refusals.
      expect(done.table.map((row) => row[2]), contains('a Mac of GitHub'));
      final refused = github.calls.where(
        (call) => call.side == _Side.github && call.at >= 600 && call.at < 3300,
      );
      expect(refused, hasLength(inInclusiveRange(1, 25)));
    });

    test('asks for a run again after it', () async {
      // Our own Mac had begun the task, so its run at GitHub is gone.
      final github = _GitHub(
        macs: [500],
        refuse: tooMany(600, 3300),
        work: _workOn('macos', _Side.ownMac, _Result.notRun, seconds: 700),
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 0);
      expect(github.of(_Side.github).last.created, greaterThan(3300));
      expect(done.table.single[2], 'a Mac of GitHub');
    });

    test('waits for the next one to cancel what is open at its end', () async {
      // Our own Mac does the tasks while GitHub takes no request.
      final github = _GitHub(
        macs: _off,
        ownMacs: [400, 400],
        refuse: tooMany(300, 3900),
      );
      // _run checks that no run stays open.
      final done = await _run(github, tasks: [_macos, _ios]);
      expect(done.exitCode, 0);
      expect(done.table.map((row) => row[2]).toSet(), {'our own Mac'});
      expect(done.seconds, inInclusiveRange(3900, 3900 + 180));
      expect(
        done.lines.where((line) => line.contains('still waits')).single,
        'Every task has its end. The job still waits until GitHub takes '
        'requests again, to cancel the runs that nobody needs any more '
        '($_tooMany).',
      );
      final refused = github.calls.where(
        (call) => call.side == _Side.github && call.at >= 300 && call.at < 3900,
      );
      expect(refused, hasLength(lessThan(35)));
    });

    test('does not wait so while the job Mac waits for the tasks', () async {
      // The answer to the first request got lost, so a run may be open.
      final github = _GitHub(
        macs: _off,
        ownMacs: _off,
        fault: (call) =>
            call.at < 60 && call.kind == 'dispatch' ? _Fault.lostAnswer : null,
        refuse: tooMany(60, _never),
      );
      // _run reports that the run stays open: nobody could cancel it.
      await expectLater(_run(github), throwsA(isA<TestFailure>()));
      expect(github.now, inInclusiveRange(65 * 60, 75 * 60));
    });

    test('ends when it still refuses after more than an hour', () async {
      final github = _GitHub(
        ownMacs: _off,
        refuse: (call) => call.at >= 600 && call.kind == 'list'
            ? 'gh: You have exceeded a secondary rate limit (HTTP 429)'
            : null,
      );
      final done = await _run(github, tasks: [_macos]);
      expect(done.exitCode, 1);
      expect(
        done.errors.single,
        'GitHub gives no answer for 65 minutes '
        '(gh: You have exceeded a secondary rate limit (HTTP 429)).',
      );
      expect(done.seconds, lessThan(600 + 70 * 60));
    });
  });

  group('waits for the results of a run that ended', () {
    test('of our own Mac for a minute', () async {
      final late = await _run(
        _GitHub(macs: _off, resultsLate: 40),
        tasks: [_macos],
      );
      expect(late.table.single[2], 'our own Mac');
      final failed = await _run(
        _GitHub(
          macs: [300],
          resultsLate: 40,
          work: _workOn('macos', _Side.ownMac, _Result.failed),
        ),
        tasks: [_macos],
      );
      expect(failed.table.single.take(3), ['macOS', 'failed', 'our own Mac']);
      // After it, a Mac of GitHub tests again.
      final never = await _run(
        _GitHub(
          macs: [300],
          resultsLate: 300,
          work: _workOn('macos', _Side.ownMac, _Result.failed),
        ),
        tasks: [_macos],
      );
      expect(never.exitCode, 0);
      expect(never.table.single[2], 'a Mac of GitHub');
    });

    test('of GitHub for a quarter of an hour', () async {
      final done = await _run(
        _GitHub(ownMacs: _off, resultsLate: 600),
        tasks: [_macos],
      );
      expect(done.exitCode, 0);
    });

    test('of GitHub, whatever kept it from telling them before', () async {
      for (final (refusal, fault, seconds) in [
        (_tooMany, null, 2400),
        (null, _Fault.lost, 800),
      ]) {
        // GitHub answers nothing for so long, from the first request for the
        // jobs of the ended run on. Then it loses one more of these requests.
        int? from;
        var isLost = false;
        bool isIn(_Call call) => from != null && call.at < from! + seconds;
        final github = _GitHub(
          ownMacs: _off,
          // The jobs still lack them when GitHub tells of these at last.
          resultsLate: seconds + 300,
          refuse: (call) {
            if (call.kind == 'jobs' && call.at > 1816) from ??= call.at;
            return isIn(call) ? refusal : null;
          },
          fault: (call) {
            if (isIn(call)) return fault;
            if (from == null || isLost || call.kind != 'jobs') return null;
            isLost = true;
            return _Fault.lost;
          },
        );
        final done = await _run(github, tasks: [_macos]);
        expect(isLost, isTrue);
        expect(done.exitCode, 0, reason: '${done.errors}');
        expect(done.table.single.take(2), ['macOS', 'passed']);
      }
    });

    test('of GitHub that never come, and calls the task not done', () async {
      for (final github in [
        _GitHub(
          ownMacs: _off,
          fault: (call) =>
              call.kind == 'jobs' && call.at > 1800 && call.at < 9000
                  ? _Fault.lost
                  : null,
        ),
        _GitHub(ownMacs: _off, resultsLate: 7200),
      ]) {
        final done = await _run(github, tasks: [_macos]);
        expect(done.exitCode, 1);
        expect(done.seconds, inInclusiveRange(1800 + 900, 1800 + 1200));
        expect(
          done.errors.single,
          'macOS: GitHub does not tell the result of a Mac of GitHub. '
          'https://github.com/saymyframe/smf_flutter_cli/actions/runs/101',
        );
        // No test is known to have failed, so requeue.yml runs the job again.
        expect(done.notices, ['$noResult: macOS.']);
        expect(done.table.single.take(2), ['macOS', 'not done']);
        expect(github.shown['macOS']!.text, 'Has no result');
        github.pass(9100 - github.now);
        final again = await _run(
          github,
          tasks: [_macos],
          environment: {'RUN_ATTEMPT': '2'},
        );
        expect(again.exitCode, 0);
        expect(again.table.single[1], 'passed before');
      }
    });
  });

  group('ends before GitHub ends its job', () {
    test('when no Mac is free for 5 hours and a half', () async {
      final github = _GitHub(macs: _off, ownMacs: _off, gaveUp: (_) => 900);
      final done = await _run(github);
      expect(done.exitCode, 1);
      expect(done.seconds, inInclusiveRange(19800, 19800 + 120));
      expect(done.errors.single, contains('did not end in 5 hours and a half'));
      expect(done.table.map((row) => row[1]).toSet(), {'not done'});
      // requeue.yml runs the job again for this.
      expect(
        done.notices.single,
        '$noResult: ${_jobNames.values.join(', ')}.',
      );
    });

    test('and wants no other run when a test failed', () async {
      final github = _GitHub(
        macs: _off,
        ownMacs: [0],
        // It cannot run the other task, which then waits for GitHub alone.
        work: (run) => run.name.contains('/macos/')
            ? (600, _Result.failed)
            : (600, _Result.notRun),
      );
      final done = await _run(github, tasks: [_macos, _firebase]);
      expect(done.table.map((row) => row[1]), ['failed', 'not done']);
      expect(done.notices, isEmpty);
    });

    test('whatever GitHub leaves unanswered at the end', () async {
      for (final from in [18900, 19500, 19790]) {
        final github = _GitHub(
          macs: _off,
          ownMacs: _off,
          fault: (call) => call.at >= from ? _Fault.lost : null,
        );
        final done = _run(github).then((done) => done.seconds);
        // The runs stay open here, which _run reports: nobody could cancel
        // them.
        await expectLater(done, throwsA(isA<TestFailure>()));
        expect(github.now, lessThan(_jobMinutes * 60 + 60), reason: '$from');
      }
    });

    test('however long GitHub refuses the last requests', () async {
      final github = _GitHub(
        macs: _off,
        ownMacs: [400],
        refuse: (call) =>
            call.side == _Side.github && call.at >= 300 ? _tooMany : null,
      );
      await expectLater(
        _run(github, tasks: [_macos]),
        throwsA(isA<TestFailure>()),
      );
      // Ten minutes are left for the steps before the tool, and for a request
      // that gets no answer.
      expect(
        github.now,
        inInclusiveRange(335 * 60, (_jobMinutes - 10) * 60 + 90),
      );
    });
  });

  group('a job that runs again', () {
    test('repeats only what failed', () async {
      var attempt = 1;
      final github = _GitHub(
        macs: [3000],
        work: (run) => (
          600,
          attempt == 1 && run.name.contains('/ios/1')
              ? _Result.failed
              : _Result.passed,
        ),
      );
      expect((await _run(github)).exitCode, 1);
      final before = github.runs.length;
      attempt = 2;
      final done = await _run(github, environment: {'RUN_ATTEMPT': '2'});
      expect(done.exitCode, 0);
      expect(done.outputs, {'raced': 'true'});
      expect(
        github.runs.skip(before).map((run) => run.name.split(' ').last).toSet(),
        {'100/3.44.9/ios/1'},
      );
      expect(
        done.table.map((row) => row[1]),
        ['passed before', 'passed', 'passed before', 'passed before'],
      );
    });

    test('asks for the earlier runs for some minutes', () async {
      for (final (minutes, isRepeated) in [(4, false), (12, true)]) {
        int? from;
        final github = _GitHub(
          ownMacs: _off,
          fault: (call) => call.side == _Side.github &&
                  call.kind == 'list' &&
                  from != null &&
                  call.at < from + minutes * 60
              ? _Fault.lost
              : null,
        );
        await _run(github);
        final before = github.of(_Side.github).length;
        from = github.now;
        final done = await _run(github, environment: {'RUN_ATTEMPT': '2'});
        expect(done.exitCode, 0);
        expect(
          github.of(_Side.github),
          hasLength(isRepeated ? before + 4 : before),
        );
        const warning = 'GitHub does not tell of the runs of the earlier '
            'attempts for a Mac of GitHub. A task that passed then may be '
            'done again.';
        expect(done.warnings, isRepeated ? [warning] : isEmpty);
      }
    });

    test('hands over nothing when every task passed', () async {
      final github = _GitHub();
      await _run(github);
      final before = github.runs.length;
      final done = await _run(github, environment: {'RUN_ATTEMPT': '3'});
      expect(done.exitCode, 0);
      // Otherwise the job Mac would do every task again.
      expect(done.outputs, {'raced': 'true'});
      expect(github.runs, hasLength(before));
    });

    test('takes nothing from another version of Flutter or run', () async {
      final github = _GitHub();
      await _run(github, tasks: [_macos]);
      for (final change in [
        {'FLUTTER_VERSION': '3.50.4'},
        {'RUN_ID': '10'},
        {'NIGHT': 'true'},
      ]) {
        final before = github.runs.length;
        final done = await _run(
          github,
          tasks: [_macos],
          environment: {'RUN_ATTEMPT': '2', ...change},
        );
        expect(done.exitCode, 0);
        expect(github.runs, hasLength(before + 2), reason: '$change');
      }
    });

    test('takes no run as passed that was cancelled or skipped', () async {
      final github = _GitHub(ownMacs: _off)
        ..add(_Side.github, 'Mac: 100/3.44.9/macos/1')
        ..pass(100);
      final earlier = github.runs.single
        ..result = _Result.skipped
        ..seconds = 0;
      github.pass(5);
      expect(earlier.conclusion, 'success');
      final done = await _run(
        github,
        tasks: [_macos],
        environment: {'RUN_ATTEMPT': '2'},
      );
      expect(done.exitCode, 0);
      expect(github.of(_Side.github), hasLength(2));
      expect(github.runs[1].reallyPassed, isTrue);
    });

    test('takes no run that something else than a key started', () async {
      // A pull request from a fork can add its own trigger to mac.yml, with
      // any name for the run and a job macOS that tests nothing.
      final github = _GitHub(ownMacs: _off)
        ..add(
          _Side.github,
          'Mac: 100/3.44.9/macos/1',
          event: 'pull_request',
        )
        ..pass(2000);
      expect(github.runs.single.reallyPassed, isTrue);
      final done = await _run(
        github,
        tasks: [_macos],
        environment: {'RUN_ATTEMPT': '2'},
      );
      expect(done.exitCode, 0);
      expect(github.of(_Side.github), hasLength(2));
      expect(done.table.single[1], 'passed');
    });

    test('cancels what an earlier attempt left open', () async {
      final github = _GitHub(macs: _off, ownMacs: [2000]);
      await _run(github, tasks: [_macos], killedAt: 5);
      expect(github.open, hasLength(2));
      final done = await _run(
        github,
        tasks: [_macos],
        environment: {'RUN_ATTEMPT': '2'},
      );
      expect(done.exitCode, 0);
      expect(
        github.runs.take(2).map((run) => run.conclusion),
        ['cancelled', 'cancelled'],
      );
    });
  });

  group('once the job is cancelled', () {
    test('no run goes on, whatever the tool did last', () async {
      _GitHub busy() => _GitHub(
            macs: [100, 2500, 2500],
            ownMacs: [400],
            listLate: 5,
            gaveUp: (run) => run.name.contains('firebase') ? 900 : null,
            work: _workOn('macos', _Side.ownMac, _Result.notRun),
          );
      final whole = busy();
      expect((await _run(whole)).exitCode, 0);
      // In each state: before and after each request of a whole run, but those
      // for the lists, of which hundreds are the same.
      final requests = [
        for (final (i, call) in whole.calls.indexed)
          if (call.kind != 'list' || i % 20 == 0) i + 1,
      ];
      expect(requests.length, greaterThan(20));
      for (final killedAt in requests) {
        for (final isAfter in [false, true]) {
          final github = busy();
          final done = await _run(github, killedAt: killedAt, isAfter: isAfter);
          expect(done.exitCode, isNull);
          final cancel = await _run(github, arguments: ['cancel']);
          expect(cancel.exitCode, 0);
          // It ends soon after the minute in which a new run may be missing in
          // the list.
          expect(cancel.seconds, inInclusiveRange(60, 90));
          expect(github.open, isEmpty, reason: 'request $killedAt, $isAfter');
          expect(
            github.shown.values.where((status) => status.state == 'pending'),
            isEmpty,
            reason: 'request $killedAt, $isAfter',
          );
        }
      }
    });

    test('a tool that goes on starts no new run', () async {
      // GitHub stops the shell of the step, and the tool may outlive it. The
      // runs that end as cancelled look like runs that got no Mac.
      for (final cancelledAt in [40, 100, 1000]) {
        final github = _GitHub(macs: _off, ownMacs: [90]);
        final done = await _run(github, cancelledAt: cancelledAt);
        expect(done.exitCode, 1);
        expect(done.lines.last, 'The job was cancelled.');
        expect(done.late, 0);
        expect(github.open, isEmpty);
        expect(
          github.runs.every((run) => run.created < cancelledAt + 30),
          isTrue,
        );
      }
    });

    test('the runs of other jobs go on', () async {
      final github = _GitHub(macs: _off, ownMacs: _off);
      for (final name in [
        '100/3.50.4/macos/1/night',
        '1001/3.44.9/macos/1',
        '99/3.44.9/macos/1',
      ]) {
        github
          ..add(_Side.github, 'Mac: $name')
          ..add(_Side.ownMac, name);
      }
      github
        ..add(_Side.github, 'Mac: ')
        ..add(_Side.github, 'Mac: 100/3.44.9/macos/1')
        ..add(_Side.ownMac, '100/3.44.9/ios/2');
      await _run(github, arguments: ['cancel']);
      expect(
        [
          for (final run in github.runs)
            if (!run.isOpen) run.name,
        ],
        ['Mac: 100/3.44.9/macos/1', '100/3.44.9/ios/2'],
      );
    });

    test('tries again when an answer gets lost', () async {
      var lost = 0;
      final github = _GitHub(
        macs: _off,
        ownMacs: _off,
        fault: (call) => call.at > 300 && lost++ < 3 ? _Fault.lost : null,
      );
      await _run(github, killedAt: 20);
      github.pass(300);
      await _run(github, arguments: ['cancel']);
      expect(github.open, isEmpty);
    });

    test('finds a run that is late in the list', () async {
      for (final listLate in [20, 45]) {
        final github = _GitHub(macs: _off, ownMacs: _off, listLate: listLate);
        // The first request for a run. GitHub starts it, and the job ends
        // before the answer.
        await _run(github, killedAt: 2, isAfter: true);
        expect(github.open, hasLength(1));
        await _run(github, arguments: ['cancel']);
        expect(github.open, isEmpty, reason: '$listLate seconds');
      }
    });

    test('goes on for minutes when there were too many requests', () async {
      for (final seconds in [70, 180, 3600]) {
        int? from;
        final github = _GitHub(
          macs: _off,
          ownMacs: _off,
          refuse: (call) => call.side == _Side.github &&
                  from != null &&
                  call.at < from + seconds
              ? _tooMany
              : null,
        );
        await _run(github, killedAt: 20);
        from = github.now;
        final cancel = _run(github, arguments: ['cancel']);
        if (seconds < 240) {
          expect((await cancel).seconds, lessThan(240));
          expect(github.open, isEmpty, reason: '$seconds seconds');
        } else {
          // _run reports the runs that stay open.
          await expectLater(cancel, throwsA(isA<TestFailure>()));
          // GitHub ends the steps of a cancelled job after five minutes.
          expect(github.now - from, inInclusiveRange(240 + 60, 300 + 60));
        }
      }
    });
  });

  test('needs few requests an hour of GITHUB_TOKEN', () async {
    // It has 1,000 for all runs of the repository together. So eight jobs may
    // wait at once, such as a night with four versions of Flutter and four runs
    // of Build.
    final queues = [
      // Everything waits, and GitHub gives up after a quarter of an hour.
      () => _GitHub(macs: _off, ownMacs: _off, gaveUp: (_) => 900),
      () => _GitHub(macs: [3000, 9000], ownMacs: [2000], gaveUp: (_) => 900),
      () => _GitHub(
            macs: [3000, 9000],
            ownMacs: [2000],
            work: (run) => run.side == _Side.ownMac
                ? (100, _Result.notRun)
                : (1800, _Result.passed),
          ),
    ];
    for (final night in [false, true]) {
      for (final queue in queues) {
        final github = queue();
        await _run(github, environment: {'NIGHT': '$night'});
        final at = [
          for (final call in github.calls)
            if (call.side == _Side.github) call.at,
        ];
        expect(at.length, greaterThan(80));
        var hour = 0;
        for (final from in at) {
          final count = at.where((at) => at >= from && at < from + 3600).length;
          hour = max(hour, count);
        }
        expect(hour, lessThan(1000 / 8));
      }
    }
  });

  test('passes a task only when a Mac ran it, whatever goes wrong', () async {
    // _run checks it, and that no run stays open, with faults by chance.
    final results = <int?, int>{};
    var secondRuns = 0;
    for (var seed = 0; seed < 150; seed++) {
      final random = Random(seed);
      bool oneIn(int n) => random.nextInt(n) == 0;
      List<int> free(int count) =>
          [for (var i = 0; i < count; i++) random.nextInt(12000)];
      final waits = <int, int?>{};
      final github = _GitHub(
        macs: free(1 + random.nextInt(4)),
        ownMacs: oneIn(4) ? _off : free(1 + random.nextInt(2)),
        listLate: random.nextInt(20),
        resultsLate: oneIn(3) ? random.nextInt(120) : 0,
        gaveUp: (run) =>
            waits[run.id] ??= oneIn(2) ? 60 + random.nextInt(1800) : _never,
        work: (run) => (
          60 + random.nextInt(3000),
          switch (random.nextInt(12)) {
            0 => _Result.failed,
            1 => _Result.skipped,
            < 5 when run.side == _Side.ownMac => _Result.notRun,
            _ => _Result.passed,
          },
        ),
        fault: (call) => switch (random.nextInt(25)) {
          0 => _Fault.lost,
          1 => _Fault.lostAnswer,
          _ => null,
        },
      );
      final done = await _run(github);
      results.update(done.exitCode, (n) => n + 1, ifAbsent: () => 1);
      for (final second in _secondRunsOf(github)) {
        secondRuns++;
        final open = github.of(_Side.ownMac).where(
              (run) =>
                  run.created <= second.created &&
                  (run.ended ?? _never) > second.created,
            );
        // It takes no place that another run waits for.
        expect(open.length, lessThanOrEqualTo(2), reason: 'seed $seed');
      }
      expect(done.outputs, {'raced': 'true'}, reason: 'seed $seed');
      expect(done.seconds, lessThan(_jobMinutes * 60));
      // Each task that the summary calls passed, also in a job that failed.
      for (final (i, request) in _requestsOf(_build, {}).indexed) {
        final passed = github.runs
            .any((run) => run.name.endsWith(request) && run.reallyPassed);
        final isPassed = done.table[i][1] == 'passed';
        if (isPassed) expect(passed, isTrue, reason: 'seed $seed, $request');
        // And none failed unless a Mac ran it and its tests did not pass.
        final failed = github.runs.any(
          (run) =>
              run.name.endsWith(request) &&
              run.started != null &&
              run.result != _Result.passed,
        );
        final isFailed = done.table[i][1] == 'failed';
        if (isFailed) expect(failed, isTrue, reason: 'seed $seed, $request');
      }
    }
    // The faults are neither all nor none of what the seeds show.
    expect(results[0], greaterThan(20));
    expect(results[1], greaterThan(20));
    expect(secondRuns, greaterThan(20));
  });

  group('a nightly run', () {
    const night = {'NIGHT': 'true'};

    test('waits while a Build has an open run', () async {
      final github = _GitHub(macs: [0, 5000], ownMacs: _off);
      // The Mac of GitHub has it for half an hour.
      final build = github.add(_Side.github, 'Mac: 7/3.44.9/macos/1');
      final done = await _run(github, tasks: [_macos], environment: night);
      expect(done.exitCode, 0);
      final [_, own, ...] = [...github.runs];
      expect(own.name, 'Mac: 100/3.44.9/macos/1/night');
      expect(own.created, inInclusiveRange(build.ended!, build.ended! + 40));
      expect(github.of(_Side.ownMac).single.name, '100/3.44.9/macos/1/night');
    });

    test('does not wait for that of another version of Flutter', () async {
      final github = _GitHub()
        ..add(_Side.github, 'Mac: 100/3.50.4/macos/1/night');
      await _run(github, tasks: [_macos], environment: night);
      expect(github.runs[1].created, lessThan(5));
    });

    test('hands over one task at a time', () async {
      final github = _GitHub(ownMacs: _off);
      expect((await _run(github, environment: night)).exitCode, 0);
      final hosted = github.of(_Side.github).toList();
      expect(hosted, hasLength(4));
      for (var i = 1; i < 4; i++) {
        expect(hosted[i].created, greaterThanOrEqualTo(hosted[i - 1].ended!));
      }
    });

    test('stops no task that a Mac has when a Build comes', () async {
      final github = _GitHub(
        ownMacs: _off,
        events: {
          600: (github) => github.add(_Side.github, 'Mac: 7/3.44.9/macos/1'),
        },
      );
      final done =
          await _run(github, tasks: [_macos, _ios], environment: night);
      expect(done.exitCode, 0);
      final [first, build, second] = github.of(_Side.github).toList();
      expect(build.inputs, isNull);
      expect(first.reallyPassed, isTrue);
      expect(first.ended, lessThan(build.ended!));
      // Its next task waits for the Build.
      expect(second.created, greaterThanOrEqualTo(build.ended!));
    });

    test('waits for Builds for 2 hours and a half in all', () async {
      final github = _GitHub(macs: _off, ownMacs: _off)
        // A Build that no Mac is free for.
        ..add(_Side.github, 'Mac: 7/3.44.9/macos/1');
      final done = await _run(github, environment: night);
      expect(done.exitCode, 1);
      final created = [
        for (final run in github.of(_Side.github).skip(1)) run.created,
      ];
      // One deadline for all the tasks, which then go at once.
      expect(created, hasLength(4));
      for (final at in created) {
        expect(at, inInclusiveRange(9000, 9060));
      }
    });

    test('lets a Build go first also with a run that it queues again',
        () async {
      final github = _GitHub(
        macs: [4000],
        ownMacs: _off,
        gaveUp: (run) => run.inputs == null ? null : 900,
        events: {
          300: (github) => github.add(_Side.github, 'Mac: 7/3.44.9/macos/1'),
        },
      );
      final done = await _run(github, tasks: [_macos], environment: night);
      expect(done.exitCode, 0);
      final [first, build, second] = github.of(_Side.github).toList();
      expect(first.conclusion, 'failure');
      expect(first.ended, lessThan(1000));
      expect(second.created, greaterThanOrEqualTo(build.ended!));
    });

    test('never keeps a Build waiting', () async {
      final github = _GitHub();
      [1, 2, 3].map((n) => 'Mac: 7/3.50.4/ios/$n/night').forEach(
            (name) => github.add(_Side.github, name),
          );
      expect((await _run(github)).exitCode, 0);
      final mine = github.runs.where((run) => run.inputs != null);
      expect(mine.take(8).every((run) => run.created < 10), isTrue);
    });
  });

  group('fits', () {
    final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
    final root = '${top.stdout}'.trim();
    final mac = loadYaml(
      File('$root/.github/workflows/mac.yml').readAsStringSync(),
    ) as YamlMap;

    test('the names of the jobs of mac.yml', () {
      final jobs = mac['jobs'] as YamlMap;
      // The tool finds the Mac job of a run by its name, and would take a
      // passed task for a failed one after a change on one side.
      expect(
        [
          for (final task in _build)
            _nameWith('${(jobs[task['task']] as YamlMap)['name']}', task),
        ],
        _jobNames.values,
      );
    });

    test('the inputs and the name of a run of mac.yml', () async {
      final github = _GitHub();
      await _run(github, tasks: [_macos]);
      final dispatch = (mac['on'] as YamlMap)['workflow_dispatch'] as YamlMap;
      // GitHub refuses a run with an input that the workflow does not have.
      expect(
        (dispatch['inputs'] as YamlMap).keys,
        unorderedEquals(
          github.runs.first.inputs!.keys.where((name) => name != 'ref'),
        ),
      );
      expect(mac['run-name'], r'Mac: ${{ inputs.request }}');
    });

    test('a job without the packages of the workspace', () {
      final text = File('$root/tools/mac_runner.dart').readAsStringSync();
      final imports = RegExp("^import '([^']*)'", multiLine: true)
          .allMatches(text)
          .map((match) => match[1]);
      expect(imports, isNotEmpty);
      expect(imports, everyElement(startsWith('dart:')));
    });
  });

  group('outside of the tests', () {
    late Directory temp;
    setUp(() => temp = Directory.systemTemp.createTempSync('mac_runner_'));
    tearDown(() => temp.deleteSync(recursive: true));

    test('writes the files of the step', () {
      final outside = Outside.ofJob({
        'RUNNER_TEMP': temp.path,
        'GITHUB_OUTPUT': '${temp.path}/output',
        'GITHUB_STEP_SUMMARY': '${temp.path}/summary',
      })
        ..output('a', '1')
        ..output('b', '2')
        ..summarize('text');
      expect(File('${temp.path}/output').readAsStringSync(), 'a=1\nb=2\n');
      expect(File('${temp.path}/summary').readAsStringSync(), 'text\n');
      // Another process of the job sees that it was cancelled.
      expect(outside.isCancelled(), isFalse);
      Outside.ofJob({'RUNNER_TEMP': temp.path}).markCancelled();
      expect(outside.isCancelled(), isTrue);
    });

    test('reads mac.yml of the checkout, where the step runs', () {
      final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
      final root = '${top.stdout}'.trim();
      final text = IOOverrides.runZoned(
        () => Outside.ofJob(const {}).workflow(),
        createFile: (path) => Zone.root.run(() => File('$root/$path')),
      );
      expect(
        text,
        File('$root/.github/workflows/mac.yml').readAsStringSync(),
      );
    });

    test(
      'gives gh the token and the input, and ends it after its time',
      () async {
        final script = File('${temp.path}/gh')..writeAsStringSync(r'''
#!/usr/bin/env bash
[ "$1" != wait ] || exec sleep 60
echo "$GH_TOKEN $* $(cat)"
echo "gh: Not Found (HTTP 404)" >&2
exit 1
''');
        Process.runSync('chmod', ['+x', script.path]);
        Future<GhResult> gh(String argument, {String? input}) => runGh(
              [argument],
              token: 'the-token',
              input: input,
              executable: script.path,
              limit: Duration(milliseconds: argument == 'wait' ? 300 : 30000),
            );
        final answer = await gh('api', input: '{}');
        expect(answer.exitCode, 1);
        expect(answer.stdout, 'the-token api {}\n');
        expect(answer.stderr, contains('HTTP 404'));
        // Without an input, gh does not wait for one.
        expect((await gh('api')).stdout, 'the-token api \n');
        final watch = Stopwatch()..start();
        expect((await gh('wait')).exitCode, isNot(0));
        expect(watch.elapsed, lessThan(const Duration(seconds: 30)));
      },
      testOn: '!windows',
    );
  });

  group('refuses', () {
    test('tasks that it does not know', () async {
      for (final (tasks, message) in [
        ('[]', 'TASKS has no task: []'),
        ('{', 'TASKS is no JSON: {'),
        ('"macos"', 'TASKS has no task: "macos"'),
        ('[{"task":"tvos"}]', 'TASKS has no such task: {"task":"tvos"}'),
        ('[{"task":"ios"}]', 'TASKS has no such task: {"task":"ios"}'),
        (
          '[{"task":"macos","app":"a"}]',
          'TASKS has no such task: {"task":"macos","app":"a"}',
        ),
        (
          '[{"task":"ios-firebase"}]',
          'TASKS has no such task: {"task":"ios-firebase"}',
        ),
      ]) {
        final github = _GitHub();
        final done = await _run(github, environment: {'TASKS': tasks});
        expect(done.exitCode, 1);
        expect(done.errors, [message]);
        expect(github.calls, isEmpty);
      }
    });

    test('to go without what the queues need to know', () async {
      for (final name in ['SHA', 'REF', 'FLUTTER_SHA256', 'RUN_ID']) {
        final done = await _run(_GitHub(), environment: {name: ''});
        expect(done.exitCode, 1);
        expect(done.errors, ['The step has no $name.']);
        expect(done.outputs, isEmpty);
      }
    });

    test('any other argument', () async {
      final github = _GitHub();
      expect((await _run(github, arguments: ['start'])).exitCode, 64);
      expect(github.calls, isEmpty);
    });
  });
}

/// [name], the name of a job of mac.yml, for [task], whose apps are those of
/// its matrix.
String _nameWith(String name, Map<String, String> task) => name
    .replaceFirst(
      r'${{ matrix.app || matrix.start }}',
      task['app'] ?? task['start'] ?? '',
    )
    .replaceFirst(r'${{ matrix.app }}', task['app'] ?? '');
