// Tests .github/scripts/mac_task.sh, which does the work of the jobs macOS
// and ios of mac.yml in a virtual machine on our own Mac.
//
// When a task passed there, no Mac of GitHub does it, so the script has to
// check what the job checks. And its exit code is the verdict: 0 when all
// tests passed, 1 when some failed, and any other when they could not run,
// for which a Mac of GitHub runs them. Commands in place of curl, dart and
// the others note their calls and fail when the test says.
@TestOn('!windows')
library;

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'workflow_job.dart';

/// A command in place of each tool that the script calls: it notes the call
/// and fails when the call contains `$FAILS`. In place of unzip, it leaves
/// the Flutter that the archive has.
const _command = r'''
#!/usr/bin/env bash
call="$(basename "$0") $*"
echo "$call" >> "$LOG"
if [ -n "$FAILS" ] && [[ "$call" = *"$FAILS"* ]]; then exit 7; fi
case "$call" in
  curl*) touch "$RUNNER_TEMP/flutter.zip" ;;
  unzip*) mkdir -p "$RUNNER_TEMP/flutter/bin" ;;
  "flutter --version --machine") echo '{"frameworkVersion": "3.44.9", "dartSdkVersion": "3.12.2"}' ;;
  shasum*) cat > "$LOG.sum" ;;
esac
''';

/// Where an image has the archive of Flutter, in the home directory.
const _archive = 'flutter/flutter_macos_arm64_3.44.9-stable.zip';

/// What mac_task.sh does with a step of the job ios: it runs the commands of
/// the step from mac.yml, or it does not, for the reason `leaves`. For a step
/// that it runs, `condition` is the `if` of the step, which the script has in
/// its own way, and `env` what the script gives the step.
typedef _Known = ({
  String step,
  String? leaves,
  String? condition,
  Map<String, String> env,
});

_Known _runs(
  String step, {
  String? condition,
  Map<String, String> env = const {},
}) =>
    (step: step, leaves: null, condition: condition, env: env);

_Known _leaves(String step, String why) =>
    (step: step, leaves: why, condition: null, env: const {});

const _build = 'Build the app with every module for the iOS simulator';
const _generateStart = 'Generate the app without external services to start';
const _boot = 'Boot an iOS simulator';
const _start = 'Start the app without external services on the iOS simulator, '
    'and grant it premium access in RevenueCat';
const _generateDefault = 'Generate the app without external services as smf '
    'create makes it by default';
const _startDefault = 'Start the app without external services as smf create '
    'makes it by default on the iOS simulator';

/// The steps of the job ios, in their order.
final List<_Known> _iosSteps = [
  _leaves('actions/checkout@v7', 'The machine takes the commit itself.'),
  _leaves('Setup Flutter', 'The script takes the archive of the image.'),
  _leaves(
    'Check the versions of the tools',
    'The script checks them, and installs the gem that an image may lack.',
  ),
  _runs('Check that Xcode is a final version'),
  _leaves(
    'Find the week of the cache of Swift packages',
    'The Swift packages are in the image.',
  ),
  _leaves('Get the packages of the workspace', 'The script gets them.'),
  _runs(
    'Generate the app with every module',
    condition: "matrix.app != ''",
    env: {'APP': r'${{ matrix.app }}'},
  ),
  _leaves(
    'Find what the app builds with for iOS',
    'The Swift packages are in the image.',
  ),
  _leaves(
    'Look up the cache of Swift packages that the job writes',
    'The Swift packages are in the image.',
  ),
  _leaves(
    'Restore the cache of Swift packages',
    'The Swift packages are in the image.',
  ),
  _runs(_build, condition: "matrix.app != ''"),
  _leaves(
    'Save the cache of Swift packages',
    'The Swift packages are in the image.',
  ),
  _runs(
    _generateStart,
    condition: r"${{ !cancelled() && steps.packages.outcome == 'success' && "
        "matrix.start != '' }}",
    env: {
      'APP': r'${{ matrix.start }}',
      'CI_APP_ENV': r'${{ secrets.CI_APP_ENV }}',
    },
  ),
  _runs(
    _boot,
    condition: r"${{ !cancelled() && steps.start_app.outcome == 'success' }}",
  ),
  _runs(
    _start,
    condition: r"${{ !cancelled() && steps.simulator.outcome == 'success' }}",
    env: {
      'REVENUECAT_SECRET_KEY': r'${{ secrets.REVENUECAT_SECRET_KEY }}',
      'SMF_REVENUECAT_SECRET_KEY': r'${{ runner.temp }}/revenuecat-secret-key',
    },
  ),
  _leaves(
    'Delete the secret key of RevenueCat',
    'The step with the key deletes it, and the machine goes after the task.',
  ),
  _runs(
    _generateDefault,
    condition: r'${{ !cancelled() && inputs.default_output && '
        "steps.packages.outcome == 'success' && matrix.start != '' }}",
    env: {'APP': r'${{ matrix.start }}'},
  ),
  _runs(
    _startDefault,
    condition: r"${{ !cancelled() && steps.default_app.outcome == 'success' }}",
  ),
  _leaves('Annotate the failed tests', 'The script does it for each task.'),
];

