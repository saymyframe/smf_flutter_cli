// Has each task of CI that needs a Mac done by the first Mac that is free, one
// of GitHub or our own:
//
//   dart tools/mac_runner.dart         hands the tasks over and waits for them
//   dart tools/mac_runner.dart cancel  cancels what a cancelled job left open
//
// GitHub has fewer Macs than our jobs ask for. A job may wait for one for
// hours, and GitHub gives up on a job that got none. So the job SMF Mac Runner
// of .github/workflows/apps.yml puts each task into two queues at once:
// - as a run of mac.yml of this repository, for a Mac of GitHub;
// - as a run of run.yml of the private repository saymyframe/mac-ci, for our
//   own Mac. It has a runner for that repository alone, since with one in this
//   public repository a pull request from a fork could run its code there.
//   MAC_CI_TOKEN is a key for the Actions of that repository alone.
// Once a Mac has the task, the tool cancels the run in the other queue. It
// queues a run again that GitHub gave up without a Mac. When our own Mac could
// not run a task, as when it is off, busy, or refuses the commit, only GitHub
// goes on with it. A task passes only when a Mac ran it and its tests passed,
// and the tool ends with 1 when a task failed.
//
// Our own Mac needs about half the time of a Mac of GitHub. So once it has a
// place that no run waits for, it begins a task too that a Mac of GitHub has.
// The first result of the two counts, and the tool cancels the other run.
//
// GitHub takes the steps of a run from mac.yml of the branch, while the run
// that asks checks a commit, such as the merge of a pull request into main. So
// the tool asks for no run while the two differ, as when main has a newer
// mac.yml: the steps would not be those of the commit.
//
// It writes the output raced=true once GitHub took the first task. Without
// it, as without a key in a pull request from a fork, or on a branch without
// the mac.yml of the commit, the job Mac of apps.yml has every task done by
// the Macs of GitHub.
//
// A nightly run lets the runs of Build go first: it hands over one task at a
// time, and only while no run of a Build is open in mac.yml. Our own Mac does
// no task of it that it finds at a Mac of GitHub.
//
// GitHub shows the runs of the queues neither in a pull request nor in the mark
// of a commit. So the tool gives the commit STATUS_SHA a status for each task,
// with the name of its job in mac.yml and a link to its run. A nightly run and
// a Build by hand have no STATUS_SHA: their results belong to no pull request,
// and would write over the ones of the run that checks it.
//
// The name of a run in both queues ends with the request that it is for,
//   <run id>/<version of Flutter>/<task>/<number>
// and /night after it in a nightly run. One nightly run has a job for each of
// several versions of Flutter, so the version is a part of it. The tool finds
// a run by its request when an answer of GitHub got lost, and a job that runs
// again finds what passed before.
//
// It uses the libraries of Dart alone, so that the job needs no packages.
// tools/mac_runner_test.dart runs it with a GitHub and a clock of its own.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

/// The time between two looks at the queues in the first [_soon] of a run of
/// Build, and later. GITHUB_TOKEN has 1,000 requests an hour for all runs of
/// the repository together, and a look takes one of them: 120 an hour, and 60
/// later. A night, for whose result nobody waits, has a job for each of several
/// versions of Flutter, so it looks once a minute from the start.
const _pause = Duration(seconds: 30);
const _laterPause = Duration(minutes: 1);
const _soon = Duration(minutes: 20);

/// How long GitHub may give no answer, also about the result of one run. It has
/// faults of a few minutes now and then, and the runs go on meanwhile.
const _silenceLimit = Duration(minutes: 15);

/// How long GitHub may refuse requests because there were too many. It counts
/// them anew each hour.
const _requestsLimit = Duration(minutes: 65);

/// How long the tool asks nothing after such a refusal.
const _rest = Duration(minutes: 2);

/// How long the tool waits in all. GitHub ends a job after 6 hours, as
/// cancelled and without a word, and SMF Mac Runner has 350 minutes. The 20
/// minutes between are for the requests that GitHub leaves unanswered, a
/// minute each, and for the end of the tool.
const _limit = Duration(hours: 5, minutes: 30);

/// How long the tool tries to cancel what is still open at its end, while
/// GitHub gives no answer.
const _sweepLimit = Duration(minutes: 5);

/// When, counted from its begin, the tool at its end no longer waits until
/// GitHub takes requests again. It still tries for [_sweepLimit] then.
const _sweepWaitsUntil = Duration(hours: 5, minutes: 35);

/// How long a cancelled job tries to cancel its runs. GitHub ends it after 5
/// minutes, and a request may take one of them.
const _cancelLimit = Duration(minutes: 4);

/// How long a job that runs again asks for the runs of its earlier attempts,
/// for each queue.
const _recallLimit = Duration(minutes: 5);

/// The time between two runs of one task for a Mac of GitHub, when the first
/// one got none.
const _againAfter = Duration(minutes: 5);

/// The step of run.yml with which our own Mac begins a task. Before it, the
/// Mac checks the commit and makes a machine, and may still refuse the task,
/// as when it has no place for another machine.
const _ownMacBegins = 'Give the task to the virtual machine';

/// How long our own Mac may take for a task. run.yml ends a run after 65
/// minutes, so a longer one has lost its Mac.
const _ownMacLimit = Duration(minutes: 75);

/// How many tasks our own Mac does at once: macOS allows two virtual machines.
const _ownMacPlaces = 2;

/// How long a nightly run lets the runs of Build go first, in all.
const _giveWayLimit = Duration(hours: 2, minutes: 30);

/// How long the list of the runs may lack a run that GitHub started without
/// telling so, and how long the results of the steps may come after the end
/// of their run.
const _late = Duration(minutes: 1);

/// What the tool says when no task failed, but not every one has a result,
/// before the names of those. .github/workflows/requeue.yml runs the job again
/// then.
const noResult = 'No test failed, but these tasks have no result';

/// How such a task ended.
const _notDone = 'not done';

/// What gh did: its exit code, and what it printed.
typedef GhResult = ({int exitCode, String stdout, String stderr});

/// Runs gh with arguments, with a token of GitHub and the text for its input.
typedef Gh = Future<GhResult> Function(
  List<String> arguments, {
  required String token,
  String? input,
});

/// What the tool has from outside. Its tests give it a GitHub and a clock of
/// their own, so they need no process and no time.
final class Outside {
  /// What the tool has from the given parts.
  const Outside({
    required this.environment,
    required this.workflow,
    required this.gh,
    required this.now,
    required this.pause,
    required this.say,
    required this.output,
    required this.summarize,
    required this.isCancelled,
    required this.markCancelled,
  });

  /// What a step of a job of GitHub Actions has, with [environment].
  factory Outside.ofJob(Map<String, String> environment) {
    void append(String variable, String text) {
      final path = environment[variable] ?? '';
      if (path.isEmpty) return;
      File(path).writeAsStringSync('$text\n', mode: FileMode.append);
    }

    final temp = environment['RUNNER_TEMP'] ?? Directory.systemTemp.path;
    final cancelled = File('$temp/mac_runner_cancelled');
    return Outside(
      environment: environment,
      // The step runs at the top of the checkout.
      workflow: File('.github/workflows/mac.yml').readAsStringSync,
      gh: runGh,
      now: DateTime.now,
      pause: Future<void>.delayed,
      say: stdout.writeln,
      output: (name, value) => append('GITHUB_OUTPUT', '$name=$value'),
      summarize: (text) => append('GITHUB_STEP_SUMMARY', text),
      isCancelled: cancelled.existsSync,
      markCancelled: cancelled.createSync,
    );
  }

  /// The environment of the step.
  final Map<String, String> environment;

