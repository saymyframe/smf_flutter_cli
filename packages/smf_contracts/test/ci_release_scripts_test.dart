// The scripts of a release, which the template of the CI role gives every app
// with the role, run here as a job of CI runs them: as a process, in the
// directory of an app, with the secrets as variables. They talk to a fake
// Google Play on this machine (fake_google_play.dart). Whatever they print and
// add to the summary of a run is searched for each secret, in every test.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';

import 'fake_google_play.dart';
import 'role_support.dart';

const _keystore = 'ANDROID_UPLOAD_KEYSTORE';
const _keystorePassword = 'ANDROID_UPLOAD_KEYSTORE_PASSWORD';
const _serviceAccount = 'GOOGLE_PLAY_SERVICE_ACCOUNT';

const _app = 'com.acme.shop';
const _email = 'release@acme-shop.iam.gserviceaccount.com';
const _password = r'''p@ss w0rd="5" #1!:\u0041''';

/// Bytes that start as a keystore of the type PKCS12 does.
final List<int> _keystoreBytes = [
  0x30, 0x82, 0x0A, 0x5E, //
  for (var i = 0; i < 300; i++) i * 7 % 256,
];

/// The sentence with which a problem leads the developer to the guide.
const _toGuide = 'See the step "Before releasing to Google Play from CI, set '
    'up the release" in the section "${AppEntryRole.setupHeading}" of '
    '${AppEntryRole.readmeFile}.';

final CiStoreRelease _googlePlay = ciRole
    .pipelineIn(inputOf(ciRole))
    .release
    .stores
    .singleWhere((store) => store.id == 'google_play');

/// The `skip` of the tests of the scripts that sign in.
final Object _needsOpenssl = Platform.isWindows
    ? 'The scripts give openssl the key through /dev/stdin, which Windows does '
        'not have.'
    : false;

/// The three scripts in one program, which each test starts in place of the
/// `dart` command of the role. It sends every request to the fake on
/// `FAKE_PORT` instead of its host, refuses one that is not for https, skips
/// the pauses between two attempts, and waits for an answer no longer than two
/// seconds.
const _program = '''
import 'dart:async';
import 'dart:io';

import '${CiRole.checkReleaseFile}' as check;
import '${CiRole.uploadToGooglePlayFile}' as upload;
import '${CiRole.writeUploadKeyFile}' as write_key;

Future<void> main(List<String> arguments) async {
  final [script, ...rest] = arguments;
  await runZoned(
    () => HttpOverrides.runWithHttpOverrides(
      () => switch (script) {
        '${CiRole.checkReleaseFile}' => check.main(rest),
        '${CiRole.uploadToGooglePlayFile}' => upload.main(),
        '${CiRole.writeUploadKeyFile}' => write_key.main(),
        _ => throw ArgumentError(script),
      },
      _ToFake(),
    ),
    zoneSpecification: ZoneSpecification(
      createTimer: (self, parent, zone, duration, run) => parent.createTimer(
        zone,
        switch (duration.inSeconds) {
          5 || 15 || 45 => Duration.zero,
          >= 60 => const Duration(seconds: 2),
          _ => duration,
        },
        run,
      ),
    ),
  );
}

final class _ToFake extends HttpOverrides {
  final int _port = int.parse(Platform.environment['FAKE_PORT']!);

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (url, _, _) {
          if (!url.isScheme('https')) throw StateError('Not https: \$url');
          return Socket.startConnect(InternetAddress.loopbackIPv4, _port);
        };
}
''';

/// The Gradle file of a new app, as far as the scripts read it.
String _gradle({
  String app = 'applicationId = "$_app"',
  String prod = 'dimension = "default"',
}) =>
    '''
plugins {
    id("com.android.application")
}

android {
    namespace = "com.example.shop"

    defaultConfig {
        // The id of the app in the stores.
        $app
        minSdk = flutter.minSdkVersion
    }

    flavorDimensions += "default"
    productFlavors {
        create("dev") {
            dimension = "default"
            applicationIdSuffix = ".dev"
        }
        create("prod") {
            $prod
        }
    }
}
''';

/// The result of a script: what it printed, and what it added to the summary of
/// the run.
typedef _Run = ({int exitCode, String output, String errors, String summary});

