// Tests .github/scripts/mac_task.sh, which does the work of the jobs macos,
// ios and ios-firebase of mac.yml in a virtual machine on our own Mac.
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
const _flutterArchive = 'flutter/flutter_macos_arm64_3.44.9-stable.zip';

/// What mac_task.sh does with a step of the job ios or ios-firebase: it runs
/// the commands of the step from mac.yml, or it does not, for the reason
/// `leaves`. For a step that it runs, `condition` is the `if` of the step,
/// which the script has in its own way, and `env` what it gives the step.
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

const _find = 'Find what the app builds with for iOS';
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
  // It names the entry of the cache, which our own Mac does not take. But the
  // job fails with it, so the script runs it too.
  _runs(_find, condition: "matrix.app != ''"),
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

const _archive = 'Archive the app with every module';
const _release = 'Release the archive of the app with every module to a '
    'stand-in for TestFlight';
const _generateFirebase =
    'Generate the app with every module to configure with Firebase';
const _configure = 'Configure the app with every module with Firebase for iOS';
const _configureTest = 'test/flutterfire_configure_test.dart';
const _signIn = 'Check the sign-in methods and the URL schemes of the app with '
    'every module in Firebase';
const _phase =
    'Check the build phase for Crashlytics of the app with every module';
const _startFirebase = 'Start the app with every module on the iOS simulator';

/// The `if` of a step of the second app of the job ios-firebase, which needs
/// the step with the id [step].
String _after(String step) =>
    "\${{ !cancelled() && steps.$step.outcome == 'success' }}";

/// The steps of the job ios-firebase, in their order.
final List<_Known> _firebaseSteps = [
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
    'Generate the app with every module to archive',
    env: {'APP': r'${{ matrix.app }}'},
  ),
  _runs(_find),
  _leaves(
    'Restore the cache of Swift packages',
    'The Swift packages are in the image.',
  ),
  _runs(_archive),
  _runs(_release),
  _runs(
    _generateFirebase,
    // The script ends without the key before it does anything.
    condition: r"${{ !cancelled() && steps.packages.outcome == 'success' && "
        "needs.tasks.outputs.firebase_key == 'true' }}",
    env: {'APP': r'${{ matrix.app }}'},
  ),
  _runs(
    'Install the Firebase CLI and the FlutterFire CLI',
    condition: _after('firebase_app'),
  ),
  _runs(
    _configure,
    condition: _after('firebase_cli'),
    env: {
      'FIREBASE_SERVICE_ACCOUNT': r'${{ secrets.FIREBASE_SERVICE_ACCOUNT }}',
      'SMF_FIREBASE_PROJECT': 'saymyframe-app-cli',
      'SMF_FIREBASE_SERVICE_ACCOUNT':
          r'${{ runner.temp }}/firebase-service-account.json',
      'SMF_FIREBASE_PLATFORM': 'ios',
      'SMF_FIREBASE_REGISTER':
          r"${{ inputs.register_firebase_apps && '1' || '0' }}",
    },
  ),
  _runs('Delete the key of the service account', condition: 'always()'),
  _runs(
    _signIn,
    condition: _after('configured_app'),
    env: {'SMF_FIREBASE_PROJECT': 'saymyframe-app-cli'},
  ),
  _runs(_phase, condition: _after('configured_app')),
  _runs(_boot, condition: _after('configured_app')),
  _runs(_startFirebase, condition: _after('simulator')),
  _leaves('Annotate the failed tests', 'The script does it for each task.'),
];