  /// Reads mac.yml of the commit that the run checks.
  final String Function() workflow;

  /// Runs gh.
  final Gh gh;

  /// The time.
  final DateTime Function() now;

  /// Waits.
  final Future<void> Function(Duration) pause;

  /// Prints a line into the log of the step.
  final void Function(String line) say;

  /// Writes an output of the step.
  final void Function(String name, String value) output;

  /// Adds a text in Markdown to the summary of the job.
  final void Function(String text) summarize;

  /// Whether the job was cancelled, which [markCancelled] tells. GitHub stops
  /// the shell of a cancelled step, and the tool may outlive it for a while. It
  /// would take the runs that `cancel` ends for runs that got no Mac, and
  /// start new ones.
  final bool Function() isCancelled;

  /// Tells a tool that goes on after its job was cancelled to stop.
  final void Function() markCancelled;
}

/// Runs [executable], gh, with [arguments] and [token], and ends it after
/// [limit]: gh waits for an answer without an end.
Future<GhResult> runGh(
  List<String> arguments, {
  required String token,
  String? input,
  String executable = 'gh',
  Duration limit = const Duration(seconds: 60),
}) async {
  final process = await Process.start(
    executable,
    arguments,
    environment: {'GH_TOKEN': token},
  );
  final timer = Timer(limit, () => process.kill(ProcessSignal.sigkill));
  // A log may have bytes that are no UTF-8.
  const text = Utf8Decoder(allowMalformed: true);
  final printed = process.stdout.transform(text).join();
  final errors = process.stderr.transform(text).join();
  if (input != null) process.stdin.write(input);
  // Fails when gh ended before it read the input, which its exit code tells.
  await process.stdin.close().onError<IOException>((_, __) {});
  final code = await process.exitCode;
  timer.cancel();
  return (exitCode: code, stdout: await printed, stderr: await errors);
}

Future<void> main(List<String> arguments) async {
  exitCode = await runMacRunner(
    arguments,
    Outside.ofJob(Platform.environment),
  );
}

/// Runs the tool with [arguments], and returns its exit code.
Future<int> runMacRunner(List<String> arguments, Outside outside) async {
  final cancel = arguments.length == 1 && arguments.single == 'cancel';
  if (arguments.isNotEmpty && !cancel) {
    outside.say('Usage: dart tools/mac_runner.dart [cancel]');
    return 64;
  }
  try {
    final race = _Race(outside);
    return cancel ? await race.cancel() : await race.run();
  } on FormatException catch (error) {
    outside.say('::error::${_escaped(error.message)}');
    return 1;
  } on _Cancelled {
    outside.say('The job was cancelled.');
    return 1;
  }
}

/// The job of the tool was cancelled.
final class _Cancelled implements Exception {
  const _Cancelled();
}

/// The tool cannot go on, because of [reason].
final class _GaveUp implements Exception {
  const _GaveUp(this.reason);

  final String reason;
}

/// What GitHub answered.
sealed class _Answer {
  const _Answer();
}

/// GitHub did what it was asked, and answered with [text].
final class _Said extends _Answer {
  const _Said(this.text);

  final String text;

  /// The JSON of [text], or `null` when it is none.
  Object? get json {
    try {
      return jsonDecode(text);
    } on FormatException {
      return null;
    }
  }
}

/// GitHub refused, for [reason], and did nothing.
final class _Refused extends _Answer {
  const _Refused(this.reason, {this.code});

  final String reason;

  /// The code of HTTP, such as 404.
  final int? code;

  /// Whether there were too many requests, of all runs of the repository
  /// together. GitHub takes them again later.
  bool get isForLater =>
      code == 429 || code == 403 && reason.contains('rate limit');
}

/// No answer came, or a fault of GitHub. It may have done what it was asked.
final class _Silent extends _Answer {
  const _Silent();
}

/// A request in the name of a run (see the top of the file).
final _request = RegExp(r'(?<![\w/])\d+/[^\s/]+/[a-z-]+/\d+(/night)?(?![\w/])');

/// A run of a workflow, as the list of its runs has it.
final class _Run {
  _Run._(this.id, this.name, this.status, this.conclusion);

  /// The run of [json], or `null` for one that nobody started with a key for
  /// the repository: a pull request from a fork may add its own trigger to
  /// mac.yml, and give such a run any name.
  static _Run? of(Object? json) => switch (json) {
        {
          'event': 'workflow_dispatch',
          'id': final int id,
          'display_title': final String name,
          'status': final String status,
        } =>
          _Run._(id, name, status, json['conclusion'] as String?),
        _ => null,
      };

  final int id;
  final String name;
  final String status;
  final String? conclusion;

  /// What the run is for, or `null` for a run that someone started by hand.
  String? get request => _request.firstMatch(name)?[0];

  bool get isOpen => status != 'completed';

  /// Whether no job of the run waits for a runner. GitHub calls a run queued
  /// as long as one does, also when another job of it runs.
  bool get isWorking => status == 'in_progress';

  /// Whether a run of Build has it, which a nightly run lets go first.
  bool get isOfBuild => request != null && !request!.endsWith('/night');
}

/// A job of a run.
final class _Job {
  _Job(Map<String, Object?> json)
      : id = json['id'],
        name = '${json['name']}',
        conclusion = json['conclusion'] as String?,
        hasRunner = '${json['runner_name'] ?? ''}'.isNotEmpty,
        started = DateTime.tryParse('${json['started_at']}'),
        ended = DateTime.tryParse('${json['completed_at']}'),
        steps = {
          for (final step in json['steps'] as List<Object?>? ?? const [])
            if (step case {'name': final String name})
              name: step['conclusion'] as String?,
        };

  final Object? id;
  final String name;

  /// How the job ended, or `null` as long as GitHub does not tell.
  final String? conclusion;

  /// Whether a runner took the job. One that got none has an empty name of
  /// its runner, and a time at which it started all the same.
  final bool hasRunner;

  final DateTime? started;
  final DateTime? ended;

  /// The conclusions of the steps by their names.
  final Map<String, String?> steps;
}

/// The kinds of the tasks, which are the jobs of mac.yml.
enum _Kind {
  macos('macos', usual: Duration(minutes: 40)),
  ios('ios', usual: Duration(minutes: 30)),
  iosFirebase('ios-firebase', usual: Duration(minutes: 40));

  const _Kind(this.id, {required this.usual});

  final String id;

  /// How long a Mac of GitHub takes for such a task, about the median of the
  /// builds of December 2026. Our own took 21, 11 to 16 and 19 minutes.
  final Duration usual;
}

/// A queue for a Mac: the runs of [workflow] of [repository].
final class _Queue {
  _Queue(
    this.macs, {
    required this.repository,
    required this.workflow,
    required this.token,
    required this.heard,
  });

  /// Whose Macs the queue is for, in a sentence.
  final String macs;
  final String repository;
  final String workflow;
  final String token;

  /// When GitHub last did what it was asked about the queue, and how it refused
  /// something since then, and when.
  DateTime heard;
  _Refused? refusal;
  DateTime? refused;

  /// Whether GitHub refuses requests now because there were too many.
  bool get isLimited => refusal?.isForLater ?? false;

  /// How long GitHub may leave the queue without an answer.
  Duration get patience => isLimited ? _requestsLimit : _silenceLimit;

  /// The newest runs, or `null` when GitHub did not answer the last time.
  List<_Run>? runs;

  /// The path of the workflow in the API of GitHub.
  String get path => 'repos/$repository/actions/workflows/$workflow';

  String linkOf(int run) => 'https://github.com/$repository/actions/runs/$run';
}