/// A command in place of each tool of the task ios. It notes its call with the
/// variables of its environment that hold a key, and with APP, and fails
/// when the call, with its directory after it, contains `$FAILS`. When it
/// contains `$HANGS`, it takes longer than the time that the command in place
/// of perl gives the step then. In place of the tools that leave something for
/// the next step, it leaves that.
const _iosCommand = r'''
#!/usr/bin/env bash
call="$(basename "$0") $*"
note() { printf '%s\n' "$1" >> "$LOG"; }
line="$call"
for name in APP CI_APP_ENV REVENUECAT_SECRET_KEY GITHUB_ACTIONS; do
  [ -z "${!name:-}" ] || line="$line [$name=${!name}]"
done
note "$line"
if [ -n "$FAILS" ] && [[ "$call $PWD" = *"$FAILS"* ]]; then exit 7; fi
if [ -n "$HANGS" ] && [[ "$call" = *"$HANGS"* ]]; then exec sleep 3; fi
case "$call" in
  curl*) touch "$RUNNER_TEMP/flutter.zip" ;;
  unzip*)
    mkdir -p "$RUNNER_TEMP/flutter/bin"
    ln -s "$(dirname "$0")/flutter" "$RUNNER_TEMP/flutter/bin/flutter"
    ;;
  shasum*)
    # The hash of the image counts as the asked one when the test says.
    read -r _ file
    [[ "$file" = "$RUNNER_TEMP"/* ]] || [ -n "$IMAGE_IS_RIGHT" ] || exit 1
    ;;
  "flutter --version --machine") echo '{"frameworkVersion": "3.44.9", "dartSdkVersion": "3.12.2"}' ;;
  "dart tools/workflow_job.dart ios") cat "$JOB" ;;
  "dart tools/ci_app_env.dart /"*) printf '%s\n' "$CI_APP_ENV" > "$2" ;;
  *" --create "*)
    while [ "$1" != --app ]; do shift; done
    mkdir -p "$3/$4"
    ;;
  *" --env-values "*)
    while [ "$1" != --env-values ]; do shift; done
    note "values: $(cat "$2")"
    ;;
  "xcrun --sdk iphonesimulator --show-sdk-version") echo 26.5 ;;
  "xcrun simctl list runtimes available --json")
    echo '{"runtimes": [{"platform": "iOS", "version": "26.5", "identifier": "ios-26-5", "supportedDeviceTypes": [{"productFamily": "iPhone", "name": "iPhone 17", "identifier": "iphone-17"}]}]}'
    ;;
  "xcrun simctl create"*) echo UDID-1 ;;
  start_app.sh*)
    [ -z "${SMF_REVENUECAT_SECRET_KEY:-}" ] || note "key: $(cat "$SMF_REVENUECAT_SECRET_KEY")"
    ;;
esac
''';

