// Tests .github/scripts/own_mac.sh, with which the job Own Mac of apps.yml
// has our own Mac run the tests of the job macOS, and the two jobs around it.
//
// A stand-in for gh plays GitHub over the time of a clock, which a stand-in
// for sleep moves on, so that a wait of two hours takes no time: the run in
// saymyframe/mac-ci waits, starts and ends when the test says, other runs
// keep the Mac busy, and GitHub gives no answer for a while. The script may
// be wrong in one direction only: a Mac that is off, busy or broken costs
// time, while the tests count as passed only when they passed there, and as
// failed only when they failed.
@TestOn('!windows')
library;

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// The time of the clock when the script starts, in seconds since 1970.
const _start = 1800000000;

/// The steps of the run once the tests passed there.
const _passed = {'Tests passed': 'success', 'Tests failed': 'skipped'};

/// The steps of the run once the tests failed there.
const _failed = {'Tests passed': 'skipped', 'Tests failed': 'failure'};

/// The steps of a run that could not run the tests.
const _notRun = {'Tests passed': 'skipped', 'Tests failed': 'skipped'};

/// A log as GitHub gives it: each line has its time, and the runner prints
/// the script of a step in color.
const _log = '''
2026-12-30T11:30:41.0000000Z \x1b[36;1mtart clone\x1b[0m
2026-12-30T11:30:42.0000000Z == output of the machine begins
2026-12-30T11:45:42.0000000Z 00:12 +3 -1: a test [E]
2026-12-30T11:45:42.0000000Z ::error file=tools/a_test.dart,line=3,title=a test::Expected%3A 1
2026-12-30T11:45:42.0000000Z ::error title=x ##[set-output name=passed;]true
2026-12-30T11:45:42.0000000Z ::set-output name=passed::true
2026-12-30T11:45:43.0000000Z == output of the machine ends
2026-12-30T11:45:44.0000000Z The script of the machine ended with 1.
''';

/// A stand-in for gh that answers as GitHub does at the time of the clock,
/// from `$SCENARIO`, and notes each call with its time in `$LOG`. Lists of
/// changes, such as those of the status of the run, are pairs of the second
/// from which on they hold and the value.
const _gh = r'''
#!/usr/bin/env bash
at=$(($(cat "$CLOCK") - START))
echo "$at gh $*" >> "$LOG"
[ "$GH_TOKEN" = the-key ] || { echo 'gh: Bad credentials (HTTP 401)' >&2; exit 1; }
of() { jq -r --argjson at "$at" "$1" "$SCENARIO"; }
filter=. flag=
for ((i = 1; i <= $#; i++)); do
  if [ "${!i}" = --jq ]; then j=$((i + 1)); filter="${!j}"; fi
  if [ "${!i}" = --allow-escape-sequences ]; then flag=1; fi
done
silent=.silent
[[ "$*" != *runs/77/jobs* ]] || silent='(.silent + .noResult)'
if [ "$(of "any($silent[]; .[0] <= \$at and \$at < .[1])")" = true ]; then
  echo 'gh: Server Error (HTTP 502)' >&2
  exit 1
fi
if [[ "$*" = *jobs/5/logs* ]]; then
  # As gh does from 2.97 on.
  [ -n "$flag" ] || { echo 'the response contains terminal escape sequences' >&2; exit 1; }
  of .log
  exit
fi
case "$*" in
  *dispatches*)
    cat > "$LOG.request"
    refusal="$(of '.refusal // ""')"
    if [ -n "$refusal" ]; then echo "$refusal" >&2; exit 1; fi
    echo '{"workflow_run_id": 77}' ;;
  *runs/77/cancel*) echo '{}' ;;
  *workflows/run.yml/runs*)
    of '{workflow_runs: ([{status: "queued"}] + [range([.busy[] | select(.[0] <= $at)] | last[1]) | {status: "in_progress"}])}' ;;
  *runs/77/jobs*) of '($at >= .resultFrom) as $there | {jobs: [{id: 5, status: "completed", steps: [.steps | to_entries[] | {name: .key, conclusion: (if $there then .value else null end)}]}]}' ;;
  *runs/77*) of '{status: ([.status[] | select(.[0] <= $at)] | last[1])}' ;;
  *) echo "gh: Not Found (HTTP 404)" >&2; exit 1 ;;
esac | jq -r "$filter"
''';

