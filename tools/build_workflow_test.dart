// Checks that the job CI of .github/workflows/build.yml needs every other
// job of the workflow, and runs when one of them failed. The ruleset of
// main requires CI rather than each job, and CI fails only when a job it
// needs fails: a job added to the workflow but not to the needs of CI could
// fail, and the pull request could still be merged. Without its condition,
// CI would be skipped when a job it needs failed, and a ruleset takes a
// skipped check as passed.
//
// It runs the step of CI that sums up the results too: CI passes only when
// every job it needs succeeded, or was skipped in a run that does not run
// every job. GitHub has more results than failure and cancelled, such as
// abandoned for the jobs of a called workflow when no runner took one of
// them, and CI fails on each.
//
// It also checks that a run of Build of a pull request that is merged or
// closed stops, as nobody needs its checks any more: a workflow that runs
// when a pull request is closed joins the concurrency group of the runs of
// Build of the pull request with cancel-in-progress, and GitHub cancels a
// run in the group that is still in progress. Concurrency groups are shared
// by the workflows of a repository.
//
// It runs the step of the job Native caches too, with a stand-in of gh: on
// main it lists the entries of the native caches of each prefix of main,
// all pages and the newest first, and deletes every entry but the newest of
// its family, the part of its key before the week. A list or a deletion
// that fails only warns. The job needs the job that calls apps.yml, whose
// jobs save the entries, and runs when one of them failed.
//
// And it checks that only the runs of pull requests and of main scan the
// code with SonarCloud. The scanner tells SonarCloud the pull request of the
// run of a pull request, and SonarCloud stores the scan of a run by hand on
// another branch as the analysis of main: until the next push to main, the
// issues of main would be those of that branch. And that only the runs with
// the token of SonarCloud scan: a pull request from a fork gets no secrets,
// SonarCloud refuses a scan without a token, and CI would fail on it, so no
// pull request from a fork could pass.
//
// It also checks that the job of the checks gives its tests a pinned
// actionlint, since the test that runs it over the workflows that SMF
// generates skips without it, and a run with that test skipped looks like any
// other.
//
// And it checks that Build runs again when the base branch of a pull request
// changes to main. Which jobs a run of Build runs, and what CI accepts,
// depend on the base, and GitHub fires only the action edited of
// pull_request then, as when it retargets a pull request to main once the
// branch that it went into is merged and deleted. GitHub has no filter of
// the trigger for the base, so a workflow that runs on edited runs on each
// edit of a title or a description too, and a job that such an edit skips
// must not have the name of a job of Build: its skipped check run would
// take the place of the result of that job on the head commit, and a
// ruleset takes a skipped check as passed. The test runs the steps of the
// job that starts Build again with a stand-in of gh.
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// The problems of the step of [workflow], the text of a workflow of GitHub
/// Actions, that gives the tests of the job `checks` actionlint: without such
/// a step before them, or with a condition on it, the test that runs actionlint
/// over the workflow that SMF generates would skip and nobody would see it. It
/// names a version, and checks what it downloads against a SHA-256 of its own.
List<String> actionlintProblemsOf(String workflow) {
  final jobs = (loadYaml(workflow) as YamlMap)['jobs'] as YamlMap;
  final steps = ((jobs['checks'] as YamlMap)['steps'] as YamlList)
      .cast<YamlMap>()
      .toList();
  int stepThatRuns(String text) =>
      steps.indexWhere((step) => '${step['run']}'.contains(text));
  final install = stepThatRuns('SMF_ACTIONLINT=');
  if (install == -1 || install > stepThatRuns('melos run test:coverage')) {
    return ['No step of the job checks sets SMF_ACTIONLINT before its tests.'];
  }
  final step = steps[install];
  final env = step['env'] as YamlMap? ?? YamlMap();
  return [
    if (step.containsKey('if')) 'The step of actionlint has a condition.',
    if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch('${env['ACTIONLINT_VERSION']}'))
      'The step of actionlint pins no version in ACTIONLINT_VERSION.',
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch('${env['ACTIONLINT_SHA256']}') ||
        !'${step['run']}'.contains(r'$ACTIONLINT_SHA256') ||
        !'${step['run']}'.contains('sha256sum -c'))
      'The step of actionlint checks no SHA-256 of what it downloads.',
  ];
}

/// The problems of the [workflow], the text of a workflow of GitHub Actions:
/// it has no job named CI, or more than one, or the job CI does not need
/// another job of the workflow, or does not run when one of them failed.
List<String> problemsOf(String workflow) {
  final jobs = (loadYaml(workflow) as YamlMap)['jobs'] as YamlMap;
  final ci = [
    for (final MapEntry(:key, :value) in jobs.entries)
      if ((value as YamlMap)['name'] == 'CI') key as String,
  ];
  if (ci.length != 1) {
    return ['The workflow has ${ci.length} jobs named CI rather than one.'];
  }
  final job = jobs[ci.single] as YamlMap;
  final needs = switch (job['needs']) {
    final String job => {job},
    final YamlList list => {...list},
    _ => const <Object?>{},
  };
  final condition = '${job['if'] ?? ''}';
  return [
    for (final other in jobs.keys)
      if (other != ci.single && !needs.contains(other)) _notNeeded(other),
    if (!condition.contains('!cancelled()') && !condition.contains('always()'))
      _skipped,
  ];
}

String _notNeeded(Object? job) =>
    'CI does not need the job $job, so it would not fail when $job does.';

const _skipped = r'CI has no if: ${{ !cancelled() }}, so it would be skipped '
    'when a job it needs failed, and a ruleset takes a skipped check as '
    'passed.';

/// The problems of the cancelling of the runs of Build, [workflows] by the
/// name of their file: no workflow that runs when a pull request is closed
/// joins the concurrency group of the runs of Build of the pull request, in
/// `build.yml`, with cancel-in-progress.
List<String> cancelProblemsOf(Map<String, String> workflows) {
  final build = loadYaml(workflows['build.yml']!) as YamlMap;
  final group = _groupOf(build, 'pull_request');
  final joining = [
    for (final MapEntry(key: file, value: text) in workflows.entries)
      if (file != 'build.yml')
        if (loadYaml(text) as YamlMap case final workflow
            when _runsWhenClosed(workflow) &&
                _groupOf(workflow, 'pull_request') == group &&
                (workflow['concurrency'] as YamlMap?)?['cancel-in-progress'] ==
                    true)
          file,
  ];
  return [if (joining.isEmpty) _notCancelled(group)];
}

/// The problem that no workflow cancels the runs of Build in [group].
String _notCancelled(String? group) =>
    'No workflow that runs when a pull request is closed joins the '
    'concurrency group of the runs of Build of the pull request, $group, '
    'with cancel-in-progress, so a run of Build goes on after the pull '
    'request is merged or closed, though nobody needs its checks.';

/// Whether [workflow] runs when a pull request is closed.
bool _runsWhenClosed(YamlMap workflow) => switch (workflow['on']) {
      final YamlMap on => switch (on['pull_request']) {
          final YamlMap event =>
            (event['types'] as YamlList?)?.contains('closed') ?? false,
          _ => false,
        },
      _ => false,
    };

/// The concurrency group of [workflow] for the event [event] of the pull
/// request 42, with the expressions of the contexts of GitHub that a group
/// takes evaluated: `github.workflow`, the name of the workflow,
/// `github.ref`, the ref of the merge of the pull request, or [ref] for
/// another event, `github.event.pull_request.number`, the number of the
/// pull request, and `inputs.<name>`, the value of the input of a run by
/// hand in [inputs], or the first of several with a value, such as in
/// `a || b`; `null` without a group.
String? _groupOf(
  YamlMap workflow,
  String event, {
  String ref = 'refs/pull/42/merge',
  Map<String, String> inputs = const {},
}) {
  final group = (workflow['concurrency'] as YamlMap?)?['group'];
  if (group is! String) return null;
  String valueOf(String name) => switch (name.trim()) {
        'github.workflow' => '${workflow['name']}',
        'github.ref' => event == 'pull_request' ? 'refs/pull/42/merge' : ref,
        'github.event.pull_request.number' =>
          event == 'pull_request' ? '42' : '',
        'github.event_name' => event,
        final input when input.startsWith('inputs.') =>
          inputs[input.substring('inputs.'.length)] ?? '',
        final other => throw ArgumentError('No value for $other.'),
      };
  return group.replaceAllMapped(
    RegExp(r'\$\{\{(.*?)\}\}'),
    (match) => match[1]!
        .split('||')
        .map(valueOf)
        .firstWhere((value) => value.isNotEmpty, orElse: () => ''),
  );
}

/// The problems of the scans of SonarCloud in [workflows], the texts of the
/// workflows of GitHub Actions by the names of their files, by the
/// conditions of the job and of the step of each scan in each run of
/// [_runsOf] its workflow: a step that scans in a run that is neither the
/// run of a pull request nor a run on main, or in a run without the secrets
/// of the repository, as that of a pull request from a fork, and no step
/// that scans a push to main or the run of a pull request with them.
List<String> sonarProblemsOf(Map<String, String> workflows) {
  final problems = <String>{};
  var main = false;
  var pullRequest = false;
  for (final MapEntry(key: file, value: text) in workflows.entries) {
    final workflow = loadYaml(text) as YamlMap;
    for (final MapEntry(key: id, value: job)
        in (workflow['jobs'] as YamlMap? ?? YamlMap()).entries) {
      final steps = (job as YamlMap)['steps'] as List? ?? const [];
      // What the condition of a step reads as env: the variables of the
      // workflow and of the job, those of the job first, and not those of
      // the step itself, which GitHub sets only once the step runs.
      final env = <Object?, Object?>{
        ...workflow['env'] as YamlMap? ?? YamlMap(),
        ...job['env'] as YamlMap? ?? YamlMap(),
      };
      for (final step in steps.cast<YamlMap>()) {
        if (!_scan.hasMatch('${step['uses'] ?? ''}')) continue;
        for (final run in _runsOf(workflow)) {
          if (!_holds(job['if'], run) || !_holds(step['if'], run, env)) {
            continue;
          }
          if (!run.secrets) {
            problems.add(_scansWithoutToken(file, id, step['name']));
          } else if (run.event == 'pull_request') {
            pullRequest = true;
          } else if (run.ref == _mainRef) {
            main = main || run.event == 'push';
          } else {
            problems.add(_scansBranch(file, id, step['name'], run));
          }
        }
      }
    }
  }
  return [
    ...problems,
    if (!main) _mainUnscanned,
    if (!pullRequest) _pullRequestsUnscanned,
  ];
}