/// A run that nobody needs any more.
final class _Unneeded {
  /// When GitHub was last asked to cancel it.
  DateTime? asked;

  /// Whether GitHub took that request.
  bool taken = false;

  /// Whether the run ended.
  bool ended = false;
}

/// The place of a task in a queue.
final class _Place {
  _Place(this.task, this.queue);

  final _Task task;
  final _Queue queue;

  /// Whether the task still waits here for a Mac or its result.
  bool isWanted = false;

  /// The run of the task here, if GitHub told of one.
  int? run;

  /// Every run that the task had here, so that none counts as a new one.
  final known = <int>{};

  /// The runs that GitHub has to cancel.
  final unneeded = <int, _Unneeded>{};

  /// When the answer to a request for a run got lost: GitHub may have started
  /// one.
  DateTime? lost;

  /// When GitHub was last asked for a run, and when to ask it again.
  DateTime? asked;
  DateTime? askAt;

  /// Since when GitHub refuses to start a run, and why.
  DateTime? refusedSince;
  String refusal = '';

  /// Since when a Mac works on the run, as far as the tool saw. Of our own Mac,
  /// while one of GitHub has the task too, since when it has the run.
  DateTime? workingSince;

  /// Of a run that is over: since when GitHub tells of its jobs, and since when
  /// it answers for the run, but not for its jobs.
  DateTime? toldSince;
  DateTime? silentSince;

  bool get hasNothing => run == null && lost == null;

  /// Whether the list of the runs may still tell something about the task.
  bool get needsLook =>
      isWanted || lost != null || unneeded.values.any((run) => !run.ended);

  /// Whether a run that nobody needs may go on.
  bool get mayLeaveRun =>
      lost != null || unneeded.values.any((run) => !run.taken && !run.ended);

  void takes(int id) {
    run = id;
    known.add(id);
    lost = askAt = refusedSince = null;
    workingSince = toldSince = silentSince = null;
  }

  /// Has the run here cancelled, if there is one.
  void leave() {
    isWanted = false;
    if (run case final id?) unneeded[id] = _Unneeded();
    run = askAt = workingSince = toldSince = silentSince = null;
  }
}

/// How a task ended, for the summary of the job.
typedef _End = ({
  bool passed,
  String what,
  _Queue? queue,
  int? run,
  _Job? job,
});

/// What the commit shows of a task: a state of GitHub, which is `pending`,
/// `success`, `failure` or `error`, a text, and where a click leads.
typedef _Status = ({String state, String text, String link});

/// A task for a Mac.
final class _Task {
  _Task(this.kind, this.app, this.start, this.request);

  /// The tasks of [text], a JSON list of `{task, app?, start?}` as the plan of
  /// apps.yml gives them, whose requests begin with [prefix] and end with
  /// [suffix].
  static List<_Task> listOf(String text, String prefix, String suffix) {
    final numbers = <_Kind, int>{};
    final tasks = <_Task>[];
    final Object? items;
    try {
      items = jsonDecode(text);
    } on FormatException {
      throw FormatException('TASKS is no JSON: $text');
    }
    for (final item in items is List<Object?> ? items : const <Object?>[]) {
      final fields =
          item is Map<String, Object?> ? item : const <String, Object?>{};
      final kind =
          _Kind.values.where((kind) => kind.id == fields['task']).firstOrNull;
      final app = fields['app'] as String?;
      final start = fields['start'] as String?;
      final isWhole = switch (kind) {
        null => false,
        _Kind.macos => app == null && start == null,
        _Kind.ios => app != null || start != null,
        _Kind.iosFirebase => app != null && start == null,
      };
      if (kind == null || !isWhole) {
        throw FormatException('TASKS has no such task: ${jsonEncode(item)}');
      }
      final number = numbers.update(kind, (n) => n + 1, ifAbsent: () => 1);
      tasks.add(
        _Task(kind, app, start, '$prefix${kind.id}/$number$suffix'),
      );
    }
    // Without a task, the job would pass and no Mac would have run anything.
    if (tasks.isEmpty) throw FormatException('TASKS has no task: $text');
    return tasks;
  }

  final _Kind kind;

  /// The app to build or to archive, and the one to start.
  final String? app;
  final String? start;
  final String request;

  late final _Place github;
  late final _Place ownMac;
  List<_Place> get places => [ownMac, github];

  /// Whether the queues have the task, or had it.
  bool isHandedOver = false;
  DateTime? handedOver;

  /// The place whose Mac does the task. Our own Mac may do it too then, which
  /// [ownMac] tells (see [_Race._useFreeOwnMac]).
  _Place? worker;

  /// Whether the tool gave up on our own Mac for the task, as when that gave no
  /// result or could not be asked.
  bool isLeftByOwnMac = false;

  _End? end;
  bool get isOpen => end == null;

  /// The name of the job of mac.yml that does the task.
  String get name => switch (kind) {
        _Kind.macos => 'macOS',
        _Kind.ios => 'iOS build and start (${app ?? start})',
        _Kind.iosFirebase => 'iOS archive and Firebase ($app)',
      };

  Map<String, String> get _apps => {
        if (app case final app?) 'app': app,
        if (start case final start?) 'start': start,
      };
}

/// The tasks of the job, their places in the two queues, and what the tool does
/// with them.
final class _Race {
  _Race(this._outside) : _begun = _outside.now();

  final Outside _outside;
  final DateTime _begun;

  late final _Queue _github = _Queue(
    'a Mac of GitHub',
    repository: _value('GITHUB_REPOSITORY'),
    workflow: 'mac.yml',
    token: _outside.environment['GH_TOKEN'] ?? '',
    heard: _begun,
  );
  late final _Queue _ownMac = _Queue(
    'our own Mac',
    repository: 'saymyframe/mac-ci',
    workflow: 'run.yml',
    token: _outside.environment['MAC_CI_TOKEN'] ?? '',
    heard: _begun,
  );

  late final bool _isNight = _outside.environment['NIGHT'] == 'true';
  late final List<_Task> _tasks = [
    for (final task in _Task.listOf(
      _value('TASKS'),
      _prefix,
      _isNight ? '/night' : '',
    ))
      task
        ..github = _Place(task, _github)
        ..ownMac = _Place(task, _ownMac),
  ];

  /// What the requests of the job begin with.
  String get _prefix => '${_value('RUN_ID')}/${_value('FLUTTER_VERSION')}/';

  /// Whether GitHub took the first task, or every task passed before.
  bool _isRaced = false;

  /// The warnings that the tool gave. What is wrong with our own Mac is so for
  /// each task, and one warning tells it.
  final _warnings = <String>{};

  Iterable<_Task> get _open => _tasks.where((task) => task.isOpen);
  Iterable<_Place> get _places => _tasks.expand((task) => task.places);

  Duration _since(DateTime time) => _outside.now().difference(time);

  String _value(String name) {
    final value = _outside.environment[name] ?? '';
    if (value.isEmpty) throw FormatException('The step has no $name.');
    return value;
  }

  void _warn(String text) {
    if (_warnings.add(text)) _outside.say('::warning::${_escaped(text)}');
  }

  // What the job does.

