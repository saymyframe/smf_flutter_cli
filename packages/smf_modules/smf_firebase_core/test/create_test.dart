@TestOn('vm')
library;

import 'package:file/memory.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_firebase_core/smf_firebase_core.dart';
import 'package:smf_flutter_core/smf_flutter_core.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:test/test.dart';

import 'support/fake_machine.dart';
import 'support/flutterfire.dart';

const _dart = '/sdk/bin/dart';
const _firebase = '/opt/npm/bin/firebase';

/// The script that configures the default flavor with flutterfire, as the
/// steps of the Flutter SDK run it.
const _configure = '$_dart tool/configure_firebase.dart dev';

/// The script that configures the default flavor, as the user types it later.
const _later = 'dart tool/configure_firebase.dart dev';

/// The question whether to configure Firebase now.
const _configureNow = 'Configuring Firebase with flutterfire ($_later), for '
    'firebase_core. Run it now?';

/// The question whether to install the Firebase CLI, with the instructions
/// for doing it by hand.
const _installFirebase = 'Firebase CLI is missing (needed by firebase_core). '
    'Install it with "npm install -g firebase-tools", or see '
    'https://firebase.google.com/docs/cli. Set it up now?';

/// The instructions for logging in to the Firebase CLI.
const _howToLogIn = 'Log in with "firebase login", or on a remote machine, '
    'such as over SSH, with "firebase login --no-localhost".';

/// The question whether to log in to the Firebase CLI.
const _logIn = 'Firebase login is missing (needed by firebase_core). '
    '$_howToLogIn Set it up now?';

/// The question whether to activate flutterfire_cli.
const _flutterfireMissing = 'FlutterFire CLI 1.4.1 or a later 1.x is missing '
    '(needed by firebase_core). Activate it with "dart pub global activate '
    'flutterfire_cli 1.4.1". Set it up now?';

/// The activation of flutterfire_cli.
const _activate = '$_dart pub global activate flutterfire_cli 1.4.1';

/// What the check found of flutterfire_cli with 1.4.0 active.
const _tooOld = 'flutterfire_cli 1.4.0 is active';

/// What the check tells to do with flutterfire_cli 1.4.0 active.
const _replace = 'Activate 1.4.1 in its place with "dart pub global activate '
    'flutterfire_cli 1.4.1".';

/// The question whether to activate flutterfire_cli 1.4.1 in place of 1.4.0,
/// which says so.
const _replaceFlutterfire = 'FlutterFire CLI 1.4.1 or a later 1.x is needed '
    'by firebase_core, but $_tooOld. $_replace Set it up now?';

/// The warning that Firebase is not configured, because of [reason], which
/// tells why the configuration could not run or how it failed.
String _notConfigured(String reason) =>
    'Configuring Firebase with flutterfire is not done, because $reason. Run '
    'it in the app: $_later';

/// How a run ends that left the configuration for later, because of
/// [reason]: after the line of the app, the configuration with its command,
/// and then how to run the app. None of it is a warning.
List<String> _leftForLater(String reason) {
  final step = 'info: One step is left for later. Run it in the app:\n'
      '  Configuring Firebase with flutterfire ($reason):\n'
      '    $_later';
  return [
    'success: Created my_app in /work/my_app.',
    step,
    'info: Then run the app:\n  cd /work/my_app\n  flutter run',
  ];
}

/// How a run ends that left no step for later.
const _nothingLeft = [
  'success: Created my_app in /work/my_app.',
  'info: Run it:\n  cd /work/my_app\n  flutter run',
];

/// What a firebase command in `/bin` that runs the Firebase CLI of another
/// Node.js writes when it cannot find it.
const _noCli = '/bin/firebase: line 2: '
    '/home/me/.nvm/versions/node/v18.20.8/bin/firebase: No such file or '
    'directory';

/// The path of an install script of the Firebase CLI in a command.
final _script = RegExp(r'/[^ ]*/install_firebase_\w+\.sh$');

/// The endpoint of Google that refreshes the access token of the Firebase
/// CLI.
const _tokenUrl = 'https://www.googleapis.com/oauth2/v3/token';

/// The API that lists the Firebase projects.
const _projectsUrl = 'https://firebase.googleapis.com/v1beta1/projects';

/// How `firebase projects:list --debug` of firebase-tools ends when Google
/// rejects the login, shortened: 400 for the refresh token, then 401 for
/// the refresh token in place of an access token.
const _rejected = SmfProcessResult(
  exitCode: 2,
  stdout: '<<< [apiv2][status] POST $_tokenUrl 400\n'
      '<<< [apiv2][status] GET $_projectsUrl 401\n\n'
      'Error: Failed to list Firebase projects. See firebase-debug.log for '
      'more info.\n',
);