/// The `uses` of a step that scans the code with SonarCloud.
final _scan = RegExp(
  '^SonarSource/(sonarqube-scan-action|sonarcloud-github-action)@',
  caseSensitive: false,
);

const _mainRef = 'refs/heads/main';

/// A run of a workflow: the event that started it, the ref it runs on, for a
/// pull request the branch that the pull request goes into, the action of
/// the event, such as synchronize or edited, and whether the base of the
/// pull request changed, which only edited tells, and whether it has the
/// secrets of the repository, which GitHub gives no run of a pull request
/// from a fork.
typedef _Run = ({
  String event,
  String ref,
  String baseRef,
  String action,
  bool baseChanged,
  bool secrets,
});

/// The run of the event pull_request of the pull request 42 into [base] for
/// [action], whose base changed when [baseChanged], from a branch of the
/// repository, with its secrets, or from a fork, without them.
_Run _pullRequestRun(
  String base,
  String action, {
  bool baseChanged = false,
  bool secrets = true,
}) =>
    (
      event: 'pull_request',
      ref: 'refs/pull/42/merge',
      baseRef: base,
      action: action,
      baseChanged: baseChanged,
      secrets: secrets,
    );

/// The runs of [workflow] that tell where SonarCloud stores a scan, and
/// whether it can: for each event that starts it, a run on main and a run on
/// another branch, `feature`, as far as the event has them. A push runs on
/// the branches that the workflow lists, all of them when it lists none or a
/// pattern, and a schedule on main only. The run of a pull request has the
/// ref of its merge, goes into main or into another branch, and comes from a
/// branch of the repository, with its secrets, or from a fork, without them.
List<_Run> _runsOf(YamlMap workflow) {
  final events = switch (workflow['on']) {
    final String event => {event: null},
    final YamlList events => {for (final event in events) '$event': null},
    final YamlMap events => {
        for (final MapEntry(:key, :value) in events.entries) '$key': value,
      },
    _ => const <String, Object?>{},
  };
  const branches = [_mainRef, 'refs/heads/feature'];
  return [
    for (final MapEntry(key: event, value: filters) in events.entries)
      ...switch ((event, filters)) {
        ('pull_request', _) => [
            for (final base in ['main', 'feature'])
              for (final secrets in [true, false])
                _pullRequestRun(base, 'synchronize', secrets: secrets),
          ],
        ('schedule', _) => [_otherRun(event, _mainRef)],
        ('push', {'branches': final YamlList listed})
            when !listed.any((branch) => '$branch'.contains('*')) =>
          [
            for (final branch in listed) _otherRun(event, 'refs/heads/$branch'),
          ],
        _ => [for (final ref in branches) _otherRun(event, ref)],
      },
  ];
}

/// The run of [event], other than pull_request, on [ref].
_Run _otherRun(String event, String ref) => (
      event: event,
      ref: ref,
      baseRef: '',
      action: '',
      baseChanged: false,
      secrets: true,
    );

/// The value of `github.event.changes.base` of an edit that changed the
/// base of a pull request; an object, which an expression takes as true.
const _changedBase = {
  'ref': {'from': 'feature'},
};

/// Whether [condition], the `if` of a job or of a step, with or without
/// `${{ }}`, holds in [run]; a job or a step without one runs. It reads `!`,
/// `==`, `!=`, `&&`, `||`, parentheses, strings, `true` and `false`, the
/// functions of the status of the job, which take every step before to have
/// succeeded, the contexts `github.event_name`, `github.ref`,
/// `github.base_ref`, `github.event.action` and `github.event.changes.base`,
/// an object only when the base changed, and in the condition of a step the
/// variables of [env], the `env` of its workflow and of its job, by
/// [_envValue]. Anything else throws, such as a secret, which GitHub keeps
/// from a condition, so that the check fails on a condition that it cannot
/// read rather than guess.
bool _holds(Object? condition, _Run run, [Map<Object?, Object?>? env]) {
  if (condition == null || condition is bool) {
    return condition as bool? ?? true;
  }
  var text = '$condition'.trim();
  if (text.startsWith(r'${{') && text.endsWith('}}')) {
    text = text.substring(3, text.length - 2);
  }
  return _truthy(_evaluate(text, run, env: env));
}

/// The value of [value], a variable of the `env` of a workflow or of a job
/// as YAML reads it, in [run], as GitHub sets it: its text, or the text of
/// the value of its expression, `true` as 'true'. The expression may read
/// the secrets of the repository, and no other text with one is read.
String _envValue(Object? value, _Run run) {
  final text = '$value'.trim();
  if (!text.contains(r'${{')) return '$value';
  if (!text.startsWith(r'${{') || !text.endsWith('}}')) {
    throw ArgumentError('The check cannot read the value $value of env.');
  }
  final result = _evaluate(
    text.substring(3, text.length - 2),
    run,
    secrets: true,
  );
  return '${result ?? ''}';
}

/// Whether GitHub takes [value] for true: a boolean as it is, a text that
/// is not empty, 'false' too, and any other value but null, such as the
/// object of `github.event.changes.base`.
bool _truthy(Object? value) => switch (value) {
      final bool value => value,
      final String value => value.isNotEmpty,
      _ => value != null,
    };

/// Whether GitHub takes [left] and [right] for equal: two texts without
/// their case, and values of two types as numbers, so that the text 'true'
/// of a variable of env is not the boolean true.
bool _looselyEqual(Object? left, Object? right) {
  if (left is String && right is String) {
    return left.toLowerCase() == right.toLowerCase();
  }
  if (left.runtimeType == right.runtimeType) return left == right;
  double number(Object? value) => switch (value) {
        null || false || '' => 0,
        true => 1,
        final String text => double.tryParse(text) ?? double.nan,
        _ => double.nan,
      };
  return number(left) == number(right);
}

/// The value of [expression] in [run], which reads what [_holds] says, and
/// with [secrets], as in the value of a variable of env, the secrets of the
/// repository: a text, empty in a run without them.
Object? _evaluate(
  String expression,
  _Run run, {
  Map<Object?, Object?>? env,
  bool secrets = false,
}) {
  final tokens = [
    for (final match in RegExp(
      r"\|\||&&|==|!=|!|\(|\)|'(?:[^']|'')*'|[\w.-]+|\S",
    ).allMatches(expression))
      match[0]!,
  ];
  var at = 0;
  String? peek() => at < tokens.length ? tokens[at] : null;
  String next() => at < tokens.length
      ? tokens[at++]
      : throw FormatException('The condition $expression ends too early.');
  void expect(String token) {
    if (next() != token) {
      throw FormatException('The condition $expression lacks $token.');
    }
  }

  late final Object? Function() or;
  Object? primary() {
    final token = next();
    if (token == '(') {
      final value = or();
      expect(')');
      return value;
    }
    if (token.startsWith("'")) {
      return token.substring(1, token.length - 1).replaceAll("''", "'");
    }
    if (peek() == '(') {
      next();
      expect(')');
      return switch (token) {
        'success' || 'always' => true,
        'cancelled' || 'failure' => false,
        _ => throw ArgumentError('The check cannot read $token() in '
            '$expression.'),
      };
    }
    return switch (token) {
      'true' => true,
      'false' => false,
      'github.event_name' => run.event,
      'github.ref' => run.ref,
      'github.base_ref' => run.baseRef,
      'github.event.action' => run.action,
      'github.event.changes.base' => run.baseChanged ? _changedBase : null,
      _ when secrets && token.startsWith('secrets.') =>
        run.secrets ? 'a secret' : '',
      _
          when token.startsWith('env.') &&
              (env?.containsKey(token.substring(4)) ?? false) =>
        _envValue(env![token.substring(4)], run),
      _ => throw ArgumentError('The check cannot read $token in $expression.'),
    };
  }

  Object? comparison() {
    final left = primary();
    if (peek() case final operator? when operator == '==' || operator == '!=') {
      next();
      final equal = _looselyEqual(left, primary());
      return operator == '==' ? equal : !equal;
    }
    return left;
  }

  Object? unary() {
    if (peek() != '!') return comparison();
    next();
    return !_truthy(unary());
  }

  Object? and() {
    var value = unary();
    while (peek() == '&&') {
      next();
      final right = unary();
      value = _truthy(value) && _truthy(right);
    }
    return value;
  }

  or = () {
    var value = and();
    while (peek() == '||') {
      next();
      final right = and();
      value = _truthy(value) || _truthy(right);
    }
    return value;
  };
  final value = or();
  if (peek() case final rest?) {
    throw FormatException('The condition $expression has $rest after its end.');
  }
  return value;
}

/// The problem that the step [step] of the job [job] of the workflow [file]
/// scans the code with SonarCloud in [run].
String _scansBranch(String file, Object? job, Object? step, _Run run) =>
    '$file, job $job, step "$step" scans the code with SonarCloud in a run '
    'of ${run.event} on ${run.ref}, which is neither the run of a pull '
    'request nor a run on main, and SonarCloud stores its scan as the '
    'analysis of main: keep the step to the runs of pull requests and of '
    r"main, such as with if: ${{ github.event_name == 'pull_request' || "
    "github.ref == 'refs/heads/main' }}.";