/// A command in place of each tool of the tasks with Xcode. It notes its call
/// with the variables of its environment that the script or a step gives it,
/// the key of the service account while that is in a file, and, for tests of a
/// package, their directory. It fails when the call, with its directory after
/// it, contains `$FAILS`. When it contains `$HANGS`, it takes longer than the
/// time that the command in place of perl gives the step then. In place of the
/// tools that leave something for the next step, it leaves that.
const _xcodeCommand = r'''
#!/usr/bin/env bash
call="$(basename "$0") $*"
note() { printf '%s\n' "$1" >> "$LOG"; }
line="$call"
[[ "$call" != "dart test "* ]] || line="$line [in ${PWD##*/}]"
for name in APP CI_APP_ENV REVENUECAT_SECRET_KEY FIREBASE_SERVICE_ACCOUNT \
  REGISTER_FIREBASE_APPS GITHUB_ACTIONS GOOGLE_APPLICATION_CREDENTIALS \
  SMF_CRASHLYTICS_APP SMF_TOOL_ARGUMENTS SMF_ARCHIVED_APP SMF_FIREBASE_APP \
  SMF_FIREBASE_PROJECT SMF_FIREBASE_SERVICE_ACCOUNT SMF_FIREBASE_PLATFORM \
  SMF_FIREBASE_REGISTER SMF_CONFIGURED_APP; do
  [ -z "${!name:-}" ] || line="$line [$name=${!name}]"
done
file="$RUNNER_TEMP/firebase-service-account.json"
[ ! -f "$file" ] || line="$line [$(ls -l "$file" | cut -c 1-10) $(cat "$file")]"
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
  "dart tools/workflow_job.dart "*) cat "$JOB" ;;
  "dart tools/ci_app_env.dart /"*) printf '%s\n' "$CI_APP_ENV" > "$2" ;;
  *" --create "*)
    while [ "$1" != --app ]; do shift; done
    mkdir -p "$3/$4"
    echo --of-the-app > "$3/$4.tool_arguments"
    ;;
  "dart run "*/flutterfire_version.dart) echo '{"version": "1.2.3"}' ;;
  "firebase apps:list "*) echo "the apps of the project" ;;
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

/// In place of perl, which gives a command its time: it notes the seconds. A
/// command with `$HANGS`, or a step with it in its commands, gets one second.
const _perl = r'''
#!/usr/bin/env bash
seconds=$3
echo "$seconds" >> "$LOG.seconds"
if [ -n "$HANGS" ]; then
  if [[ "${*:4}" = *"$HANGS"* ]] || grep -qsF -- "$HANGS" "$6"; then seconds=1; fi