/// In place of perl, which gives a step its time: it notes the seconds, and
/// gives a step with `$HANGS` in its commands one second.
const _perl = r'''
#!/usr/bin/env bash
seconds=$3
echo "$seconds" >> "$LOG.seconds"
if [ -n "$HANGS" ] && grep -qF -- "$HANGS" "$6"; then seconds=1; fi
exec /usr/bin/perl -e "$2" "$seconds" "${@:4}"
''';

void main() {
  final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
  final root = '${top.stdout}'.trim();
  final script = '$root/.github/scripts/mac_task.sh';
  final workflow = File('$root/.github/workflows/mac.yml').readAsStringSync();
  final mac = loadYaml(workflow) as YamlMap;
  final steps =
      (((mac['jobs'] as YamlMap)['macos'] as YamlMap)['steps'] as YamlList)
          .cast<YamlMap>();

  /// The commands of the step [name] of the job macOS.
  String commandsOf(String name) =>
      '${steps.singleWhere((step) => step['name'] == name)['run']}'.trim();

  /// Runs the script for [task], where the calls that contain [fails] fail,
  /// without the variable [without]. Its input stays open and says nothing, so
  /// a script that waits for one ends after a minute, by a signal.
  ({int exitCode, String output, List<String> calls}) run({
    String task = 'macos',
    String fails = '',
    String flutter = '3.44.9',
    bool archiveInImage = false,
    String? without,
  }) {
    final temp = Directory.systemTemp.createTempSync('mac_task_');
    try {
      for (final name in [
        'curl',
        'dart',
        'flutter',
        'gem',
        'ruby',
        'shasum',
        'sw_vers',
        'unzip',
      ]) {
        final file = File('${temp.path}/bin/$name')
          ..createSync(recursive: true)
          ..writeAsStringSync(_command.trimLeft());
        Process.runSync('chmod', ['+x', file.path]);
      }
      final flutterOfArchive = File('${temp.path}/work/flutter/bin/flutter')
        ..createSync(recursive: true)
        ..writeAsStringSync(_command.trimLeft());
      Process.runSync('chmod', ['+x', flutterOfArchive.path]);
      if (archiveInImage) {
        File('${temp.path}/home/$_archive').createSync(recursive: true);
      }
      final log = File('${temp.path}/log')..createSync();
      final result = Process.runSync(
        'bash',
        [
          '-c',
          r'''
mkfifo "$LOG.input"
exec perl -e 'alarm 60; exec @ARGV' bash "$@" <> "$LOG.input"
''',
          'run',
          script,
          task,
        ],
        environment: {
          'PATH': '${temp.path}/bin:${Platform.environment['PATH']}',
          'LOG': log.path,
          'FAILS': fails,
          'RUNNER_TEMP': '${temp.path}/work',
          'HOME': '${temp.path}/home',
          'FLUTTER_VERSION': flutter,
          'FLUTTER_SHA256': 'abc',
          'DART_SDK': '3.12.2',
          if (without != null) without: '',
        },
      );
      return (
        exitCode: result.exitCode,
        output: '${result.stdout}${result.stderr}',
        calls: log.readAsLinesSync(),
      );
    } finally {
      temp.deleteSync(recursive: true);
    }
  }

  test('the job macOS has no step that the script does not know', () {
    // The job is skipped once the script passed, so what a new step or a
    // value for a step checks has to go into mac_task.sh too.
    expect([
      for (final step in steps) step['name'] ?? step['uses'],
    ], [
      'actions/checkout@v7',
      'Setup Flutter',
      'Check the versions of the tools',
      // Of the image of GitHub, which this checks; that of our Mac is ours.
      'Check that Xcode is a final version',
      'Get the packages of the workspace',
      'Test the packages',
      'Test the tools',
      'Annotate the failed tests',
    ]);
    for (final name in ['Test the packages', 'Test the tools']) {
      final step = steps.singleWhere((step) => step['name'] == name);
      expect(step['env'], isNull, reason: name);
    }
    expect(
      ((mac['jobs'] as YamlMap)['macos'] as YamlMap)['env'],
      {
        'FLUTTER_SHA256': r'${{ inputs.macos_sha256 }}',
        'DEVELOPER_DIR': anything,
      },
    );
  });

  test('runs the tests of the job macOS, and then their annotations', () {
    final result = run();
    expect(result.exitCode, 0, reason: result.output);
    final calls = result.calls;
    expect(calls.sublist(calls.indexOf('dart pub get')), [
      'dart pub get',
      commandsOf('Test the packages'),
      commandsOf('Test the tools'),
      'dart tools/test_annotations.dart',
    ]);
  });

  test('takes the Flutter of the job, from the archive that the job takes', () {
    final text = File(script).readAsStringSync();
    for (final part in [
      r'flutter_infra_release/releases/stable/macos/flutter_macos_arm64_${FLUTTER_VERSION}-stable.zip',
      r'"$FLUTTER_SHA256  $archive" | shasum -a 256 -c -',
    ]) {
      expect(commandsOf('Setup Flutter'), contains(part));
      expect(text, contains(part));
    }
    expect(run(fails: 'shasum').exitCode, 3);
    expect(run(flutter: '3.44.8').exitCode, 3);
  });

  test('takes the archive of the image without a download', () {
    final result = run(archiveInImage: true);
    expect(result.exitCode, 0, reason: result.output);
    expect(result.calls, isNot(contains(startsWith('curl'))));
    expect(
      result.calls,
      contains(allOf(startsWith('unzip '), contains('/home/$_archive'))),
    );
  });

  test('ends with 1 when tests failed, and runs the others all the same', () {
    for (final fails in ['melos exec', 'dart test tools']) {
      final result = run(fails: fails);
      expect(result.exitCode, 1, reason: fails);
      expect(result.calls, contains(commandsOf('Test the tools')));
      expect(result.calls.last, 'dart tools/test_annotations.dart');
    }
  });

  test('does not take a failure before the tests for a failed test', () {
    for (final fails in [
      'curl',
      'unzip',
      'flutter --version',
      // The tests that need the gem would skip themselves without it.
      'ruby -e',
      'pub get',
    ]) {
      final result = run(fails: fails);
      expect(result.exitCode, 3, reason: fails);
      expect(result.output, contains('The tests could not run'));
      expect(result.calls, isNot(contains(commandsOf('Test the tools'))));
    }
    expect(run(task: 'windows').exitCode, 3);
    expect(run(task: '').exitCode, 3);
  });

  test('ends with 3 when the machine does not tell it what it needs', () {
    // bash ends a script that reads a variable that is not there with 1.
    for (final name in [
      'HOME',
      'RUNNER_TEMP',
      'FLUTTER_VERSION',
      'FLUTTER_SHA256',
      'DART_SDK',
    ]) {
      final result = run(without: name);
      expect(result.exitCode, 3, reason: result.output);
      expect(
        result.output,
        'The tests could not run: the script got no $name.\n',
      );
      expect(result.calls, isEmpty);
    }
  });

  group('the task ios', () {
    final job = workflowJobOf(workflow, 'ios')!;
    final iosSteps = (job['steps']! as YamlList).cast<YamlMap>();
    final known = {for (final step in _iosSteps) step.step: step};

    // The Xcode of the job, such as Xcode_26.6.
    final xcodeOfJob = RegExp(r'/Applications/(.+)\.app/Contents/Developer$')
        .firstMatch('${(job['env']! as YamlMap)['DEVELOPER_DIR']}')![1]!;

    // Made up, and long enough to find in the output.
    const appEnv = 'REVENUECAT_TEST_KEY=no-key-of-the-app';
    const secretKey = 'no-key-of-revenuecat';

    // The checkout, with the scripts of the repository, and the commands in
    // place of the tools: once for all runs, since macOS checks each new
    // executable for a moment when it first starts.
    late Directory shared;
    setUpAll(() {
      shared = Directory(
        Directory.systemTemp
            .createTempSync('mac_task_ios_shared_')
            .resolveSymbolicLinksSync(),
      );
      void executable(String path, String text) {
        File('${shared.path}/$path')
          ..createSync(recursive: true)
          ..writeAsStringSync(text.trimLeft());
        Process.runSync('chmod', ['+x', '${shared.path}/$path']);
      }

      const scripts = 'checkout/.github/scripts';
      for (final name in ['mac_task.sh', 'each_app.sh']) {
        executable(
          '$scripts/$name',
          File('$root/.github/scripts/$name').readAsStringSync(),
        );
      }
      executable('$scripts/start_app.sh', _iosCommand);
      for (final name in [
        'curl',
        'dart',
        'flutter',
        'gem',
        'ruby',
        'shasum',
        'sw_vers',
        'unzip',
        'xcodebuild',
        'xcrun',
      ]) {
        executable('bin/$name', _iosCommand);
      }
      executable('bin/perl', _perl);
    });
    tearDownAll(() => shared.deleteSync(recursive: true));

    /// Runs the script for the task ios, on a Mac with the Xcode [xcode], by
    /// default that of the job, and with the archive of Flutter in the image
    /// when [image] tells whether its hash is right. [change] changes the job
    /// of mac.yml. [keys] is what the script gets as its input, as the format
    /// with which printf writes the two keys.
    ({
      int exitCode,
      String output,
      List<String> calls,
      List<int> seconds,
      List<String> filesWithKeys,
    }) runIos({
      String app = 'every module (bloc)',
      String start = 'every module (riverpod)',
      String defaultOutput = 'false',
      String ciAppEnv = appEnv,
      String revenuecat = secretKey,
      String keys = r'%s\0%s\0',
      Map<String, String> environment = const {},
      String fails = '',
      String hangs = '',
      String? xcode,
      bool? image,
      String Function(String job)? change,
    }) {
      final temp = Directory(
        Directory.systemTemp
            .createTempSync('mac_task_ios_')
            .resolveSymbolicLinksSync(),
      );
      try {
        Directory('${temp.path}/work').createSync();
        final bundle = '${xcode ?? xcodeOfJob}.app';
        Directory('${temp.path}/Applications/$bundle/Contents/Developer')
            .createSync(recursive: true);
        if (image != null) {
          File('${temp.path}/home/$_archive').createSync(recursive: true);
        }
        final text = jsonEncode(job)
            .replaceAll('"/Applications/', '"${temp.path}/Applications/');
        File('${temp.path}/job.json')
            .writeAsStringSync(change == null ? text : change(text));
        final log = File('${temp.path}/log')..createSync();
        final seconds = File('${temp.path}/log.seconds')..createSync();
        final result = Process.runSync(
          'bash',
          [
            '-c',
            r'printf "$@" | bash .github/scripts/mac_task.sh ios',
            'run',
            keys,
            ciAppEnv,
            revenuecat,
          ],
          workingDirectory: '${shared.path}/checkout',
          environment: {
            'PATH': '${shared.path}/bin:${Platform.environment['PATH']}',
            'LOG': log.path,
            'JOB': '${temp.path}/job.json',
            'FAILS': fails,
            'HANGS': hangs,
            'IMAGE_IS_RIGHT': image ?? false ? '1' : '',
            'HOME': '${temp.path}/home',
            'RUNNER_TEMP': '${temp.path}/work',
            'FLUTTER_VERSION': '3.44.9',
            'FLUTTER_SHA256': 'abc',
            'DART_SDK': '3.12.2',
            'APP': app,
            'START': start,
            'DEFAULT_OUTPUT': defaultOutput,
            // As in a job of GitHub, where these tests run too.
            'GITHUB_ACTIONS': 'true',
            ...environment,
          },
        );
        return (
          exitCode: result.exitCode,
          output: '${result.stdout}${result.stderr}',
          calls: [
            for (final call in log.readAsLinesSync())
              call.replaceAll(temp.path, '').replaceAll(shared.path, ''),
          ],
          seconds: [
            for (final line in seconds.readAsLinesSync()) int.parse(line),
          ],
          filesWithKeys: [
            for (final file in [
              ...Directory('${temp.path}/work').listSync(recursive: true),
              ...shared.listSync(recursive: true),
            ])
              if (file is File && file.readAsStringSync().contains('no-key'))
                file.path,
          ],
        );
      } finally {
        temp.deleteSync(recursive: true);
      }
    }

    /// The names of the steps of [output], in their order.
    List<String> stepsIn(String output) => [
          for (final match in RegExp(
            r'^== (.*)$',
            multiLine: true,
          ).allMatches(output))
            if (!match[1]!.contains(RegExp(r': \d+ s, exit code \d+$')))
              match[1]!,
        ];

    test('knows each step of the job, its condition and its env', () {
      // A new step fails here until someone decides whether our own Mac has
      // to run it. Without that, the Mac would pass with less than the job.
      expect(
        [for (final step in iosSteps) step['name'] ?? step['uses']],
        [for (final step in _iosSteps) step.step],
      );
      for (final step in iosSteps) {
        final (step: name, :leaves, :condition, :env) =
            known[step['name'] ?? step['uses']]!;
        if (leaves != null) continue;
        expect(step['if'], condition, reason: name);
        expect(step['env'] ?? const <String, String>{}, env, reason: name);
        // What else a step may have, such as a shell or a directory, the
        // script would not give it.
        expect(
          step.keys,
          everyElement(
            isIn(['name', 'id', 'if', 'env', 'timeout-minutes', 'run']),
          ),
          reason: name,
        );
        // GitHub fills in an expression, and bash does not.
        expect(step['run'], isNot(contains(r'${{')), reason: name);
      }
    });

    test('knows what the job and the workflow give each step', () {
      expect(job['env'], {
        'FLUTTER_SHA256': r'${{ inputs.macos_sha256 }}',
        'DEVELOPER_DIR': anything,
      });
      expect(mac['env'], {
        'FLUTTER_VERSION': r'${{ inputs.flutter_version }}',
        'DART_SDK': r'${{ inputs.dart_version }}',
        // The workflow of our Mac sets it.
        'PUB_ENVIRONMENT': 'ci',
      });
      expect(job['defaults'], isNull);
      expect(mac['defaults'], isNull);
    });

    test('builds the one app and starts the other, as the job does', () {
      final result = runIos();
      expect(result.exitCode, 0, reason: result.output);
      const matrix = 'dart run packages/smf_flutter_cli/tool/matrix.dart';
      const apps = '/work/SMF apps застосунки é';
      const bloc = '[APP=every module (bloc)]';
      const riverpod = '[APP=every module (riverpod)]';
      const secret = '[CI_APP_ENV=$appEnv]';
      const module = '/checkout/packages/smf_modules/smf_revenuecat';
      const answer = "revenuecat=cd '$module' && "
          'dart test test/grant_access_test.dart '
          '--file-reporter json:build/test-results/grant_access_test.json';
      const generate = '$matrix --create --without-external-steps '
          '--app every module (riverpod) $apps/start start_app $riverpod';
      const addTests = '$matrix --add-app-tests --without-external-steps '
          '--app every module (riverpod) --env-values /work/ci_app_env '
          '$apps/start/start_app packages/smf_flutter_cli/app_tests/start '
          '$riverpod';
      expect(result.calls.sublist(result.calls.indexOf('dart pub get')), [
        'dart pub get',
        'dart tools/workflow_job.dart ios',
        'xcodebuild -version',
        'dart tools/ci_app_env.dart $secret',
        '$matrix --create --app every module (bloc) $apps/ios ios_app $bloc',
        'flutter build ios --simulator --no-codesign',
        'dart tools/ci_app_env.dart /work/ci_app_env $riverpod $secret',
        generate,
        addTests,
        'values: $appEnv',
        'xcrun --sdk iphonesimulator --show-sdk-version',
        'xcrun simctl list runtimes available --json',
        'xcrun simctl create SMF start iphone-17 ios-26-5',
        'xcrun simctl bootstatus UDID-1 -b',
        'start_app.sh ios UDID-1 240 $answer',
        'key: $secretKey',
        'dart tools/test_annotations.dart',
      ]);
    });

    test('runs each step of the job that it does not leave, in its time', () {
      final result = runIos(defaultOutput: 'true');
      expect(result.exitCode, 0, reason: result.output);
      final ran = [
        for (final step in _iosSteps)
          if (step.leaves == null) step.step,
      ];
      expect(stepsIn(result.output).where(ran.contains), ran);
      final limits = {
        for (final step in iosSteps) step['name']: step['timeout-minutes'],
      };
      // A step without a time of its own has 15 minutes.
      expect(
        result.seconds,
        [for (final step in ran) 60 * (limits[step] as int? ?? 15)],
      );
      expect(
        [
          for (final call in result.calls)
            if (call.startsWith('start_app.sh'))
              call.split(' revenuecat').first,
        ],
        ['start_app.sh ios UDID-1 240', 'start_app.sh ios UDID-1 240'],
      );
    });

    test('starts the app by default only when the job does', () {
      for (final defaultOutput in ['false', '']) {
        final steps = stepsIn(runIos(defaultOutput: defaultOutput).output);
        expect(steps, contains(_start));
        expect(steps, isNot(contains(_startDefault)));
      }
    });

    test('takes an item of the plan with one app', () {
      final build = runIos(start: '');
      expect(build.exitCode, 0, reason: build.output);
      expect(stepsIn(build.output), contains(_build));
      expect(stepsIn(build.output), isNot(contains(_generateStart)));

      final start = runIos(app: '');
      expect(start.exitCode, 0, reason: start.output);
      expect(stepsIn(start.output), contains(_start));
      expect(stepsIn(start.output), isNot(contains(_build)));
    });

    test('gives a key to its step alone, and leaves none behind', () {
      final ended = {
        'well': runIos(),
        'with a failed start': runIos(fails: 'start_app.sh'),
        'with a start out of time': runIos(hangs: 'start_app.sh'),
        'with a generation out of time': runIos(hangs: '--env-values'),
      };
      for (final MapEntry(key: how, value: result) in ended.entries) {
        expect(result.filesWithKeys, isEmpty, reason: how);
        expect(result.output, isNot(contains('no-key')), reason: how);
        for (final call in result.calls) {
          expect(call, isNot(contains('[GITHUB_ACTIONS=')), reason: how);
          expect(call, isNot(contains('[REVENUECAT_SECRET_KEY=')), reason: how);
          if (!call.startsWith('dart tools/ci_app_env.dart')) {
            expect(call, isNot(contains('[CI_APP_ENV=')), reason: how);
          }
        }
      }
    });

    test('ends with 1 when a build or a start failed, and shows both', () {
      final build = runIos(fails: 'flutter build ios');
      expect(build.exitCode, 1, reason: build.output);
      expect(stepsIn(build.output), contains(_start));
      expect(build.calls.last, 'dart tools/test_annotations.dart');

      for (final defaultOutput in ['false', 'true']) {
        final start = runIos(
          fails: 'start_app.sh',
          defaultOutput: defaultOutput,
        );
        expect(start.exitCode, 1, reason: start.output);
        expect(start.calls.last, 'dart tools/test_annotations.dart');
      }

      // The last start alone, as after a dart fix that breaks the app: the
      // one without an answer, after which the directory comes at once.
      final byDefault = runIos(
        defaultOutput: 'true',
        fails: 'start_app.sh ios UDID-1 240 /',
      );
      expect(byDefault.exitCode, 1, reason: byDefault.output);
      expect(
        byDefault.output,
        allOf(
          matches(RegExp('$_start: [0-9]+ s, exit code 0')),
          matches(RegExp('$_startDefault: [0-9]+ s, exit code 1')),
        ),
      );
    });

    test('ends with 3 when something else failed', () {
      for (final fails in [
        'curl',
        'ruby -e',
        'pub get',
        'workflow_job.dart',
        'xcodebuild',
        // The key lacks a value that the repository names.
        'ci_app_env.dart',
        'ios_app',
        ' start_app',
        '--env-values',
        'simctl create',
      ]) {
        final result = runIos(fails: fails);
        expect(result.exitCode, 3, reason: '$fails\n${result.output}');
        expect(result.output, contains('The tests could not run: '));
      }
      expect(
        runIos(defaultOutput: 'true', fails: 'default_app').exitCode,
        3,
      );
    });

    test('ends with 3 when a step ran out of its time', () {
      final result = runIos(hangs: 'flutter build ios');
      expect(result.exitCode, 3, reason: result.output);
      expect(
        result.output,
        contains(
          'The tests could not run: the step "$_build" ran out of its '
          '25 minutes.',
        ),
      );
    });

    test('keeps a failed build when a later step could not run', () {
      for (final fails in [' start_app', 'simctl create']) {
        final result = runIos(
          // The build of the first app fails as its directory has no app.
          change: (job) => job.replaceFirst(
            'flutter build ios --simulator --no-codesign',
            'false',
          ),
          fails: fails,
        );
        expect(result.exitCode, 1, reason: '$fails\n${result.output}');
        expect(
          result.output,
          contains('The rest of the tests could not run: '),
        );
        expect(result.calls.last, 'dart tools/test_annotations.dart');
      }
    });

    test('ends with 3 rather than check less than the job', () {
      for (final result in [
        runIos(ciAppEnv: ''),
        runIos(revenuecat: ''),
        runIos(app: '', start: ''),
        runIos(defaultOutput: 'yes'),
      ]) {
        expect(result.exitCode, 3, reason: result.output);
        expect(result.output, startsWith('The tests could not run: '));
        // It ends before the download of Flutter.
        expect(result.calls, isEmpty);
      }
    });

    test('takes a key only from its input, and only a whole one', () {
      const noAppEnv = 'the task ios got no key CI_APP_ENV';
      const noSecretKey = 'the task ios got no key REVENUECAT_SECRET_KEY';
      for (final (result, reason) in [
        // Every process of the machine could read them there.
        (
          runIos(
            keys: '',
            environment: {
              'CI_APP_ENV': appEnv,
              'REVENUECAT_SECRET_KEY': secretKey,
            },
          ),
          noAppEnv,
        ),
        // An input that breaks off, within a key or between the two.
        (runIos(keys: '%.9s'), noAppEnv),
        (runIos(keys: r'%s\0%.9s'), noSecretKey),
        (runIos(keys: r'%s\0%.0s'), noSecretKey),
      ]) {
        expect(result.exitCode, 3, reason: result.output);
        expect(result.output, 'The tests could not run: $reason.\n');
        expect(result.calls, isEmpty);
      }
    });

    test('takes only the Xcode of the job, in a final version', () {
      final other = runIos(xcode: 'Xcode_1.0');
      expect(other.exitCode, 3);
      expect(other.output, contains('the image has no '));
      final beta = runIos(
        xcode: '${xcodeOfJob}_beta',
        change: (job) =>
            job.replaceAll('$xcodeOfJob.app', '${xcodeOfJob}_beta.app'),
      );
      expect(beta.exitCode, 3);
      expect(beta.output, contains('is no final version'));
    });

    test('does not go on when the job lost a step that the script runs', () {
      for (final step in [_build, _boot, _start]) {
        final result = runIos(
          change: (job) => job.replaceFirst('"name":"$step"', '"name":"New"'),
        );
        expect(result.exitCode, 3, reason: result.output);
        expect(result.output, contains('has no one step "$step"'));
      }
    });

    test('does not start the app when it misses what a step left for it', () {
      // The other form of a value in GITHUB_ENV, which the script cannot read.
      final result = runIos(
        change: (job) => job.replaceFirst(
          r'SIMULATOR=$udid',
          'SIMULATOR<<END',
        ),
      );
      expect(result.exitCode, 3, reason: result.output);
      expect(result.output, contains('wrote more than lines NAME=value'));
      expect(result.calls, isNot(contains(startsWith('start_app.sh'))));
    });

    test('takes the archive of the image only with the hash of the job', () {
      final right = runIos(image: true);
      expect(right.exitCode, 0, reason: right.output);
      expect(right.calls, isNot(contains(startsWith('curl'))));
      expect(right.calls, contains('unzip -q /home/$_archive -d /work'));

      final wrong = runIos(image: false);
      expect(wrong.exitCode, 0, reason: wrong.output);
      expect(wrong.calls, contains(startsWith('curl')));
      expect(wrong.calls, contains('unzip -q /work/flutter.zip -d /work'));
    });
  });
}