/// The problem that the step [step] of the job [job] of the workflow [file]
/// scans the code with SonarCloud in the run of a pull request without the
/// secrets of the repository, as from a fork.
String _scansWithoutToken(String file, Object? job, Object? step) =>
    '$file, job $job, step "$step" scans the code with SonarCloud in the run '
    'of a pull request without the secrets of the repository, as from a '
    'fork, where it has no token: SonarCloud refuses the scan, and CI fails. '
    'Keep the step to the runs with the token, such as with HAS_SONAR_TOKEN: '
    r"${{ secrets.SONAR_TOKEN != '' }} in the env of its job and "
    "env.HAS_SONAR_TOKEN == 'true' in its condition.";

const _mainUnscanned = 'No step of a workflow scans the code with SonarCloud '
    'in a push to main, so SonarCloud has no analysis of main to show and '
    'to compare the pull requests with.';

const _pullRequestsUnscanned = 'No step of a workflow scans the code with '
    'SonarCloud in the run of a pull request, so nobody sees the issues of a '
    'pull request before it is merged.';

/// The name of the job of build.yml that deletes the entries of the native
/// caches that a newer entry of their family replaced.
const nativeCachesJob = 'Native caches';

/// The problems of the job [nativeCachesJob] of [workflow], the text of
/// build.yml: there is no such job, or it does not need the job that calls
/// apps.yml, whose jobs save the entries, or does not run when one of them
/// failed, or its step that deletes the entries runs in other runs than
/// those on main.
List<String> nativeCachesProblemsOf(String workflow) {
  final jobs = (loadYaml(workflow) as YamlMap)['jobs'] as YamlMap;
  final job = jobs.values.cast<YamlMap>().where(
        (job) => job['name'] == nativeCachesJob,
      );
  if (job.length != 1) {
    return [_notOneNativeCachesJob(job.length)];
  }
  final apps = [
    for (final MapEntry(:key, :value) in jobs.entries)
      if ('${(value as YamlMap)['uses'] ?? ''}'.endsWith('/apps.yml')) key,
  ];
  final needs = switch (job.single['needs']) {
    final String job => {job},
    final YamlList list => {...list},
    _ => const <Object?>{},
  };
  final condition = '${job.single['if'] ?? ''}';
  final step = _deletionStepOf(job.single);
  return [
    for (final job in apps)
      if (!needs.contains(job)) _beforeTheWriters(job),
    if (!condition.contains('!cancelled()') && !condition.contains('always()'))
      _notAfterFailure,
    if (!'${step['if'] ?? ''}'.contains("github.ref == 'refs/heads/main'"))
      _deletesOutsideMain,
  ];
}

/// The problem that the workflow has [count] jobs [nativeCachesJob].
String _notOneNativeCachesJob(int count) =>
    'The workflow has $count jobs named $nativeCachesJob rather than one.';

/// The step of [job], the job [nativeCachesJob], that deletes the entries.
YamlMap _deletionStepOf(YamlMap job) =>
    (job['steps'] as YamlList).cast<YamlMap>().singleWhere(
          (step) => '${step['run'] ?? ''}'.contains('/actions/caches'),
        );

/// The problem that the job [nativeCachesJob] does not need [job], which
/// calls apps.yml.
String _beforeTheWriters(Object? job) =>
    'The job $nativeCachesJob does not need the job $job, so it may delete '
    'the entries before the jobs of $job save the new ones, and keep an '
    'entry that a new one replaces in the same run.';

const _notAfterFailure = 'The job $nativeCachesJob has no if: '
    r'${{ !cancelled() }}, so it does not run when a job with Flutter '
    'failed, though the jobs that write the entries may have saved them.';

const _deletesOutsideMain = 'The step of the job $nativeCachesJob that '
    "deletes the entries has no if: github.ref == 'refs/heads/main': it "
    'would list and delete the entries in the runs of pull requests too, '
    'which save none.';

/// The entries of the caches of the repository that the stand-in of gh of
/// [runNativeCaches] has: the id, the key, the ref and the time when it was
/// saved, of the entries of the families `aaa` and `bbb` of Gradle and
/// `ccc` of Swift packages, of an older key without a family of these, and
/// of an entry of a pull request, the newest of all.
const nativeCacheEntries = [
  (101, 'Linux-gradle-3.44.2-aaa-2026W43', 'refs/heads/main', 90),
  (102, 'Linux-gradle-3.44.2-bbb-2026W43', 'refs/heads/main', 80),
  (103, 'Linux-gradle-3.44.2-aaa-2026W42', 'refs/heads/main', 70),
  (104, 'Linux-gradle-b989-2026-41', 'refs/heads/main', 30),
  (105, 'Linux-gradle-3.44.2-bbb-2026W41', 'refs/heads/main', 20),
  (109, 'Linux-gradle-3.44.2-aaa-2026W44', 'refs/pull/7/merge', 95),
  (201, 'macOS-swiftpm-ccc-2026W43', 'refs/heads/main', 85),
  (202, 'macOS-swiftpm-ccc-2026W42', 'refs/heads/main', 50),
  (203, 'macOS-swiftpm-2026-40', 'refs/heads/main', 10),
];

/// The ids of [nativeCacheEntries] that the step deletes: those of main but
/// the newest of each family, the part of the key before its last hyphen.
const deletedNativeCacheEntries = {103, 105, 202};

/// A stand-in of gh, which notes each call in `$GH_LOG`, the arguments
/// apart by tabs, and answers `gh api --method GET .../actions/caches` with
/// the entries of `$GH_ENTRIES` whose key starts with the field `key` and,
/// with the field `ref`, of that ref, in the order of the time when they
/// were saved, the newest first with the field `direction=desc`, each as
/// `<id> <key>`, as the `--jq` of the step prints them; without
/// `--paginate` only those of the first page, of two entries. A list of
/// the key `$GH_FAIL_LIST` and a deletion of the id `$GH_FAIL_DELETE` fail.
const _gh = r'''
#!/usr/bin/env bash
{ printf '%s\t' "$@"; printf '\n'; } >> "$GH_LOG"
method=GET paginate=false path= key= ref= direction=
while [ $# -gt 0 ]; do
  case "$1" in
    api) ;;
    --method | -X) method="$2"; shift ;;
    --paginate) paginate=true ;;
    -f | -F | --raw-field | --field)
      case "$2" in
        key=*) key="${2#key=}" ;;
        ref=*) ref="${2#ref=}" ;;
        direction=*) direction="${2#direction=}" ;;
      esac
      shift
      ;;
    --jq | -q) shift ;;
    *) path="$1" ;;
  esac
  shift
done
if [ "$method" = DELETE ]; then
  if [ "${path##*/}" = "${GH_FAIL_DELETE:-}" ]; then
    echo 'HTTP 500: Internal Server Error' >&2
    exit 1
  fi
  exit 0
fi
if [ "$key" = "${GH_FAIL_LIST:-}" ]; then
  echo 'HTTP 502: Bad Gateway' >&2
  exit 1
fi
order=-n
if [ "$direction" = desc ]; then
  order=-rn
fi
entries="$(awk -F '\t' -v key="$key" -v ref="$ref" \
  'index($2, key) == 1 && (ref == "" || $3 == ref) { print $4 " " $1 " " $2 }' \
  "$GH_ENTRIES" | sort $order | cut -d ' ' -f 2-)"
if [ "$paginate" = false ]; then
  entries="$(printf '%s\n' "$entries" | head -n 2)"
fi
printf '%s\n' "$entries" | sed '/^$/d'
''';

/// What the step of the job [nativeCachesJob] of [workflow], the text of
/// build.yml, did when it ran as on main with a stand-in of gh that has
/// [nativeCacheEntries]: the result of bash, and the arguments of each call
/// of gh. The list of the entries of the prefix [failList] and the deletion
/// of the entry [failDelete] fail.
({ProcessResult result, List<List<String>> calls}) runNativeCaches(
  String workflow, {
  String? failList,
  int? failDelete,
}) {
  final jobs = (loadYaml(workflow) as YamlMap)['jobs'] as YamlMap;
  final job = jobs.values
      .cast<YamlMap>()
      .singleWhere((job) => job['name'] == nativeCachesJob);
  final directory = Directory.systemTemp.createTempSync('native_caches_');
  try {
    final gh = File('${directory.path}/bin/gh')
      ..createSync(recursive: true)
      ..writeAsStringSync(_gh);
    Process.runSync('chmod', ['+x', gh.path]);
    final entries = File('${directory.path}/entries.tsv')
      ..writeAsStringSync(
        [
          for (final (id, key, ref, saved) in nativeCacheEntries)
            '$id\t$key\t$ref\t$saved\n',
        ].join(),
      );
    final log = File('${directory.path}/gh.log')..createSync();
    final result = Process.runSync(
      'bash',
      ['-e', '-o', 'pipefail', '-c', _deletionStepOf(job)['run'] as String],
      environment: {
        'PATH': '${gh.parent.path}:${Platform.environment['PATH']}',
        'GH_TOKEN': 'token',
        'GITHUB_REPOSITORY': 'saymyframe/smf_flutter_cli',
        'GITHUB_REF': 'refs/heads/main',
        'GH_ENTRIES': entries.path,
        'GH_LOG': log.path,
        'GH_FAIL_LIST': failList ?? '',
        'GH_FAIL_DELETE': '${failDelete ?? ''}',
      },
    );
    return (
      result: result,
      calls: [
        for (final line in log.readAsLinesSync())
          line.split('\t')..removeLast(),
      ],
    );
  } finally {
    directory.deleteSync(recursive: true);
  }
}

/// The ids of the entries that [calls] of gh delete.
List<int> deletedIn(List<List<String>> calls) => [
      for (final call in calls)
        if (call.contains('DELETE')) int.parse(call.last.split('/').last),
    ];