/// How `firebase projects:list --debug` ends when no request reaches
/// Google, shortened.
const _offline = SmfProcessResult(
  exitCode: 2,
  stdout: '*** [apiv2] error from fetch($_tokenUrl, {"method":"POST"}): '
      'FetchError: request to $_tokenUrl failed, reason: getaddrinfo '
      'ENOTFOUND www.googleapis.com\n'
      'Authentication Error: Your credentials are no longer valid. Please run '
      'firebase login --reauth\n\n'
      'Error: Failed to list Firebase projects. See firebase-debug.log for '
      'more info.\n',
);

/// A machine with a Flutter SDK, bash and Ruby with xcodeproj 1.27.0, or
/// without the gem unless [xcodeproj], on which `smf create` runs in a
/// terminal; the app goes to `/work/my_app`. It runs macOS unless
/// [operatingSystem] says otherwise.
///
/// The Firebase CLI is missing until the install script puts `firebase`
/// into `/opt/npm/bin`, unless the machine has an [expiredLogin] or is
/// [offline]. `firebase login`, with `--no-localhost` or not, logs in unless
/// it exits with [loginCode], and keeps a login that the Firebase CLI has
/// without `--reauth`, as firebase-tools does. With an [expiredLogin], the
/// Firebase CLI has an account whose login Google rejects until `firebase
/// login --reauth`. `firebase projects:list` fails as without a network when
/// the machine is [offline], and lists no project otherwise.
///
/// flutterfire_cli is not active, or in version [flutterfire], until `dart
/// pub global activate` activates flutterfire_cli 1.4.1. `flutterfire
/// configure` exits with [configureCode], and every other command succeeds.
/// The environment variables of the run are [variables] and the `PATH`.
///
/// With [brokenFirebase], a firebase command that does not run is in `/bin`
/// on the `PATH`, as a command that runs the Firebase CLI of another
/// Node.js does.
final class _Machine {
  _Machine({
    List<bool> confirmations = const [],
    this.hasTerminal = true,
    this.loginCode = 0,
    this.xcodeproj = true,
    this.flutterfire,
    this.operatingSystem = HostOperatingSystem.macos,
    this.configureCode = 0,
    this.variables = const {},
    this.brokenFirebase = false,
    this.expiredLogin = false,
    this.offline = false,
  })  : _loggedIn = expiredLogin || offline,
        _expired = expiredLogin {
    files.directory('/sdk/bin/cache/dart-sdk').createSync(recursive: true);
    files.file('/sdk/bin/cache/flutter.version.json').writeAsStringSync(
          '{"flutterVersion": "3.44.2", "dartSdkVersion": "3.12.2"}',
        );
    for (final tool in [
      '/sdk/bin/flutter',
      _dart,
      '/bin/bash',
      '/bin/ruby',
      if (brokenFirebase) '/bin/firebase',
      if (_loggedIn) _firebase,
    ]) {
      files.file(tool).createSync(recursive: true);
    }
    files.directory('/work').createSync();
    files.currentDirectory = '/work';
    fake = FakeMachine(
      operatingSystem: operatingSystem,
      reply: _reply,
      confirmations: confirmations,
    );
  }

  final files = MemoryFileSystem.test();
  final bool hasTerminal;
  final int loginCode;
  final bool xcodeproj;
  final String? flutterfire;
  final HostOperatingSystem operatingSystem;
  final int configureCode;
  final Map<String, String> variables;
  final bool brokenFirebase;
  final bool expiredLogin;
  final bool offline;
  late final FakeMachine fake;
  bool _loggedIn;
  bool _expired;
  var _activated = false;

  SmfProcessResult _reply(Call call) {
    final line = call.line;
    if (line.startsWith('/bin/firebase ')) {
      return const SmfProcessResult(exitCode: 127, stderr: '$_noCli\n');
    }
    if (_script.hasMatch(line)) {
      files.file(_firebase).createSync(recursive: true);
      return const SmfProcessResult(
        exitCode: 0,
        stdout: 'smf-bin-dir=/opt/npm/bin\nsmf-bin-dir=/opt/node/bin\n',
      );
    }
    if (line == '$_firebase login:list --json') {
      return SmfProcessResult(
        exitCode: 0,
        stdout: _loggedIn
            ? '{"status": "success", "result": [{"user": {}}]}'
            : '{"status": "success"}',
      );
    }
    if (line == '$_firebase projects:list --debug') {
      if (offline) return _offline;
      if (_expired) return _rejected;
      return const SmfProcessResult(
        exitCode: 0,
        stdout: 'No projects found.\n',
      );
    }
    if (call.executable == _firebase && call.arguments.first == 'login') {
      if (_loggedIn && !call.arguments.contains('--reauth')) {
        return const SmfProcessResult(exitCode: 0);
      }
      if (loginCode == 0) {
        _loggedIn = true;
        _expired = false;
      }
      return SmfProcessResult(exitCode: loginCode);
    }
    if (line == '$_dart pub global list') {
      final active = _activated ? '1.4.1' : flutterfire;
      return SmfProcessResult(
        exitCode: 0,
        stdout: 'melos 7.5.1\n'
            '${active == null ? '' : 'flutterfire_cli $active\n'}',
      );
    }
    if (line == _activate) {
      _activated = true;
    }
    if (line.startsWith("/bin/ruby -e require 'xcodeproj'")) {
      return xcodeproj
          ? const SmfProcessResult(exitCode: 0, stdout: '1.27.0')
          : const SmfProcessResult(
              exitCode: 1,
              stderr: 'cannot load such file -- xcodeproj (LoadError)',
            );
    }
    if (line == _configure) return SmfProcessResult(exitCode: configureCode);
    return const SmfProcessResult(exitCode: 0);
  }

