// The scripts that release the app to TestFlight, run as a job of CI runs them:
// as a process, in the directory of an app, with the key as a variable. They
// ask a fake App Store Connect on this machine (fake_app_store_connect.dart).
// Whatever they print, add to the summary of a run or leave in a file is
// searched for the key and for each token, in every test.
@TestOn('vm')
library;

import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';

import 'fake_app_store_connect.dart';
import 'release_scripts.dart';
import 'role_support.dart';

const _key = 'APPLE_API_KEY';
const _keyId = 'APPLE_API_KEY_ID';
const _issuerId = 'APPLE_API_ISSUER_ID';
const _teamId = 'APPLE_TEAM_ID';

const _app = 'com.acme.shop';
const _number = '6479013344';
const _team = 'Q7W8E9R0T1';

const _push = 'aps-environment';
const _appleSignIn = 'com.apple.developer.applesignin';

/// The sentence with which a problem leads the developer to the guide.
const _toGuide = 'See the step "Before releasing to TestFlight from CI, set up '
    'the release" in the section "${AppEntryRole.setupHeading}" of '
    '${AppEntryRole.readmeFile}.';

/// The title of what the check could not check.
const _notChecked = 'Could not check the setup for TestFlight, which may be '
    'right all the same:';

/// The files of the iOS app that the scripts read.
const _project = 'ios/Runner.xcodeproj/project.pbxproj';
const String _storeChecks = AppEntryRole.iosStoreChecksFile;

final CiStoreRelease _testFlight = ciRole
    .pipelineIn(inputOf(ciRole))
    .release
    .stores
    .singleWhere((store) => store.id == 'testflight');

/// The Xcode project of a new app, as far as the scripts read it, with the id
/// [id] of the app in the configuration [configuration].
String _xcodeProject({
  String id = _app,
  String configuration = '"Release-prod"',
}) =>
    '''
// !\$*UTF8*\$!
{
	objects = {
/* Begin XCBuildConfiguration section */
		97C147041CF9000F007C117D /* Release-prod */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				SDKROOT = iphoneos;
			};
			name = "Release-prod";
		};
		331C808D294A63A400263BE5 /* Release-prod */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				GENERATE_INFOPLIST_FILE = YES;
				PRODUCT_BUNDLE_IDENTIFIER = com.acme.tests;
			};
			name = "Release-prod";
		};
		97C147061CF9000F007C117E /* Debug-dev */ = {
			isa = XCBuildConfiguration;
			buildSettings = {
				INFOPLIST_FILE = Runner/Info.plist;
				PRODUCT_BUNDLE_IDENTIFIER = com.acme.other.dev;
			};
			name = "Debug-dev";
		};
		97C147071CF9000F007C117D /* Release-prod */ = {
			isa = XCBuildConfiguration;
			baseConfigurationReference = 7AFA3C8E1D35360C0083082E /* Release.xcconfig */;
			buildSettings = {
				ASSETCATALOG_COMPILER_APPICON_NAME = "AppIcon-prod";
				CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;
				INFOPLIST_FILE = Runner/Info.plist;
				LD_RUNPATH_SEARCH_PATHS = (
					"\$(inherited)",
					"@executable_path/Frameworks",
				);
				/* PRODUCT_BUNDLE_IDENTIFIER = com.acme.old; */
				PRODUCT_BUNDLE_IDENTIFIER = $id;
			};
			name = $configuration;
		};
/* End XCBuildConfiguration section */
	};
}
''';

/// A property list with [entries], XML in a `dict`.
String _plist(String entries) => '''
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
$entries
</dict>
</plist>
''';

/// The entries of the entitlements of an app with push messages and Sign in
/// with Apple.
const _pushAndSignIn = '''
	<key>$_push</key>
	<string>development</string>
	<key>$_appleSignIn</key>
	<array>
		<string>Default</string>
	</array>''';

/// The entry of an Info.plist of an app that uses only exempt encryption.
const _exempt = '''
	<key>ITSAppUsesNonExemptEncryption</key>
	<false/>''';

