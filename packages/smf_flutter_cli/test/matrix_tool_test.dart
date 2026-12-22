// Tests --add-app-tests of tool/matrix.dart, which CI runs in the jobs
// that start an app with every module on a device: with --app, the tool
// adds the start check to the app that --create --app generated as the app
// of that name, with the probes of the tests of the app, the files that
// those tests generate for it, and their dev dependencies, which it adds
// with flutter. A command that stands in for flutter is first on the path
// of the tool here, so the tests need no Flutter SDK.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:smf_flutter_cli/matrix.dart';
import 'package:smf_flutter_cli/matrix_app_tests.dart';
import 'package:smf_flutter_cli/smf_flutter_cli.dart';
import 'package:test/test.dart';

/// Writes a command that stands in for `flutter` into [bin]: it writes its
/// arguments and its working directory to `calls.log` next to it, and
/// succeeds. On Windows it is a batch file, `flutter.bat`, as in a Flutter
/// SDK there.
void _fakeFlutter(String bin) {
  Directory(bin).createSync(recursive: true);
  if (Platform.isWindows) {
    File(p.join(bin, 'flutter.bat')).writeAsStringSync(
      '@echo off\r\n>> "%~dp0calls.log" echo flutter %* in %CD%\r\n',
    );
    return;
  }
  final file = File(p.join(bin, 'flutter'))
    ..writeAsStringSync(
      '#!/bin/sh\n'
      'echo "flutter \$* in \$PWD" >> "${p.join(bin, 'calls.log')}"\n',
    );
  Process.runSync('chmod', ['+x', file.path]);
}

/// The directory [path] with links resolved, as the stand-in for flutter
/// names its working directory: the shell of macOS resolves them, and
/// Windows may name a directory by its short name, such as `RUNNER~1`.
String _resolved(String path) => Directory(path).resolveSymbolicLinksSync();