fi
exec /usr/bin/perl -e "$2" "$seconds" "${@:4}"
''';

/// What a run of the script for a task with Xcode did.
typedef _Ran = ({
  int exitCode,
  String output,
  List<String> calls,
  List<int> seconds,
  List<String> filesWithKeys,
});

/// The names of the steps of [output], in their order.
List<String> _stepsIn(String output) => [
      for (final match in RegExp(
        r'^== (.*)$',
        multiLine: true,
      ).allMatches(output))
        if (!match[1]!.contains(RegExp(r': \d+ s, exit code \d+$'))) match[1]!,
    ];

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
        File('${temp.path}/home/$_flutterArchive').createSync(recursive: true);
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
      contains(allOf(startsWith('unzip '), contains('/home/$_flutterArchive'))),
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

  test('gives a command its time, and the exit code of the command', () {
    // perl goes on after an exec that found no command, and would end with 0,
    // as if the command had passed.
    final function =
        RegExp(r'^within\(\) \{\n.*?^\}$', multiLine: true, dotAll: true)
            .firstMatch(File(script).readAsStringSync())![0]!;
    for (final (command, exitCode) in [
      ('true', 0),
      ("bash -c 'exit 5'", 5),
      ('smf-no-such-command', 127),
    ]) {
      final result = Process.runSync(
        'bash',
        ['-c', '$function\nwithin . 1 $command'],
      );
      expect(result.exitCode, exitCode, reason: command);
    }
  });

  // Made up, and long enough to find in the output.
  const appEnv = 'REVENUECAT_TEST_KEY=no-key-of-the-app';
  const secretKey = 'no-key-of-revenuecat';
  const serviceAccount =
      r'{"private_key": "-----BEGIN PRIVATE KEY-----\nno-key-of-firebase\n"}';

  // The checkout, with the scripts of the repository, and the commands in
  // place of the tools of the tasks with Xcode: once for all runs, since macOS
  // checks each new executable for a moment when it first starts.
  late Directory shared;
  setUpAll(() {
    shared = Directory(
      Directory.systemTemp
          .createTempSync('mac_task_shared_')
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
    executable('$scripts/start_app.sh', _xcodeCommand);
    for (final name in [
      'curl',
      'dart',
      'firebase',
      'flutter',
      'gem',
      'npm',
      'ruby',
      'shasum',
      'sw_vers',
      'unzip',
      'xcodebuild',
      'xcrun',
    ]) {
      executable('bin/$name', _xcodeCommand);
    }
    executable('bin/perl', _perl);
    // The packages whose tests the steps run in their directories.
    for (final step
        in (workflowJobOf(workflow, 'ios-firebase')!['steps']! as YamlList)) {
      if ((step as YamlMap)['working-directory'] case final String directory) {
        Directory('${shared.path}/checkout/$directory')
            .createSync(recursive: true);
      }
    }
  });
  tearDownAll(() => shared.deleteSync(recursive: true));

  /// The name of the Xcode of the job [task], such as Xcode_26.6.
  String xcodeOf(String task) {
    final env = workflowJobOf(workflow, task)!['env']! as YamlMap;
    return RegExp(r'/Applications/(.+)\.app/Contents/Developer$')
        .firstMatch('${env['DEVELOPER_DIR']}')![1]!;
  }

  /// Runs the script for [task], on a Mac with the Xcode [xcode], by default
  /// that of the job, and with the archive of Flutter in the image when [image]
  /// tells whether its hash is right. [change] changes the job of mac.yml.
  /// [input] is what the script gets as its input: the arguments of printf, a
  /// format and the keys.
  _Ran runWithXcode(
    String task, {
    required List<String> input,
    required Map<String, String> environment,
    String fails = '',
    String hangs = '',
    String? xcode,
    bool? image,
    String Function(String job)? change,
  }) {
    final temp = Directory(
      Directory.systemTemp
          .createTempSync('mac_task_xcode_')
          .resolveSymbolicLinksSync(),
    );
    try {
      Directory('${temp.path}/work').createSync();
      final bundle = '${xcode ?? xcodeOf(task)}.app';
      Directory('${temp.path}/Applications/$bundle/Contents/Developer')
          .createSync(recursive: true);
      if (image != null) {
        File('${temp.path}/home/$_flutterArchive').createSync(recursive: true);
      }
      final text = jsonEncode(workflowJobOf(workflow, task))
          .replaceAll('"/Applications/', '"${temp.path}/Applications/');
      File('${temp.path}/job.json')
          .writeAsStringSync(change == null ? text : change(text));
      final log = File('${temp.path}/log')..createSync();
      final seconds = File('${temp.path}/log.seconds')..createSync();
      final result = Process.runSync(
        'bash',
        [
          '-c',
          r'printf "${@:2}" | bash .github/scripts/mac_task.sh "$1"',
          'run',
          task,
          ...input,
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

  /// Runs the script for the task ios. [keys] is the format with which printf
  /// writes the two keys.
  _Ran runIos({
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
  }) =>
      runWithXcode(
        'ios',
        input: [keys, ciAppEnv, revenuecat],
        environment: {
          'APP': app,
          'START': start,
          'DEFAULT_OUTPUT': defaultOutput,
          ...environment,
        },
        fails: fails,
        hangs: hangs,
        xcode: xcode,
        image: image,
        change: change,
      );

  /// Runs the script for the task ios-firebase. [key] is the format with which
  /// printf writes the key [account].
  _Ran runFirebase({
    String app = 'every module (bloc)',
    String register = '0',
    String account = serviceAccount,
    String key = r'%s\0',
    Map<String, String> environment = const {},
    String fails = '',
    String hangs = '',
    String? xcode,
    String Function(String job)? change,
  }) =>
      runWithXcode(
        'ios-firebase',
        input: [key, account],
        environment: {
          'APP': app,
          'REGISTER_FIREBASE_APPS': register,
          ...environment,
        },
        fails: fails,
        hangs: hangs,
        xcode: xcode,
        change: change,
      );

  for (final (task, known, run) in [
    ('ios', _iosSteps, runIos),
    ('ios-firebase', _firebaseSteps, runFirebase),
  ]) {
    group('the task $task', () {
      final job = workflowJobOf(workflow, task)!;
      final jobSteps = (job['steps']! as YamlList).cast<YamlMap>();

      test('knows each step of the job, its condition and its env', () {
        // A new step fails here until someone decides whether our own Mac has
        // to run it. Without that, the Mac would pass with less than the job.
        expect(
          [for (final step in jobSteps) step['name'] ?? step['uses']],
          [for (final step in known) step.step],
        );
        for (final (i, step) in jobSteps.indexed) {
          final (step: name, :leaves, :condition, :env) = known[i];
          if (leaves != null) continue;
          expect(step['if'], condition, reason: name);
          expect(step['env'] ?? const <String, String>{}, env, reason: name);
          // What else a step may have, such as a shell, the script would not
          // give it.
          expect(
            step.keys,
            everyElement(
              isIn([
                'name',
                'id',
                'if',
                'env',
                'timeout-minutes',
                'working-directory',
                'run',
              ]),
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

      test('takes only the Xcode of the job, in a final version', () {
        final other = run(xcode: 'Xcode_1.0');
        expect(other.exitCode, 3);
        expect(other.output, contains('the image has no '));
        final xcode = xcodeOf(task);
        final beta = run(
          xcode: '${xcode}_beta',
          change: (job) => job.replaceAll('$xcode.app', '${xcode}_beta.app'),
        );
        expect(beta.exitCode, 3);
        expect(beta.output, contains('is no final version'));
      });
    });
  }

  test('runs each step of a job that it does not leave, in its time', () {
    for (final (task, known, result) in [
      ('ios', _iosSteps, runIos(defaultOutput: 'true')),
      ('ios-firebase', _firebaseSteps, runFirebase()),
    ]) {
      expect(result.exitCode, 0, reason: result.output);
      final ran = [
        for (final step in known)
          if (step.leaves == null) step.step,
      ];
      expect(_stepsIn(result.output).where(ran.contains), ran);
      final limits = {
        for (final step in (workflowJobOf(workflow, task)!['steps']! as List)
            .cast<YamlMap>())
          step['name']: step['timeout-minutes'],
      };
      expect(result.seconds, [
        for (final step in ran) ...[
          // Before it, Firebase has two minutes to take the key.
          if (step == _configure) 60 * 2,
          // A step without a time of its own has 15 minutes.
          60 * (limits[step] as int? ?? 15),
        ],
      ]);
    }
  });

  group('the task ios', () {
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
        'dart tools/native_build.dart ios $apps/ios build/native_build/ios.txt',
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

    test('starts the app by default only when the job does', () {
      final both = runIos(defaultOutput: 'true');
      expect(
        [
          for (final call in both.calls)
            if (call.startsWith('start_app.sh'))
              call.split(' revenuecat').first,
        ],
        ['start_app.sh ios UDID-1 240', 'start_app.sh ios UDID-1 240'],
      );
      for (final defaultOutput in ['false', '']) {
        final steps = _stepsIn(runIos(defaultOutput: defaultOutput).output);
        expect(steps, contains(_start));
        expect(steps, isNot(contains(_startDefault)));
      }
    });

    test('takes an item of the plan with one app', () {
      final build = runIos(start: '');
      expect(build.exitCode, 0, reason: build.output);
      expect(_stepsIn(build.output), contains(_build));
      expect(_stepsIn(build.output), isNot(contains(_generateStart)));

      final start = runIos(app: '');
      expect(start.exitCode, 0, reason: start.output);
      expect(_stepsIn(start.output), contains(_start));
      expect(_stepsIn(start.output), isNot(contains(_build)));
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
      // Without what the app builds with, the job fails before the build.
      final find = runIos(fails: 'native_build.dart');
      expect(find.exitCode, 1, reason: find.output);
      expect(_stepsIn(find.output), isNot(contains(_build)));
      expect(_stepsIn(find.output), contains(_start));

      final build = runIos(fails: 'flutter build ios');
      expect(build.exitCode, 1, reason: build.output);
      expect(_stepsIn(build.output), contains(_start));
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
      expect(right.calls, contains('unzip -q /home/$_flutterArchive -d /work'));

      final wrong = runIos(image: false);
      expect(wrong.exitCode, 0, reason: wrong.output);
      expect(wrong.calls, contains(startsWith('curl')));
      expect(wrong.calls, contains('unzip -q /work/flutter.zip -d /work'));
    });
  });

  group('the task ios-firebase', () {
    // The file of the key as the command in place of a tool notes it.
    const keyFile = '[-rw------- $serviceAccount]';

    test('archives the one app, and configures and starts the other', () {
      final result = runFirebase(register: '1');
      expect(result.exitCode, 0, reason: result.output);
      const matrix = 'dart run packages/smf_flutter_cli/tool/matrix.dart';
      const create = '$matrix --create --app every module (bloc)';
      const addTests = '$matrix --add-app-tests --app every module (bloc)';
      const apps = '/work/SMF apps застосунки é';
      const app = '[APP=every module (bloc)]';
      const archived = '$apps/archive/archive_app';
      const find = 'dart tools/native_build.dart ios $apps/archive '
          'build/native_build/ios.txt';
      const configured = '$apps/firebase/firebase_start_app';
      const file = '/work/firebase-service-account.json';
      const project = '[SMF_FIREBASE_PROJECT=saymyframe-app-cli]';
      const list = 'firebase apps:list IOS --project=saymyframe-app-cli';
      const module = 'packages/smf_modules/smf_firebase_core';
      const start = 'packages/smf_flutter_cli/app_tests/start';
      String tests(String file, String directory, List<String> variables) =>
          'dart test $file.dart --file-reporter '
          'json:build/test-results/${file.split('/').last}.json '
          '[in $directory] ${variables.join(' ')}';
      expect(result.calls.sublist(result.calls.indexOf('dart pub get')), [
        'dart pub get',
        'dart tools/workflow_job.dart ios-firebase',
        'xcodebuild -version',
        '$create $apps/archive archive_app $app',
        find,
        tests('test/crashlytics_archive_test', 'smf_firebase_crashlytics', [
          '[SMF_CRASHLYTICS_APP=$archived]',
          '[SMF_TOOL_ARGUMENTS=--of-the-app]',
        ]),
        tests('--run-skipped test/testflight_archive_test', 'smf_contracts', [
          '[SMF_ARCHIVED_APP=$archived]',
        ]),
        '$create $apps/firebase firebase_start_app --org com.saymyframe.ci $app',
        '$addTests $configured $start $app',
        // Only after the archive, whose app brings its own FlutterFire CLI.
        'npm install --global firebase-tools',
        'firebase --version',
        'dart run $module/tool/flutterfire_version.dart',
        'dart pub global activate flutterfire_cli 1.2.3',
        '$list [GOOGLE_APPLICATION_CREDENTIALS=$file] $keyFile',
        tests('test/flutterfire_configure_test', 'smf_firebase_core', [
          '[SMF_FIREBASE_APP=$configured]',
          project,
          '[SMF_FIREBASE_SERVICE_ACCOUNT=$file]',
          '[SMF_FIREBASE_PLATFORM=ios]',
          '[SMF_FIREBASE_REGISTER=1]',
          keyFile,
        ]),
        tests('test/enable_sign_in_test', 'smf_firebase_auth', [
          project,
          '[SMF_CONFIGURED_APP=$configured]',
        ]),
        tests('test/flutterfire_phase_test', 'smf_firebase_crashlytics', [
          '[SMF_CONFIGURED_APP=$configured]',
        ]),
        'xcrun --sdk iphonesimulator --show-sdk-version',
        'xcrun simctl list runtimes available --json',
        'xcrun simctl create SMF start iphone-17 ios-26-5',
        'xcrun simctl bootstatus UDID-1 -b',
        'start_app.sh ios UDID-1 240',
        'dart tools/test_annotations.dart',
      ]);
      expect(result.output, isNot(contains('the apps of the project')));
    });

    test('lets flutterfire register an app only when it is told to', () {
      for (final register in ['0', '1']) {
        final calls = runFirebase(register: register).calls;
        expect(
          calls.where((call) => call.contains('REGISTER')).single,
          allOf(
            startsWith('dart test test/flutterfire_configure_test.dart'),
            contains('[SMF_FIREBASE_REGISTER=$register]'),
          ),
        );
      }
    });

    test('gives the key to its step alone, and leaves none behind', () {
      final ended = {
        'well': runFirebase(),
        'with a refused key': runFirebase(fails: 'apps:list'),
        'without an answer for the key': runFirebase(hangs: 'apps:list'),
        'with a failed step': runFirebase(fails: _configureTest),
        'with a step out of time': runFirebase(hangs: _configureTest),
        // As when something ends the shell of the step.
        'with a step that leaves the file': runFirebase(
          change: (job) => job.replaceFirst(
            RegExp("trap 'rm -f [^']*SERVICE_ACCOUNT[^']*' EXIT"),
            ':',
          ),
        ),
      };
      for (final MapEntry(key: how, value: result) in ended.entries) {
        expect(result.filesWithKeys, isEmpty, reason: how);
        expect(result.output, isNot(contains('no-key')), reason: how);
        expect(result.output, isNot(contains('PRIVATE KEY')), reason: how);
        // In the time of each other command, the file is gone.
        final given = [
          for (final call in result.calls)
            if (call.contains('no-key')) call.split(' --').first,
        ];
        expect(
          given,
          how.contains('for the key') || how.contains('refused')
              ? ['firebase apps:list IOS']
              : ['firebase apps:list IOS', 'dart test $_configureTest'],
          reason: how,
        );
        expect(
          result.calls,
          everyElement(isNot(contains('[FIREBASE_SERVICE_ACCOUNT='))),
          reason: how,
        );
        expect(result.calls.last, 'dart tools/test_annotations.dart');
      }
    });

    test('ends with 1 when a test failed, and goes on as the job does', () {
      for (final (fails, failed, left) in [
        ('native_build.dart', _find, [_archive, _release]),
        ('crashlytics_archive_test.dart', _archive, [_release]),
        ('testflight_archive_test.dart', _release, <String>[]),
        (
          _configureTest,
          _configure,
          [_signIn, _phase, _boot, _startFirebase],
        ),
        ('enable_sign_in_test.dart', _signIn, <String>[]),
        ('flutterfire_phase_test.dart', _phase, <String>[]),
        ('start_app.sh', _startFirebase, <String>[]),
      ]) {
        final result = runFirebase(fails: fails);
        expect(result.exitCode, 1, reason: '$fails\n${result.output}');
        expect(
          result.output,
          matches(
            RegExp('== ${RegExp.escape(failed)}: [0-9]+ s, exit code [1-9]'),
          ),
        );
        final steps = _stepsIn(result.output);
        expect(
          [
            for (final step in _firebaseSteps)
              if (step.leaves == null && !steps.contains(step.step)) step.step,
          ],
          left,
          reason: fails,
        );
        expect(result.calls.last, 'dart tools/test_annotations.dart');
      }
    });

    test('ends with 3 when something else failed', () {
      for (final fails in [
        ' archive_app',
        ' firebase_start_app',
        '--add-app-tests',
        'npm install',
        'global activate',
        'apps:list',
        'simctl create',
      ]) {
        final result = runFirebase(fails: fails);
        expect(result.exitCode, 3, reason: '$fails\n${result.output}');
        expect(result.output, contains('The tests could not run: '));
      }
    });

    test('ends with 3 when something ran out of its time', () {
      for (final (hangs, reason) in [
        (
          'crashlytics_archive_test.dart',
          'the step "$_archive" ran out of its 20 minutes',
        ),
        (_configureTest, 'the step "$_configure" ran out of its 15 minutes'),
        (
          'start_app.sh',
          'the step "$_startFirebase" ran out of its 34 minutes',
        ),
        (
          'apps:list',
          'Firebase refused the key FIREBASE_SERVICE_ACCOUNT, or gave no '
              'answer',
        ),
      ]) {
        final result = runFirebase(hangs: hangs);
        expect(result.exitCode, 3, reason: result.output);
        expect(result.output, contains('The tests could not run: $reason.'));
      }
    });

    test('keeps a failed test when a later step could not run', () {
      for (final fails in ['npm install', 'apps:list', 'simctl create']) {
        final result = runFirebase(
          change: (job) => job.replaceFirst(
            'dart test test/crashlytics_archive_test.dart',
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

    test('keeps a failed configuration when its key could not be deleted', () {
      final result = runFirebase(
        change: (job) => job.replaceFirst(
          r'"rm -f \"$RUNNER_TEMP/firebase-service-account.json\""',
          '"false"',
        ),
        fails: _configureTest,
      );
      expect(result.exitCode, 1, reason: result.output);
      expect(
        result.output,
        contains(
          'The rest of the tests could not run: the file of the key could not '
          'be deleted.',
        ),
      );
    });

    test('ends with 3 before it takes anything without what it needs', () {
      const noKey = 'the task ios-firebase got no key FIREBASE_SERVICE_ACCOUNT';
      const noFlag = 'REGISTER_FIREBASE_APPS is neither 0 nor 1';
      for (final (result, reason) in [
        // The key counts only from the input, and only a whole one.
        (
          runFirebase(
            key: '',
            environment: {'FIREBASE_SERVICE_ACCOUNT': serviceAccount},
          ),
          noKey,
        ),
        (runFirebase(account: ''), noKey),
        (runFirebase(key: '%s'), noKey),
        (runFirebase(app: ''), 'the task ios-firebase got no app'),
        (runFirebase(register: ''), noFlag),
        (runFirebase(register: 'true'), noFlag),
      ]) {
        expect(result.exitCode, 3, reason: result.output);
        expect(result.output, 'The tests could not run: $reason.\n');
        expect(result.calls, isEmpty);
      }
    });

    test('shows nothing of a key that is no key of a service account', () {
      // The Firebase CLI would print a part of a text that is no JSON.
      for (final account in ['no-key-of-firebase', '{"no-key": "no-key"}']) {
        final result = runFirebase(account: account);
        expect(result.exitCode, 3, reason: result.output);
        expect(result.output, contains('The key is no JSON with the private '));
        expect(result.output, isNot(contains('no-key')));
        expect(result.calls, isNot(contains(startsWith('firebase apps:list'))));
        expect(result.filesWithKeys, isEmpty);
      }
    });
  });
}