/// The problems of what the step of the job [nativeCachesJob] of
/// [workflow], the text of build.yml, does on main (see [runNativeCaches]):
/// it lists the entries of a prefix of the keys of the jobs of apps.yml
/// that save them without all pages, the filter of the ref of main, or the
/// order of the newest first, deletes other entries than those that a newer
/// entry of their family replaced, or fails.
List<String> nativeCachesRunProblemsOf(String workflow) {
  final (:result, :calls) = runNativeCaches(workflow);
  final problems = <String>[];
  for (final prefix in ['Linux-gradle-', 'macOS-swiftpm-']) {
    final list = calls.where((call) => call.contains('key=$prefix'));
    final missing = [
      for (final argument in [
        'GET',
        '--paginate',
        'repos/saymyframe/smf_flutter_cli/actions/caches',
        'ref=refs/heads/main',
        'sort=created_at',
        'direction=desc',
      ])
        if (!list.any((call) => call.contains(argument))) argument,
    ];
    if (list.isEmpty || missing.isNotEmpty) {
      problems.add(
        'The step of $nativeCachesJob lists the entries $prefix* without '
        '${missing.join(', ')}: it would not see every entry of main, or '
        'take an entry of another ref or an older one for the newest of its '
        'family.',
      );
    }
  }
  final deleted = deletedIn(calls).toSet();
  if (deleted.length != deletedNativeCacheEntries.length ||
      !deleted.containsAll(deletedNativeCacheEntries)) {
    problems.add(
      'The step of $nativeCachesJob deletes the entries ${deleted.toList()} '
      'rather than ${deletedNativeCacheEntries.toList()}, those of main but '
      'the newest of each family.',
    );
  }
  if (result.exitCode != 0) {
    problems.add(
      'The step of $nativeCachesJob fails: ${result.stdout}${result.stderr}',
    );
  }
  return problems;
}

/// The repository of the workflows, as `github.repository` names it.
const _repository = 'saymyframe/smf_flutter_cli';

/// The branch of the pull request 42 whose base changes in the runs of
/// [runOnBaseChange].
const _headRef = 'topic';

/// The types of the event pull_request that [workflow] runs on, those that
/// GitHub takes without `types` for one without them, or `null` when it
/// does not run on pull_request.
List<String>? _pullRequestTypesOf(YamlMap workflow) {
  const defaults = ['opened', 'synchronize', 'reopened'];
  return switch (workflow['on']) {
    'pull_request' => defaults,
    final YamlList events when events.contains('pull_request') => defaults,
    final YamlMap events when events.containsKey('pull_request') => switch (
          events['pull_request']) {
        {'types': final YamlList types} => [for (final type in types) '$type'],
        _ => defaults,
      },
    _ => null,
  };
}

/// Whether [node], a part of a workflow, reads the base branch of a pull
/// request: `github.base_ref`, `github.event.pull_request.base` or
/// `GITHUB_BASE_REF`, in a condition, a value or a script.
bool _readsBase(Object? node) => switch (node) {
      final String text => text.contains('github.base_ref') ||
          text.contains('github.event.pull_request.base') ||
          text.contains('GITHUB_BASE_REF'),
      final Map<Object?, Object?> map =>
        map.entries.any((entry) => _readsBase(entry.value)),
      final List<Object?> list => list.any(_readsBase),
      _ => false,
    };

/// The jobs of [workflow].
YamlMap _jobsIn(YamlMap workflow) => workflow['jobs'] as YamlMap? ?? YamlMap();

/// The name of the check run of the job [id], [job]: its `name`, or its id.
String _jobNameOf(Object? id, YamlMap job) => '${job['name'] ?? id}';

/// Whether the job [id] of [jobs], the jobs of a workflow, runs in [run]:
/// its condition holds and, unless the condition has `always()`,
/// `cancelled()` or `failure()`, each job that it needs runs too, as GitHub
/// skips a job whose needed job was skipped.
bool _jobRuns(
  YamlMap jobs,
  Object? id,
  _Run run, [
  Set<Object?> seen = const {},
]) {
  final job = jobs[id] as YamlMap;
  final condition = job['if'];
  if (!_holds(condition, run)) return false;
  if (RegExp(r'\b(always|cancelled|failure)\(\)')
      .hasMatch('${condition ?? ''}')) {
    return true;
  }
  final needs = switch (job['needs']) {
    final String need => [need],
    final YamlList needs => [...needs],
    _ => const <Object?>[],
  };
  return needs.every(
    (need) => !seen.contains(need) && _jobRuns(jobs, need, run, {...seen, id}),
  );
}

/// The problems of the runs of the workflows in [workflows], the texts of
/// the workflows of GitHub Actions by the names of their files, when the
/// base branch of a pull request changes. The jobs of a workflow that reads
/// the base, as Build does for the jobs with Flutter and for what CI
/// accepts, depend on it, and GitHub fires only the action edited of
/// pull_request when it changes, which an edit of a title or a description
/// fires too:
/// - such a workflow that runs on edited has a job that runs for another
///   action of a pull request, but not for an edit of its title;
/// - such a workflow that does not run on edited is not started again with
///   gh workflow run by a job of a workflow that runs on edited when the
///   base of a pull request of the repository changes to main, on the
///   branch of the pull request and in the concurrency group of its runs,
///   or such a job also starts it on an edit of a title, or for a pull
///   request from a fork, or fails;
/// - a job of a workflow that runs on edited, which an edit of a title
///   skips, has the name of a job of another workflow that reads the base.
/// The skipped check run of an edit would take the place of the result of
/// a job of the same name on the head commit, and a ruleset takes a skipped
/// check as passed.
List<String> baseChangeProblemsOf(Map<String, String> workflows) {
  final roots = {
    for (final MapEntry(:key, :value) in workflows.entries)
      key: loadYaml(value) as YamlMap,
  };
  final types = {
    for (final MapEntry(:key, :value) in roots.entries)
      if (_pullRequestTypesOf(value) case final types?) key: types,
  };
  final reading = [
    for (final file in types.keys)
      if (_readsBase(roots[file])) file,
  ];
  final editing = [
    for (final MapEntry(key: file, value: types) in types.entries)
      if (types.contains('edited')) file,
  ];
  final problems = <String>[];
  for (final file in reading) {
    final jobs = _jobsIn(roots[file]!);
    if (!editing.contains(file)) {
      problems.addAll(_restartProblemsOf(file, roots, editing));
      continue;
    }
    for (final id in jobs.keys) {
      for (final base in ['main', 'feature']) {
        if (_jobRuns(jobs, id, _pullRequestRun(base, 'edited'))) continue;
        final running = types[file]!.where(
          (action) =>
              action != 'edited' &&
              _jobRuns(jobs, id, _pullRequestRun(base, action)),
        );
        if (running.isNotEmpty) {
          problems.add(_skippedOnEdit(file, id, running.first, base));
          break;
        }
      }
    }
  }
  for (final file in editing) {
    final jobs = _jobsIn(roots[file]!);
    final names = {
      for (final other in reading)
        if (other != file)
          for (final MapEntry(key: id, value: job)
              in _jobsIn(roots[other]!).entries)
            _jobNameOf(id, job as YamlMap): other,
    };
    for (final MapEntry(key: id, value: job) in jobs.entries) {
      final name = _jobNameOf(id, job as YamlMap);
      if (names[name] case final other?
          when !['main', 'feature'].every(
            (base) => _jobRuns(jobs, id, _pullRequestRun(base, 'edited')),
          )) {
        problems.add(_namedLike(file, id, name, other));
      }
    }
  }
  return problems;
}

/// The problems of the runs again of [file], a workflow of [roots] that
/// reads the base of a pull request and does not run on edited, by the
/// jobs of the workflows [editing], which run on edited (see
/// [baseChangeProblemsOf]).
List<String> _restartProblemsOf(
  String file,
  Map<String, YamlMap> roots,
  List<String> editing,
) {
  final workflow = roots[file]!;
  final problems = <String>[];
  var started = false;
  bool starts(List<String> call) => switch (_dispatchOf(call)) {
        (workflow: final name?, ref: _, inputs: _) =>
          name == file || name == '${workflow['name']}',
        _ => false,
      };
  for (final other in editing) {
    final jobs = _jobsIn(roots[other]!);
    for (final MapEntry(key: id, value: job) in jobs.entries) {
      final changed = _pullRequestRun('main', 'edited', baseChanged: true);
      if (!_startsRuns(job as YamlMap) || !_jobRuns(jobs, id, changed)) {
        continue;
      }
      final run = runOnBaseChange(job);
      final calls = run.calls.where(starts).toList();
      if (calls.isEmpty) continue;
      started = true;
      final where = '$other, job $id';
      if (run.exitCode != 0) {
        problems.add(_failsOnBaseChange(where, run.output));
      }
      if (_jobRuns(jobs, id, _pullRequestRun('main', 'edited'))) {
        problems.add(_startsOnEveryEdit(where, file));
      }
      for (final call in calls) {
        final (:ref, :inputs, workflow: _) = _dispatchOf(call)!;
        problems.addAll([
          if (ref != _headRef) _startsAnotherRef(where, file, ref),
          ..._dispatchProblemsOf(where, file, workflow, inputs),
        ]);
      }
      final fork = runOnBaseChange(job, headRepository: 'someone/smf');
      if (fork.exitCode == 0 || fork.calls.any(starts)) {
        problems.add(_startsForFork(where));
      }
    }
  }
  return [if (!started) _notRestarted(file), ...problems];
}

/// Whether a step of [job] starts a run of a workflow with gh workflow run.
/// The check runs the steps of such a job only.
bool _startsRuns(YamlMap job) => [
      for (final step in job['steps'] as YamlList? ?? YamlList())
        '${(step as YamlMap)['run'] ?? ''}',
    ].any(RegExp(r'\bgh\s+workflow\s+run\b').hasMatch);