void main() {
  late Directory root;
  late String program;
  late String publicKey;
  late String privateKey;
  late Map<String, String> scripts;

  late FakeGooglePlay play;
  late Directory app;
  late Map<String, String> secrets;

  File fileOf(String path) => File('${app.path}/$path');

  /// The JSON key of a service account, in the form in which Google Cloud
  /// writes it.
  String keyOf({
    String email = _email,
    String? key,
    String type = 'service_account',
  }) =>
      const JsonEncoder.withIndent('  ').convert({
        'type': type,
        'project_id': 'acme-shop',
        'private_key_id': 'b7e1c2d3f4a5968778695a4b3c2d1e0f12345678',
        'private_key': key ?? privateKey,
        'client_email': email,
        'client_id': '112233445566778899001',
        'token_uri': 'https://oauth2.googleapis.com/token',
      });

  setUpAll(() async {
    root = Directory.systemTemp.createTempSync('ci_release_scripts');
    scripts = (await renderTemplate(ciRole)).files;
    for (final MapEntry(key: path, value: text) in scripts.entries) {
      File('${root.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync(text);
    }
    File('${root.path}/program.dart').writeAsStringSync(_program);
    program = '${root.path}/program.dill';
    final compiled = await Process.run(Platform.resolvedExecutable, [
      'compile',
      'kernel',
      '--output=$program',
      '${root.path}/program.dart',
    ]);
    expect(compiled.exitCode, 0, reason: '${compiled.stderr}');

    publicKey = '${root.path}/public.pem';
    privateKey = 'no key';
    if (Platform.isWindows) return;
    // A throwaway key, in the form of the one that Google Cloud makes.
    final made = await Process.run('openssl', [
      'genpkey', '-algorithm', 'RSA', '-pkeyopt', 'rsa_keygen_bits:2048', //
      '-out', '${root.path}/private.pem',
    ]);
    expect(made.exitCode, 0, reason: '${made.stderr}');
    final public = await Process.run('openssl', [
      'pkey', '-in', '${root.path}/private.pem', '-pubout', //
      '-out', publicKey,
    ]);
    expect(public.exitCode, 0, reason: '${public.stderr}');
    privateKey = File('${root.path}/private.pem').readAsStringSync();
  });

  tearDownAll(() => root.deleteSync(recursive: true));

  setUp(() async {
    play = await FakeGooglePlay.start(
      publicKey: publicKey,
      app: _app,
      email: _email,
    )
      // The bytes of a file that is sent in more than one part.
      ..bundle = [for (var i = 0; i < 300000; i++) i * 31 % 251];
    app = Directory.systemTemp.createTempSync('ci_release_app');
    fileOf('android/app/build.gradle.kts')
      ..createSync(recursive: true)
      ..writeAsStringSync(_gradle());
    fileOf(_googlePlay.artifact)
      ..createSync(recursive: true)
      ..writeAsBytesSync(play.bundle);
    secrets = {
      _keystore: base64.encode(_keystoreBytes),
      _keystorePassword: _password,
      _serviceAccount: keyOf(),
    };
  });

  tearDown(() async {
    await play.close();
    app.deleteSync(recursive: true);
    expect(play.wrong, isEmpty);
  });

  /// Fails when [text] has a secret of the test: a value, a line of one, the
  /// key inside the service account, or what the scripts exchanged for it.
  void expectNoSecretIn(String text) {
    final values = {
      ...secrets.values,
      ...play.secrets,
      if (jsonDecodeOrNull(secrets[_serviceAccount]!)
          case {
            'private_key': final String key,
            'client_email': final String email,
          }) ...{key, email},
    };
    for (final value in values) {
      for (final part in {value.trim(), ...value.split(RegExp(r'[\r\n]+'))}) {
        // A line such as a single brace is in many texts.
        if (part.trim().length < 8) continue;
        expect(text.contains(part.trim()), isFalse, reason: 'A secret: $part');
      }
    }
  }

  /// Runs [command], one of the role, in the app with [secrets] and with
  /// [environment] on top. Only the variables that [command] names reach it, as
  /// a host gives them.
  Future<_Run> run(
    CiCommand command, {
    Map<String, String> environment = const {},
  }) async {
    final summary = fileOf('summary.md');
    if (summary.existsSync()) summary.deleteSync();
    final result = await Process.run(
      Platform.resolvedExecutable,
      [program, ...command.command.split(' ').skip(1)],
      workingDirectory: app.path,
      environment: {
        for (final name in secrets.keys)
          name: command.variables.any((variable) => variable.name == name)
              ? secrets[name]!
              : '',
        CiRole.releaseSummaryVariable: summary.path,
        'FAKE_PORT': '${play.port}',
        ...environment,
      },
    );
    final run = (
      exitCode: result.exitCode,
      output: result.stdout as String,
      errors: result.stderr as String,
      summary: summary.existsSync() ? summary.readAsStringSync() : '',
    );
    expectNoSecretIn('${run.output}\n${run.errors}\n${run.summary}');
    // Whatever the summary tells is in the log too, for a host without one.
    for (final paragraph in run.summary.trim().split('\n\n')) {
      expect('${run.output}\n${run.errors}', contains(paragraph));
    }
    return run;
  }

  Future<_Run> check({Map<String, String> environment = const {}}) =>
      run(_googlePlay.check, environment: environment);

  Future<_Run> writeKey({Map<String, String> environment = const {}}) => run(
        _googlePlay.build.singleWhere(
          (command) => command.command.contains(CiRole.writeUploadKeyFile),
        ),
        environment: environment,
      );

  Future<_Run> upload({Map<String, String> environment = const {}}) =>
      run(_googlePlay.publish.single, environment: environment);

  /// The first list of the errors of [run]: a line for each problem.
  List<String> problemsOf(_Run run) => run.errors.split('\n\n')[1].split('\n');

  group(
    'the check of the setup for Google Play',
    () {
      test(
          'passes with a setup that is complete, opens an edit to see that the '
          'account has access, and deletes it', () async {
        final result = await check();

        expect(result.exitCode, 0, reason: result.errors);
        expect(play.calls, [Call.signIn, Call.openEdit, Call.deleteEdit]);
        expect(play.released, isEmpty);
        expect(
          result.output,
          startsWith(
            'The check found no problem in the setup for Google Play.',
          ),
        );
        expect(result.summary, '${result.output.trim()}\n\n');
      });

      test('tells what it cannot see, with and without a problem', () async {
        final complete = await check();
        secrets[_keystorePassword] = '';
        final incomplete = await check();

        const unseen = 'No check can see this before a release to Google Play:';
        final list = complete.output.substring(complete.output.indexOf(unseen));
        expect(list, contains('"Release apps to testing tracks"'));
        expect(list, contains('knows your upload key'));
        expect(list, contains('advertising ID'));
        expect(list, contains('nobody has sent for review'));
        expect(list, contains('`${AppEntryRole.uploadKeyAlias}`'));
        expect(incomplete.errors, endsWith(list));
      });

      test(
          'reports every problem at once, each with the step that solves it, '
          'and asks Google nothing without a key', () async {
        fileOf('android/app/build.gradle.kts').writeAsStringSync(
          _gradle(app: 'applicationId = "com.example.shop"'),
        );
        secrets.updateAll((name, value) => '');

        final result = await check();

        expect(result.exitCode, 1);
        expect(
          result.errors,
          startsWith('The setup for Google Play is not complete:\n\n- '),
        );
        final problems = problemsOf(result);
        expect(problems, hasLength(4));
        expect(problems[0], contains('`com.example.shop`'));
        expect(problems[0], contains('section ${AppEntryRole.signingHeading}'));
        expect(problems[1], startsWith('- $_keystore has no value.'));
        expect(problems[2], startsWith('- $_keystorePassword has no value.'));
        expect(problems[3], startsWith('- $_serviceAccount has no value.'));
        for (final problem in problems.skip(1)) {
          expect(problem, contains('as a secret: '));
          expect(problem, endsWith(_toGuide));
        }
        expect(play.calls, isEmpty);
        expect(result.summary, '${result.errors.trim()}\n\n');
      });

      test('asks for access also when only the upload key is missing',
          () async {
        secrets[_keystore] = '';

        final result = await check();

        expect(result.exitCode, 1);
        expect(problemsOf(result), hasLength(1));
        expect(play.calls, [Call.signIn, Call.openEdit, Call.deleteEdit]);
      });

      test('fails on another store than the role has', () async {
        for (final arguments in [
          <String>[],
          ['app_store'],
          ['google_play', 'x'],
        ]) {
          final result = await Process.run(
            Platform.resolvedExecutable,
            ['${root.path}/${CiRole.checkReleaseFile}', ...arguments],
            workingDirectory: app.path,
          );

          expect(result.exitCode, 64);
          expect(result.stderr, 'Usage: ${_googlePlay.check.command}\n');
        }
      });

      for (final (name, gradle, id) in [
        ('of the app', _gradle(), _app),
        (
          'of the flavor, in place of that of the app',
          _gradle(prod: 'applicationId = "com.acme.store"'),
          'com.acme.store',
        ),
        (
          'of the app with the suffix of the flavor',
          _gradle(prod: 'applicationIdSuffix = ".store"'),
          '$_app.store',
        ),
        (
          'of the flavor with its suffix',
          _gradle(
            prod: 'applicationIdSuffix = ".eu"\n'
                'applicationId = "com.acme.store"',
          ),
          'com.acme.store.eu',
        ),
        (
          'without an id in a comment, a brace in a string or an address',
          _gradle(
            app: '/* applicationId = "com.acme.old" */ '
                'val help = "https://acme.com/{id}"; applicationId = "$_app"',
            prod: '// applicationId = "com.acme.older"\n'
                'resValue("string", "open", "}{\\"}")\n'
                'applicationIdSuffix = ".store"',
          ),
          '$_app.store',
        ),
        (
          'of an app without flavors',
          'android { defaultConfig { applicationId="$_app" } }',
          _app,
        ),
        (
          'under a name that only starts like com.example',
          _gradle(app: 'applicationId = "com.examples.shop"'),
          'com.examples.shop',
        ),
      ]) {
        test('reads the id $name', () async {
          await play.close();
          play = await FakeGooglePlay.start(
            publicKey: publicKey,
            app: id,
            email: _email,
          );
          fileOf('android/app/build.gradle.kts').writeAsStringSync(gradle);

          final result = await check();

          expect(result.exitCode, 0, reason: result.errors);
        });
      }

      for (final (name, gradle) in [
        ('has no id', _gradle(app: '')),
        (
          'puts the id together from variables',
          _gradle(app: r'applicationId = "$group.shop"'),
        ),
        ('is not there', null),
      ]) {
        test('tells that it does not know the app when the Gradle file $name',
            () async {
          final file = fileOf('android/app/build.gradle.kts');
          gradle == null ? file.deleteSync() : file.writeAsStringSync(gradle);

          final result = await check();

          expect(result.exitCode, 1);
          expect(
            problemsOf(result).single,
            contains('found no `applicationId = "<the id of the app>"` in '
                'android/app/build.gradle.kts'),
          );
          // It still checks the key of the account.
          expect(play.calls, [Call.signIn]);
        });
      }

      for (final (name, value) in [
        ('a text that is no base64', r'C:\keys\shop.jks'),
        ('the base64 of a text', base64.encode(utf8.encode('A keystore'))),
        ('only the lines around a value', '-----BEGIN CERTIFICATE-----'),
      ]) {
        test('refuses $name as the keystore, with the command to encode it',
            () async {
          secrets[_keystore] = value;

          final result = await check();

          expect(result.exitCode, 1);
          expect(
            problemsOf(result).single,
            allOf(
              startsWith('- $_keystore is not a keystore in base64.'),
              contains('`base64 < upload-keystore.jks`'),
              endsWith(_toGuide),
            ),
          );
        });
      }

      for (final (name, value) in [
        ('a letter outside ASCII', 'pässword-1'),
        ('a line break at its end', 'password-1\n'),
        ('a tab', 'pass\tword-1'),
      ]) {
        test('refuses a password of the keystore with $name', () async {
          secrets[_keystorePassword] = value;

          final result = await check();

          expect(result.exitCode, 1);
          expect(
            problemsOf(result).single,
            allOf(
              startsWith('- $_keystorePassword has a line break or a character '
                  'outside ASCII'),
              contains('`keytool -storepasswd -keystore upload-keystore.jks`'),
              endsWith(_toGuide),
            ),
          );
        });
      }

      for (final (name, value) in [
        ('a text that is no JSON', () => 'release-key.json'),
        ('a half of the key', () => keyOf().substring(0, 700)),
        ('a JSON list', () => '["$_email"]'),
        ('the key of a user', () => keyOf(type: 'authorized_user')),
        (
          'the settings of an app',
          () => '{"project_info": {"project_number": "112233445566"}}',
        ),
      ]) {
        test('refuses $name as the key of the service account', () async {
          secrets[_serviceAccount] = value();

          final result = await check();

          expect(result.exitCode, 1);
          expect(
            problemsOf(result).single,
            '- $_serviceAccount is not the JSON key of a service account. Copy '
            'the whole file that Google Cloud gave you for the key. $_toGuide',
          );
          expect(play.calls, isEmpty);
        });
      }

      test('refuses the account of the Firebase Admin SDK, and never uses it',
          () async {
        secrets[_serviceAccount] = keyOf(
          email: 'firebase-adminsdk-x1y2z@acme-shop.iam.gserviceaccount.com',
        );

        final result = await check();

        expect(result.exitCode, 1);
        expect(
          problemsOf(result).single,
          allOf(
            contains(
              'the Firebase Admin SDK, which can read and change all data',
            ),
            contains('Make a service account that only sends the app'),
            endsWith(_toGuide),
          ),
        );
        expect(play.calls, isEmpty);
      });

      test(
          'takes the key of the account with a byte order mark and a line '
          'break', () async {
        secrets[_serviceAccount] = '\uFEFF${keyOf()}\r\n';

        expect((await check()).exitCode, 0);
      });

      for (final (name, key) in [
        ('is cut', () => privateKey.replaceRange(400, 900, '')),
        ('has lost its line breaks', () => privateKey.replaceAll('\n', '')),
        ('is empty', () => ''),
      ]) {
        test('tells that openssl cannot read a private key that $name',
            () async {
          secrets[_serviceAccount] = keyOf(key: key());

          final result = await check();

          expect(result.exitCode, 1);
          expect(
            problemsOf(result).single,
            allOf(
              startsWith('- openssl cannot read the private key in '
                  '$_serviceAccount.'),
              endsWith(_toGuide),
            ),
          );
          expect(play.calls, isEmpty);
        });
      }

      for (final (name, trouble, reason, advice) in _refusalsOfSetup) {
        test('passes on the words of Google and tells what to do: $name',
            () async {
          play.trouble.addAll(trouble);

          final result = await check();

          expect(result.exitCode, 1);
          final problem = problemsOf(result).single;
          expect(problem, startsWith('- $reason'));
          expect(problem, stringContainsInOrder(advice));
          // Nothing is gained by asking again.
          expect(play.calls.toSet(), hasLength(play.calls.length));
        });
      }

      test('tells of an app that Google Play does not know', () async {
        fileOf('android/app/build.gradle.kts').writeAsStringSync(
          _gradle(app: 'applicationId = "com.acme.other"'),
        );

        final result = await check();

        expect(result.exitCode, 1);
        expect(
          problemsOf(result).single,
          allOf(
            startsWith(
                '- Google Play did not open the app: "Package not found: '
                'com.acme.other." (404). There are two causes.'),
            stringContainsInOrder([
              'has no app with this package name: create the app there',
              'upload its first app bundle by hand',
            ]),
            endsWith(_toGuide),
          ),
        );
      });

      test('asks again after a fault that passes', () async {
        play.trouble.addAll({
          Call.signIn: [const Answers(503, 'Service Unavailable')],
          Call.openEdit: [
            const Breaks(),
            Answers.error(429, 'Quota exceeded.'),
          ],
        });

        final result = await check();

        expect(result.exitCode, 0, reason: result.errors);
        expect(play.calls, [
          Call.signIn,
          Call.signIn,
          Call.openEdit,
          Call.openEdit,
          Call.openEdit,
          Call.deleteEdit,
        ]);
        expect(result.output, contains('(503). Trying again in 5 seconds.'));
        expect(
          result.output,
          contains('"Quota exceeded." (429). Trying again in 15 seconds.'),
        );
      });

      test(
          'fails when it cannot check, after four attempts, and does not call '
          'the setup wrong', () async {
        play.trouble[Call.openEdit] = [
          for (var i = 0; i < 9; i++) const Breaks(),
        ];

        final result = await check();

        expect(result.exitCode, 1);
        expect(
          result.errors,
          startsWith('Could not check the setup for Google Play:\n\n- The '
              'connection to androidpublisher.googleapis.com failed: '),
        );
        expect(result.errors, isNot(contains('is not complete')));
        expect(play.calls.where((c) => c == Call.openEdit), hasLength(4));
      });

      test('tells apart what is wrong and what it could not check', () async {
        play.trouble[Call.signIn] = [
          for (var i = 0; i < 4; i++) const Answers(500, ''),
        ];
        secrets[_keystore] = '';

        final result = await check();

        expect(
          result.errors,
          stringContainsInOrder([
            'The setup for Google Play is not complete:\n\n- $_keystore',
            '\n\nCould not check the setup for Google Play:\n\n- Google did ',
            'not sign the service account in (500).\n\n',
          ]),
        );
      });

      test('passes when Google does not delete the edit', () async {
        play.trouble[Call.deleteEdit] = [Answers.error(500, 'Internal error.')];

        final result = await check();

        expect(result.exitCode, 0, reason: result.errors);
        expect(play.calls.where((c) => c == Call.deleteEdit), hasLength(1));
      });

      test('says that openssl is missing, and not that the key is wrong',
          () async {
        final result = await check(environment: {'PATH': root.path});

        expect(result.exitCode, 1);
        expect(
          result.errors,
          startsWith('Could not check the setup for Google Play:\n\n- openssl '
              'did not start. Install it on the machine of CI.\n\n'),
        );
      });
    },
    skip: _needsOpenssl,
  );

  test(
    'the check of a release says on Windows that it does not run there',
    () async {
      final result = await check();

      expect(result.exitCode, 1);
      expect(
        result.errors,
        contains('- The scripts of a release run on macOS and Linux only.'),
      );
      expect(play.calls, isEmpty);
    },
    testOn: 'windows',
  );

  group(
    'the key of the service account',
    () {
      test(
          'reaches openssl through its stdin alone: it is in no argument and '
          'in no file, and the file of the text is gone at the end', () async {
        final tools = Directory('${app.path}/bin')..createSync();
        final temporary = Directory('${app.path}/tmp')..createSync();
        final seen = '${app.path}/seen';
        final real = await Process.run('/bin/sh', ['-c', 'command -v openssl']);
        final path = (real.stdout as String).trim();
        File('${tools.path}/openssl').writeAsStringSync('''
#!/bin/sh
printf '%s\\n' "\$@" > "$seen"
cat "${temporary.path}"/*/* >> "$seen"
exec "$path" "\$@"
''');
        await Process.run('chmod', ['+x', '${tools.path}/openssl']);

        final result = await check(
          environment: {
            'PATH': '${tools.path}:/usr/bin:/bin',
            'TMPDIR': temporary.path,
          },
        );

        expect(result.exitCode, 0, reason: result.errors);
        final [...arguments, text] = File(seen).readAsLinesSync();
        expect(arguments.take(4), ['dgst', '-sha256', '-sign', '/dev/stdin']);
        expect(arguments[4], startsWith(temporary.path));
        expect(arguments, hasLength(5));
        // The text has the address of the account, and no key.
        final [header, claims] = [
          for (final part in text.split('.'))
            utf8.decode(base64Url.decode(base64Url.normalize(part))),
        ];
        expect(jsonDecode(header), {'alg': 'RS256', 'typ': 'JWT'});
        expect(jsonDecode(claims), containsPair('iss', _email));
        expect(claims, isNot(contains('PRIVATE')));
        expect(temporary.listSync(), isEmpty);
      });
    },
    skip: _needsOpenssl,
  );

  group(
    'the upload to Google Play',
    () {
      const oneEdit = [
        Call.signIn,
        Call.openEdit,
        Call.sendBundle,
        Call.setTrack,
        Call.commit,
      ];

      test(
          'releases the app bundle to the internal track in one edit, and '
          'tells the version code that Google Play read in it', () async {
        play.versionCode = 263631215;

        final result = await upload();

        expect(result.exitCode, 0, reason: result.errors);
        expect(play.calls, oneEdit);
        expect(play.released, [
          (versionCode: 263631215, status: 'completed', sentForReview: true),
        ]);
        expect(
          result.output,
          contains('Sending ${_googlePlay.artifact}, 0.3 MB.'),
        );
        expect(
          result.summary,
          startsWith(
              'Version code 263631215 is on the internal track of Google '
              'Play, and your testers get it within minutes.'),
        );
      });

      test('sends nothing without the app bundle', () async {
        fileOf(_googlePlay.artifact).deleteSync();

        final result = await upload();

        expect(result.exitCode, 1);
        expect(
          result.errors,
          'There is no ${_googlePlay.artifact}. Build the app bundle first: '
          'the section ${CiRole.readmeHeading} of README.md has the command.\n',
        );
        expect(play.calls, isEmpty);
      });

      test('sends nothing without the service account', () async {
        secrets[_serviceAccount] = '';

        final result = await upload();

        expect(result.exitCode, 1);
        expect(result.errors, startsWith('$_serviceAccount has no value.'));
        expect(play.calls, isEmpty);
      });

      test(
          'sends a draft from an app that takes only drafts, and says what is '
          'left to do', () async {
        play.draftApp = true;

        final result = await upload();

        expect(result.exitCode, 0, reason: result.errors);
        expect(play.released, [
          (versionCode: 4711, status: 'draft', sentForReview: true),
        ]);
        expect(play.calls.where((c) => c == Call.commit), hasLength(2));
        expect(
          result.summary,
          allOf(
            startsWith('Version code 4711 is uploaded, not released: your '
                'testers do not get it yet.'),
            contains('and roll it out there.'),
            isNot(contains('Publishing overview')),
          ),
        );
      });

      test(
          'leaves the review to a person only when Google asks for it, and '
          'says so', () async {
        play.reviewByHand = true;

        final result = await upload();

        expect(result.exitCode, 0, reason: result.errors);
        expect(play.released, [
          (versionCode: 4711, status: 'completed', sentForReview: false),
        ]);
        expect(
          result.summary,
          allOf(
            startsWith('Version code 4711 is uploaded, not released: your '
                'testers do not get it yet.'),
            contains('Do it in Play Console, under Publishing overview.'),
            isNot(contains('draft')),
          ),
        );
      });

      test('sends a draft whose review is left to a person', () async {
        play
          ..draftApp = true
          ..reviewByHand = true;

        final result = await upload();

        expect(result.exitCode, 0, reason: result.errors);
        expect(play.released, [
          (versionCode: 4711, status: 'draft', sentForReview: false),
        ]);
        expect(
          result.summary,
          allOf(contains('roll it out'), contains('Publishing overview')),
        );
      });

      test('stops when Google asks for a draft and refuses it too', () async {
        play.trouble[Call.commit] = [
          for (var i = 0; i < 2; i++)
            Answers.error(
              400,
              'Only releases with status draft may be created on draft app.',
            ),
        ];

        final result = await upload();

        expect(result.exitCode, 1);
        expect(play.calls.where((c) => c == Call.commit), hasLength(2));
        expect(play.released, isEmpty);
      });

      test('never cancels a review in progress, which it knows by its code',
          () async {
        play.inReview = true;

        final result = await upload();

        expect(result.exitCode, 1);
        expect(play.released, isEmpty);
        expect(play.calls, oneEdit);
        expect(
          result.errors,
          stringContainsInOrder([
            'did not release the app bundle: "You already have changes in ',
            'review.',
            '(400). Google reviews changes of this app at the moment',
            'Wait until the review ends',
            'Then repeat only the upload',
          ]),
        );
      });

      test('knows a review in progress by its code when the words change',
          () async {
        play.trouble[Call.commit] = [
          Answers.error(400, 'Not now.', reason: 'CHANGES_ALREADY_IN_REVIEW'),
        ];

        final result = await upload();

        expect(result.errors, contains('"Not now." (400). Google reviews'));
      });

      for (final (name, trouble, reason, advice) in _refusalsOfRelease) {
        test('passes on the words of Google and tells what to do: $name',
            () async {
          play.trouble.addAll(trouble);

          final result = await upload();

          expect(result.exitCode, 1);
          expect(result.errors, startsWith(reason));
          expect(result.errors, stringContainsInOrder(advice));
          expect(result.summary, '${result.errors.trim()}\n\n');
          // Nothing is gained by asking again.
          expect(play.calls.toSet(), hasLength(play.calls.length));
          expect(play.released, isEmpty);
        });
      }

      test(
          'names a command for a higher version code that fits the build, and '
          'stays below the highest that Google Play takes', () async {
        play.trouble[Call.commit] = [
          Answers.error(403, _lowerCode),
        ];

        final result = await upload();

        final commands = [
          for (final match in RegExp('`([^`]+)`').allMatches(result.errors))
            match[1]!,
        ];
        final build = _googlePlay.build.last.command;
        expect(commands, hasLength(2));
        expect(build, contains(commands[0]));
        final number = commands[0].replaceFirst('--build-number ', '');
        expect(commands[1], '\$(( $number + 1000000000 ))');
        // The number of the last minute of 2099.
        expect(993652359 + 1000000000, lessThan(2100000000));
        expect(result.errors, contains('2100000000 is the highest'));
      });

      for (final call in oneEdit) {
        for (final (name, trouble) in [
          ('a 503', const Answers(503, '<html>Service Unavailable</html>')),
          ('a 429', Answers.error(429, 'Quota exceeded.')),
          ('a connection that breaks', const Breaks()),
        ]) {
          test('starts again with a new edit after $name of ${call.name}',
              () async {
            play.trouble[call] = [trouble];

            final result = await upload();

            expect(result.exitCode, 0, reason: result.errors);
            expect(play.released, hasLength(1));
            expect(play.calls.where((c) => c == call), hasLength(2));
            expect(result.output, contains('Trying again in 5 seconds.'));
          });
        }
      }

      test('starts again when a server does not answer in time', () async {
        play.trouble[Call.openEdit] = [const Hangs()];

        final result = await upload();

        expect(result.exitCode, 0, reason: result.errors);
        expect(
          result.output,
          contains('androidpublisher.googleapis.com did not answer within 2 '
              'minutes. Trying again in 5 seconds.'),
        );
      });

      test('stops after four attempts, and says nothing of a release',
          () async {
        play.trouble[Call.sendBundle] = [
          for (var i = 0; i < 9; i++) Answers.error(503, 'Try later.'),
        ];

        final result = await upload();

        expect(result.exitCode, 1);
        expect(
          result.errors,
          'Google Play did not take the app bundle: "Try later." (503).\n',
        );
        expect(play.calls.where((c) => c == Call.sendBundle), hasLength(4));
        expect(result.output, contains('Trying again in 45 seconds.'));
        expect(play.released, isEmpty);
      });

      for (final call in oneEdit.skip(2)) {
        test('starts again when somebody changed the app before ${call.name}',
            () async {
          play.trouble[call] = [const ChangedByOthers()];

          final result = await upload();

          expect(result.exitCode, 0, reason: result.errors);
          expect(play.released, hasLength(1));
          // The edit was gone, so nobody has to look whether the commit worked.
          expect(play.calls, isNot(contains(Call.readTrack)));
          expect(
            result.output,
            contains(
                'Another release, or a person in Play Console, changed the '
                'app at the same time: "This Edit has been deleted." (400).'),
          );
        });
      }

      const expired = 'This edit has expired, please create a new Edit.';
      const changed =
          'A change was made to the application outside of this Edit, '
          'please create a new edit.';
      for (final words in [expired, changed]) {
        test('starts again when Google says: $words', () async {
          play.trouble[Call.commit] = [Answers.error(400, words)];

          final result = await upload();

          expect(result.exitCode, 0, reason: result.errors);
          expect(play.released, hasLength(1));
        });
      }

      test('gives up when every edit gets lost, and has released nothing',
          () async {
        play.trouble[Call.commit] = [
          for (var i = 0; i < 4; i++) const ChangedByOthers(),
        ];

        final result = await upload();

        expect(result.exitCode, 1);
        expect(result.errors, startsWith('Another release, or a person'));
        expect(result.errors, isNot(contains('may have worked')));
        expect(play.released, isEmpty);
      });

      test(
          'finds the release on the track when only the answer to the commit '
          'got lost, and does not release twice', () async {
        play.trouble[Call.commit] = [const Breaks(done: true)];

        final result = await upload();

        expect(result.exitCode, 0, reason: result.errors);
        expect(play.released, hasLength(1));
        expect(play.calls, [
          ...oneEdit,
          Call.signIn,
          Call.openEdit,
          Call.readTrack,
          Call.deleteEdit,
        ]);
        expect(
          result.summary,
          startsWith('Version code 4711 is on the internal track'),
        );
      });

      test('says that a draft is a draft also when the answer got lost',
          () async {
        play
          ..draftApp = true
          ..trouble[Call.commit] = [
            Answers.error(
              400,
              'Only releases with status draft may be created on draft app.',
            ),
            const Breaks(done: true),
          ];

        final result = await upload();

        expect(result.exitCode, 0, reason: result.errors);
        expect(play.released.single.status, 'draft');
        expect(
          result.summary,
          startsWith('Version code 4711 is uploaded, not '),
        );
      });

      test(
          'releases in a new edit when the commit without an answer did not '
          'work', () async {
        play
          ..released.add(
            (versionCode: 12, status: 'completed', sentForReview: true),
          )
          ..trouble[Call.commit] = [const Breaks()];

        final result = await upload();

        expect(result.exitCode, 0, reason: result.errors);
        expect(play.released.map((r) => r.versionCode), [12, 4711]);
        expect(play.calls, [
          ...oneEdit,
          Call.signIn,
          Call.openEdit,
          Call.readTrack,
          Call.deleteEdit,
          ...oneEdit.skip(1),
        ]);
      });

      test(
          'looks again when the commit works only while it sends the file '
          'again', () async {
        play
          ..trouble[Call.commit] = [const Breaks(done: true)]
          // The track does not show the release yet.
          ..trouble[Call.readTrack] = [const Answers(200, '{}')];

        final result = await upload();

        expect(result.exitCode, 0, reason: result.errors);
        expect(play.released, hasLength(1));
        expect(play.calls.where((c) => c == Call.readTrack), hasLength(2));
        expect(play.calls.where((c) => c == Call.sendBundle), hasLength(2));
      });

      test(
          'says that the release may have worked when no commit gets an '
          'answer, and where to look', () async {
        play.trouble[Call.commit] = [
          for (var i = 0; i < 4; i++) const Breaks(),
        ];

        final result = await upload();

        expect(result.exitCode, 1);
        expect(
          result.errors,
          endsWith('The release with version code 4711 may have worked all the '
              'same: look under Internal testing in Play Console before you '
              'release again.\n'),
        );
      });

      test('takes a used version code for what it is without a lost answer',
          () async {
        play.released.add(
          (versionCode: 4711, status: 'completed', sentForReview: true),
        );

        final result = await upload();

        expect(result.exitCode, 1);
        expect(play.calls.where((c) => c == Call.sendBundle), hasLength(1));
        expect(
          result.errors,
          stringContainsInOrder([
            '"Version code 4711 has already been used." (403).',
            'start the release again from the build',
          ]),
        );
      });

      test('does not fail without a summary, or for one that it cannot write',
          () async {
        for (final summary in ['', app.path]) {
          play.released.clear();
          final result = await upload(
            environment: {CiRole.releaseSummaryVariable: summary},
          );

          expect(result.exitCode, 0, reason: result.errors);
          expect(result.output, contains('is on the internal track'));
          expect(
            result.output.contains('Could not add this to the summary'),
            summary.isNotEmpty,
          );
        }
      });

      test('prints only the type of an error that it does not know', () async {
        fileOf('android/app/build.gradle.kts').writeAsBytesSync([0xC3, 0x28]);

        final result = await upload();

        expect(result.exitCode, 1);
        expect(
          result.errors,
          startsWith('The script stopped on a FileSystemException.\n'),
        );
        expect(result.errors, isNot(contains('build.gradle.kts')));
      });
    },
    skip: _needsOpenssl,
  );

  group(
    'a secret',
    () {
      // The helper that runs a script looks for each secret in all output of
      // every test here. These are the answers that have one in them.
      const echo = 'You sent <what the request sent>.';

      for (final (call, script) in [
        (Call.signIn, check),
        (Call.openEdit, check),
        (Call.signIn, upload),
        (Call.openEdit, upload),
        (Call.sendBundle, upload),
        (Call.setTrack, upload),
        (Call.commit, upload),
      ]) {
        for (final status in [400, 503]) {
          test(
              'is in no output of a script when Google repeats it in a $status '
              'to ${call.name}', () async {
            play.trouble[call] = [
              for (var i = 0; i < 4; i++) Answers.error(status, echo),
            ];

            final result = await script();

            expect(result.exitCode, 1);
            expect(result.errors, contains('***'));
          });
        }
      }

      test(
          'is in no output when Google repeats the address and the lines of '
          'the key', () async {
        final line = privateKey.split('\n')[3];
        play.trouble[Call.openEdit] = [
          Answers.error(400, 'No $_email with $line and $_password.'),
        ];

        // The upload does not get the password, so only the check can hide it.
        final result = await check();

        expect(result.errors, contains('"No *** with *** and ***." (400)'));
      });
    },
    skip: _needsOpenssl,
  );

  group('the upload key of a build', () {
    /// The values of the properties file, unescaped as Java does it. It fails
    /// on a character that Java could read as anything else than itself.
    Map<String, String> propertiesOf(String text) => {
          for (final line in const LineSplitter().convert(text))
            if (RegExp(r'^(\w+)=((?:[A-Za-z0-9/._-]|\\u[0-9a-f]{4})*)$')
                    .firstMatch(line)
                case final match?)
              match[1]!: match[2]!.replaceAllMapped(
                RegExp(r'\\u([0-9a-f]{4})'),
                (code) => String.fromCharCode(int.parse(code[1]!, radix: 16)),
              )
            else
              'A line that Java may read in another way': line,
        };

    const properties = AppEntryRole.uploadKeyFile;
    const keystore = _keystoreFile;

    test(
        'is written for the Gradle file of the app: the keystore, and the '
        'properties that name it with its password and alias', () async {
      final result = await writeKey();

      expect(result.exitCode, 0, reason: result.errors);
      expect(fileOf(keystore).readAsBytesSync(), _keystoreBytes);
      final values = propertiesOf(fileOf(properties).readAsStringSync());
      expect(values.keys, AppEntryRole.uploadKeyProperties);
      expect(values, {
        AppEntryRole.storeFileProperty: isA<String>(),
        AppEntryRole.storePasswordProperty: _password,
        AppEntryRole.keyAliasProperty: AppEntryRole.uploadKeyAlias,
        AppEntryRole.keyPasswordProperty: _password,
      });
      final path = values[AppEntryRole.storeFileProperty]!;
      expect(File(path).isAbsolute, isTrue);
      expect(File(path).readAsBytesSync(), _keystoreBytes);
      expect(
        result.summary,
        'Wrote $properties. CI expects the upload key under the alias '
        '`${AppEntryRole.uploadKeyAlias}`, and one password for the keystore '
        'and the key. $_toGuide\n\n',
      );
      expect(play.calls, isEmpty);
    });

    test(
      'is for the user of the build alone, from before its first byte',
      () async {
        final tools = Directory('${app.path}/bin')..createSync();
        final sizes = fileOf('sizes');
        File('${tools.path}/chmod').writeAsStringSync(
          '#!/bin/sh\nwc -c < "\$2" >> "${sizes.path}"\nexec /bin/chmod "\$@"\n',
        );
        await Process.run('/bin/chmod', ['+x', '${tools.path}/chmod']);

        final result = await writeKey(
          environment: {'PATH': '${tools.path}:/usr/bin:/bin'},
        );

        expect(result.exitCode, 0, reason: result.errors);
        for (final path in [keystore, properties]) {
          expect(fileOf(path).statSync().modeString(), 'rw-------');
          expect(fileOf(path).lengthSync(), isPositive);
        }
        expect(sizes.readAsLinesSync().map((line) => line.trim()), ['0', '0']);
      },
      skip: _noModes,
    );

    test(
      'is not written when others could read it',
      () async {
        final tools = Directory('${app.path}/bin')..createSync();
        File('${tools.path}/chmod').writeAsStringSync('#!/bin/sh\nexit 1\n');
        await Process.run('/bin/chmod', ['+x', '${tools.path}/chmod']);

        final result = await writeKey(
          environment: {'PATH': '${tools.path}:/usr/bin:/bin'},
        );

        expect(result.exitCode, 1);
        expect(result.errors, startsWith('Could not write $keystore, since'));
        expect(fileOf(keystore).existsSync(), isFalse);
        expect(fileOf(properties).existsSync(), isFalse);
      },
      skip: _noModes,
    );

    for (final (name, form) in <(String, String Function(String))>[
      (
        'in lines of 76 characters',
        (text) => text.replaceAllMapped(
              RegExp('.{76}'),
              (line) => '${line[0]}\r\n',
            ),
      ),
      (
        'between a BEGIN and an END line',
        (text) => '-----BEGIN CERTIFICATE-----\n$text\n'
            '-----END CERTIFICATE-----\n',
      ),
      (
        'with spaces in place of the line breaks',
        (text) => '-----BEGIN PKCS12----- ${text.substring(0, 64)} '
            '${text.substring(64)} -----END PKCS12-----',
      ),
      ('without the padding at its end', (text) => text.replaceAll('=', '')),
    ]) {
      test('comes from a keystore $name', () async {
        final whole = base64.encode([..._keystoreBytes, 1]);
        expect(whole, endsWith('='));
        secrets[_keystore] = form(whole);

        final result = await writeKey();

        expect(result.exitCode, 0, reason: result.errors);
        expect(fileOf(keystore).readAsBytesSync(), [..._keystoreBytes, 1]);
      });
    }

    for (final (type, first) in [('JKS', 0xFE), ('JCEKS', 0xCE)]) {
      test('comes from a keystore of the type $type too', () async {
        secrets[_keystore] = base64.encode([first, 0xED, 0xFE, 0xED, 0, 0]);

        expect((await writeKey()).exitCode, 0);
      });
    }

    for (final path in [properties, keystore]) {
      test('never replaces $path', () async {
        fileOf(path).writeAsStringSync('The key of the developer');

        final result = await writeKey();

        expect(result.exitCode, 1);
        expect(result.errors, startsWith('$path is there already'));
        expect(fileOf(path).readAsStringSync(), 'The key of the developer');
        final other = path == keystore ? properties : keystore;
        expect(fileOf(other).existsSync(), isFalse);
      });
    }

    for (final name in [_keystore, _keystorePassword]) {
      test('writes nothing without $name', () async {
        secrets[name] = '';

        final result = await writeKey();

        expect(result.exitCode, 1);
        expect(result.errors, startsWith('$name has no value.'));
        expect(fileOf(keystore).existsSync(), isFalse);
        expect(fileOf(properties).existsSync(), isFalse);
      });
    }
  });

  group('the scripts of a release', () {
    test('need nothing but Dart: they import only its libraries and each other',
        () {
      for (final MapEntry(key: path, value: text) in scripts.entries) {
        for (final match
            in RegExp("^import '([^']+)'", multiLine: true).allMatches(text)) {
          final uri = match[1]!;
          expect(
            uri.startsWith('dart:') || scripts.containsKey('tool/release/$uri'),
            isTrue,
            reason: '$path: $uri',
          );
        }
      }
    });

    test('name the sections that the README of the app has', () {
      final sections =
          RegExp(r'\bsection\s+"?([A-Z][A-Za-z ]+?)"?\s+of README');
      final named = {
        for (final text in scripts.values)
          for (final match in sections.allMatches(
            // The strings and the comments as one text.
            text.replaceAll(RegExp(r"'\s*\n\s*'|\n// "), ''),
          ))
            match[1]!,
      };

      expect(named, {
        AppEntryRole.setupHeading,
        AppEntryRole.signingHeading,
        CiRole.readmeHeading,
      });
    });
  });
}

/// The JSON in [text], or `null`.
Object? jsonDecodeOrNull(String text) {
  try {
    return jsonDecode(text.trim());
  } on FormatException {
    return null;
  }
}

/// The keystore that the script of the upload key writes.
const _keystoreFile = 'android/upload-keystore.jks';

/// The `skip` of the tests of who may read a file.
final Object _noModes =
    Platform.isWindows ? 'Windows has no mode of a file.' : false;

const _noPermission = 'The caller does not have permission';
const _lowerCode = 'You cannot rollout this release because it does not allow '
    'any existing users to upgrade to the newly added APKs.';

/// Answers with which Google refuses a request, with the start of what the
/// developer reads and the parts of the advice.
typedef _Refusal = (String, Map<Call, List<Trouble>>, String, List<String>);

/// What a check can see of the setup.
final List<_Refusal> _refusalsOfSetup = [
  (
    'a key that somebody deleted',
    {
      Call.signIn: [
        const Answers(
          400,
          '{"error":"invalid_grant","error_description":"Invalid JWT '
          'Signature."}',
        ),
      ],
    },
    'Google did not sign the service account in: "Invalid JWT '
        'Signature." (400).',
    ['Make a new JSON key in Google Cloud', _toGuide],
  ),
  (
    'a machine with a wrong clock',
    {
      Call.signIn: [
        const Answers(
          400,
          '{"error":"invalid_grant","error_description":"Invalid JWT: Token '
          'must be a short-lived token (60 minutes) and in a reasonable '
          'timeframe. Check your iat and exp values in the JWT claim."}',
        ),
      ],
    },
    'Google did not sign the service account in: "Invalid JWT: ',
    ['The clock of this machine is wrong'],
  ),
  (
    'an account that nobody invited, or that has no access yet',
    {
      Call.openEdit: [Answers.error(403, _noPermission)],
    },
    'Google Play did not open the app: "$_noPermission" (403).',
    [
      'has no access to the app. Invite its email address in Play Console',
      'up to two days',
      _toGuide,
    ],
  ),
  (
    'an API that is not enabled, by its code',
    {
      Call.openEdit: [
        Answers.error(403, 'Not enabled.', reason: 'SERVICE_DISABLED'),
      ],
    },
    'Google Play did not open the app: "Not enabled." (403).',
    ['Enable the Google Play Android Developer API', _toGuide],
  ),
  (
    'an API that is not enabled, by its words',
    {
      Call.openEdit: [
        Answers.error(
          403,
          'Google Play Android Developer API has not been used in project '
          '1122 before or it is disabled.',
        ),
      ],
    },
    'Google Play did not open the app: "Google Play Android Developer API has ',
    ['Enable the Google Play Android Developer API', _toGuide],
  ),
  (
    'a Google Cloud project of another developer account',
    {
      Call.openEdit: [
        Answers.error(
          403,
          'Google Cloud Project already in use by another Developer account.',
        ),
      ],
    },
    'Google Play did not open the app: "Google Cloud Project already in use ',
    ['Make a Google Cloud project for this developer account alone', _toGuide],
  ),
  (
    'words that nobody knows',
    {
      Call.openEdit: [Answers.error(400, 'Something new.')],
    },
    'Google Play did not open the app: "Something new." (400).',
    [],
  ),
  (
    'an answer without words',
    {
      Call.openEdit: [const Answers(404, '<html>Not Found</html>')],
    },
    'Google Play did not open the app (404).',
    [],
  ),
];

/// What only the upload can see.
final List<_Refusal> _refusalsOfRelease = [
  (
    'the right to release, which only the commit needs',
    {
      Call.commit: [Answers.error(403, _noPermission)],
    },
    'Google Play did not release the app bundle: "$_noPermission" (403).',
    [
      'may not release the app',
      '"Release apps to testing tracks"',
      'up to two days',
      'Then repeat only the upload, which sends the same app bundle again.',
      _toGuide,
    ],
  ),
  (
    'a used version code, in the older words',
    {
      Call.sendBundle: [
        Answers.error(
          403,
          'APK specifies a version code that has already been used.',
        ),
      ],
    },
    'Google Play did not take the app bundle: "APK specifies a version code ',
    [
      'takes a version code for one app bundle only',
      'start the release again from the build',
    ],
  ),
  (
    'a version code below that of another release',
    {
      Call.commit: [Answers.error(403, _lowerCode)],
    },
    'Google Play did not release the app bundle: "$_lowerCode" (403).',
    [
      'has a higher version code for this app already',
      'start the release again from the build',
    ],
  ),
  (
    'an app bundle with the debug key',
    {
      Call.sendBundle: [
        Answers.error(
          403,
          'You uploaded an APK or Android App Bundle that was signed in debug '
          'mode. You need to sign your APK or Android App Bundle in release '
          'mode.',
        ),
      ],
    },
    'Google Play did not take the app bundle: "You uploaded an APK or ',
    ['The debug key signed the app bundle', AppEntryRole.signingHeading],
  ),
  (
    'an app bundle with another upload key',
    {
      Call.sendBundle: [
        Answers.error(
          403,
          'Your Android App Bundle is signed with the wrong key.',
        ),
      ],
    },
    'Google Play did not take the app bundle: "Your Android App Bundle is ',
    ['by another upload key', 'can reset it', AppEntryRole.signingHeading],
  ),
  (
    'an app bundle with another upload key, in the older words',
    {
      Call.sendBundle: [
        Answers.error(
          403,
          'APK has not been signed with the upload certificate.',
        ),
      ],
    },
    'Google Play did not take the app bundle: "APK has not been signed with ',
    ['by another upload key'],
  ),
  (
    'a declaration on the advertising ID that does not fit',
    {
      Call.commit: [
        Answers.error(
          400,
          'This release includes the com.google.android.gms.permission.AD_ID '
          'permission but your declaration on Play Console says your app '
          "doesn't use advertising ID. You must update your advertising ID "
          'declaration.',
        ),
      ],
    },
    'Google Play did not release the app bundle: "This release includes ',
    ['Correct the answer there, under App content', 'repeat only the upload'],
  ),
  (
    'a declaration that it knows nothing of',
    {
      Call.commit: [Answers.error(400, 'You must complete the form.')],
    },
    'Google Play did not release the app bundle: "You must complete the ',
    ['If Google asks for a declaration', 'repeat only the upload'],
  ),
  (
    'a refusal of the track',
    {
      Call.setTrack: [Answers.error(400, 'Track not found.')],
    },
    'Google Play did not put the app bundle on the internal track: "Track not ',
    [],
  ),
];