/// The entry of an Info.plist of an app with encryption of its own.
const _notExempt = '''
	<key>ITSAppUsesNonExemptEncryption</key>
	<true/>''';

void main() {
  late Directory root;
  late ReleaseScripts scripts;
  late File privateKey;
  late String publicKey;

  late FakeAppStoreConnect store;
  late Directory app;
  late Map<String, String> values;

  File fileOf(String path) => File('${app.path}/$path');

  void write(String path, String text) => fileOf(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  /// Makes a throwaway key with the [options] of `openssl genpkey`, in the form
  /// of a .p8 file.
  File newKey(String name, List<String> options) {
    final file = File('${root.path}/$name');
    final made = Process.runSync(
      'openssl',
      ['genpkey', ...options, '-out', file.path],
    );
    expect(made.exitCode, 0, reason: '${made.stderr}');
    return file;
  }

  const ofApple = ['-algorithm', 'EC', '-pkeyopt', 'ec_paramgen_curve:P-256'];

  setUpAll(() async {
    root = Directory.systemTemp.createTempSync('ci_testflight_scripts');
    final template = await renderTemplate(ciRole);
    scripts = await ReleaseScripts.compile(template.files, root);
    privateKey = File('${root.path}/private.p8');
    publicKey = '${root.path}/public.pem';
    if (Platform.isWindows) {
      return privateKey.writeAsStringSync(
        '-----BEGIN PRIVATE KEY-----\nMIGH\n-----END PRIVATE KEY-----\n',
      );
    }
    newKey('private.p8', ofApple);
    final public = Process.runSync(
      'openssl',
      ['pkey', '-in', privateKey.path, '-pubout', '-out', publicKey],
    );
    expect(public.exitCode, 0, reason: '${public.stderr}');
  });

  tearDownAll(() => root.deleteSync(recursive: true));

  setUp(() async {
    store = await FakeAppStoreConnect.start(
      publicKey: publicKey,
      keyId: 'A1B2C3D4E5',
      issuer: '69a6de7f-0c3b-47e3-e053-5b8c7c11a4d1',
    )
      // The ids of the other flavors start as that of the app does.
      ..apps.addAll({
        '6479013341': '$_app.dev',
        _number: _app,
        '6479013342': '$_app.staging',
      })
      ..appIds.addAll([
        (id: 'DEV', identifier: '$_app.dev', capabilities: []),
        (
          id: 'PROD',
          identifier: _app,
          capabilities: [
            'IN_APP_PURCHASE',
            'PUSH_NOTIFICATIONS',
            'APPLE_ID_AUTH',
          ],
        ),
      ])
      ..versions[_number] = {};
    app = Directory.systemTemp.createTempSync('ci_testflight_app');
    write(_project, _xcodeProject());
    write(AppEntryRole.infoPlistFile, _plist(_exempt));
    write(AppEntryRole.iosEntitlementsFile, _plist(_pushAndSignIn));
    write('pubspec.yaml', 'name: shop\nversion: 1.2.0+7\n');
    values = {
      _key: privateKey.readAsStringSync(),
      _keyId: store.keyId,
      _issuerId: store.issuer,
      _teamId: _team,
    };
  });

  tearDown(() async {
    await store.close();
    app.deleteSync(recursive: true);
    expect(store.wrong, isEmpty);
  });

  /// The key and the tokens, which no file may have.
  Set<String> secrets() => {values[_key]!, ...store.secrets};

  /// Fails when [run] printed a value of the developer or a token, or when a
  /// file of the app, or of the temporary directory in it, has a secret.
  void expectNoSecretOf(ReleaseRun run) {
    expectNoneOf(
      {...values.values, ...secrets()},
      '${run.output}\n${run.errors}\n${run.summary}',
    );
    for (final file in app.listSync(recursive: true).whereType<File>()) {
      expectNoneOf(secrets(), String.fromCharCodes(file.readAsBytesSync()));
    }
  }

  Future<ReleaseRun> check({
    Map<String, String> environment = const {},
  }) async {
    final process = await scripts.start(
      _testFlight.check,
      app: app,
      port: store.port,
      values: values,
      environment: environment,
    );
    final run = await scripts.resultOf(process, app: app);
    expectNoSecretOf(run);
    return run;
  }

  group(
    'the check of the setup for TestFlight',
    () {
      /// Everything that the check asks.
      const everything = [
        Ask.apps,
        Ask.appIds,
        Ask.capabilities,
        Ask.versions,
      ];

      test('passes with a setup that is complete, and asks for nothing twice',
          () async {
        final result = await check();

        expect(result.exitCode, 0, reason: result.errors);
        expect(store.asked, everything);
        expect(notesOf(result), isEmpty);
        expect(
          result.output,
          startsWith('The check found no problem in the setup for TestFlight.'),
        );
        expect(result.summary, '${result.output.trim()}\n\n');
      });

      test('tells what it cannot see, with and without a problem', () async {
        final complete = await check();
        values[_teamId] = '';
        final incomplete = await check();

        const unseen = 'No check can see this before a release to TestFlight:';
        final list = complete.output.substring(complete.output.indexOf(unseen));
        expect(list, contains('the role Admin'));
        expect(list, contains('a letter with an accent'));
        expect(list, contains('the Team ID is that of the team'));
        expect(incomplete.errors, endsWith(list));
      });

      test(
          'reports every problem at once, each with the step that solves it, '
          'and asks Apple nothing without a key', () async {
        write(_project, _xcodeProject(id: 'com.example.shop'));
        write(AppEntryRole.infoPlistFile, _plist(_notExempt));
        write(_storeChecks, 'echo "error: Set the id of the shop."; exit 1');
        values.updateAll((name, value) => '');

        final result = await check();

        expect(result.exitCode, 1);
        expect(
          result.errors,
          startsWith('A release to TestFlight would fail:\n\n- '),
        );
        final problems = problemsOf(result);
        expect(problems, hasLength(7));
        expect(problems[0], contains('`com.example.shop`'));
        expect(problems[0], contains('section ${AppEntryRole.signingHeading}'));
        for (final (index, (name, kind)) in const [
          (_key, 'a secret'),
          (_keyId, 'a variable'),
          (_issuerId, 'a variable'),
          (_teamId, 'a variable'),
        ].indexed) {
          expect(
            problems[index + 1],
            allOf(
              startsWith('- $name has no value. Add it to CI as $kind: '),
              endsWith(_toGuide),
            ),
          );
        }
        expect(problems[5], contains('`ITSEncryptionExportComplianceCode`'));
        expect(problems[6], startsWith('- Set the id of the shop.'));
        expect(store.asked, isEmpty);
        expect(result.summary, '${result.errors.trim()}\n\n');
      });

      test('names each variable as the role gives it to the developer', () {
        final secretOf = {
          for (final variable in _testFlight.check.variables)
            variable.name: variable.secret,
        };
        expect(secretOf, {
          _key: true,
          _keyId: false,
          _issuerId: false,
          _teamId: false,
        });
      });

      for (final (what, name, value) in [
        ('the name of the file', _key, 'AuthKey_A1B2C3D4E5.p8'),
        (
          'a key without its last lines',
          _key,
          '-----BEGIN PRIVATE KEY-----\nMI'
        ),
        ('the name of the file', _keyId, 'AuthKey_A1B2C3D4E5.p8'),
        ('a key ID in small letters', _keyId, 'a1b2c3d4e5'),
        ('the key ID', _issuerId, 'A1B2C3D4E5'),
        ('the name of the team', _teamId, 'Acme Shop Ltd'),
      ]) {
        test('refuses $what as $name, and does not print it', () async {
          values[name] = value;

          final result = await check();

          expect(result.exitCode, 1);
          expect(
            problemsOf(result).single,
            allOf(contains(name), contains(' is not the '), endsWith(_toGuide)),
          );
          // An id of another form still does not hide a problem of the app.
          expect(store.asked, name == _teamId ? everything : isEmpty);
        });
      }

      test('refuses a private key that openssl cannot sign with', () async {
        final whole = privateKey.readAsStringSync();
        final rsa = newKey('rsa.p8', ['-algorithm', 'RSA']);
        for (final key in [
          whole.replaceRange(60, 100, ''),
          whole.replaceAll('\n', r'\n'),
          rsa.readAsStringSync(),
        ]) {
          values[_key] = key;

          final result = await check();

          expect(result.exitCode, 1);
          expect(
            problemsOf(result).single,
            '- APPLE_API_KEY is not the text of a .p8 file. Copy all of the '
            'file, also the lines with BEGIN and END. $_toGuide',
          );
          expect(notesOf(result), isEmpty);
        }
        expect(store.asked, isEmpty);
      });

      test('takes the values as somebody pastes them', () async {
        values = {
          _key: '\n${privateKey.readAsStringSync().trim()}'
              .replaceAll('\n', '\r\n'),
          _keyId: ' ${store.keyId}\n',
          _issuerId: '${store.issuer}\n',
          _teamId: '$_team ',
        };

        final result = await check();

        expect(result.exitCode, 0, reason: result.errors);
      });

      for (final (which, app) in [
        ('only the app of another flavor', '$_app.dev'),
        ('no app', null),
      ]) {
        test('reports an app that is missing in App Store Connect with $which',
            () async {
          store.apps
            ..clear()
            ..addAll({if (app != null) '6479013341': app});

          final result = await check();

          expect(result.exitCode, 1);
          expect(
            problemsOf(result).single,
            '- App Store Connect has no app with the id `$_app`. Create it '
            'there, under Apps, since the API cannot do it. $_toGuide',
          );
          // An app that is missing hides nothing about its App ID.
          expect(store.asked, [Ask.apps, Ask.appIds, Ask.capabilities]);
        });
      }

      test('reports an App ID that is missing, with what the app needs',
          () async {
        store.appIds.removeLast();

        final result = await check();

        expect(result.exitCode, 1);
        expect(
          problemsOf(result).single,
          '- Your team has no App ID `$_app`. Register it at '
          'developer.apple.com/account, under Identifiers, with the '
          'capabilities Push Notifications, Sign In with Apple. $_toGuide',
        );
        expect(store.asked, [Ask.apps, Ask.appIds, Ask.versions]);
      });

      test('reports each capability that the App ID lacks', () async {
        store.appIds
          ..clear()
          ..add((id: 'PROD', identifier: _app, capabilities: []));

        final problems = problemsOf(await check());

        expect(problems, hasLength(2));
        for (final (index, name)
            in ['Push Notifications', 'Sign In with Apple'].indexed) {
          expect(
            problems[index],
            startsWith('- The App ID `$_app` lacks the capability $name, '),
          );
          expect(problems[index], endsWith(_toGuide));
        }
      });

      test('knows the capability of each entitlement that a module can add',
          () async {
        store.appIds
          ..clear()
          ..add((id: 'PROD', identifier: _app, capabilities: []));
        for (final key in AppEntryRole.paidTeamEntitlements) {
          write(
            AppEntryRole.iosEntitlementsFile,
            _plist('<key>$key</key><string>development</string>'),
          );

          final result = await check();

          expect(problemsOf(result), hasLength(1), reason: key);
          expect(notesOf(result), isEmpty);
        }
      });

      test('only tells of an entitlement whose capability it does not know',
          () async {
        write(
          AppEntryRole.iosEntitlementsFile,
          _plist('<key>com.apple.developer.healthkit</key><true/>'),
        );

        final result = await check();

        expect(result.exitCode, 0, reason: result.errors);
        expect(
          notesOf(result).single,
          contains('`com.apple.developer.healthkit`'),
        );
      });

      test('asks for no capability for an app without entitlements', () async {
        store.appIds
          ..clear()
          ..add((id: 'PROD', identifier: _app, capabilities: []));
        write(
          AppEntryRole.iosEntitlementsFile,
          _plist('<!--\n$_pushAndSignIn\n-->'),
        );
        expect((await check()).exitCode, 0);

        fileOf(AppEntryRole.iosEntitlementsFile).deleteSync();
        expect((await check()).exitCode, 0);
      });

      test('reports a variable of Xcode in the entitlements', () async {
        write(
          AppEntryRole.iosEntitlementsFile,
          _plist(
            '<key>keychain-access-groups</key><array>'
            r'<string>$(AppIdentifierPrefix)com.acme</string></array>',
          ),
        );

        final result = await check();

        expect(result.exitCode, 1);
        expect(
          problemsOf(result).single,
          allOf(contains(r'`$(...)`'), contains(r'`$(AppIdentifierPrefix)`')),
        );
      });

      for (final state in [
        'PENDING_DEVELOPER_RELEASE',
        'PENDING_APPLE_RELEASE',
        'PROCESSING_FOR_DISTRIBUTION',
        'READY_FOR_DISTRIBUTION',
        'REPLACED_WITH_NEW_VERSION',
      ]) {
        test('reports a version that Apple closed: $state', () async {
          store.versions[_number] = {'1.2.0': state, '1.1.0': state};

          final result = await check();

          expect(result.exitCode, 1);
          expect(
            problemsOf(result).single,
            '- Apple has approved version 1.2.0 of the app for the App Store, '
            'and takes no more builds of it or of a lower one. The next build '
            'has version 1.2.0: raise `version` in pubspec.yaml.',
          );
        });
      }

      test('takes a version that Apple has not approved yet', () async {
        store.versions[_number] = {
          '1.2.0': 'PREPARE_FOR_SUBMISSION',
          '1.1.0': 'READY_FOR_DISTRIBUTION',
          '1.3.0': 'IN_REVIEW',
        };

        expect((await check()).exitCode, 0);
      });

      for (final (pubspec, plist, closed, next) in [
        ('version: 1.10.0+7', '', '1.9.0', null),
        ('version: 1.9.0+7', '', '1.10.0', '1.9.0'),
        ('version: 2.0+7', '', '2', '2.0.0'),
        ("version: '1.2.0-beta.1'", '', '1.2.0', null),
        ('version: "1.2.0"', '', '1.2.0', '1.2.0'),
        ('# version: 3.0.0', '', '1.0.0', '1.0.0'),
        ('version: 1.0.0', r'$(FLUTTER_BUILD_NAME)', '1.0.0', '1.0.0'),
        ('version: 1.0.0', '1.0.1', '1.0.0', null),
      ]) {
        test('compares `$pubspec` and "$plist" with the version $closed',
            () async {
          write('pubspec.yaml', 'name: shop\n$pubspec\nflutter:\n');
          write(
            AppEntryRole.infoPlistFile,
            _plist(
              '$_exempt\n<key>CFBundleShortVersionString</key>\n'
              '<string>$plist</string>',
            ).replaceAll(
              RegExp(r'<key>CFBundleShort\w+</key>\n<string></string>'),
              '',
            ),
          );
          store.versions[_number] = {closed: 'READY_FOR_DISTRIBUTION'};

          final result = await check();

          if (next == null) {
            expect(result.exitCode, 0, reason: result.errors);
          } else {
            expect(
              problemsOf(result).single,
              contains('The next build has version $next: raise '),
            );
          }
        });
      }

      group('goes on after a refusal', () {
        test('of the App IDs, and says where to look', () async {
          store.trouble[Ask.appIds] = [Refuses.role()];
          store.versions[_number] = {'1.2.0': 'READY_FOR_DISTRIBUTION'};

          final result = await check();

          // The release needs no answer to it, and the closed version shows.
          expect(problemsOf(result), hasLength(1));
          expect(problemsOf(result).single, contains('approved version 1.2.0'));
          expect(
            notesOf(result).single,
            allOf(
              startsWith('- App Store Connect did not show the App IDs of your '
                  'team: "This request is forbidden for security reasons The '
                  'API key in use does not allow this request" (403).'),
              contains('under Identifiers, whether the App ID `$_app` has'),
            ),
          );
        });

        test('of the versions, as for an app that never had one', () async {
          store.trouble[Ask.versions] = [
            Refuses.error(
              400,
              'PARAMETER_ERROR.INVALID',
              'A parameter has an invalid value',
              'There is no version.',
            ),
          ];

          final result = await check();

          expect(result.exitCode, 0, reason: result.errors);
          expect(
            notesOf(result).single,
            allOf(
              contains('did not show the versions of the app: "A parameter'),
              contains('approved version 1.2.0 of the app already'),
            ),
          );
        });

        test('of the apps, which is a problem', () async {
          store.trouble[Ask.apps] = [Refuses.role()];
          store.appIds.removeLast();

          final problems = problemsOf(await check());

          expect(problems, hasLength(2));
          expect(
            problems[0],
            allOf(
              startsWith('- App Store Connect did not show your apps: '),
              contains('The key needs the role Admin'),
              endsWith(_toGuide),
            ),
          );
          expect(problems[1], contains('has no App ID `$_app`'));
        });

        test('and asks once for what the release does not need', () async {
          store.trouble.addAll({
            Ask.capabilities: [const Drops()],
            Ask.versions: [const Refuses(503, '')],
          });

          final result = await check();

          expect(result.exitCode, 0, reason: result.errors);
          expect(store.asked, everything);
          expect(notesOf(result), hasLength(2));
          expect(notesOf(result)[0], contains('The connection to '));
          expect(notesOf(result)[1], contains('(503)'));
        });
      });

      for (final (name, refusal, words, advice) in [
        (
          'a key that Apple does not take',
          Refuses.key(),
          'Authentication credentials are missing or invalid.',
          'do not belong together, or somebody revoked the key. It has to be a '
              'team key',
        ),
        (
          'an agreement that nobody accepted',
          Refuses.agreement(),
          'A required agreement is missing or has expired.',
          'The Account Holder of your team has to accept it',
        ),
      ]) {
        test('asks nothing more after $name, and looks at the app all the same',
            () async {
          store.trouble[Ask.apps] = [refusal];
          write(AppEntryRole.infoPlistFile, _plist(_notExempt));

          final result = await check();

          expect(result.exitCode, 1);
          expect(store.asked, [Ask.apps]);
          final problems = problemsOf(result);
          expect(problems, hasLength(2));
          expect(
            problems[0],
            allOf(
              startsWith('- App Store Connect did not show your apps: "$words'),
              contains(advice),
            ),
          );
          expect(problems[1], contains('ITSEncryptionExportComplianceCode'));
        });
      }

      for (final (name, change) in [
        ('another key', () => newKey('other.p8', ofApple).readAsStringSync()),
        ('the ID of another key', () => 'Z9Y8X7W6V5'),
        ('another issuer', () => '00000000-0000-4000-8000-000000000000'),
      ]) {
        test('reports $name, with the words of Apple', () async {
          values[switch (name) {
            'another key' => _key,
            'another issuer' => _issuerId,
            _ => _keyId,
          }] = change();

          expect(problemsOf(await check()).single, contains('(401). Either '));
        });
      }

      test('tries the key also when it does not know the app', () async {
        fileOf(_project).deleteSync();
        store.trouble[Ask.apps] = [Refuses.agreement()];

        final result = await check();

        expect(problemsOf(result), hasLength(2));
        expect(problemsOf(result)[1], contains('The Account Holder'));
        expect(store.asked, [Ask.apps]);
      });

      test('asks again after a fault that passes', () async {
        store.trouble[Ask.apps] = [
          const Refuses(500, '<html>Internal Server Error</html>'),
          const Drops(),
          Refuses.error(429, 'RATE_LIMIT_EXCEEDED', 'Too many requests.', ''),
          null,
        ];

        final result = await check();

        expect(result.exitCode, 0, reason: result.errors);
        expect(store.asked, [Ask.apps, Ask.apps, Ask.apps, ...everything]);
        expect(result.output, contains('(500). Trying again in 5 seconds.'));
        expect(
          result.output,
          contains('"Too many requests." (429). Trying again in 45 seconds.'),
        );
      });

      for (final (name, obstacle, words) in const [
        ('breaks the connection', Drops(), 'The connection to '),
        ('never answers', Waits(), 'api.appstoreconnect.apple.com did not an'),
        ('has a page in place of an answer', Refuses(200, '<html>'), 'no data'),
      ]) {
        test('does not call the setup wrong when Apple $name', () async {
          store.trouble[Ask.apps] = [for (var i = 0; i < 9; i++) obstacle];

          final result = await check();

          expect(result.exitCode, 1);
          expect(result.errors, startsWith('$_notChecked\n\n- '));
          expect(
            problemsOf(result).single,
            allOf(
              contains(words),
              endsWith(' Start the release again later.'),
            ),
          );
          expect(result.errors, isNot(contains('would fail')));
          expect(store.asked, List.filled(4, Ask.apps));
        });
      }

      test('says that openssl is missing, and not that the key is wrong',
          () async {
        final result = await check(environment: {'PATH': root.path});

        expect(result.exitCode, 1);
        expect(
          result.errors,
          startsWith('$_notChecked\n\n- openssl did not start.'),
        );
      });

      for (final (name, entries, problem, note) in [
        ('an answer that is missing', '', null, 'does not say whether it uses'),
        ('an answer in a comment', '<!--$_exempt-->', null, 'does not say'),
        ('the answer false', _exempt, null, null),
        (
          'the answer NO',
          _exempt.replaceFirst('<false/>', '<string>NO</string>'),
          null,
          null,
        ),
        ('the answer true without a code', _notExempt, 'legal statement', null),
        (
          'the answer YES with an empty code',
          '${_notExempt.replaceFirst('<true/>', '<string>YES</string>')}'
              '<key>ITSEncryptionExportComplianceCode</key><string></string>',
          'legal statement',
          null,
        ),
        (
          'the answer true with a code',
          '$_notExempt<key>ITSEncryptionExportComplianceCode</key>'
              '<string>1b2c3d4e-0000</string>',
          null,
          null,
        ),
      ]) {
        test('looks at the question about encryption: $name', () async {
          write(AppEntryRole.infoPlistFile, _plist(entries));

          final result = await check();

          expect(result.exitCode, problem == null ? 0 : 1);
          if (problem != null) {
            expect(problemsOf(result).single, contains(problem));
          }
          expect(notesOf(result), hasLength(note == null ? 0 : 1));
          if (note != null) expect(notesOf(result).single, contains(note));
        });
      }

      group('runs the store checks of the modules', () {
        test('as Xcode does, but without the key', () async {
          write(_storeChecks, r'''
if [ "$CONFIGURATION $ACTION $CODE_SIGNING_ALLOWED" != "Release-prod install YES" ] ||
  [ ! -f "$SRCROOT/Runner/Info.plist" ]; then
  echo "error: Not a build for the App Store."; exit 1
fi
if env | grep -q APPLE_; then echo "error: The key is here."; exit 1; fi
''');

          final result = await check();

          expect(result.exitCode, 0, reason: result.errors);
        });

        test('and shows each of their errors as a problem', () async {
          write(_storeChecks, '''
echo "Checking the shop"
echo "error: The id of the shop is missing."
echo "error: Register the shop." >&2
exit 1
''');

          final result = await check();

          expect(result.exitCode, 1);
          const from = 'This comes from $_storeChecks, which stops at its '
              'first problem, so another one may follow.';
          expect(problemsOf(result), [
            '- The id of the shop is missing. $from',
            '- Register the shop. $from',
          ]);
        });

        test('and says so when they fail without a reason', () async {
          write(_storeChecks, 'exit 3');

          final result = await check();

          expect(result.errors, startsWith('$_notChecked\n\n- $_storeChecks '));
          expect(problemsOf(result).single, contains('exit code 3'));
        });
      });

      for (final (name, project, id) in [
        (
          'in quotes',
          _xcodeProject(id: '"com.acme.shop-2"'),
          'com.acme.shop-2'
        ),
        (
          'under a name that only starts like com.example',
          _xcodeProject(id: 'com.examples.shop'),
          'com.examples.shop',
        ),
        (
          'of a project without quotes',
          _xcodeProject(configuration: 'Release-prod'),
          _app,
        ),
      ]) {
        test('reads the id $name', () async {
          store.apps[_number] = id;
          store.appIds.add(
            (
              id: 'NEW',
              identifier: id,
              capabilities: ['PUSH_NOTIFICATIONS', 'APPLE_ID_AUTH'],
            ),
          );
          write(_project, project);

          final result = await check();

          expect(result.exitCode, 0, reason: result.errors);
        });
      }

      for (final (name, project, words) in [
        (
          'the flavor has another name',
          _xcodeProject(configuration: '"Release-production"'),
          'no build configuration `Release-prod` of the app',
        ),
        ('the project is missing', null, 'no build configuration'),
        (
          'the id is a variable',
          _xcodeProject(id: r'"$(APP_ID)"'),
          'no `PRODUCT_BUNDLE_IDENTIFIER = <the id of the app>;`',
        ),
      ]) {
        test('tells that it does not know the app when $name', () async {
          project == null
              ? fileOf(_project).deleteSync()
              : write(_project, project);

          final result = await check();

          expect(result.exitCode, 1);
          expect(problemsOf(result).single, contains(words));
        });
      }
    },
    skip: needsOpenssl,
  );

  test(
    'the check says on Windows that it does not run there',
    () async {
      write(_storeChecks, 'exit 0');

      final result = await check();

      expect(result.exitCode, 1);
      expect(
        result.errors,
        contains('- The scripts of a release run on macOS and Linux only.'),
      );
      expect(store.asked, isEmpty);
    },
    testOn: 'windows',
  );

  group(
    'the signature of a token',
    () {
      /// Runs the check with an openssl that makes [signature], in DER.
      Future<ReleaseRun> checkWith(List<int> signature) {
        final file = File('${app.path}/signature')..writeAsBytesSync(signature);
        final path = Directory('${app.path}/bin')..createSync();
        final openssl = File('${path.path}/openssl')
          ..writeAsStringSync('#!/bin/sh\ncat > /dev/null; cat "${file.path}"');
        Process.runSync('chmod', ['755', openssl.path]);
        return check(
          environment: {'PATH': '${path.path}:${Platform.environment['PATH']}'},
        );
      }

      final whole = List.generate(32, (i) => i + 1);
      final negative = List.generate(32, (i) => 0xFF - i);
      for (final (name, r, s, raw) in [
        ('two whole numbers', whole, whole, [...whole, ...whole]),
        (
          'numbers with the zero of DER before them',
          [0, ...negative],
          [0, ...negative],
          [...negative, ...negative],
        ),
        (
          'a short first number',
          whole.sublist(0, 30),
          [0, ...negative],
          [0, 0, ...whole.sublist(0, 30), ...negative],
        ),
        (
          'a short second number',
          whole,
          [0, 0x80, 7],
          [...whole, ...List.filled(30, 0), 0x80, 7],
        ),
      ]) {
        test('has 32 bytes for each number of $name', () async {
          store.signature = raw;

          final result = await checkWith([
            0x30, r.length + s.length + 4, //
            0x02, r.length, ...r,
            0x02, s.length, ...s,
          ]);

          expect(result.exitCode, 0, reason: result.errors);
        });
      }
    },
    skip: needsOpenssl,
  );
}