  /// Runs `smf create <name> -m firebase_core --org <org>` with [options].
  Future<int> create([
    List<String> options = const [],
    String org = 'com.example',
    String name = 'my_app',
  ]) =>
      runSmf(
        [
          'create',
          name,
          '-m',
          'firebase_core',
          '--org',
          org,
          ...options,
        ],
        modules: const [FlutterCoreModule(), FirebaseCoreModule()],
        hostFor: ({required verbose}) => SmfHost(
          prompter: fake.prompter,
          processRunner: fake.processRunner,
          logger: fake.logger,
          fileSystem: files,
          environmentVariables: {
            ...variables,
            'PATH': [
              '/sdk/bin',
              '/bin',
              // Where the Firebase CLI of a machine with an account is.
              if (expiredLogin || offline) '/opt/npm/bin',
            ].join(':'),
          },
          operatingSystem: operatingSystem,
          hasTerminal: hasTerminal,
        ),
      );

  /// The commands that ran but those of the Flutter SDK after generation.
  List<String> get checks => [
        for (final call in fake.calls)
          if (!call.line.startsWith('/sdk/bin/flutter') &&
              !call.line.startsWith('$_dart fix') &&
              !call.line.startsWith('$_dart format'))
            call.line.replaceFirst(_script, '<script>'),
      ];

  /// The warnings that the run printed.
  List<String> get warnings => _reports('warn: ');

  /// The errors that the run printed.
  List<String> get errors => _reports('error: ');

  /// The end of what the run printed, from the line of the app, each
  /// message after its level.
  List<String> get end => fake.reports
      .skipWhile((report) => !report.startsWith('success: '))
      .toList();

  /// What the run printed as information, such as the lines of `--explain`.
  List<String> get infos => _reports('info: ');

  List<String> _reports(String kind) => [
        for (final report in fake.reports)
          if (report.startsWith(kind)) report.substring(kind.length),
      ];
}