/// The problems of a run by hand of [file], [workflow], with [inputs] that
/// [where] starts: [file] does not run on workflow_dispatch, does not
/// declare an input, or the run is not in the concurrency group of the runs
/// of the pull request.
List<String> _dispatchProblemsOf(
  String where,
  String file,
  YamlMap workflow,
  Map<String, String> inputs,
) {
  final on = workflow['on'];
  if (on is! YamlMap || !on.containsKey('workflow_dispatch')) {
    return [_notDispatchable(file)];
  }
  final declared = switch (on['workflow_dispatch']) {
    {'inputs': final YamlMap inputs} => {...inputs.keys},
    _ => const <Object?>{},
  };
  final group = _groupOf(
    workflow,
    'workflow_dispatch',
    ref: 'refs/heads/$_headRef',
    inputs: inputs,
  );
  final ofPullRequest = _groupOf(workflow, 'pull_request');
  return [
    for (final input in inputs.keys)
      if (!declared.contains(input)) _undeclaredInput(where, file, input),
    if (group != ofPullRequest) _otherGroup(where, file, group, ofPullRequest),
  ];
}

/// The workflow, the ref and the inputs of a run by hand that [call], the
/// arguments of a call of gh, starts with gh workflow run, or `null` for
/// another call.
({String? workflow, String? ref, Map<String, String> inputs})? _dispatchOf(
  List<String> call,
) {
  if (call.length < 2 || call[0] != 'workflow' || call[1] != 'run') {
    return null;
  }
  String? workflow;
  String? ref;
  final inputs = <String, String>{};
  for (var at = 2; at < call.length; at++) {
    String value() => ++at < call.length ? call[at] : '';
    switch (call[at]) {
      case '--ref' || '-r':
        ref = value();
      case '--repo' || '-R':
        value();
      case '--field' || '-F' || '--raw-field' || '-f':
        final field = value();
        final equals = field.indexOf('=');
        if (equals > 0) {
          inputs[field.substring(0, equals)] = field.substring(equals + 1);
        }
      case final option when option.startsWith('-'):
        break;
      case final argument:
        workflow ??= argument;
    }
  }
  return (workflow: workflow, ref: ref, inputs: inputs);
}

/// A stand-in of gh that notes each call in `$GH_LOG`, the arguments apart
/// by tabs, and succeeds.
const _ghThatNotes = r'''
#!/usr/bin/env bash
{ printf '%s\t' "$@"; printf '\n'; } >> "$GH_LOG"
''';

/// What the steps of [job] do when they run for an edit of the pull request
/// 42 of [_repository], from its branch [_headRef] of [headRepository],
/// that changes its base from feature to main, with a stand-in of gh that
/// notes each call and succeeds: the exit code and the output of the last
/// step that ran, and the arguments of each call of gh. The values of the
/// environment take the contexts that such a job needs, and any other
/// throws. The steps run with bash as GitHub runs them, until one fails;
/// a step with `uses`, or whose condition does not hold, does not run.
({int exitCode, String output, List<List<String>> calls}) runOnBaseChange(
  YamlMap job, {
  String headRepository = _repository,
}) {
  String valueOf(String expression) => switch (expression.trim()) {
        'github.token' => 'token',
        'github.repository' => _repository,
        'github.event.pull_request.number' || 'github.event.number' => '42',
        'github.event.pull_request.head.repo.full_name' => headRepository,
        'github.head_ref' || 'github.event.pull_request.head.ref' => _headRef,
        'github.base_ref' || 'github.event.pull_request.base.ref' => 'main',
        final other => throw ArgumentError('The check cannot read $other.'),
      };
  Map<String, String> environmentOf(Object? env) => {
        for (final MapEntry(:key, :value)
            in (env as YamlMap? ?? YamlMap()).entries)
          '$key': '$value'.replaceAllMapped(
            RegExp(r'\$\{\{(.*?)\}\}'),
            (match) => valueOf(match[1]!),
          ),
      };
  final directory = Directory.systemTemp.createTempSync('base_change_');
  try {
    final gh = File('${directory.path}/bin/gh')
      ..createSync(recursive: true)
      ..writeAsStringSync(_ghThatNotes);
    Process.runSync('chmod', ['+x', gh.path]);
    final log = File('${directory.path}/gh.log')..createSync();
    final environment = {
      'PATH': '${gh.parent.path}:${Platform.environment['PATH']}',
      'GH_LOG': log.path,
      'GITHUB_REPOSITORY': _repository,
      'GITHUB_EVENT_NAME': 'pull_request',
      'GITHUB_REF': 'refs/pull/42/merge',
      'GITHUB_HEAD_REF': _headRef,
      'GITHUB_BASE_REF': 'main',
      ...environmentOf(job['env']),
    };
    var exitCode = 0;
    var output = '';
    final changed = _pullRequestRun('main', 'edited', baseChanged: true);
    for (final step
        in (job['steps'] as YamlList? ?? YamlList()).cast<YamlMap>()) {
      if (step['run'] is! String || !_holds(step['if'], changed)) continue;
      final result = Process.runSync(
        'bash',
        [
          '--noprofile',
          '--norc',
          '-e',
          '-o',
          'pipefail',
          '-c',
          step['run'] as String,
        ],
        environment: {...environment, ...environmentOf(step['env'])},
      );
      exitCode = result.exitCode;
      output = '${result.stdout}${result.stderr}';
      if (exitCode != 0) break;
    }
    return (
      exitCode: exitCode,
      output: output,
      calls: [
        for (final line in log.readAsLinesSync())
          line.split('\t')..removeLast(),
      ],
    );
  } finally {
    directory.deleteSync(recursive: true);
  }
}

/// The problem that the job [job] of [file], a workflow that runs on edited
/// and reads the base, runs for [action] of a pull request into [base] but
/// not for an edit of its title.
String _skippedOnEdit(String file, Object? job, String action, String base) =>
    '$file, job $job runs for the action $action of a pull request into '
    '$base, but an edit of the title or the description of the pull '
    'request, which starts $file too, skips it: GitHub fires edited for '
    'such an edit as for a change of the base, and has no filter for the '
    'base. The skipped check run of the edit takes the place of the result '
    'of the job on the head commit, and a ruleset takes a skipped check as '
    'passed: leave edited out of $file, and start it from a workflow of its '
    'own when the base changes.';

/// The problem that no workflow starts [file] again when the base of a
/// pull request changes to main.
String _notRestarted(String file) =>
    'No workflow starts $file again when the base of a pull request changes '
    'to main. Its jobs depend on the base, as the jobs with Flutter of Build '
    'run only for a pull request into main, and GitHub fires only edited '
    'when the base changes, as when it retargets a pull request to main '
    'once the branch that it went into is merged and deleted: the checks of '
    'the run into the old base, which skipped those jobs, stay on the head '
    'commit. Let a job of a workflow that runs on edited start it on the '
    'branch of the pull request with gh workflow run, only when '
    'github.event.changes.base.';

/// The problem that [where] fails when the base of a pull request changes
/// to main, with [output].
String _failsOnBaseChange(String where, String output) =>
    '$where fails when the base of a pull request of the repository changes '
    'to main: $output';

/// The problem that [where] starts [file] on an edit of a title too.
String _startsOnEveryEdit(String where, String file) =>
    '$where starts $file on each edit of the title or the description of a '
    'pull request too: keep it to a change of the base, with '
    'github.event.changes.base in its condition.';

/// The problem that [where] starts [file] on [ref] rather than on the
/// branch of the pull request.
String _startsAnotherRef(String where, String file, String? ref) =>
    '$where starts $file on ${ref ?? 'the default branch'} rather than on '
    'the branch of the pull request, $_headRef: the checks of a pull request '
    'are those of its head commit.';

/// The problem that [file] does not run on workflow_dispatch.
String _notDispatchable(String file) =>
    '$file does not run on workflow_dispatch, so gh workflow run cannot '
    'start it.';

/// The problem that [where] gives [file] [input], which it does not declare.
String _undeclaredInput(String where, String file, String input) =>
    '$where gives $file the input $input, which its workflow_dispatch does '
    'not declare, so GitHub refuses the run.';

/// The problem that [where] starts [file] in [group] rather than in
/// [ofPullRequest], the concurrency group of the runs of the pull request.
String _otherGroup(
  String where,
  String file,
  String? group,
  String? ofPullRequest,
) =>
    '$where starts $file in the concurrency group $group rather than '
    '$ofPullRequest, that of the runs of the pull request: the run into the '
    'old base, if it is still in progress, goes on, and its CI could come '
    'after that of the new run and take its place on the head commit; and a '
    'push or the closing of the pull request does not cancel the new run.';

/// The problem that [where] does not fail for a pull request from a fork.
String _startsForFork(String where) =>
    '$where does not fail for a pull request from a fork: the branch of a '
    'fork is not one of the repository, and the token of its run cannot '
    'start a workflow, so the checks of the run into the old base would '
    'stay without a word. Fail there with what to do, such as to close and '
    'reopen the pull request.';

/// The problem that the job [job] of [file], which an edit of a title
/// skips, has the name [name] of a job of [other].
String _namedLike(String file, Object? job, String name, String other) =>
    '$file, job $job has the name $name of a job of $other, and an edit of '
    'the title or the description of a pull request, which starts $file, '
    'skips it. Its skipped check run takes the place of the result of the '
    'job of $other on the head commit, and a ruleset takes a skipped check '
    'as passed: give it a name of its own.';