  Future<int> run() async {
    if (_github.token.isEmpty || _ownMac.token.isEmpty) {
      _outside.say(
        'This run has no key of our own Mac, so the job Mac has every task '
        'done by the Macs of GitHub.',
      );
      return 0;
    }
    _outside.say('${_tasks.length} tasks wait for a Mac.');
    if (int.parse(_value('RUN_ATTEMPT')) > 1) await _recall();
    try {
      // A Build hands its tasks over at once. A nightly run looks first
      // whether a Build waits for a Mac.
      if (_isNight) await _look();
      await _handOver();
      await _tell();
      while (_open.isNotEmpty) {
        final isLate = _isNight || _since(_begun) >= _soon;
        await _outside.pause(isLate ? _laterPause : _pause);
        if (_outside.isCancelled()) throw const _Cancelled();
        await _look();
        for (final task in _tasks) {
          _checkTime();
          await _follow(task);
        }
        await _handOver();
        await _useFreeOwnMac();
        await _tell();
      }
    } on _GaveUp catch (end) {
      if (!_isRaced) {
        for (final place in _places) {
          place.leave();
        }
        await _sweep();
        _warn('${end.reason} The job Mac takes every task.');
        return 0;
      }
      _outside.say('::error::${_escaped(end.reason)}');
      for (final task in _open.toList()) {
        _finish(task, passed: false, what: _notDone);
      }
    }
    if (!_isRaced) _outside.output('raced', 'true');
    _isRaced = true;
    await _tell();
    await _sweep();
    await _tellTheEnd();
    _summarize();
    final others = _tasks.where((task) => !task.end!.passed);
    if (others.isEmpty) return 0;
    if (others.every((task) => task.end!.what == _notDone)) {
      final names = others.map((task) => task.name).join(', ');
      _outside.say('::notice::${_escaped('$noResult: $names.')}');
    }
    return 1;
  }

  /// Takes the tasks as passed that passed in an earlier attempt of the job. A
  /// request begins with the id of the run, whose attempts all have one commit.
  Future<void> _recall() async {
    for (final queue in [_github, _ownMac]) {
      final begun = _outside.now();
      var runs = await _allRunsOf(queue);
      while (runs == null && _since(begun) < _recallLimit) {
        await _outside.pause(_pause);
        runs = await _allRunsOf(queue);
      }
      if (runs == null) {
        _warn(
          'GitHub does not tell of the runs of the earlier attempts for '
          '${queue.macs}. A task that passed then may be done again.',
        );
      }
      for (final run in runs ?? const <_Run>[]) {
        for (final task in _tasks) {
          if (run.request != task.request) continue;
          final place = queue == _github ? task.github : task.ownMac;
          place.known.add(run.id);
          if (run.isOpen) place.unneeded[run.id] = _Unneeded();
          if (!task.isOpen || run.conclusion != 'success') continue;
          final job = _passedJobOf(place, await _jobsOf(queue, run.id));
          if (job == null) continue;
          _outside.say('${task.name} passed in an earlier attempt.');
          task.end = (
            passed: true,
            what: 'passed before',
            queue: queue,
            run: run.id,
            job: job,
          );
        }
      }
    }
  }

  /// Hands over the tasks that no queue has yet.
  Future<void> _handOver() async {
    for (final task in _open.where((task) => !task.isHandedOver)) {
      if (_isNight && _since(_begun) < _giveWayLimit) {
        final isBusy = _open.any((task) => task.isHandedOver);
        if (isBusy || _givesWay) return;
      }
      final github = task.github..isWanted = true;
      if (github.hasNothing && github.refusedSince == null) {
        await _askForRun(github);
      }
      if (!_isRaced) {
        // Also when there were too many requests: the job Mac needs none.
        if (github.hasNothing) {
          throw _GaveUp(
            'GitHub does not start mac.yml on this branch (${github.refusal}).',
          );
        }
        // The answer got lost: a later look finds the run, or asks again.
        if (github.run == null) return;
        _isRaced = true;
        _outside.output('raced', 'true');
      }
      task
        ..isHandedOver = true
        ..handedOver = _outside.now();
      if (!_isOwnMacGone) {
        task.ownMac.isWanted = true;
        await _askForRun(task.ownMac);
      }
    }
  }

  /// Has our own Mac begin tasks too that the Macs of GitHub have, those first
  /// that need the longest there. Only while it has a place that no other run
  /// waits for, of whichever job: a task that no Mac has yet goes first. It
  /// does not stop such a run for a task that comes after it began.
  Future<void> _useFreeOwnMac() async {
    final runs = _ownMac.runs;
    if (runs == null) return;
    for (final task in _open.where((task) => task.worker == task.github)) {
      final run = runs.where((run) => run.id == task.ownMac.run).firstOrNull;
      if (run == null || !run.isOpen || run.isWorking) continue;
      // It still waits. Another job may have asked at the same time, or our own
      // Mac is off.
      final before = runs.where(
        (other) => other.isOpen && (other.isWorking || other.id < run.id),
      );
      if (before.length < _ownMacPlaces && _hasTimeForOwnMac(task)) continue;
      _outside.say('${task.name}: our own Mac did not begin it in time.');
      task.ownMac.leave();
    }
    // The list may lack a run that the tool started since then.
    final taken = {
      for (final run in runs)
        if (run.isOpen) run.id,
      for (final place in _placesIn(_ownMac))
        if (place.isWanted) place.run ?? place,
    };
    final tasks = _tasks.where(_isWorthASecondRun).toList()
      ..sort((a, b) => _leftAtGitHub(b).compareTo(_leftAtGitHub(a)));
    for (final task in tasks.take(max(0, _ownMacPlaces - taken.length))) {
      _outside.say('${task.name}: our own Mac has a place free for it too.');
      task.ownMac.isWanted = true;
      await _askForRun(task.ownMac);
    }
  }

  /// Whether our own Mac may begin [task] too, which a Mac of GitHub has.
  bool _isWorthASecondRun(_Task task) =>
      !_isNight &&
      task.isOpen &&
      task.worker == task.github &&
      !task.isLeftByOwnMac &&
      !task.ownMac.isWanted &&
      task.ownMac.hasNothing &&
      _hasTimeForOwnMac(task);

  /// Whether our own Mac, which needs about half the time, may still end [task]
  /// before the Mac of GitHub that has it. At the limit the two are about even.
  bool _hasTimeForOwnMac(_Task task) =>
      _leftAtGitHub(task) >= task.kind.usual ~/ 2;

  /// How long the Mac of GitHub that has [task] still needs for it, if it takes
  /// as long as usual.
  Duration _leftAtGitHub(_Task task) =>
      task.kind.usual - _since(task.github.workingSince!);

  /// Whether the tool gave up on our own Mac for good.
  bool _isOwnMacGone = false;

  /// Whether a nightly run has to let a Build go first, which waits for a Mac
  /// or uses one. While GitHub does not tell, it does.
  bool get _givesWay =>
      _isNight &&
      _since(_begun) < _giveWayLimit &&
      (_github.runs?.any((run) => run.isOpen && run.isOfBuild) ?? true);

  void _checkTime() {
    if (_since(_begun) >= _limit) {
      throw const _GaveUp(
        'The tasks did not end in 5 hours and a half, most likely because no '
        'Mac was free.',
      );
    }
  }

  /// Asks GitHub for the runs of both queues, unless no task needs them.
  Future<void> _look() async {
    _checkTime();
    for (final queue in [if (!_isOwnMacGone) _ownMac, _github]) {
      final waits = queue == _github
          ? _isNight && _open.any((task) => !task.isHandedOver)
          : _open.any(_isWorthASecondRun);
      if (!waits && !_placesIn(queue).any((place) => place.needsLook)) {
        queue
          ..runs = null
          ..heard = _outside.now();
        // The statuses still ask GitHub, and rest after too many requests.
        if (!queue.isLimited) queue.refusal = null;
        continue;
      }
      queue.runs = await _runsOf(queue);
      if (queue.runs != null || _since(queue.heard) < queue.patience) continue;
      if (queue == _github) {
        final reason = queue.refusal?.reason;
        throw _GaveUp(
          'GitHub gives no answer for ${queue.patience.inMinutes} minutes'
          '${reason == null ? '' : ' ($reason)'}.',
        );
      }
      _isOwnMacGone = true;
      queue.runs = null;
      for (final task in _tasks) {
        _leaveOwnMac(
          task,
          'GitHub does not tell for ${queue.patience.inMinutes} minutes how '
          'the runs of our own Mac go.',
        );
      }
    }
  }