void main() {
  group('an org whose ids flutterfire refuses, such as my-company', () {
    // Its Android application id has an underscore in its first part.
    const refused = 'my_company.my_app.dev';

    test(
        'leaves out firebase_core before the machine is checked, so that no '
        'app with Firebase that flutterfire cannot configure is generated',
        () async {
      // A user who would set up everything that the checks ask for.
      final machine = _Machine(confirmations: [true, true, true, true]);

      final code = await machine.create(const [], 'my-company');

      expect(
        code,
        SmfExitCodes.success,
        reason: machine.fake.reports.join('\n'),
      );
      expect(
        machine.warnings,
        contains(
          allOf(
            startsWith('Leaving out firebase_core: '),
            contains(refused),
            contains('another org'),
          ),
        ),
      );
      // Nothing of Firebase is checked, set up or run.
      expect(machine.fake.questions, isEmpty);
      expect(machine.checks, isEmpty);
      expect(
        machine.files
            .file('/work/my_app/${FirebaseCoreModule.configureScript}')
            .existsSync(),
        isFalse,
      );
    });

    test('stops a run with --strict before anything is checked or written',
        () async {
      // Without a terminal, which would offer to set up the machine.
      final machine = _Machine(hasTerminal: false);

      final code = await machine.create(const ['--strict'], 'my-company');

      expect(code, SmfExitCodes.generationFailed);
      expect(machine.errors, contains(contains(refused)));
      expect(machine.checks, isEmpty);
      expect(machine.files.directory('/work/my_app').existsSync(), isFalse);
    });

    test('stops --explain with --strict too', () async {
      final machine = _Machine();

      final code = await machine.create(
        const ['--explain', '--strict'],
        'my-company',
      );

      expect(code, SmfExitCodes.generationFailed);
      expect(machine.errors, contains(contains(refused)));
    });

    test(
        'leaves out firebase_core exactly when flutterfire would refuse the id '
        'of a flavor, whatever the org and the name of the app', () async {
      // Each has a part of a shape that a rule of flutterfire is about.
      final apps = [
        for (final org in [
          'com.example',
          'com.my-company',
          'io.my_company',
          'x1.y2',
          'com.a--b',
          'com.${'a' * 63}',
          'my-company',
          'my_company',
          'My Company',
          'com.acme-',
          'com.acme_',
          'com.acme ',
          'com.${'a' * 64}',
        ])
          (org: org, name: 'my_app'),
        // A part of the name of the app is a part of the ids too.
        (org: 'com.example', name: 'a' * 63),
        (org: 'com.example', name: 'a' * 64),
      ];
      final mismatches = <String>[];
      for (final (:org, :name) in apps) {
        final machine = _Machine();

        final code = await machine.create(const ['--explain'], org, name);

        expect(code, SmfExitCodes.success, reason: '$org, $name');
        // The ids that smf create gives the app, as --explain prints them.
        String idOf(String label) => machine.infos
            .singleWhere((line) => line.startsWith('  $label: '))
            .substring(label.length + 4);
        final identity = AppIdentity(
          platforms: const ['android', 'ios'],
          androidApplicationId: idOf('Android application id'),
          iosBundleId: idOf('iOS bundle id'),
          androidNamespace: idOf('Android application id'),
        );
        final refusedByFlutterfire = AppEntryRole.flavors.any(
          (flavor) =>
              !FlutterfireIds.takesAndroidPackageName(
                flavor.applicationIdIn(identity),
              ) ||
              !FlutterfireIds.takesIosBundleId(flavor.bundleIdIn(identity)),
        );
        final leftOut = machine.warnings.any(
          (warning) => warning.startsWith('Leaving out firebase_core: '),
        );
        if (leftOut != refusedByFlutterfire) {
          mismatches.add(
            '$org, $name (${identity.androidApplicationId}, '
            '${identity.iosBundleId}): flutterfire '
            '${refusedByFlutterfire ? 'refuses' : 'takes'} it, and '
            'firebase_core is ${leftOut ? '' : 'not '}left out',
          );
        }
      }
      expect(mismatches, isEmpty);
    });
  });

  test(
      'a user who declines to install the CLIs gets no installation, but '
      'instructions, and the app', () async {
    final machine = _Machine(confirmations: [false, false]);

    final code = await machine.create();

    expect(code, SmfExitCodes.success, reason: machine.fake.reports.join('\n'));
    // Each is asked once: no is no. flutterfire configure would fail without
    // them, so it is not asked about.
    expect(machine.fake.questions, [
      _installFirebase,
      _flutterfireMissing,
    ]);
    expect(machine.checks, [
      '$_dart pub global list',
      "/bin/ruby -e require 'xcodeproj'; print Xcodeproj::VERSION",
    ]);
    expect(machine.warnings, [
      contains('Firebase CLI is missing. Install it with "npm install -g '
          'firebase-tools"'),
      contains('Firebase login is missing. Install the Firebase CLI, then log '
          'in with "firebase login", or on a remote machine, such as over SSH, '
          'with "firebase login --no-localhost".'),
      contains('FlutterFire CLI 1.4.1 or a later 1.x is missing. Activate it '
          'with "dart pub global activate flutterfire_cli 1.4.1".'),
      _notConfigured(
        'Firebase CLI, Firebase login and FlutterFire CLI 1.4.1 or a later '
        '1.x are missing',
      ),
    ]);
    // The configuration could not run, so it is no step that the run left
    // for later.
    expect(machine.end, _nothingLeft);
    expect(
      machine.files
          .file('/work/my_app/lib/firebase_options_dev.dart')
          .existsSync(),
      isTrue,
    );
  });

  test(
      'a user who agrees gets the Firebase CLI, a login and the FlutterFire '
      'CLI, each checked again after the one before', () async {
    final machine = _Machine(confirmations: [true, true, true, true]);

    final code = await machine.create();

    expect(code, SmfExitCodes.success, reason: machine.fake.reports.join('\n'));
    expect(machine.fake.questions, [
      _installFirebase,
      _logIn,
      _flutterfireMissing,
      _configureNow,
    ]);
    expect(machine.checks, [
      '$_dart pub global list',
      "/bin/ruby -e require 'xcodeproj'; print Xcodeproj::VERSION",
      '/bin/bash <script>',
      // The Firebase CLI is checked again after its installation.
      '$_firebase --version',
      // The login is checked once the Firebase CLI is there.
      '$_firebase login:list --json',
      // Whether to log in again.
      '$_firebase login:list --json',
      '$_firebase login',
      '$_firebase login:list --json',
      // Google accepts the new login.
      '$_firebase projects:list --debug',
      '$_dart pub global list',
      _activate,
      '$_dart pub global list',
      // The last step of the app, which no step of the module continues.
      _configure,
    ]);
    final login = machine.fake.calls.firstWhere(
      (call) => call.line == '$_firebase login',
    );
    expect(login.interactive, isTrue);
    // The Firebase CLI runs on the Node.js that the script found.
    expect(
      login.environment['PATH'],
      startsWith('/sdk/bin:/opt/npm/bin:/opt/node/bin:'),
    );
    expect(machine.warnings, isEmpty);

    // After flutter pub get, in the temporary directory of the app, with the
    // terminal, and with the Firebase CLI on the PATH.
    final calls = machine.fake.calls;
    final configure = calls.singleWhere((call) => call.line == _configure);
    final pubGet = calls.indexWhere(
      (call) => call.line == '/sdk/bin/flutter pub get',
    );
    expect(calls.indexOf(configure), greaterThan(pubGet));
    expect(configure.interactive, isTrue);
    expect(configure.workingDirectory, endsWith('/my_app'));
    expect(configure.workingDirectory, isNot('/work/my_app'));
    expect(configure.environment['PATH'], contains('/opt/npm/bin'));
  });

  test(
      'a user who leaves the configuration for later gets it for later, as '
      'the README of the app gives it', () async {
    final machine = _Machine(confirmations: [true, true, true, false]);

    final code = await machine.create();

    expect(code, SmfExitCodes.success, reason: machine.fake.reports.join('\n'));
    expect(machine.fake.questions.last, _configureNow);
    expect(machine.fake.questions, hasLength(4));
    expect(machine.checks, isNot(contains(_configure)));
    // The user chose it, so nothing warns.
    expect(machine.warnings, isEmpty);
    expect(machine.end, _leftForLater('you chose to run it later'));
    expect(
      machine.files.file('/work/my_app/README.md').readAsStringSync(),
      contains('dart tool/configure_firebase.dart staging --project=<id>\n'),
    );
  });

  test('a configuration that fails is left for later', () async {
    final machine = _Machine(
      confirmations: [true, true, true, true],
      configureCode: 1,
    );

    final code = await machine.create();

    expect(code, SmfExitCodes.success, reason: machine.fake.reports.join('\n'));
    expect(machine.checks, contains(_configure));
    expect(machine.warnings, [
      equals(
        'The step "Configuring Firebase with flutterfire" failed: it exited '
        'with code 1',
      ),
      _notConfigured('it exited with code 1'),
    ]);
    expect(machine.end, _nothingLeft);
  });

  test(
      'a login that fails leaves the login missing, with how the login '
      'ended', () async {
    final machine = _Machine(confirmations: [true, true, false], loginCode: 1);

    final code = await machine.create();

    expect(code, SmfExitCodes.success, reason: machine.fake.reports.join('\n'));
    expect(machine.checks, [
      '$_dart pub global list',
      "/bin/ruby -e require 'xcodeproj'; print Xcodeproj::VERSION",
      '/bin/bash <script>',
      '$_firebase --version',
      '$_firebase login:list --json',
      '$_firebase login:list --json',
      '$_firebase login',
      '$_dart pub global list',
    ]);
    // The check found no login, and the login failed; the check itself
    // did not fail.
    expect(machine.warnings, [
      endsWith(
        'Firebase login is missing. $_howToLogIn Setting it up failed: '
        '"firebase login" exited with code 1.',
      ),
      contains('FlutterFire CLI 1.4.1 or a later 1.x is missing.'),
      _notConfigured(
        'Firebase login and FlutterFire CLI 1.4.1 or a later 1.x are missing',
      ),
    ]);
  });

  test(
      'a Mac without the gem xcodeproj leaves the configuration for later '
      'without asking', () async {
    final machine =
        _Machine(confirmations: [true, true, true], xcodeproj: false);

    final code = await machine.create();

    expect(code, SmfExitCodes.success, reason: machine.fake.reports.join('\n'));
    expect(machine.fake.questions, hasLength(3));
    expect(machine.checks, isNot(contains(_configure)));
    expect(machine.warnings, [
      contains('Xcode project tools of flutterfire is missing. flutterfire '
          'configure changes the Xcode project with the Ruby gem xcodeproj'),
      _notConfigured('Xcode project tools of flutterfire is missing'),
    ]);
  });

  test(
      'elsewhere than on macOS, flutterfire configure runs without the tools '
      'of Xcode, and the Xcode project is left for a Mac', () async {
    final machine = _Machine(
      confirmations: [true, true, true, true],
      operatingSystem: HostOperatingSystem.linux,
    );

    final code = await machine.create();

    expect(code, SmfExitCodes.success, reason: machine.fake.reports.join('\n'));
    expect(machine.fake.questions.last, _configureNow);
    expect(machine.checks, [
      '$_dart pub global list',
      '/bin/bash <script>',
      '$_firebase --version',
      '$_firebase login:list --json',
      '$_firebase login:list --json',
      '$_firebase login',
      '$_firebase login:list --json',
      '$_firebase projects:list --debug',
      '$_dart pub global list',
      _activate,
      '$_dart pub global list',
      _configure,
    ]);
    expect(machine.warnings, [
      contains('Setup of the Xcode project on a Mac is needed, but this '
          'machine is not a Mac. flutterfire configure changes the Xcode '
          'project only on macOS.'),
    ]);
  });

  group('with a firebase command that does not run', () {
    // How the command ended, before the instructions for a missing one.
    const why = '"firebase --version" exited with code 127: $_noCli. Install '
        'it with "npm install -g firebase-tools", or see '
        'https://firebase.google.com/docs/cli.';
    const installAgain = 'Firebase CLI is needed by firebase_core, but '
        '/bin/firebase does not run. $why Set it up now?';

    test(
        'a user who agrees gets the Firebase CLI again, which runs, and is '
        'told why', () async {
      final machine = _Machine(
        confirmations: [true, true, true, true],
        brokenFirebase: true,
      );

      final code = await machine.create();

      expect(
        code,
        SmfExitCodes.success,
        reason: machine.fake.reports.join('\n'),
      );
      expect(machine.fake.questions, [
        installAgain,
        _logIn,
        _flutterfireMissing,
        _configureNow,
      ]);
      expect(
        machine.checks,
        containsAllInOrder([
          '/bin/firebase --version',
          '/bin/firebase login:list --json',
          '/bin/bash <script>',
          // The one it installed comes first on the PATH.
          '$_firebase --version',
          '$_firebase login:list --json',
          '$_firebase login',
          _configure,
        ]),
      );
      expect(machine.warnings, isEmpty);
    });

    test('a user who declines gets the reason in the warnings', () async {
      final machine = _Machine(
        confirmations: [false, false],
        brokenFirebase: true,
      );

      final code = await machine.create();

      expect(
        code,
        SmfExitCodes.success,
        reason: machine.fake.reports.join('\n'),
      );
      expect(machine.warnings, [
        endsWith(
          'Firebase CLI is needed, but /bin/firebase does not run. $why',
        ),
        endsWith(
          'Firebase login is needed, but the Firebase CLI does not run. '
          'Install the Firebase CLI, then log in with "firebase login", or on '
          'a remote machine, such as over SSH, with "firebase login '
          '--no-localhost".',
        ),
        contains('FlutterFire CLI 1.4.1 or a later 1.x is missing.'),
        _notConfigured(
          'FlutterFire CLI 1.4.1 or a later 1.x is missing, and Firebase CLI '
          'is needed, but /bin/firebase does not run, and Firebase login is '
          'needed, but the Firebase CLI does not run',
        ),
      ]);
    });
  });

  test(
      'over SSH, a user who agrees to log in logs in with --no-localhost, '
      'and is asked as anywhere else', () async {
    final machine = _Machine(
      confirmations: [true, true, true, true],
      operatingSystem: HostOperatingSystem.linux,
      variables: {'SSH_CONNECTION': '10.0.0.2 51234 10.0.0.1 22'},
    );

    final code = await machine.create();

    expect(code, SmfExitCodes.success, reason: machine.fake.reports.join('\n'));
    expect(machine.fake.questions.take(2), [_installFirebase, _logIn]);
    expect(
      machine.checks,
      containsAllInOrder([
        '$_firebase login:list --json',
        '$_firebase login --no-localhost',
        '$_firebase login:list --json',
        _configure,
      ]),
    );
    expect(machine.checks, isNot(contains('$_firebase login')));
    final login = machine.fake.calls.firstWhere(
      (call) => call.line == '$_firebase login --no-localhost',
    );
    expect(login.interactive, isTrue);
  });

  test(
      'over SSH, a login that the user stops at the authorization code '
      'leaves the login missing, and Firebase configured later', () async {
    // The Firebase CLI ends its login with code 2 on Ctrl-C at the prompt
    // for the code.
    final machine = _Machine(
      confirmations: [true, true, true],
      operatingSystem: HostOperatingSystem.linux,
      variables: {'SSH_CONNECTION': '10.0.0.2 51234 10.0.0.1 22'},
      loginCode: 2,
    );

    final code = await machine.create();

    expect(code, SmfExitCodes.success, reason: machine.fake.reports.join('\n'));
    expect(machine.warnings, [
      endsWith(
        'Firebase login is missing. $_howToLogIn Setting it up failed: '
        '"firebase login --no-localhost" exited with code 2.',
      ),
      contains('Setup of the Xcode project on a Mac is needed'),
      _notConfigured('Firebase login is missing'),
    ]);
  });

  group('with a login that Google no longer accepts', () {
    const found = 'the login has expired or is no longer valid';
    const expired = 'Firebase login is needed, but $found';
    const logInAgain = 'Log in again with "firebase login --reauth", or on a '
        'remote machine, such as over SSH, with "firebase login --reauth '
        '--no-localhost".';

    /// The question whether to log in again.
    const logInAgainNow = 'Firebase login is needed by firebase_core, but '
        '$found. $logInAgain Set it up now?';

    test(
        'a user who agrees logs in again with --reauth, and gets Firebase '
        'configured', () async {
      final machine = _Machine(
        confirmations: [true, true],
        expiredLogin: true,
        flutterfire: '1.4.1',
      );

      final code = await machine.create();

      expect(
        code,
        SmfExitCodes.success,
        reason: machine.fake.reports.join('\n'),
      );
      expect(machine.fake.questions, [logInAgainNow, _configureNow]);
      expect(machine.checks, [
        '$_firebase --version',
        '$_firebase login:list --json',
        // Google rejects the login that login:list reports.
        '$_firebase projects:list --debug',
        '$_dart pub global list',
        "/bin/ruby -e require 'xcodeproj'; print Xcodeproj::VERSION",
        '$_firebase login:list --json',
        // firebase login would keep the login it has.
        '$_firebase login --reauth',
        '$_firebase login:list --json',
        '$_firebase projects:list --debug',
        _configure,
      ]);
      final login = machine.fake.calls.singleWhere(
        (call) => call.line == '$_firebase login --reauth',
      );
      expect(login.interactive, isTrue);
      expect(machine.warnings, isEmpty);
    });

    test(
        'a user who declines gets the reason and how to log in again, and '
        'Firebase configured later', () async {
      final machine = _Machine(
        confirmations: [false],
        expiredLogin: true,
        flutterfire: '1.4.1',
      );

      final code = await machine.create();

      expect(
        code,
        SmfExitCodes.success,
        reason: machine.fake.reports.join('\n'),
      );
      expect(machine.fake.questions, [logInAgainNow]);
      expect(machine.checks, isNot(contains(startsWith('$_firebase login '))));
      expect(machine.checks, isNot(contains(_configure)));
      expect(machine.warnings, [
        endsWith('$expired. $logInAgain'),
        _notConfigured(expired),
      ]);
    });

    test(
        'over SSH, a user who agrees logs in again with --reauth '
        '--no-localhost, and is asked as anywhere else', () async {
      final machine = _Machine(
        confirmations: [true, true],
        expiredLogin: true,
        flutterfire: '1.4.1',
        operatingSystem: HostOperatingSystem.linux,
        variables: {'SSH_TTY': '/dev/pts/0'},
      );

      final code = await machine.create();

      expect(
        code,
        SmfExitCodes.success,
        reason: machine.fake.reports.join('\n'),
      );
      expect(machine.fake.questions, [logInAgainNow, _configureNow]);
      expect(
        machine.checks,
        containsAllInOrder([
          '$_firebase projects:list --debug',
          '$_firebase login:list --json',
          '$_firebase login --reauth --no-localhost',
          '$_firebase projects:list --debug',
          _configure,
        ]),
      );
      expect(machine.checks, isNot(contains('$_firebase login --reauth')));
    });

    test('--explain shows that the login has expired, and changes nothing',
        () async {
      final machine = _Machine(expiredLogin: true, flutterfire: '1.4.1');

      final code = await machine.create(['--explain']);

      expect(
        code,
        SmfExitCodes.success,
        reason: machine.fake.reports.join('\n'),
      );
      expect(
        machine.infos,
        containsAllInOrder([
          '  ✓ Firebase CLI (for firebase_core)',
          '  ✗ Firebase login (for firebase_core): $found',
          '    $logInAgain',
          '    An interactive run offers to set it up.',
          '  ✓ FlutterFire CLI 1.4.1 or a later 1.x (for firebase_core)',
        ]),
      );
      expect(machine.fake.questions, isEmpty);
      expect(machine.checks, isNot(contains(startsWith('$_firebase login '))));
      expect(machine.files.directory('/work/my_app').existsSync(), isFalse);
    });
  });

  test(
      'without a network, the login could not be checked, and Firebase is '
      'configured later without a question about the login', () async {
    const unchecked = 'Firebase login could not be checked: "firebase '
        'projects:list --debug" exited with code 2:\n'
        'Failed to list Firebase projects.\n'
        'request to https://www.googleapis.com/oauth2/v3/token failed, reason: '
        'getaddrinfo ENOTFOUND www.googleapis.com';
    final machine = _Machine(offline: true, flutterfire: '1.4.1');

    final code = await machine.create();

    expect(code, SmfExitCodes.success, reason: machine.fake.reports.join('\n'));
    expect(machine.fake.questions, isEmpty);
    expect(machine.checks, isNot(contains(startsWith('$_firebase login '))));
    expect(machine.warnings, [
      endsWith(unchecked),
      _notConfigured('Firebase login could not be checked'),
    ]);

    final explained = _Machine(offline: true, flutterfire: '1.4.1');
    await explained.create(['--explain']);
    expect(
      explained.infos,
      contains(
        stringContainsInOrder([
          'Firebase login (for firebase_core) could not be checked:',
          '"firebase projects:list --debug" exited with code 2:',
          'Failed to list Firebase projects.',
          'request to https://www.googleapis.com/oauth2/v3/token failed,',
          'reason: getaddrinfo ENOTFOUND www.googleapis.com',
        ]),
      ),
    );
  });

  test('a run that skips external setup installs nothing and asks nothing',
      () async {
    final machine = _Machine();

    final code = await machine.create(['--skip-external-setup']);

    expect(code, SmfExitCodes.success, reason: machine.fake.reports.join('\n'));
    expect(machine.fake.questions, isEmpty);
    expect(machine.checks, [
      '$_dart pub global list',
      "/bin/ruby -e require 'xcodeproj'; print Xcodeproj::VERSION",
    ]);
    // Only the checks warn. The reason names what configure needs too, for
    // when the user runs it.
    expect(machine.warnings, List.filled(3, contains('is missing.')));
    expect(
      machine.end,
      _leftForLater(
        'the run skips external setup, and Firebase CLI, Firebase login and '
        'FlutterFire CLI 1.4.1 or a later 1.x are missing',
      ),
    );
  });

  test('a run without a terminal prints the command to configure Firebase',
      () async {
    final machine = _Machine(hasTerminal: false);

    final code = await machine.create();

    expect(code, SmfExitCodes.success, reason: machine.fake.reports.join('\n'));
    expect(machine.fake.questions, isEmpty);
    expect(machine.warnings, List.filled(3, contains('is missing.')));
    expect(
      machine.end,
      _leftForLater(
        'the run cannot ask the user, and Firebase CLI, Firebase login and '
        'FlutterFire CLI 1.4.1 or a later 1.x are missing',
      ),
    );
    expect(machine.checks, isNot(contains(_configure)));
  });

  group('with flutterfire_cli 1.4.0 active', () {
    test(
        'a user who agrees gets 1.4.1 in its place, and Firebase configured '
        'with it', () async {
      final machine = _Machine(
        confirmations: [true, true, true, true],
        flutterfire: '1.4.0',
      );

      final code = await machine.create();

      expect(
        code,
        SmfExitCodes.success,
        reason: machine.fake.reports.join('\n'),
      );
      expect(machine.fake.questions, [
        _installFirebase,
        _logIn,
        _replaceFlutterfire,
        _configureNow,
      ]);
      expect(
        machine.checks,
        containsAllInOrder([
          '$_dart pub global list',
          _activate,
          '$_dart pub global list',
          _configure,
        ]),
      );
      expect(machine.warnings, isEmpty);
    });

    test(
        'a user who keeps it gets the configuration for later, with the '
        'reason', () async {
      final machine = _Machine(
        confirmations: [true, true, false],
        flutterfire: '1.4.0',
      );

      final code = await machine.create();

      expect(
        code,
        SmfExitCodes.success,
        reason: machine.fake.reports.join('\n'),
      );
      expect(machine.fake.questions.last, _replaceFlutterfire);
      expect(machine.checks, isNot(contains(_activate)));
      expect(machine.checks, isNot(contains(_configure)));
      expect(machine.warnings, [
        contains(
          'FlutterFire CLI 1.4.1 or a later 1.x is needed, but $_tooOld. '
          '$_replace',
        ),
        _notConfigured(
          'FlutterFire CLI 1.4.1 or a later 1.x is needed, but $_tooOld',
        ),
      ]);
    });
  });

  test(
      'with flutterfire_cli 2.0.0 active, a run asks nothing about it, keeps '
      'it and leaves the configuration for later', () async {
    final machine = _Machine(
      confirmations: [true, true],
      flutterfire: '2.0.0',
    );

    final code = await machine.create();

    expect(code, SmfExitCodes.success, reason: machine.fake.reports.join('\n'));
    expect(machine.fake.questions, [
      _installFirebase,
      _logIn,
    ]);
    expect(machine.checks, isNot(contains(_activate)));
    expect(machine.checks, isNot(contains(_configure)));
    expect(machine.warnings, [
      contains('FlutterFire CLI 1.4.1 or a later 1.x is needed, but '
          'flutterfire_cli 2.0.0 is active. SMF does not replace a newer '
          'major version, which other apps may need. To use 1.4.1, activate '
          'it with "dart pub global activate flutterfire_cli 1.4.1".'),
      _notConfigured(
        'FlutterFire CLI 1.4.1 or a later 1.x is needed, but flutterfire_cli '
        '2.0.0 is active',
      ),
    ]);
  });

  test(
      '--explain shows that flutterfire_cli 1.4.0 is active in place of 1.4.1 '
      'or a later 1.x, and changes nothing', () async {
    const check = 'FlutterFire CLI 1.4.1 or a later 1.x (for firebase_core)';
    for (final (active, lines) in [
      (
        '1.4.0',
        [
          '  ✗ $check: $_tooOld',
          '    $_replace',
          '    An interactive run offers to set it up.',
        ]
      ),
      ('1.4.1', ['  ✓ $check']),
    ]) {
      final machine = _Machine(flutterfire: active);

      final code = await machine.create(['--explain']);

      expect(
        code,
        SmfExitCodes.success,
        reason: machine.fake.reports.join('\n'),
      );
      expect(machine.infos, containsAllInOrder(lines), reason: active);
      expect(machine.fake.questions, isEmpty);
      expect(machine.checks, isNot(contains(_activate)));
      expect(machine.files.directory('/work/my_app').existsSync(), isFalse);
    }
  });
}