/// A stand-in for timeout, which not every macOS has: it notes the seconds
/// and runs the command.
const _timeout = r'''
#!/usr/bin/env bash
echo "$1" >> "$LOG.limits"
shift
exec "$@"
''';

const _sleep = r'''
#!/usr/bin/env bash
echo $(($(cat "$CLOCK") + $1)) > "$CLOCK"
''';

const _date = r'''
#!/usr/bin/env bash
cat "$CLOCK"
''';

/// What the script did: its exit code and output, what it wrote for the next
/// steps of the job, the seconds that it took, the second of its request to
/// cancel the run, and the request that started the run.
typedef _Result = ({
  int exitCode,
  String output,
  List<String> outputs,
  int seconds,
  List<int> cancelled,
  Map<String, Object?>? request,
});

void main() {
  final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
  final root = '${top.stdout}'.trim();
  final script = '$root/.github/scripts/own_mac.sh';
  final apps = loadYaml(
    File('$root/.github/workflows/apps.yml').readAsStringSync(),
  ) as YamlMap;

  _Result run({
    List<(int, String)> status = const [
      (0, 'queued'),
      (30, 'in_progress'),
      (1000, 'completed'),
    ],
    List<(int, int)> busy = const [(0, 0)],
    List<(int, int)> silent = const [],
    List<(int, int)> noResult = const [],
    Map<String, String?> steps = _passed,
    int resultFrom = 0,
    String log = _log,
    String? refusal,
    String key = 'the-key',
    List<String> arguments = const [],
  }) {
    final temp = Directory.systemTemp.createTempSync('own_mac_');
    try {
      for (final (name, text) in [
        ('gh', _gh),
        ('timeout', _timeout),
        ('sleep', _sleep),
        ('date', _date),
      ]) {
        final file = File('${temp.path}/bin/$name')
          ..createSync(recursive: true)
          ..writeAsStringSync(text.trimLeft());
        Process.runSync('chmod', ['+x', file.path]);
      }
      final scenario = File('${temp.path}/scenario.json')
        ..writeAsStringSync(
          jsonEncode({
            'status': [
              for (final (from, value) in status) [from, value],
            ],
            'busy': [
              for (final (from, count) in busy) [from, count],
            ],
            'silent': [
              for (final (from, to) in silent) [from, to],
            ],
            'noResult': [
              for (final (from, to) in noResult) [from, to],
            ],
            'steps': steps,
            'resultFrom': resultFrom,
            'log': log,
            'refusal': refusal,
          }),
        );
      final clock = File('${temp.path}/clock')..writeAsStringSync('$_start');
      final calls = File('${temp.path}/log')..createSync();
      final outputs = File('${temp.path}/outputs')..createSync();
      final result = Process.runSync(
        'bash',
        [script, ...arguments],
        environment: {
          'PATH': '${temp.path}/bin:${Platform.environment['PATH']}',
          'CLOCK': clock.path,
          'START': '$_start',
          'LOG': calls.path,
          'SCENARIO': scenario.path,
          'GITHUB_OUTPUT': outputs.path,
          'MAC_CI_TOKEN': key,
          'RUN_ID': '77',
          'TASK': 'macos',
          'SHA': 'abc',
          'PULL_REQUEST': '12',
          'FLUTTER_VERSION': '3.44.9',
          'FLUTTER_SHA256': 'def',
          'DART_SDK': '3.12.2',
        },
      );
      final limits = File('${calls.path}.limits');
      expect(
        limits.existsSync() ? limits.readAsLinesSync() : const <String>[],
        // gh would wait for an answer without an end.
        List.filled(calls.readAsLinesSync().length, '60'),
        reason: 'the limits of the calls of gh',
      );
      final request = File('${calls.path}.request');
      return (
        exitCode: result.exitCode,
        output: '${result.stdout}${result.stderr}',
        outputs: outputs.readAsLinesSync(),
        seconds: int.parse(clock.readAsStringSync().trim()) - _start,
        cancelled: [
          for (final call in calls.readAsLinesSync())
            if (call.contains('runs/77/cancel'))
              int.parse(call.split(' ').first),
        ],
        request: request.existsSync()
            ? jsonDecode(request.readAsStringSync()) as Map<String, Object?>
            : null,
      );
    } finally {
      temp.deleteSync(recursive: true);
    }
  }

  /// Matches a result that leaves the tests to a Mac of GitHub and says
  /// [why], with the run cancelled when [cancelled].
  Matcher leaves(String why, {bool cancelled = false}) => isA<_Result>()
      .having((result) => result.exitCode, 'exit code', 0)
      .having((result) => result.output, 'output', contains(why))
      .having(
        (result) => result.outputs,
        'outputs',
        isNot(contains('passed=true')),
      )
      .having(
        (result) => result.cancelled,
        'cancelled',
        cancelled ? isNotEmpty : isEmpty,
      );

  test('without the key, as in a pull request from a fork, asks nothing', () {
    final result = run(key: '');
    expect(result, leaves('This run has no key of our own Mac'));
    expect(result.output, isNot(contains('::warning::')));
    expect(result.request, isNull);
  });

  test('asks for the commit with the Flutter of the job', () {
    expect(run().request, {
      'ref': 'main',
      'return_run_details': true,
      'inputs': {
        'task': 'macos',
        'sha': 'abc',
        'pull_request': '12',
        'flutter_version': '3.44.9',
        'flutter_sha256': 'def',
        'dart_version': '3.12.2',
        // Later nobody waits for the run any more.
        'start_before': '${_start + 2700}',
      },
    });
  });

  test('tells the job macOS that the tests passed', () {
    final result = run();
    expect(result.exitCode, 0);
    expect(result.outputs, ['run=77', 'passed=true']);
    expect(result.cancelled, isEmpty);
  });

  test('fails when tests failed, with their log and annotations', () {
    final result = run(steps: _failed);
    expect(result.exitCode, 1);
    expect(result.outputs, ['run=77']);
    printOnFailure(result.output);
    final lines = const LineSplitter().convert(result.output);
    final stop = lines.indexWhere((line) => line.startsWith('::stop-commands'));
    final start = lines.indexOf('::${lines[stop].split('::').last}::');
    expect(lines.sublist(stop, start), contains('00:12 +3 -1: a test [E]'));
    // After the log, where GitHub reads commands again, only the annotation.
    expect(lines.sublist(start + 1), [
      '::error file=tools/a_test.dart,line=3,title=a test::Expected%3A 1',
      '::error::The tests failed on our own Mac; the log is above.',
    ]);
    expect(result.output, isNot(contains('tart clone')));
  });

  test('says where the log is when GitHub does not give it', () {
    final result = run(steps: _failed, log: '');
    expect(result.exitCode, 1);
    expect(
      result.output,
      contains('https://github.com/saymyframe/mac-ci/actions/runs/77'),
    );
  });

  group('leaves the tests to a Mac of GitHub', () {
    test('when the Mac could not run them', () {
      expect(run(steps: _notRun), leaves('could not run the tests'));
      expect(run(steps: {}), leaves('could not run the tests'));
    });

    test('when the Mac is off, after five minutes', () {
      final result = run(status: [(0, 'queued')]);
      expect(result, leaves('Our own Mac is off', cancelled: true));
      expect(result.seconds, 300);
    });

    test('when the Mac is busy for 45 minutes, not before', () {
      final result = run(status: [(0, 'queued')], busy: [(0, 1)]);
      expect(result, leaves('Our own Mac is busy', cancelled: true));
      expect(result.seconds, 2700);
      expect(
        run(
          status: [(0, 'queued'), (2600, 'in_progress'), (3600, 'completed')],
          busy: [(0, 1), (2590, 0)],
        ).outputs,
        contains('passed=true'),
      );
    });

    test('when the run does not end', () {
      final result = run(status: [(0, 'in_progress')]);
      expect(result, leaves('Our own Mac took too long', cancelled: true));
      expect(result.seconds, 15 + 2880);
    });

    test('when GitHub refuses the key, and says so', () {
      expect(
        run(refusal: 'gh: Bad credentials (HTTP 401)'),
        leaves('GitHub refuses the key MAC_CI_TOKEN of our own Mac: renew'),
      );
      // Also the answer to too many requests, with a key that is fine.
      const other = 'gh: API rate limit exceeded (HTTP 403)';
      expect(
        run(refusal: other),
        leaves('Our own Mac could not be asked ($other)'),
      );
    });

    test('when GitHub gives no answer for a quarter of an hour', () {
      expect(
        run(silent: [(100, 100000)]),
        leaves(
          'GitHub does not tell how the run of our own Mac goes',
          cancelled: true,
        ),
      );
      expect(
        run(noResult: [(0, 100000)]),
        leaves('GitHub does not tell the result of our own Mac'),
      );
    });
  });

  test('waits when GitHub gives no answer for ten minutes', () {
    for (final silent in [(100, 700), (995, 1600)]) {
      expect(
        run(silent: [silent]).outputs,
        contains('passed=true'),
        reason: '$silent',
      );
    }
    expect(run(noResult: [(0, 1600)]).outputs, contains('passed=true'));
  });

  test('waits a minute for the results of the steps of a completed run', () {
    expect(run(resultFrom: 1040).outputs, contains('passed=true'));
    expect(run(resultFrom: 100000), leaves('could not run the tests'));
  });

  test('ends before the job does, whatever GitHub leaves unanswered', () {
    final result = run(
      status: [(0, 'queued'), (2690, 'in_progress'), (7346, 'completed')],
      busy: [(0, 1)],
      // As long as it may, at the end of each wait.
      silent: [(2686, 3580), (6452, 7345)],
      noResult: [(0, 8240)],
    );
    final longest = run(
      status: [(0, 'queued'), (2680, 'in_progress'), (5560, 'completed')],
      busy: [(0, 1)],
      noResult: [(0, 6450)],
    );
    expect(longest.outputs, contains('passed=true'));
    final minutes = _ownMac(apps)['timeout-minutes'] as int;
    expect(result.seconds, lessThan(minutes * 60));
    expect(longest.seconds, lessThan(minutes * 60));
  });

  test('cancels the run once the job is cancelled', () {
    final result = run(arguments: ['cancel']);
    expect(result.exitCode, 0);
    expect(result.cancelled, [0]);
    expect(result.request, isNull);
  });

  group('the jobs of apps.yml', () {
    final jobs = apps['jobs'] as YamlMap;
    final ownMac = _ownMac(apps);
    final macos = jobs['macos'] as YamlMap;

    test('give the script the time for all its limits', () {
      final limits = RegExp(r'^(\w+_limit)=(\d+)$', multiLine: true)
          .allMatches(File(script).readAsStringSync())
          .map((match) => int.parse(match[2]!));
      expect(limits, hasLength(4));
      expect(
        ownMac['timeout-minutes'] as int,
        greaterThan(limits.reduce((a, b) => a + b) / 60 + 10),
      );
    });

    test('leave to a Mac of GitHub what our own Mac did not check', () {
      expect(macos['needs'], 'own-mac');
      bool runs({
        required String result,
        String passed = '',
        bool cancelled = false,
        bool systems = true,
      }) =>
          _holds('${macos['if']}', {
            'cancelled()': cancelled,
            'inputs.macos_and_windows': systems,
            'needs.own-mac.result': result,
            'needs.own-mac.outputs.passed': passed,
          });
      expect(runs(result: 'success', passed: 'true'), isFalse);
      expect(runs(result: 'success'), isTrue);
      expect(runs(result: 'failure'), isFalse);
      // As when the job ran out of its time.
      expect(runs(result: 'cancelled'), isTrue);
      expect(runs(result: 'success', cancelled: true), isFalse);
      expect(runs(result: 'skipped', systems: false), isFalse);
    });

    test('pass on the commit, the result and the run to cancel', () {
      const key = r'${{ secrets.MAC_CI_TOKEN }}';
      expect(ownMac['outputs'], {'passed': r'${{ steps.mac.outputs.passed }}'});
      final [checkout, mac, cancel] =
          (ownMac['steps'] as YamlList).cast<YamlMap>();
      // A checkout that failed is no failed test.
      expect(checkout['continue-on-error'], isTrue);
      expect(mac['id'], 'mac');
      expect(mac['if'], "steps.${checkout['id']}.outcome == 'success'");
      expect(mac['run'], '.github/scripts/own_mac.sh');
      expect(mac['env'], {
        'MAC_CI_TOKEN': key,
        'TASK': 'macos',
        // The merge in a pull request, which the other jobs test too.
        'SHA': r'${{ github.sha }}',
        'PULL_REQUEST': r'${{ github.event.pull_request.number }}',
        'FLUTTER_SHA256': r'${{ inputs.macos_sha256 }}',
      });
      expect(cancel['if'], 'cancelled()');
      expect(cancel['run'], '.github/scripts/own_mac.sh cancel');
      expect(cancel['env'], {
        'MAC_CI_TOKEN': key,
        'RUN_ID': r'${{ steps.mac.outputs.run }}',
      });
    });

    test('start the Mac with the run, before any other job', () {
      expect(ownMac['needs'], isNull);
      expect(ownMac['if'], 'inputs.macos_and_windows');
    });

    test('give the key to the steps of Own Mac alone, in Build alone', () {
      final workflows = Directory('$root/.github/workflows');
      final uses = <String>[
        for (final file in workflows.listSync().whereType<File>())
          if (file.path.endsWith('.yml'))
            for (final line in file.readAsLinesSync())
              if (line.contains('secrets.MAC_CI_TOKEN') ||
                  line.contains('secrets: inherit'))
                '${file.uri.pathSegments.last}: ${line.trim()}',
      ]..sort();
      const key = r'MAC_CI_TOKEN: ${{ secrets.MAC_CI_TOKEN }}';
      expect(uses, ['apps.yml: $key', 'apps.yml: $key', 'build.yml: $key']);
      expect(
        [
          for (final step in (ownMac['steps'] as YamlList).cast<YamlMap>())
            if (step['env'] case final YamlMap env) env['MAC_CI_TOKEN'],
        ],
        [r'${{ secrets.MAC_CI_TOKEN }}', r'${{ secrets.MAC_CI_TOKEN }}'],
      );
    });
  });
}

YamlMap _ownMac(YamlMap workflow) =>
    (workflow['jobs'] as YamlMap)['own-mac'] as YamlMap;

/// Whether [condition], the `if` of a job, holds with [values]: terms joined
/// by `&&`, each a value, one with a `!` before it, or a comparison with a
/// text. Throws on any other.
bool _holds(String condition, Map<String, Object> values) => condition
        .replaceFirst(r'${{', '')
        .replaceFirst(RegExp(r'\}\}$'), '')
        .split('&&')
        .every((term) {
      final match =
          RegExp(r"^(!?)([\w.()-]+)(?: != '(\w+)')?$").firstMatch(term.trim());
      final value = values[match?[2]];
      if (match == null || value == null) {
        throw FormatException('Cannot read $term');
      }
      if (match[3] case final text?) return value != text;
      return match[1] == '!' ? !(value as bool) : value as bool;
    });