  Iterable<_Place> _placesIn(_Queue queue) =>
      _places.where((place) => place.queue == queue);

  /// Goes on with [task] after a look at the queues.
  Future<void> _follow(_Task task) async {
    for (final place in task.places) {
      await _findLostRun(place);
    }
    if (task.isOpen && task.isHandedOver) await _goOn(task);
    for (final place in task.places) {
      // Without an answer for the list, none for this either.
      if (place.queue.runs != null) await _cancelUnneeded(place);
    }
  }

  Future<void> _goOn(_Task task) async {
    final _Task(:ownMac, :github) = task;
    final runs = <_Place, _Run?>{};
    for (final place in task.places) {
      final run = runs[place] = await _runOf(place);
      // GitHub tells nothing at all, as when there were too many requests, so
      // it is not silent about the jobs of the run alone.
      if (run == null) place.silentSince = null;
      if (run != null && !run.isOpen) await _readResult(place, run);
      if (!task.isOpen) return;
    }
    if (task.worker == github && (runs[ownMac]?.isWorking ?? false)) {
      ownMac.workingSince ??= _outside.now();
    }
    await _chooseWorker(task, runs[ownMac], runs[github]);

    if (task.worker == ownMac && _since(ownMac.workingSince!) >= _ownMacLimit) {
      _leaveOwnMac(
        task,
        '${task.name} did not end on our own Mac in 75 minutes, '
        '${ownMac.queue.linkOf(ownMac.run!)}.',
      );
    }
    if (!github.isWanted || !github.hasNothing || _givesWay) return;
    final askAt = github.askAt;
    if (askAt == null || !_outside.now().isBefore(askAt)) {
      await _askForRun(github);
    }
    final since = github.refusedSince;
    if (since != null && !ownMac.isWanted && _since(since) >= _silenceLimit) {
      final reason = 'GitHub does not start a run for it (${github.refusal}).';
      _outside.say('::error::${_escaped('${task.name}: $reason')}');
      _finish(task, passed: false, what: _notDone);
    }
  }

  /// Leaves [task] to the Mac that has it, and the other queue without it. When
  /// both have it, the one that began first keeps it, at the same second our
  /// own. Our own Mac is then free for a task that no Mac has yet, and does
  /// this one too when there is none (see [_useFreeOwnMac]).
  Future<void> _chooseWorker(_Task task, _Run? ownRun, _Run? run) async {
    final _Task(:ownMac, :github, :worker) = task;
    if (worker != null) return;
    final ownJob = await _workingJobOf(ownMac, ownRun);
    final job = await _workingJobOf(github, run);
    if (ownJob == null && job == null) return;
    var first = ownJob == null ? github : ownMac;
    if (ownJob != null && job != null) {
      final (started, ownStarted) = (job.started, ownJob.started);
      // The next look tells.
      if (started == null || ownStarted == null) return;
      if (started.isBefore(ownStarted)) first = github;
    }
    task.worker = first..workingSince = _outside.now();
    _outside.say(
      '${task.name}: ${first.queue.macs} has it, '
      '${first.queue.linkOf(first.run!)}',
    );
    (first == github ? ownMac : github).leave();
  }

  /// The job of [run], a run of [place], in which a Mac does the task by now.
  /// `null` when there is none, also when the run works: the first job of a run
  /// of mac.yml is on Linux, and our own Mac may still refuse the task until
  /// it began. The run in the other queue would lose its place there for it.
  Future<_Job?> _workingJobOf(_Place place, _Run? run) async {
    if (run == null || !run.isWorking) return null;
    final jobs = await _jobsOf(place.queue, run.id);
    return jobs
        ?.where(
          (job) => place == place.task.ownMac
              ? job.steps[_ownMacBegins] == 'success'
              : job.name == place.task.name && job.hasRunner,
        )
        .firstOrNull;
  }

  /// Leaves [task] to GitHub, since our own Mac does not do it, for [reason].
  void _leaveOwnMac(_Task task, String reason) {
    if (!task.isOpen || !task.ownMac.isWanted) return;
    _warn('$reason A Mac of GitHub takes the task.');
    _outside.say('${task.name}: only GitHub goes on.');
    task
      ..isLeftByOwnMac = true
      ..ownMac.leave();
    if (task.worker == task.ownMac) task.worker = null;
    task.github.isWanted = true;
  }

  /// Leaves [task] to our own Mac, since the run of the Mac of GitHub that had
  /// it ended without a result. Returns whether our own Mac has the task too.
  bool _leaveGitHub(_Task task) {
    if (task.ownMac.workingSince == null) return false;
    _outside.say(
      '${task.name}: a Mac of GitHub gave no result, and our own goes on.',
    );
    task
      ..worker = null
      ..github.leave();
    return true;
  }

  /// Ends the task of [place] with the result of [run], which is over, or has
  /// it go on when no Mac tested anything.
  Future<void> _readResult(_Place place, _Run run) async {
    final _Place(:task, :queue) = place;
    final jobs = await _jobsOf(queue, run.id);
    final isOwnMac = place == task.ownMac;
    final unknown = 'GitHub does not tell the result of ${queue.macs}.';
    if (jobs == null) {
      final silent = place.silentSince ??= _outside.now();
      if (_since(silent) < _silenceLimit) return;
      if (isOwnMac) return _leaveOwnMac(task, unknown);
      if (_leaveGitHub(task)) return;
      return _fail(place, null, unknown, what: _notDone);
    }
    place.silentSince = null;
    final told = place.toldSince ??= _outside.now();
    final passes = run.conclusion == 'success';
    if (passes) {
      if (_passedJobOf(place, jobs) case final job?) {
        _outside.say('${task.name} passed on ${queue.macs}.');
        return _finish(
          task,
          passed: true,
          what: 'passed',
          place: place,
          job: job,
        );
      }
    }
    // GitHub may tell of the end of a run before it has the results of its
    // jobs and steps. Of our own Mac they need not come: a Mac of GitHub does
    // the task again at once. Of its own, only another run of this job would.
    final isWhole = jobs.isNotEmpty &&
        jobs.every(
          (job) => job.conclusion != null && !job.steps.containsValue(null),
        );
    final patience = isWhole || isOwnMac ? _late : _silenceLimit;
    if ((passes || !isWhole) && _since(told) < patience) return;

    if (isOwnMac) {
      final job = jobs
          .where((job) => job.steps['Tests failed'] == 'failure')
          .firstOrNull;
      if (job != null) return _showLog(place, job);
      return _leaveOwnMac(
        task,
        'Our own Mac could not run ${task.name}, ${queue.linkOf(run.id)}.',
      );
    }

    final job = jobs.where((job) => job.name == task.name).firstOrNull;
    // Nobody tested anything when the job ran out of its time or someone
    // cancelled it.
    if (job?.conclusion != 'failure' && _leaveGitHub(task)) return;
    if (passes && !isWhole) return _fail(place, null, unknown, what: _notDone);
    if (job != null && job.hasRunner) {
      return _fail(
        place,
        job,
        'It ended as ${job.conclusion ?? run.conclusion} on a Mac of GitHub.',
      );
    }
    // Nothing that a new run would change, such as a list of tasks that
    // mac.yml refuses.
    if (passes ||
        run.conclusion == 'startup_failure' ||
        jobs.any((job) => job.hasRunner && job.conclusion == 'failure')) {
      return _fail(place, job, 'mac.yml ended before it asked for a Mac.');
    }
    final again = place.asked!.add(_againAfter);
    place
      ..run = null
      ..toldSince = null
      ..askAt = again;
    _outside.say('${task.name}: GitHub gave up on its run without a Mac.');
  }