void main() {
  late Directory temp;
  late String kernel;
  late String packages;
  late String bin;
  late List<MatrixAppTest> appTests;

  // The kernel of the tool, compiled once for the runs of the tests.
  setUpAll(() async {
    temp = Directory.systemTemp.createTempSync('matrix_tool_');
    kernel = p.join(temp.path, 'matrix.dill');
    bin = p.join(temp.path, 'bin');
    _fakeFlutter(bin);
    packages = (await Isolate.packageConfig)!.toFilePath();
    appTests = (await smfAppTests()).tests;
    final result = await Process.run(Platform.resolvedExecutable, [
      'compile',
      'kernel',
      '--packages=$packages',
      p.join('tool', 'matrix.dart'),
      '-o',
      kernel,
    ]);
    if (result.exitCode != 0) {
      throw StateError('The tool does not compile: ${result.stderr}');
    }
  });
  tearDownAll(() => temp.deleteSync(recursive: true));

  /// Runs the tool with the stand-in for flutter before the commands of
  /// the machine on its path, in a job of GitHub Actions with
  /// [githubActions], and outside one otherwise, wherever the test runs.
  Future<ProcessResult> run(
    List<String> arguments, {
    bool githubActions = false,
  }) {
    // The name of the variable as the machine has it: `Path` on Windows.
    final path = Platform.environment.keys.firstWhere(
      (name) => name.toUpperCase() == 'PATH',
      orElse: () => 'PATH',
    );
    final separator = Platform.isWindows ? ';' : ':';
    return Process.run(
      Platform.resolvedExecutable,
      ['--packages=$packages', kernel, ...arguments],
      environment: {
        path: '$bin$separator${Platform.environment[path] ?? ''}',
        'GITHUB_ACTIONS': '$githubActions',
      },
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );
  }

  /// What the tool ran flutter with, and where, since [clearCalls].
  List<String> calls() {
    final log = File(p.join(bin, 'calls.log'));
    return log.existsSync() ? log.readAsLinesSync() : const [];
  }

  /// Forgets the calls of flutter so far.
  void clearCalls() {
    final log = File(p.join(bin, 'calls.log'));
    if (log.existsSync()) log.deleteSync();
  }

  /// The directory of a new app of `smf create` whose package is
  /// start_app, as far as the tool reads it.
  String newApp() {
    final app = temp.createTempSync('start_app_');
    File(p.join(app.path, 'pubspec.yaml')).writeAsStringSync(
      'name: start_app\n',
    );
    return app.path;
  }

  /// The text of the file at [path] of the app in [app].
  String read(String app, String path) =>
      File(p.joinAll([app, ...path.split('/')])).readAsStringSync();

  /// The app test whose files are in the directory [name].
  MatrixAppTest named(String name) =>
      appTests.singleWhere((test) => p.basename(test.directory) == name);

  test(
    'with --app, adds the start check to the app with every module of '
    'that name, one without the modules whose steps need an external '
    'service with --without-external-steps, with the probes of the tests '
    'of the app, the files that they generate for it and their dev '
    'dependencies',
    () async {
      final generated = <bool, Map<String, String>>{};
      for (final withoutExternalSteps in [true, false]) {
        final (:apps, :failed) = await everyModuleAppsOf(
          smfModules,
          withoutExternalSteps: withoutExternalSteps,
        );
        expect(failed, isEmpty);
        final matrixApp = apps.last;
        final app = newApp();
        clearCalls();

        final result = await run([
          '--add-app-tests',
          if (withoutExternalSteps) '--without-external-steps',
          '--app',
          matrixApp.name,
          app,
          named('start').directory,
        ]);

        final reason = '${matrixApp.name}: ${result.stdout}${result.stderr}';
        expect(result.exitCode, 0, reason: reason);
        expect(
          read(app, 'integration_test/start_check.dart'),
          contains("import 'package:start_app/main.dart' as app;"),
        );
        // The probes of the tests of the app, in the order of the tests, those
        // of the preferences, of the purchases, of the onboarding, of the
        // notifications and of the ads among them: the apps without external
        // steps have their modules too. They
        // lack Firebase, whose configuration needs an account, and so
        // Firebase Authentication and Firebase Cloud Messaging, which depend
        // on it, with their probes, Google sign-in, which requires the auth
        // role that only Firebase Authentication provides there, with its
        // probe, the push messages, which only Firebase Cloud Messaging
        // provides, and Firebase Remote Config, with its probe, and so
        // update_required, which requires the remote config role, with its
        // probe, which both come before that of the REST role.
        final list = read(app, startProbesFile);
        expect(
          [
            for (final probe
                in RegExp(r"\('(\w+)', probe(\d+)\.(\w+)\),").allMatches(list))
              (probe[1], int.parse(probe[2]!), probe[3]),
          ],
          [
            for (final (index, (name, function)) in [
              ('sentry', 'probeSentry'),
              ('posthog', 'probePostHog'),
              if (!withoutExternalSteps) ('firebase_auth', 'probeFirebaseAuth'),
              if (!withoutExternalSteps)
                ('google_sign_in', 'probeGoogleSignIn'),
              if (!withoutExternalSteps)
                ('firebase_messaging', 'probeFirebaseMessaging'),
              ('revenuecat', 'probeRevenueCat'),
              ('onboarding', 'probeOnboarding'),
              ('shared_preferences', 'probeSharedPreferences'),
              ('local_notifications', 'probeLocalNotifications'),
              ('email_feedback', 'probeEmailFeedback'),
              ('di_role', 'probeServices'),
              ('preferences_role', 'probePreferences'),
              ('notifications_role', 'probeNotifications'),
              if (!withoutExternalSteps) ('push_role', 'probePush'),
              ('purchases_role', 'probePurchases'),
              ('router_walk', 'probeRoutes'),
              ('localization_role', 'probeLanguages'),
              ('flavors', 'probeFlavor'),
              ('review_role', 'probeReview'),
              ('ads_role', 'probeAds'),
              ('admob', 'probeAdMob'),
              if (!withoutExternalSteps)
                ('firebase_remote_config', 'probeFirebaseRemoteConfig'),
              if (!withoutExternalSteps)
                ('update_required', 'probeUpdateRequired'),
              ('rest_role', 'probeRest'),
            ].indexed)
              (name, index, function),
          ],
          reason: reason,
        );
        // The answers of CI that the probes ask for, in the order of the
        // tests: that of Sentry and that of PostHog, each with exit-code after
        // its name, since the exit code of the answer is the verdict on it;
        // that of Firebase Cloud Messaging, which only the apps with external
        // steps have; that of RevenueCat; and that of Firebase Remote Config,
        // which only the apps with external steps have too, each of these three
        // by its name alone, since the app gives the verdict on each; and the
        // argument of the provider of the env role, dart_define, that builds
        // the app with its .env.
        expect(
          read(app, startAnswersFile),
          withoutExternalSteps
              ? 'sentry exit-code\nposthog exit-code\nrevenuecat\n'
              : 'sentry exit-code\nposthog exit-code\nfirebase_messaging\n'
                  'revenuecat\nfirebase_remote_config\n',
          reason: reason,
        );
        expect(
          read(app, startBuildArgumentsFile),
          '--dart-define-from-file=.env\n',
          reason: reason,
        );
        // What makes the release app that CI starts the one that a user gets,
        // from the flavor that the app entry role names for a release.
        expect(
          read(app, startReleaseArgumentsFile),
          '--flavor\nprod\n--dart-define=SMF_START_FLAVOR=prod\n',
          reason: reason,
        );
        if (!withoutExternalSteps) {
          expect(
            read(app, 'integration_test/firebase_auth/probe.dart'),
            contains("import 'package:start_app/core/auth/app_session.dart';"),
          );
          expect(
            read(app, 'integration_test/google_sign_in/probe.dart'),
            contains(
              "import 'package:start_app/core/google_sign_in/google_sign_in.dart';",
            ),
          );
        }
        const status = 'features/onboarding/onboarding_status.dart';
        expect(
          read(app, 'integration_test/onboarding/probe.dart'),
          contains("import 'package:start_app/$status';"),
        );
        expect(
          read(app, 'integration_test/preferences_role/probe.dart'),
          contains(
            "import 'package:start_app/core/preferences/app_preferences.dart';",
          ),
        );
        const implementation = 'core/preferences/shared_app_preferences.dart';
        expect(
          read(app, 'integration_test/shared_preferences/probe.dart'),
          contains("import 'package:start_app/$implementation';"),
        );
        // The tests of shared_preferences, of Firebase Authentication, of
        // Google sign-in, of email_feedback, of admob and of Firebase Remote
        // Config, which come with their probes, each need a dev dependency,
        // which the tool adds with flutter in the app.
        final pubAdd = [
          'flutter pub add',
          if (!withoutExternalSteps) 'dev:firebase_auth_platform_interface',
          if (!withoutExternalSteps) 'dev:google_sign_in_platform_interface',
          'dev:shared_preferences_platform_interface',
          'dev:url_launcher_platform_interface',
          'dev:xml',
          if (!withoutExternalSteps)
            'dev:firebase_remote_config_platform_interface',
          'in ',
        ].join(' ');
        final call = calls().single;
        expect(call, startsWith(pubAdd), reason: reason);
        expect(_resolved(call.substring(pubAdd.length).trim()), _resolved(app));
        final files = generated[withoutExternalSteps] = {
          for (final test in [
            named('di_role'),
            named('router_walk'),
            // The test of the onboarding comes with its probe, and so does
            // that of Firebase Authentication.
            named('onboarding'),
            if (!withoutExternalSteps) named('firebase_auth'),
          ])
            ...test.generatedFiles!(matrixApp, 'start_app'),
        };
        for (final MapEntry(key: path, value: text) in files.entries) {
          expect(read(app, path), text, reason: '$path of ${matrixApp.name}');
        }
      }
      // Without the modules whose steps need an external service, the app has
      // no sign-in, whose routes and guards the walk of the other app has, so
      // the files of the two apps tell them apart.
      expect(
        generated[true]![routerWalkFile],
        isNot(generated[false]![routerWalkFile]),
      );
    },
    // The test renders the apps with every module twice and adds the start
    // check to each of the two, which takes about as long as the test of
    // --env-values below: on a busy machine it ran out of the default of
    // 30 s.
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
      'without --app, adds the start check without probes, and fails on '
      'tests that generate files for an app of the matrix', () async {
    final app = newApp();

    final start = await run(['--add-app-tests', app, named('start').directory]);

    expect(start.exitCode, 0, reason: '${start.stdout}${start.stderr}');
    expect(read(app, startProbesFile), contains('startProbes = [\n];\n'));
    // No answers and no build arguments, which come from the roles of an app
    // of the matrix, as the probes do.
    expect(read(app, startAnswersFile), '');
    expect(read(app, startBuildArgumentsFile), '');
    // Every app has the flavors of the app entry role, so the arguments of
    // a release build come from no app of the matrix.
    expect(
      read(app, startReleaseArgumentsFile),
      '--flavor\nprod\n--dart-define=SMF_START_FLAVOR=prod\n',
    );

    final walk = named('router_walk');
    final result = await run(['--add-app-tests', newApp(), walk.directory]);

    expect(result.exitCode, 1);
    expect(
      '${result.stdout}',
      contains(
        'The tests of ${walk.directory} generate files for an app of the '
        'matrix, but the app is none.',
      ),
    );
  });

  test(
    'with --env-values after --app, writes the values of a file of CI into '
    'the lines of .env of the app that have none, and prints the keys and '
    'no value, and refuses --env-values without --app',
    () async {
      final (:apps, failed: _) = await everyModuleAppsOf(
        smfModules,
        withoutExternalSteps: true,
      );
      final app = newApp();
      final dotEnv = File(p.join(app, '.env'))
        ..writeAsStringSync('# The key.\nREVENUECAT_TEST_KEY=\n');
      final values = File(p.join(temp.path, 'ci.env'))
        ..writeAsStringSync('REVENUECAT_TEST_KEY=test_not_a_real_key\n');

      final result = await run([
        '--add-app-tests',
        '--without-external-steps',
        '--app',
        apps.first.name,
        '--env-values',
        values.path,
        app,
        named('start').directory,
      ]);

      expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
      expect(
        dotEnv.readAsStringSync(),
        '# The key.\nREVENUECAT_TEST_KEY=test_not_a_real_key\n',
      );
      expect(
        '${result.stdout}',
        contains(
          '.env: wrote the values of REVENUECAT_TEST_KEY from ${values.path}.',
        ),
      );
      expect('${result.stdout}${result.stderr}', isNot(contains('not_a_real')));

      // In a job of GitHub Actions, it first prints the mask of the value,
      // which the runner takes as a command and never shows.
      final inActions = newApp();
      File(p.join(inActions, '.env'))
          .writeAsStringSync('# The key.\nREVENUECAT_TEST_KEY=\n');
      final masked = await run(
        [
          '--add-app-tests',
          '--without-external-steps',
          '--app',
          apps.first.name,
          '--env-values',
          values.path,
          inActions,
          named('start').directory,
        ],
        githubActions: true,
      );
      expect(masked.exitCode, 0, reason: '${masked.stdout}${masked.stderr}');
      expect(
        '${masked.stdout}',
        contains(
          '::add-mask::test_not_a_real_key\n.env: wrote the values of '
          'REVENUECAT_TEST_KEY from ${values.path}.',
        ),
      );

      final none = p.join(temp.path, 'none.env');
      final missing = await run([
        '--add-app-tests',
        '--without-external-steps',
        '--app',
        apps.first.name,
        '--env-values',
        none,
        newApp(),
        named('start').directory,
      ]);
      expect(missing.exitCode, 1);
      expect(
        '${missing.stdout}',
        contains('There is no file of values at $none.'),
      );

      // Without --app, the build of the app would get no arguments that give
      // it the values.
      final withoutApp = newApp();
      File(p.join(withoutApp, '.env'))
          .writeAsStringSync('REVENUECAT_TEST_KEY=\n');
      final outside = await run([
        '--add-app-tests',
        '--env-values',
        values.path,
        withoutApp,
        named('start').directory,
      ]);
      expect(outside.exitCode, 64);
      expect(
        '${outside.stderr}',
        startsWith(
          '--env-values goes with --app: without the app of the matrix, the '
          'start check gets no arguments that build the app with its values, '
          'so the values of .env would not reach the app.\n',
        ),
      );
      expect(
        File(p.join(withoutApp, '.env')).readAsStringSync(),
        'REVENUECAT_TEST_KEY=\n',
      );
      expect(File(p.join(withoutApp, startProbesFile)).existsSync(), isFalse);

      final alone = await run([
        '--add-app-tests',
        '--without-external-steps',
        '--app',
        apps.first.name,
        '--env-values',
        values.path,
        newApp(),
      ]);
      expect(alone.exitCode, 64);
    },
    // The test renders the apps with every module and runs the tool with
    // --app several times, which renders the apps of the matrix again: 22
    // to 25 s on the macOS runners of GitHub, where the default of 30 s
    // once ran out.
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
      '--ci-commands needs one app with every module and its directory, and '
      'no other', () async {
    for (final arguments in [
      ['--ci-commands', newApp()],
      ['--ci-commands', '--build', newApp()],
      ['--ci-commands', '--app', 'every module (nothing)'],
      ['--ci-commands', '--app', 'every module (nothing)', newApp(), newApp()],
    ]) {
      final result = await run(arguments);
      expect(result.exitCode, 64, reason: '$arguments');
      expect(
        '${result.stderr}',
        contains('--ci-commands'),
        reason: '$arguments',
      );
    }

    final unknown = await run([
      '--ci-commands',
      '--app',
      'every module (nothing)',
      newApp(),
    ]);
    expect(unknown.exitCode, 64);
    expect(
      '${unknown.stderr}',
      contains('No app with every module is every module (nothing).'),
    );
  });

  test(
      'fails on --without-external-steps without --app, on an app with '
      'every module that the matrix does not have, and on tests that do not '
      'apply to the app', () async {
    final start = named('start').directory;

    final alone = await run([
      '--add-app-tests',
      '--without-external-steps',
      newApp(),
      start,
    ]);
    expect(alone.exitCode, 64);
    expect('${alone.stderr}', contains('--add-app-tests'));

    final unknown = await run([
      '--add-app-tests',
      '--app',
      'every module (nothing)',
      newApp(),
      start,
    ]);
    expect(unknown.exitCode, 64);
    expect(
      '${unknown.stderr}',
      contains('No app with every module is every module (nothing).'),
    );

    final (:apps, failed: _) = await everyModuleAppsOf(
      smfModules,
      withoutExternalSteps: true,
    );
    final matrixApp = apps.first;
    final other = appTests.firstWhere((test) => !test.appliesTo(matrixApp));
    final app = newApp();
    final result = await run([
      '--add-app-tests',
      '--without-external-steps',
      '--app',
      matrixApp.name,
      app,
      start,
      other.directory,
    ]);
    expect(result.exitCode, 1);
    expect(
      '${result.stderr}',
      contains(
        'The tests of ${other.directory} do not apply to ${matrixApp.name}.',
      ),
    );
    expect(File(p.join(app, startProbesFile)).existsSync(), isFalse);
  });
}