void main() {
  test('finds the jobs that the job CI does not need', () {
    expect(
      problemsOf(r'''
jobs:
  a:
    name: A
  b:
    name: B
  c:
    name: C
  ci:
    name: CI
    needs: [a, c]
    if: ${{ !cancelled() }}
'''),
      ['CI does not need the job b, so it would not fail when b does.'],
    );
    expect(
      problemsOf(r'''
jobs:
  a:
    runs-on: ubuntu-latest
  all:
    name: CI
    needs: a
    if: ${{ !cancelled() }}
'''),
      isEmpty,
    );
    expect(
      problemsOf(r'''
jobs:
  a:
    name: A
  all:
    name: CI
    if: ${{ !cancelled() }}
'''),
      ['CI does not need the job a, so it would not fail when a does.'],
    );
  });

  test('finds a job CI that a failed job would skip', () {
    expect(
      problemsOf('''
jobs:
  a:
    name: A
  ci:
    name: CI
    needs: a
'''),
      [_skipped],
    );
  });

  test('finds a workflow without a job named CI', () {
    expect(problemsOf('jobs:\n  a:\n    name: A\n'), [
      'The workflow has 0 jobs named CI rather than one.',
    ]);
  });

  test('the job CI of build.yml needs every other job of the workflow', () {
    final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
    expect(top.exitCode, 0, reason: '${top.stderr}');
    final root = '${top.stdout}'.trim();
    final workflow = File('$root/.github/workflows/build.yml');

    expect(problemsOf(workflow.readAsStringSync()), isEmpty);
  });

  group('the step of actionlint', () {
    const workflow = r'''
jobs:
  checks:
    steps:
      - name: Install actionlint
        env:
          ACTIONLINT_VERSION: "1.2.3"
          ACTIONLINT_SHA256: aba9ced2dee8d27fecca3dc7feb1a7f9a52caefa1eb46f3271ea66b6e0e6953f
        run: |
          echo "$ACTIONLINT_SHA256  archive" | sha256sum -c -
          echo "SMF_ACTIONLINT=actionlint" >> "$GITHUB_ENV"
      - name: Test
        run: melos run test:coverage
''';

    test('passes with a pinned version and a checked SHA-256', () {
      expect(actionlintProblemsOf(workflow), isEmpty);
    });

    test('finds that the tests have no actionlint', () {
      const none = [
        'No step of the job checks sets SMF_ACTIONLINT before its tests.',
      ];
      expect(
        actionlintProblemsOf(workflow.replaceFirst('SMF_ACTIONLINT=', 'A=')),
        none,
      );
      // A step after the tests.
      expect(
        actionlintProblemsOf(
          workflow.replaceFirst('melos run test:coverage', 'true').replaceFirst(
                'jobs:\n  checks:\n    steps:\n',
                'jobs:\n  checks:\n    steps:\n'
                    '      - run: melos run test:coverage\n',
              ),
        ),
        none,
      );
    });

    test('finds a condition on the step, which could skip the tests', () {
      expect(
        actionlintProblemsOf(
          workflow.replaceFirst(
            '      - name: Install actionlint\n',
            '      - name: Install actionlint\n        if: false\n',
          ),
        ),
        ['The step of actionlint has a condition.'],
      );
    });

    test('finds a version or a SHA-256 that is not pinned', () {
      expect(
        actionlintProblemsOf(workflow.replaceFirst('"1.2.3"', 'latest')),
        ['The step of actionlint pins no version in ACTIONLINT_VERSION.'],
      );
      for (final unchecked in [
        workflow.replaceFirst('aba9ced2', 'abc'),
        workflow.replaceFirst(r'"$ACTIONLINT_SHA256  archive"', '"a  archive"'),
        workflow.replaceFirst('sha256sum -c -', 'cat'),
      ]) {
        expect(
          actionlintProblemsOf(unchecked),
          ['The step of actionlint checks no SHA-256 of what it downloads.'],
        );
      }
    });

    test('of build.yml gives the tests of the job of the checks actionlint',
        () {
      final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
      expect(top.exitCode, 0, reason: '${top.stderr}');
      final root = '${top.stdout}'.trim();
      final workflow = File('$root/.github/workflows/build.yml');

      expect(actionlintProblemsOf(workflow.readAsStringSync()), isEmpty);
    });
  });

  group(
    'the job CI of build.yml',
    () {
      /// Runs the step of the job CI that sums up the [results] of the jobs it
      /// needs, each by the id of its job, as GitHub runs it, in a run that
      /// runs every job or not ([everyJob]).
      ProcessResult sumUp(Map<String, String> results, {bool everyJob = true}) {
        final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
        expect(top.exitCode, 0, reason: '${top.stderr}');
        final workflow = File(
          '${'${top.stdout}'.trim()}/.github/workflows/build.yml',
        );
        final jobs = (loadYaml(workflow.readAsStringSync()) as YamlMap)['jobs']
            as YamlMap;
        final ci = jobs.values
            .cast<YamlMap>()
            .singleWhere((job) => job['name'] == 'CI');
        final step = (ci['steps'] as YamlList).cast<YamlMap>().singleWhere(
              (step) =>
                  (step['env'] as YamlMap?)?.containsKey('NEEDS') ?? false,
            );
        return Process.runSync(
          'bash',
          ['-e', '-c', step['run'] as String],
          environment: {
            'NEEDS': jsonEncode({
              for (final MapEntry(:key, :value) in results.entries)
                key: {'result': value, 'outputs': <String, String>{}},
            }),
            'EVERY_JOB': '$everyJob',
          },
        );
      }

      test('passes when every job it needs succeeded', () {
        final result = sumUp({'checks': 'success', 'apps': 'success'});

        expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
        expect('${result.stdout}', 'checks: success\napps: success\n');
      });

      test('fails on a job that failed or was cancelled', () {
        for (final bad in ['failure', 'cancelled']) {
          final result = sumUp({'checks': 'success', 'apps': bad});

          expect(result.exitCode, 1, reason: bad);
          expect(
            '${result.stdout}',
            endsWith('::error::These jobs did not succeed: apps ($bad).\n'),
          );
        }
      });

      test(
          'fails on a job with a result that it does not know, as when no '
          'runner took a job of a called workflow', () {
        final result = sumUp({
          'checks': 'success',
          'apps': 'abandoned',
          'windows-install': 'success',
        });

        expect(result.exitCode, 1, reason: '${result.stdout}${result.stderr}');
        expect(
          '${result.stdout}',
          endsWith('::error::These jobs did not succeed: apps (abandoned).\n'),
        );
      });

      test('fails on a skipped job only in a run that runs every job', () {
        final results = {'checks': 'success', 'apps': 'skipped'};

        expect(sumUp(results, everyJob: false).exitCode, 0);
        final result = sumUp(results);
        expect(result.exitCode, 1);
        expect(
          '${result.stdout}',
          contains('::error::These jobs were skipped, though '),
        );
      });
    },
    testOn: '!windows',
  );

  test(
      'finds that no workflow cancels the run of Build of a closed pull '
      'request', () {
    const build = r'''
name: Build
on:
  pull_request:
concurrency:
  group: build-${{ github.event.pull_request.number || github.ref }}
  cancel-in-progress: true
''';
    const cancel = r'''
name: Cancel
on:
  pull_request:
    types: [ closed ]
concurrency:
  group: build-${{ github.event.pull_request.number }}
  cancel-in-progress: true
''';
    expect(
      cancelProblemsOf({'build.yml': build, 'cancel.yml': cancel}),
      isEmpty,
    );
    // A group by the name of the workflow, which no other workflow has.
    expect(
      cancelProblemsOf({
        'build.yml': build.replaceFirst(
          r'build-${{ github.event.pull_request.number || github.ref }}',
          r'${{ github.workflow }}-${{ github.ref }}',
        ),
        'cancel.yml': cancel,
      }),
      [
        startsWith(
          'No workflow that runs when a pull request is closed joins the '
          'concurrency group of the runs of Build of the pull request, '
          'Build-refs/pull/42/merge, with cancel-in-progress',
        ),
      ],
    );
    // Without cancel-in-progress, or not on the closing of a pull request.
    expect(
      cancelProblemsOf({
        'build.yml': build,
        'cancel.yml': cancel.replaceFirst(
          'cancel-in-progress: true',
          'cancel-in-progress: false',
        ),
      }),
      hasLength(1),
    );
    expect(
      cancelProblemsOf({
        'build.yml': build,
        'cancel.yml': cancel.replaceFirst('[ closed ]', '[ opened ]'),
      }),
      hasLength(1),
    );
  });

  test(
      'a workflow of the repository cancels the run of Build of a pull '
      'request that is merged or closed', () {
    final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
    expect(top.exitCode, 0, reason: '${top.stderr}');
    final root = '${top.stdout}'.trim();
    final workflows = {
      for (final entity in Directory('$root/.github/workflows').listSync())
        if (entity is File && RegExp(r'\.ya?ml$').hasMatch(entity.path))
          entity.uri.pathSegments.last: entity.readAsStringSync(),
    };

    expect(cancelProblemsOf(workflows), isEmpty);
  });

  group('the scans of SonarCloud', () {
    /// A workflow like build.yml whose step scans with [condition], and
    /// whose job has [jobCondition] and [env], by default the variable
    /// HAS_SONAR_TOKEN, whether the run has the token of SonarCloud.
    String build({
      String? condition,
      String? jobCondition,
      String env = r"HAS_SONAR_TOKEN: ${{ secrets.SONAR_TOKEN != '' }}",
    }) =>
        '''
name: Build
on:
  push:
    branches:
      - main
  pull_request:
  workflow_dispatch:
jobs:
  checks:
    name: Checks
${jobCondition == null ? '' : '    if: $jobCondition\n'}    env:
      $env
    steps:
      - name: Test
        run: dart test
      - name: SonarQube Scan
${condition == null ? '' : '        if: $condition\n'}        uses: SonarSource/sonarqube-scan-action@v8
        env:
          SONAR_TOKEN: \${{ secrets.SONAR_TOKEN }}
''';

    /// [condition] in a run with the token of SonarCloud.
    String withToken(String condition) =>
        "\${{ env.HAS_SONAR_TOKEN == 'true' && ($condition) }}";

    const pullRequestsAndMain =
        "github.event_name == 'pull_request' || github.ref == 'refs/heads/main'";

    test('finds a scan in a run by hand on another branch than main', () {
      expect(
        sonarProblemsOf({'build.yml': build(condition: withToken('true'))}),
        [
          startsWith(
            'build.yml, job checks, step "SonarQube Scan" scans the code with '
            'SonarCloud in a run of workflow_dispatch on refs/heads/feature, '
            'which is neither the run of a pull request nor a run on main',
          ),
        ],
      );
      expect(
        sonarProblemsOf({
          'build.yml': build(condition: withToken(pullRequestsAndMain)),
        }),
        isEmpty,
      );
      // By the condition of the job, and without ${{ }}.
      expect(
        sonarProblemsOf({
          'build.yml': build(
            jobCondition: "github.event_name != 'workflow_dispatch'",
            condition: "env.HAS_SONAR_TOKEN == 'true'",
          ),
        }),
        isEmpty,
      );
      expect(
        sonarProblemsOf({
          'build.yml': build(
            condition: withToken(
              "!cancelled() && (github.event_name != 'workflow_dispatch' || "
              "github.ref == 'refs/heads/MAIN')",
            ),
          ),
        }),
        isEmpty,
      );
    });

    test('finds a scan in a push to another branch than main', () {
      expect(
        sonarProblemsOf({
          'build.yml': build(condition: withToken('true')).replaceFirst(
            '    branches:\n      - main\n',
            "    branches:\n      - main\n      - 'release/**'\n",
          ),
        }),
        [
          contains('in a run of push on refs/heads/feature'),
          contains('in a run of workflow_dispatch on refs/heads/feature'),
        ],
      );
    });

    test(
        'finds a scan in the run of a pull request without the secrets of the '
        'repository, as from a fork, which has no token', () {
      final withoutToken = startsWith(
        'build.yml, job checks, step "SonarQube Scan" scans the code with '
        'SonarCloud in the run of a pull request without the secrets of the '
        'repository, as from a fork, where it has no token',
      );
      // As build.yml had it: one problem for the pull requests into main
      // and into another branch.
      expect(
        sonarProblemsOf({
          'build.yml': build(condition: '\${{ $pullRequestsAndMain }}'),
        }),
        [withoutToken],
      );
      // A variable of env is a text, which holds when it is not empty,
      // 'false' too.
      expect(
        sonarProblemsOf({
          'build.yml': build(
            condition: '\${{ env.HAS_SONAR_TOKEN && ($pullRequestsAndMain) }}',
          ),
        }),
        [withoutToken],
      );
      // A variable of the job that overrides one of the workflow.
      expect(
        sonarProblemsOf({
          'build.yml': build(
            env: 'HAS_SONAR_TOKEN: true',
            condition: withToken(pullRequestsAndMain),
          ).replaceFirst(
            'jobs:\n',
            "env:\n  HAS_SONAR_TOKEN: \${{ secrets.SONAR_TOKEN != '' }}\n"
                'jobs:\n',
          ),
        }),
        [withoutToken],
      );
      // The variable in the env of the workflow, which the job takes.
      expect(
        sonarProblemsOf({
          'build.yml': build(
            env: 'PUB_ENVIRONMENT: ci',
            condition: withToken(pullRequestsAndMain),
          ).replaceFirst(
            'jobs:\n',
            "env:\n  HAS_SONAR_TOKEN: \${{ secrets.SONAR_TOKEN != '' }}\n"
                'jobs:\n',
          ),
        }),
        isEmpty,
      );
      // The token itself in the env of the job, as GitHub shows it.
      expect(
        sonarProblemsOf({
          'build.yml': build(
            env: r'SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}',
            condition: r"${{ env.SONAR_TOKEN != '' && "
                '($pullRequestsAndMain) }}',
          ),
        }),
        isEmpty,
      );
    });

    test('finds that nothing scans a push to main or a pull request', () {
      expect(
        sonarProblemsOf({
          'build.yml': build(
            condition: withToken("github.event_name == 'pull_request'"),
          ),
        }),
        [_mainUnscanned],
      );
      expect(
        sonarProblemsOf({
          'build.yml': build(condition: "github.ref == 'refs/heads/main'"),
        }),
        [_pullRequestsUnscanned],
      );
      expect(
        sonarProblemsOf({'build.yml': build(condition: 'false')}),
        [_mainUnscanned, _pullRequestsUnscanned],
      );
      // GitHub compares the text 'true' of a variable of env with the
      // boolean true as numbers, and 'true' is none, so the two are never
      // equal.
      expect(
        sonarProblemsOf({
          'build.yml': build(
            condition: r'${{ env.HAS_SONAR_TOKEN == true && '
                '($pullRequestsAndMain) }}',
          ),
        }),
        [_mainUnscanned, _pullRequestsUnscanned],
      );
    });

    test('fails on a condition that it cannot read', () {
      expect(
        () => sonarProblemsOf({
          'build.yml': build(condition: "steps.test.outcome == 'success'"),
        }),
        throwsA(
          isA<ArgumentError>().having(
            (error) => '${error.message}',
            'message',
            contains('cannot read steps.test.outcome'),
          ),
        ),
      );
      expect(
        () => sonarProblemsOf({
          'build.yml': build(condition: "(github.ref == 'refs/heads/main'"),
        }),
        throwsFormatException,
      );
      // GitHub keeps the secrets from a condition, the env of a step from
      // its own condition, and env from the condition of a job.
      for (final (condition, jobCondition, name) in [
        ("secrets.SONAR_TOKEN != ''", null, 'secrets.SONAR_TOKEN'),
        ("env.SONAR_TOKEN != ''", null, 'env.SONAR_TOKEN'),
        (null, "env.HAS_SONAR_TOKEN == 'true'", 'env.HAS_SONAR_TOKEN'),
      ]) {
        expect(
          () => sonarProblemsOf({
            'build.yml': build(
              condition: condition,
              jobCondition: jobCondition,
            ),
          }),
          throwsA(
            isA<ArgumentError>().having(
              (error) => '${error.message}',
              'message',
              contains('cannot read $name'),
            ),
          ),
        );
      }
      expect(
        () => sonarProblemsOf({
          'build.yml': build(
            env: r'HAS_SONAR_TOKEN: token-${{ secrets.SONAR_TOKEN }}',
            condition: "env.HAS_SONAR_TOKEN != ''",
          ),
        }),
        throwsA(
          isA<ArgumentError>().having(
            (error) => '${error.message}',
            'message',
            contains('cannot read the value'),
          ),
        ),
      );
    });

    test(
        'the workflows of the repository scan only the runs of pull requests '
        'and of main, and only with the token', () {
      final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
      expect(top.exitCode, 0, reason: '${top.stderr}');
      final root = '${top.stdout}'.trim();
      final workflows = {
        for (final entity in Directory('$root/.github/workflows').listSync())
          if (entity is File && RegExp(r'\.ya?ml$').hasMatch(entity.path))
            entity.uri.pathSegments.last: entity.readAsStringSync(),
      };

      expect(sonarProblemsOf(workflows), isEmpty);
    });
  });

  group('the job Native caches of build.yml', () {
    /// The text of build.yml, with the line breaks of the texts that the
    /// tests replace in it: git checks it out with CRLF on Windows.
    String build() {
      final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
      expect(top.exitCode, 0, reason: '${top.stderr}');
      return File('${'${top.stdout}'.trim()}/.github/workflows/build.yml')
          .readAsStringSync()
          .replaceAll('\r\n', '\n');
    }

    /// [text] with [from] replaced by [to], which it must have.
    String replaced(String text, String from, String to) {
      expect(text, contains(from));
      return text.replaceFirst(from, to);
    }

    test(
        'needs the job of the jobs with Flutter, runs when one of them '
        'failed, and deletes the entries only on main', () {
      final workflow = build();
      expect(nativeCachesProblemsOf(workflow), isEmpty);

      expect(
        nativeCachesProblemsOf(
          replaced(
            workflow,
            '    name: Native caches\n    needs: apps\n',
            '    name: Native caches\n',
          ),
        ),
        [_beforeTheWriters('apps')],
      );
      expect(
        nativeCachesProblemsOf(
          replaced(
            workflow,
            '    needs: apps\n    if: \${{ !cancelled() }}\n',
            '    needs: apps\n',
          ),
        ),
        [_notAfterFailure],
      );
      expect(
        nativeCachesProblemsOf(
          replaced(
            workflow,
            "        if: github.ref == 'refs/heads/main'\n"
                '        env:\n          GH_TOKEN:',
            '        env:\n          GH_TOKEN:',
          ),
        ),
        [_deletesOutsideMain],
      );
      expect(
        nativeCachesProblemsOf(
          replaced(workflow, 'name: Native caches', 'name: Caches'),
        ),
        [_notOneNativeCachesJob(0)],
      );
    });

    group(
      'runs its step on main with a stand-in of gh, which',
      () {
        test(
            'lists the entries of each prefix of main, all pages and the '
            'newest first, and deletes every entry but the newest of its '
            'family', () {
          final (:result, :calls) = runNativeCaches(build());

          expect(
            result.exitCode,
            0,
            reason: '${result.stdout}${result.stderr}',
          );
          expect(nativeCachesRunProblemsOf(build()), isEmpty);
          for (final prefix in ['Linux-gradle-', 'macOS-swiftpm-']) {
            expect(
              calls,
              contains(
                containsAll([
                  'api',
                  'GET',
                  '--paginate',
                  'repos/saymyframe/smf_flutter_cli/actions/caches',
                  'key=$prefix',
                  'ref=refs/heads/main',
                  'sort=created_at',
                  'direction=desc',
                ]),
              ),
            );
          }
          expect(deletedIn(calls), deletedNativeCacheEntries.toList());
          expect(
            '${result.stdout}',
            allOf(
              contains('Keeps Linux-gradle-3.44.2-aaa-2026W43, the newest '),
              contains('Keeps Linux-gradle-b989-2026-41, the newest '),
              contains('Deleted Linux-gradle-3.44.2-aaa-2026W42, which a '),
              isNot(contains('::warning::')),
            ),
          );
        });

        test('only warns when a list fails, and goes on with the next one', () {
          final (:result, :calls) =
              runNativeCaches(build(), failList: 'Linux-gradle-');

          expect(
            result.exitCode,
            0,
            reason: '${result.stdout}${result.stderr}',
          );
          expect(
            '${result.stdout}',
            contains(
              '::warning::The caches Linux-gradle-* could not be listed;',
            ),
          );
          expect(deletedIn(calls), [202]);
        });

        test('only warns when a deletion fails, and goes on with the next one',
            () {
          final (:result, :calls) = runNativeCaches(build(), failDelete: 103);

          expect(
            result.exitCode,
            0,
            reason: '${result.stdout}${result.stderr}',
          );
          expect(
            '${result.stdout}',
            contains(
              '::warning::The cache Linux-gradle-3.44.2-aaa-2026W42, which a '
              'newer entry of its family replaced, could not be deleted;',
            ),
          );
          expect(deletedIn(calls), [103, 105, 202]);
        });

        test(
            'finds a step that lists the oldest entries first, or the entries '
            'of every ref, or only the first page of them', () {
          final workflow = build();
          for (final (from, to, missing) in [
            ('-f direction=desc', '-f direction=asc', 'direction=desc'),
            (r' -f ref="$GITHUB_REF"', '', 'ref=refs/heads/main'),
            (' --paginate', '', '--paginate'),
          ]) {
            final problems = nativeCachesRunProblemsOf(
              replaced(workflow, from, to),
            );
            expect(
              problems,
              containsAll([
                startsWith(
                  'The step of Native caches lists the entries Linux-gradle-* '
                  'without $missing:',
                ),
                startsWith('The step of Native caches deletes the entries '),
              ]),
              reason: to,
            );
          }
        });
      },
      testOn: '!windows',
    );
  });

  group(
    'the runs of Build again when the base of a pull request changes',
    () {
      /// A Build whose jobs with Flutter run only for a pull request into
      /// main, as build.yml.
      const build = r'''
name: Build
on:
  pull_request:
    types: [ opened, synchronize, reopened ]
  workflow_dispatch:
    inputs:
      pull_request:
        required: false
        type: string
concurrency:
  group: build-${{ github.event.pull_request.number || inputs.pull_request || github.ref }}
  cancel-in-progress: true
jobs:
  checks:
    name: Checks
  apps:
    name: Apps
    if: ${{ github.event_name != 'pull_request' || github.base_ref == 'main' }}
  ci:
    name: CI
    needs: [checks, apps]
    if: ${{ !cancelled() }}
''';

      /// A workflow that starts [build] on the branch of a pull request
      /// whose base changed to main.
      const retarget = r'''
name: Retarget
on:
  pull_request:
    types: [ edited ]
jobs:
  build:
    name: Run Build for the new base
    if: ${{ github.event.changes.base && github.base_ref == 'main' }}
    permissions:
      actions: write
    steps:
      - name: Start Build on the branch of the pull request
        env:
          GH_TOKEN: ${{ github.token }}
          PULL_REQUEST: ${{ github.event.pull_request.number }}
          HEAD_REPOSITORY: ${{ github.event.pull_request.head.repo.full_name }}
        run: |
          if [ "$HEAD_REPOSITORY" != "$GITHUB_REPOSITORY" ]; then
            echo "::error::Close and reopen the pull request."
            exit 1
          fi
          gh workflow run build.yml --repo "$GITHUB_REPOSITORY" --ref "$GITHUB_HEAD_REF" -f pull_request="$PULL_REQUEST"
''';

      /// A check of the title that runs on each edit, as pr-title.yml.
      const title = r'''
name: PR title
on:
  pull_request:
    types: [ opened, edited, reopened, synchronize ]
jobs:
  title:
    name: PR title
    steps:
      - run: echo "$TITLE"
''';

      /// [text] with [from] replaced by [to], which it must have.
      String replaced(String text, String from, String to) {
        expect(text, contains(from));
        return text.replaceFirst(from, to);
      }

      const where = 'retarget.yml, job build';

      test(
          'passes when a workflow starts Build on the branch of a pull '
          'request whose base changed to main, in the group of its runs', () {
        expect(
          baseChangeProblemsOf({
            'build.yml': build,
            'retarget.yml': retarget,
            'pr-title.yml': title,
          }),
          isEmpty,
        );
        final run = runOnBaseChange(
          ((loadYaml(retarget) as YamlMap)['jobs'] as YamlMap)['build']
              as YamlMap,
        );
        expect(run.exitCode, 0, reason: run.output);
        expect(run.calls, [
          [
            'workflow',
            'run',
            'build.yml',
            '--repo',
            _repository,
            '--ref',
            _headRef,
            '-f',
            'pull_request=42',
          ],
        ]);
      });

      test('finds that nothing starts Build again when the base changes', () {
        expect(
          baseChangeProblemsOf({'build.yml': build, 'pr-title.yml': title}),
          [_notRestarted('build.yml')],
        );
        // A condition that the check cannot read, such as on another change
        // than the base, fails it rather than let it guess.
        expect(
          () => baseChangeProblemsOf({
            'build.yml': build,
            'retarget.yml': replaced(
              retarget,
              'github.event.changes.base &&',
              'github.event.changes.title &&',
            ),
          }),
          throwsArgumentError,
        );
      });

      test(
          'finds a Build that runs on edited, whose jobs an edit of the title '
          'skips', () {
        const edit =
            "(github.event.action != 'edited' || github.event.changes.base)";
        final edited = replaced(
          replaced(
            replaced(
              build,
              '[ opened, synchronize, reopened ]',
              '[ opened, synchronize, reopened, edited ]',
            ),
            r"if: ${{ github.event_name != 'pull_request' || "
                "github.base_ref == 'main' }}",
            "if: \${{ $edit && (github.event_name != 'pull_request' || "
                "github.base_ref == 'main') }}",
          ),
          r'if: ${{ !cancelled() }}',
          'if: \${{ !cancelled() && $edit }}',
        ).replaceFirst(
          '    name: Checks\n',
          '    name: Checks\n    if: \${{ $edit }}\n',
        );

        expect(baseChangeProblemsOf({'build.yml': edited}), [
          _skippedOnEdit('build.yml', 'checks', 'opened', 'main'),
          _skippedOnEdit('build.yml', 'apps', 'opened', 'main'),
          _skippedOnEdit('build.yml', 'ci', 'opened', 'main'),
        ]);
        // A job without a condition of its own, which a skipped job that it
        // needs skips.
        expect(
          baseChangeProblemsOf({
            'build.yml': edited.replaceFirst(
              'if: \${{ !cancelled() && $edit }}',
              r'if: ${{ success() }}',
            ),
          }),
          contains(_skippedOnEdit('build.yml', 'ci', 'opened', 'main')),
        );
        // Every job on every edit, which costs runs but skips nothing.
        expect(
          baseChangeProblemsOf({
            'build.yml': replaced(
              build,
              '[ opened, synchronize, reopened ]',
              '[ opened, synchronize, reopened, edited ]',
            ),
          }),
          isEmpty,
        );
      });

      test(
          'finds a job that starts Build on an edit of the title, on another '
          'ref, outside the group of the pull request, or for a fork', () {
        expect(
          baseChangeProblemsOf({
            'build.yml': build,
            'retarget.yml': replaced(
              retarget,
              'github.event.changes.base && ',
              '',
            ),
          }),
          [_startsOnEveryEdit(where, 'build.yml')],
        );
        expect(
          baseChangeProblemsOf({
            'build.yml': build,
            'retarget.yml': replaced(
              retarget,
              r'--ref "$GITHUB_HEAD_REF"',
              r'--ref "$GITHUB_BASE_REF"',
            ),
          }),
          [_startsAnotherRef(where, 'build.yml', 'main')],
        );
        expect(
          baseChangeProblemsOf({
            'build.yml': build,
            'retarget.yml': replaced(
              retarget,
              r' -f pull_request="$PULL_REQUEST"',
              '',
            ),
          }),
          [
            _otherGroup(
              where,
              'build.yml',
              'build-refs/heads/topic',
              'build-42',
            ),
          ],
        );
        expect(
          baseChangeProblemsOf({
            'build.yml': replaced(
              build,
              '    inputs:\n      pull_request:\n        required: false\n'
                  '        type: string\n',
              '',
            ),
            'retarget.yml': retarget,
          }),
          [_undeclaredInput(where, 'build.yml', 'pull_request')],
        );
        expect(
          baseChangeProblemsOf({
            'build.yml': replaced(
              build,
              '  workflow_dispatch:\n    inputs:\n      pull_request:\n'
                  '        required: false\n        type: string\n',
              '  push:\n',
            ),
            'retarget.yml': retarget,
          }),
          [_notDispatchable('build.yml')],
        );
        expect(
          baseChangeProblemsOf({
            'build.yml': build,
            'retarget.yml': replaced(
              retarget,
              '            exit 1\n',
              '',
            ),
          }),
          [_startsForFork(where)],
        );
      });

      test(
          'finds a job that an edit of the title skips with the name of a job '
          'of Build', () {
        expect(
          baseChangeProblemsOf({
            'build.yml': build,
            'retarget.yml': replaced(
              retarget,
              'name: Run Build for the new base',
              'name: CI',
            ),
          }),
          [_namedLike('retarget.yml', 'build', 'CI', 'build.yml')],
        );
      });

      test(
          'the workflows of the repository start Build again when the base of '
          'a pull request changes to main', () {
        final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
        expect(top.exitCode, 0, reason: '${top.stderr}');
        final root = '${top.stdout}'.trim();
        final workflows = {
          for (final entity in Directory('$root/.github/workflows').listSync())
            if (entity is File && RegExp(r'\.ya?ml$').hasMatch(entity.path))
              entity.uri.pathSegments.last: entity.readAsStringSync(),
        };

        expect(baseChangeProblemsOf(workflows), isEmpty);
      });
    },
    testOn: '!windows',
  );
}