  /// The job among [jobs], those of a run of [place], whose Mac ran the task
  /// with success. `null` when there is none: a job that was skipped or
  /// cancelled tested nothing.
  _Job? _passedJobOf(_Place place, List<_Job>? jobs) {
    final task = place.task;
    return jobs?.where((job) {
      if (!job.hasRunner || job.conclusion != 'success') return false;
      return place == task.ownMac
          ? job.steps['Tests passed'] == 'success'
          : job.name == task.name;
    }).firstOrNull;
  }

  /// Fails the task of [place], whose tests failed on our own Mac, with their
  /// log. Those who look at a pull request cannot open the private repository.
  Future<void> _showLog(_Place place, _Job job) async {
    final _Place(:task, :queue) = place;
    // gh refuses a log with escape sequences, which every log has, without
    // the flag.
    String? text;
    for (var i = 0; i < 3 && text == null; i++) {
      if (i > 0) await _outside.pause(const Duration(seconds: 10));
      final answer = await _api(queue, [
        '--allow-escape-sequences',
        'repos/${queue.repository}/actions/jobs/${job.id}/logs',
      ]);
      if (answer is _Said) text = answer.text;
    }
    final log = _tasksPartOf(text ?? '');
    if (log.isEmpty) {
      return _fail(
        place,
        job,
        'The tests failed on our own Mac. GitHub does not give the log.',
      );
    }
    // What the log says is no command for GitHub, but for the annotations of
    // the failed tests. Nobody can know the word that ends this.
    final random = Random.secure();
    final word = [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    _outside.say('::stop-commands::$word');
    log.forEach(_outside.say);
    _outside.say('::$word::');
    // GitHub shows ten annotations of a step, so the one of the task is first.
    _fail(place, job, 'The tests failed on our own Mac; the log is above.');
    log.where(_annotation.hasMatch).forEach(_outside.say);
  }

  /// Ends the task of [place] without success, for [reason].
  void _fail(
    _Place place,
    _Job? job,
    String reason, {
    String what = 'failed',
  }) {
    final link = place.queue.linkOf(place.run!);
    _outside.say(
      '::error::${_escaped('${place.task.name}: $reason $link')}',
    );
    _finish(
      place.task,
      passed: false,
      what: what,
      place: place,
      job: job,
    );
  }

  /// Ends [task], and has what is open of it cancelled.
  void _finish(
    _Task task, {
    required bool passed,
    required String what,
    _Place? place,
    _Job? job,
  }) {
    task.end = (
      passed: passed,
      what: what,
      queue: place?.queue,
      run: place?.run,
      job: job,
    );
    // Its run is over.
    place?.run = null;
    for (final place in task.places) {
      place.leave();
    }
  }

  // The runs of the queues.

  /// Asks GitHub for a run of the task of [place].
  Future<void> _askForRun(_Place place) async {
    if (_outside.isCancelled()) throw const _Cancelled();
    final _Place(:task, :queue) = place;
    final isOwnMac = queue == _ownMac;
    final inputs = isOwnMac ? _ownMacInputsOf(task) : _githubInputsOf(task);
    // Without an answer about mac.yml, the place waits as for a lost run, and
    // asks again.
    final problem = isOwnMac ? null : await _checkWorkflow();
    final answer = problem ??
        await _api(
          queue,
          [
            '--method',
            'POST',
            '${queue.path}/dispatches',
            '--input',
            '-',
          ],
          body: {
            'ref': isOwnMac ? 'main' : _value('REF'),
            'return_run_details': true,
            'inputs': inputs,
          },
        );
    place.asked = _outside.now();
    if (answer is _Refused) {
      if (isOwnMac) {
        return _leaveOwnMac(
          task,
          answer.code == 401
              ? 'GitHub refuses the key MAC_CI_TOKEN of our own Mac: renew it.'
              : 'Our own Mac could not be asked (${answer.reason}).',
        );
      }
      place
        ..refusal = answer.reason
        ..askAt = place.asked!.add(_againAfter);
      if (!answer.isForLater) place.refusedSince ??= place.asked;
      _outside.say(
        '${task.name}: GitHub does not start a run (${answer.reason}).',
      );
      return;
    }
    final json = answer is _Said ? answer.json : null;
    if (json case {'workflow_run_id': final int id}) {
      place.takes(id);
      _outside.say(
        '${task.name} waits for ${queue.macs}, ${queue.linkOf(id)}',
      );
    } else {
      place.lost = place.asked;
    }
  }

  /// When the tool last saw that the branch has mac.yml of the commit.
  DateTime? _workflowChecked;

  /// What keeps the tool from a run of mac.yml of the branch, or `null` when it
  /// is that of the commit. main may move on while the tasks of a night wait,
  /// so it looks again before a later run.
  Future<_Answer?> _checkWorkflow() async {
    final checked = _workflowChecked;
    if (checked != null && _since(checked) < _againAfter) return null;
    final ref = _value('REF');
    const path = 'contents/.github/workflows/mac.yml';
    final query = 'ref=${Uri.encodeQueryComponent(ref)}';
    final answer = await _api(_github, [
      '-H',
      'Accept: application/vnd.github.raw+json',
      'repos/${_github.repository}/$path?$query',
    ]);
    if (answer is! _Said) return answer;
    if (answer.text != _outside.workflow()) {
      return _Refused(
        'mac.yml of $ref is not that of the commit that this run checks, as '
        'when main has a newer one',
      );
    }
    _workflowChecked = _outside.now();
    return null;
  }

  Map<String, String> _githubInputsOf(_Task task) {
    final isIos = task.kind == _Kind.ios;
    final isFirebase = task.kind == _Kind.iosFirebase;
    return {
      'tasks': jsonEncode([task.kind.id]),
      'apps_and_start': jsonEncode([if (isIos) task._apps]),
      'entries': jsonEncode([if (isFirebase) task.app]),
      'flutter_version': _value('FLUTTER_VERSION'),
      'dart_version': _value('DART_SDK'),
      'macos_sha256': _value('FLUTTER_SHA256'),
      'sha': _value('SHA'),
      'save_native_caches': _flag('SAVE_NATIVE_CACHES'),
      'register_firebase_apps': _flag('REGISTER_FIREBASE_APPS'),
      'default_output': _flag('DEFAULT_OUTPUT'),
      'request': task.request,
    };
  }

  Map<String, String> _ownMacInputsOf(_Task task) => {
        'task': task.kind.id,
        ...task._apps,
        if (task.kind == _Kind.ios) 'default_output': _flag('DEFAULT_OUTPUT'),
        // The same as for a Mac of GitHub, so that a pull request with a new
        // app passes on either. Both may have the task (see _useFreeOwnMac),
        // as two runs of Build may. If both registered a new app at once,
        // Firebase may refuse the second app with its id, and the task passes
        // when the job runs again. If the project has two apps with the id
        // afterwards, the test names them and fails until someone deletes one
        // of them in the Firebase console.
        if (task.kind == _Kind.iosFirebase)
          'register_firebase_apps':
              _flag('REGISTER_FIREBASE_APPS') == 'true' ? '1' : '0',
        'sha': _value('SHA'),
        'pull_request': _outside.environment['PULL_REQUEST'] ?? '',
        'flutter_version': _value('FLUTTER_VERSION'),
        'flutter_sha256': _value('FLUTTER_SHA256'),
        'dart_version': _value('DART_SDK'),
        // Later nobody waits for the run any more.
        'start_before': '${_begun.add(_limit).millisecondsSinceEpoch ~/ 1000}',
        'request': task.request,
      };

  String _flag(String name) => '${_outside.environment[name] == 'true'}';

  /// Looks for the run of [place] whose answer got lost. A second request
  /// without it would start a second run. When the list still lacks the run
  /// after a minute, GitHub never started it.
  Future<void> _findLostRun(_Place place) async {
    final runs = place.queue.runs;
    final lost = place.lost;
    if (lost == null || runs == null) return;
    // The newest run is the first one.
    final run = runs
        .where((run) => run.request == place.task.request)
        .where((run) => !place.known.contains(run.id))
        .firstOrNull;
    if (run != null) {
      place.takes(run.id);
      if (!place.isWanted) place.leave();
    } else if (_since(lost) >= _late) {
      place.lost = null;
      if (place.isWanted) await _askForRun(place);
    }
  }

  /// Cancels the runs of [place] that nobody needs, and again each five
  /// minutes while one goes on: a run that GitHub cancels has that long for its
  /// last steps.
  Future<void> _cancelUnneeded(_Place place) async {
    for (final run in place.queue.runs ?? const <_Run>[]) {
      if (!run.isOpen) place.unneeded[run.id]?.ended = true;
    }
    for (final MapEntry(key: id, value: run) in place.unneeded.entries) {
      final asked = run.asked;
      final isDue = asked == null || !run.taken || _since(asked) >= _againAfter;
      if (run.ended || !isDue) continue;
      run
        ..taken = await _cancelRun(place.queue, id)
        ..asked = _outside.now();
    }
  }

  /// Asks GitHub to cancel the run [id], and returns whether that is settled:
  /// GitHub also refuses it with 409 for a run that is over.
  Future<bool> _cancelRun(_Queue queue, int id) async {
    final answer = await _api(queue, [
      '--method',
      'POST',
      'repos/${queue.repository}/actions/runs/$id/cancel',
    ]);
    return switch (answer) {
      _Said() => true,
      _Refused(:final code) => code == 404 || code == 409,
      _Silent() => false,
    };
  }

  /// Cancels what is still open once every task has its end. The Macs would do
  /// it for nobody, so the job also waits until GitHub takes requests again,
  /// but not while the job Mac waits to take the tasks.
  Future<void> _sweep() async {
    var begun = _outside.now();
    var isToldWhy = false;
    while (true) {
      for (final place in _places.where((place) => place.mayLeaveRun)) {
        if (_since(begun) >= _sweepLimit) return;
        if (place.lost != null) {
          place.queue.runs = await _runsOf(place.queue);
          await _findLostRun(place);
        }
        await _cancelUnneeded(place);
        final waits = place.mayLeaveRun &&
            place.queue.isLimited &&
            _open.isEmpty &&
            _since(_begun) < _sweepWaitsUntil;
        if (!waits) continue;
        begun = _outside.now();
        if (!isToldWhy) {
          _outside.say(
            'Every task has its end. The job still waits until GitHub takes '
            'requests again, to cancel the runs that nobody needs any more '
            '(${place.queue.refusal!.reason}).',
          );
          isToldWhy = true;
        }
      }
      if (!_places.any((place) => place.mayLeaveRun)) return;
      await _outside.pause(const Duration(seconds: 10));
    }
  }

  /// Cancels the open runs of this job, which was cancelled.
  Future<int> cancel() async {
    _outside.markCancelled();
    _rests = false;
    final links = {_ownLink};
    await _cancelAll(links);
    await _tellCancelled(links);
    return 0;
  }

  /// Cancels the open runs of this job, and adds the links of all its runs to
  /// [links].
  Future<void> _cancelAll(Set<String> links) async {
    final taken = <int>{};
    while (true) {
      // The last request of the cancelled step may start a run after the first
      // look, and a new run may be missing in the list.
      var isDone = _since(_begun) >= _late;
      for (final queue in [_github, _ownMac]) {
        if (queue.token.isEmpty) continue;
        if (_since(_begun) >= _cancelLimit) return;
        final runs = await _allRunsOf(queue);
        if (runs == null) isDone = false;
        for (final run in runs ?? const <_Run>[]) {
          final isOurs = run.request?.startsWith(_prefix) ?? false;
          if (!isOurs) continue;
          links.add(queue.linkOf(run.id));
          if (!run.isOpen || taken.contains(run.id)) continue;
          if (_since(_begun) >= _cancelLimit) return;
          isDone = false;
          if (await _cancelRun(queue, run.id)) {
            taken.add(run.id);
            _outside.say('Cancelled ${queue.linkOf(run.id)}');
          }
        }
      }
      if (isDone) return;
      await _outside.pause(const Duration(seconds: 10));
    }
  }

  // The statuses of the commit.

  /// The commit that shows the tasks, or an empty text when none does.
  late final String _commit = _outside.environment['STATUS_SHA'] ?? '';

  /// The run of this job, whose log and summary have every task.
  late final String _ownLink = _github.linkOf(int.parse(_value('RUN_ID')));

  /// What the commit shows of each task, as far as the tool told it.
  final _told = <_Task, _Status>{};

  /// Whether GitHub takes statuses from the job.
  bool _mayTell = true;

  /// Has the commit show how each task goes. A status changes nothing for the
  /// result of the job. So without an answer the tool goes on, and tries again
  /// after its next look. When the job Mac takes the tasks, it shows them
  /// itself.
  ///
  /// Returns whether another try would tell nothing more.
  Future<bool> _tell() async {
    if (!_isRaced || _commit.isEmpty) return true;
    for (final task in _tasks) {
      final status = _statusOf(task);
      if (_told[task] == status) continue;
      if (!_mayTell || _outside.isCancelled()) return true;
      if (!await _show(task.name, status)) return !_mayTell;
      _told[task] = status;
    }
    return true;
  }

  /// Has the commit show how each task ended. No look comes after it, and a
  /// status that says that a task runs would stay for good. So it tries for
  /// [_late], also when GitHub refused one of several statuses before. It does
  /// not wait for up to an hour until GitHub takes requests again.
  Future<void> _tellTheEnd() async {
    final begun = _outside.now();
    if (_told.isNotEmpty) _mayTell = true;
    while (!await _tell()) {
      if (_github.isLimited || _since(begun) >= _late) {
        _warn('The commit does not show how each task ended: GitHub took no '
            'status.');
        return;
      }
      await _outside.pause(const Duration(seconds: 10));
    }
  }

  _Status _statusOf(_Task task) {
    if (task.end case final end?) {
      final run = end.run;
      final macs = end.queue?.macs;
      if (end.what == _notDone || run == null) {
        return (state: 'error', text: 'Has no result', link: _ownLink);
      }
      if (end.passed) {
        final job = end.job;
        return (
          state: 'success',
          text: 'Passed on $macs in ${_timeBetween(job?.started, job?.ended)}',
          link: end.queue!.linkOf(run),
        );
      }
      // The log of our own Mac is in this job: its repository is private.
      return (
        state: 'failure',
        text: 'Failed on $macs',
        link: end.queue == _ownMac ? _ownLink : _github.linkOf(run),
      );
    }
    final worker = task.worker;
    if (worker?.run case final run?) {
      final isBoth = worker == task.github && task.ownMac.workingSince != null;
      return (
        state: 'pending',
        text: 'Runs on ${worker!.queue.macs}'
            '${isBoth ? ' and on ${_ownMac.macs}' : ''}',
        link: worker.queue.linkOf(run),
      );
    }
    final macs = [
      for (final place in task.places)
        if (place.isWanted) place.queue.macs,
    ];
    // Without the link of a run: each new one after GitHub gave up would take
    // requests to tell it.
    return (
      state: 'pending',
      text: 'Waits for ${macs.isEmpty ? 'a Mac' : macs.join(' or ')}',
      link: _ownLink,
    );
  }

  /// Gives the commit [status] under [name], and returns whether GitHub took
  /// it.
  Future<bool> _show(String name, _Status status) async {
    final answer = await _api(
      _github,
      [
        '--method',
        'POST',
        'repos/${_github.repository}/statuses/$_commit',
        '--input',
        '-',
      ],
      body: {
        'context': name,
        'state': status.state,
        'description': status.text,
        'target_url': status.link,
      },
    );
    if (answer is _Refused && !answer.isForLater) {
      _mayTell = false;
      // It is no reason for anything that happens to the queue.
      _github.refusal = null;
      _warn(
        'The commit does not show the tasks: GitHub takes no status '
        '(${answer.reason}).',
      );
    }
    return answer is _Said;
  }

  /// Has the commit no longer say that a task of this job waits or runs.
  /// Another run for the same commit may have told of its own tasks since then,
  /// so only a status with one of [links], those of this job, changes.
  Future<void> _tellCancelled(Set<String> links) async {
    if (_commit.isEmpty) return;
    while (_mayTell && _since(_begun) < _cancelLimit) {
      final answer = await _api(_github, [
        'repos/${_github.repository}/commits/$_commit/status?per_page=100',
      ]);
      final json = answer is _Said ? answer.json : null;
      if (json case {'statuses': final List<Object?> statuses}) {
        final names = [
          for (final status in statuses)
            if (status
                case {
                  'state': 'pending',
                  'context': final String name,
                  'target_url': final String link,
                } when links.contains(link))
              name,
        ];
        var isDone = true;
        for (final name in names) {
          const text = 'Was cancelled';
          isDone = await _show(
            name,
            (state: 'error', text: text, link: _ownLink),
          );
          if (!isDone) break;
        }
        if (isDone) return;
      }
      await _outside.pause(const Duration(seconds: 10));
    }
  }

  // The requests.

  /// The run of [place], if there is one and GitHub tells of it.
  Future<_Run?> _runOf(_Place place) async {
    final id = place.run;
    final runs = place.queue.runs;
    if (id == null || runs == null) return null;
    final run = runs.where((run) => run.id == id).firstOrNull;
    if (run != null) return run;
    // The list has the newest hundred runs.
    final answer = await _api(place.queue, [
      'repos/${place.queue.repository}/actions/runs/$id',
    ]);
    return answer is _Said ? _Run.of(answer.json) : null;
  }

  /// The runs on the page [page] of the list of [queue], or `null` without an
  /// answer. Not only the open ones, by a filter that GitHub does not keep
  /// exact.
  Future<List<_Run>?> _runsOf(_Queue queue, {int page = 1}) async {
    final answer = await _api(queue, [
      '${queue.path}/runs?per_page=100&page=$page',
    ]);
    return switch (answer) {
      _Said(json: {'workflow_runs': final List<Object?> runs}) =>
        runs.map(_Run.of).nonNulls.toList(),
      _ => null,
    };
  }

  /// The runs of [queue] since the run of this job began, or `null` without an
  /// answer. The ids of runs grow with the time.
  Future<List<_Run>?> _allRunsOf(_Queue queue) async {
    final begun = int.parse(_value('RUN_ID'));
    final all = <_Run>[];
    for (var page = 1; page <= 5; page++) {
      final runs = await _runsOf(queue, page: page);
      if (runs == null) return null;
      all.addAll(runs);
      if (runs.length < 100 || runs.last.id < begun) break;
    }
    return all;
  }

  Future<List<_Job>?> _jobsOf(_Queue queue, int run) async {
    final answer = await _api(queue, [
      'repos/${queue.repository}/actions/runs/$run/jobs',
    ]);
    return switch (answer) {
      _Said(json: {'jobs': final List<Object?> jobs}) => [
          for (final job in jobs)
            if (job is Map<String, Object?>) _Job(job),
        ],
      _ => null,
    };
  }

  /// Whether the tool asks nothing for [_rest] when there were too many
  /// requests. A cancelled job has no time for that.
  bool _rests = true;

  Future<_Answer> _api(
    _Queue queue,
    List<String> arguments, {
    Object? body,
  }) async {
    // Each request while there were too many could make GitHub refuse longer.
    if (queue case _Queue(:final refusal?, :final refused?, isLimited: true)
        when _rests && _since(refused) < _rest) {
      return refusal;
    }
    final result = await _outside.gh(
      ['api', '-H', 'X-GitHub-Api-Version: 2022-11-28', ...arguments],
      token: queue.token,
      input: body == null ? null : jsonEncode(body),
    );
    if (result.exitCode == 0) {
      queue
        ..heard = _outside.now()
        ..refusal = null;
      return _Said(result.stdout);
    }
    // A fault of GitHub itself, such as HTTP 502, may come after it did what
    // it was asked. gh prints no code when no answer came at all.
    final code = RegExp(r'\(HTTP (4\d\d)\)').firstMatch(result.stderr)?[1];
    if (code == null) return const _Silent();
    queue.refused = _outside.now();
    return queue.refusal = _Refused(
      const LineSplitter().convert(result.stderr.trim()).last,
      code: int.parse(code),
    );
  }

  // The summary.

  void _summarize() {
    final lines = [
      '| Task | Result | Mac | Waited | Took |',
      '| --- | --- | --- | --- | --- |',
      for (final task in _tasks)
        if (task.end case final end?)
          [
            '',
            task.name,
            end.what,
            if (end.run case final run?)
              '[${end.queue!.macs}](${end.queue!.linkOf(run)})'
            else
              'none',
            _timeBetween(task.handedOver, end.job?.started),
            _timeBetween(end.job?.started, end.job?.ended),
            '',
          ].join(' | ').trim(),
    ];
    _outside.summarize(lines.join('\n'));
  }

  static String _timeBetween(DateTime? from, DateTime? to) {
    if (from == null || to == null) return '–';
    // The clocks of the two may differ by a second.
    final seconds = max(0, to.difference(from).inSeconds);
    return seconds < 60 ? '$seconds s' : '${(seconds / 60).round()} min';
  }
}

/// An annotation of a failed test, or of a script that names the reason.
final _annotation = RegExp('^::error( (file|title)=[^:]*)?::');

/// The lines of [log], the log of a run of our own Mac, that the task printed:
/// those between the marks of run.yml, without the time that GitHub puts
/// before each. The first and the last mark count, as the task itself may
/// print one.
List<String> _tasksPartOf(String log) {
  final time = RegExp('^[0-9TZ:.-]+ ');
  final lines = [
    for (final line in const LineSplitter().convert(log))
      line.replaceFirst(time, ''),
  ];
  final begin = lines.indexWhere(
    (line) => line.startsWith('== output of the machine begins'),
  );
  if (begin < 0) return const [];
  final end = lines.lastIndexWhere(
    (line) => line.startsWith('== output of the machine ends'),
  );
  return lines.sublist(begin, end < begin ? null : end + 1);
}

/// [text] as the message of a command of GitHub Actions.
String _escaped(String text) =>
    text.replaceAll('%', '%25').replaceAll('\r', '%0D').replaceAll('\n', '%0A');
