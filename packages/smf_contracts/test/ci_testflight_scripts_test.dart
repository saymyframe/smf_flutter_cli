// The scripts that release the app to TestFlight, run as a job of CI runs them:
// as a process, in the directory of an app, with the key as a variable. They
// ask a fake App Store Connect on this machine (fake_app_store_connect.dart),
// and the upload starts the tools of Xcode in fake_xcode.dart. Whatever they
// print, add to the summary of a run or leave in a file is searched for the key
// and for each token, in every test.
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

import 'fake_app_store_connect.dart';
import 'fake_xcode.dart';
import 'release_scripts.dart';
import 'role_support.dart';

const _key = 'APPLE_API_KEY';
const _keyId = 'APPLE_API_KEY_ID';
const _issuerId = 'APPLE_API_ISSUER_ID';
const _teamId = 'APPLE_TEAM_ID';

const _app = 'com.acme.shop';
const _number = '6479013344';
const String _team = FakeAppStoreConnect.team;

const _push = 'aps-environment';
const _appleSignIn = 'com.apple.developer.applesignin';

/// The sentence with which a problem leads the developer to the guide.
const _toGuide = 'See the step "Before releasing to TestFlight from CI, set up '
    'the release" in the section "${AppEntryRole.setupHeading}" of '
    '${AppEntryRole.readmeFile}.';

/// The end of a problem that comes before the upload.
const _onlyAgain = 'Nothing was sent. Once this is solved, repeat only the '
    'upload: it takes the same archive again.';

/// The title of what no check can see.
const _notSeen = 'No check can see this before a release to TestFlight:';

/// What the check and the upload say of an app with an app extension.
const _noExtension = 'The app has an app extension, such as a widget, which '
    'needs an App ID and a signature with entitlements of its own, and the '
    'scripts sign only the app. Teach ${CiRole.uploadToTestFlightFile} to sign '
    'the extension before the app, and then take `extensionProblem` out of it '
    'and out of ${CiRole.checkReleaseFile}.';

/// The title of what the check could not check.
const _notChecked = 'Could not check the setup for TestFlight, which may be '
    'right all the same:';

/// The last line of an upload of an app that says nothing of encryption.
const _encryptionQuestion = 'Testers do not get this build until you answer '
    'the encryption question in App Store Connect.';

/// The files of the iOS app that the scripts read.
const _project = 'ios/Runner.xcodeproj/project.pbxproj';
const String _storeChecks = AppEntryRole.iosStoreChecksFile;

final CiStoreRelease _testFlight = ciRole
    .pipelineIn(inputOf(ciRole))
    .release
    .stores
    .singleWhere((store) => store.id == 'testflight');

/// The Xcode project of a new app, as far as the scripts read it, with the id
/// [id] of the app in the configuration [configuration], which names its
/// entitlements with [entitlements]. [targets] has more objects of the project.
String _xcodeProject({
  String id = _app,
  String configuration = '"Release-prod"',
  String entitlements = 'CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;',
  String targets = '',
}) =>
    '''
// !\$*UTF8*\$!
{
	objects = {
$targets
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
				CODE_SIGN_ENTITLEMENTS = Runner/RunnerDev.entitlements;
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
				$entitlements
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

/// A file of entitlements that `prod` has for itself, and the build setting
/// with which the Xcode project names it.
const _prodEntitlements = 'ios/Runner/Runner Prod.entitlements';
const _ofProd = 'CODE_SIGN_ENTITLEMENTS = "Runner/Runner Prod.entitlements";';

/// A target of an Xcode project whose product has the type [type].
String _targetOf(String type) => '''
		97C146ED1CF9000F007C117D /* Target */ = {
			isa = PBXNativeTarget;
			name = Target;
			productType = "$type";
		};''';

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
  late Directory tools;
  late File privateKey;
  late String publicKey;

  late FakeAppStoreConnect store;
  late Directory app;
  late Map<String, String> values;

  File fileOf(String path) => File('${app.path}/$path');

  void write(String path, String text) => fileOf(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  setUpAll(() async {
    root = Directory.systemTemp.createTempSync('ci_testflight_scripts');
    final template = await renderTemplate(ciRole);
    scripts = await ReleaseScripts.compile(template.files, root);
    tools = Directory('${root.path}/tools');
    privateKey = File('${root.path}/private.p8');
    if (Platform.isWindows) {
      publicKey = '';
      // pub.dev refuses a package whose text has a whole key, even one that is
      // made up.
      const label = 'PRIVATE KEY';
      return privateKey.writeAsStringSync(
        '-----BEGIN $label-----\nMIGH\n-----END $label-----\n',
      );
    }
    writeFakeXcode(tools);
    newKey(privateKey.path);
    publicKey = publicPartOf(privateKey);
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
        write(AppEntryRole.infoPlistFile, _plist(_notExempt));
        final incomplete = await check();

        final list = complete.output.substring(
          complete.output.indexOf(_notSeen),
        );
        expect(list, contains('the role Admin'));
        expect(
          list,
          stringContainsInOrder([
            'a letter with an accent',
            // The name of the button of Apple, and what it does to other apps.
            'then revoke the cloud-managed Apple Distribution certificate',
            'any app of the team that nobody has submitted for review yet may ',
          ]),
        );
        expect(incomplete.errors, endsWith(list));
      });

      group('compares the Team ID with the prefix of the App ID', () {
        const unseen = '- Whether the Team ID is that of the team that your '
            'key is of.';

        test('and lists it as nothing to look at when they are the same',
            () async {
          final result = await check();

          expect(notesOf(result), isEmpty);
          expect(listOf(result, _notSeen), isNot(contains(unseen)));
        });

        test('and only tells of another one, as an old App ID may have',
            () async {
          store.prefix = 'A0B1C2D3E4';

          final result = await check();

          expect(result.exitCode, 0, reason: result.errors);
          expect(
            notesOf(result).single,
            allOf(
              startsWith('- The App ID `$_app` has another prefix than the '
                  'value of $_teamId.'),
              // The log may be public.
              isNot(contains(store.prefix)),
            ),
          );
          expect(listOf(result, _notSeen), isNot(contains(unseen)));
        });

        test('and says that it cannot see it without an App ID', () async {
          store.appIds.removeLast();

          expect(listOf(await check(), _notSeen), contains(unseen));
        });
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
        final rsa = newKey(
          '${root.path}/rsa.p8',
          options: const ['-algorithm', 'RSA'],
        );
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

      // App Store Connect offers only an App ID of the team for a new app.
      test('names the App ID before the app when both are missing', () async {
        store.apps.clear();
        store.appIds.clear();

        final problems = problemsOf(await check());

        expect(problems, hasLength(2));
        expect(problems[0], startsWith('- Your team has no App ID `$_app`.'));
        expect(problems[1], startsWith('- App Store Connect has no app with '));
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
      });

      test('reads the entitlements that `prod` has for itself', () async {
        store.appIds
          ..clear()
          ..add((id: 'PROD', identifier: _app, capabilities: []));
        write(_project, _xcodeProject(entitlements: _ofProd));
        write(AppEntryRole.iosEntitlementsFile, _plist(''));
        write(_prodEntitlements, _plist(_pushAndSignIn));

        final problems = problemsOf(await check());

        expect(problems, hasLength(2));
        expect(problems, everyElement(contains('which $_prodEntitlements ')));
      });

      for (final (name, entitlements) in [
        ('nothing', ''),
        (
          'a path with a variable',
          r'CODE_SIGN_ENTITLEMENTS = "$(SRCROOT)/Runner/Runner.entitlements";',
        ),
        (
          'a file that is not there',
          'CODE_SIGN_ENTITLEMENTS = Runner/Gone.entitlements;',
        ),
      ]) {
        test('reports a project that names $name as the entitlements',
            () async {
          write(_project, _xcodeProject(entitlements: entitlements));
          store.appIds.removeLast();

          final problems = problemsOf(await check());

          // An App ID that is missing shows all the same.
          expect(problems, hasLength(2));
          expect(
            problems[0],
            allOf(
              contains('`CODE_SIGN_ENTITLEMENTS = '),
              contains('does not know what the app asks Apple for'),
            ),
          );
          expect(problems[1], contains('has no App ID `$_app`'));
        });
      }

      for (final variable in [
        r'$(AppIdentifierPrefix)',
        r'${AppIdentifierPrefix}',
      ]) {
        test('reports the variable $variable of Xcode in the entitlements',
            () async {
          write(
            AppEntryRole.iosEntitlementsFile,
            _plist(
              '<key>keychain-access-groups</key><array>'
              '<string>${variable}com.acme</string></array>',
            ),
          );

          final result = await check();

          expect(result.exitCode, 1);
          expect(
            problemsOf(result).single,
            allOf(
              contains(r'`$(...)` or `${...}`'),
              contains(r'`$(AppIdentifierPrefix)`'),
            ),
          );
        });
      }

      for (final type in [
        'com.apple.product-type.app-extension',
        'com.apple.product-type.app-extension.messages',
        'com.apple.product-type.extensionkit-extension',
      ]) {
        test('reports a target of the type $type, which the upload refuses',
            () async {
          write(_project, _xcodeProject(targets: _targetOf(type)));

          final result = await check();

          expect(result.exitCode, 1);
          expect(problemsOf(result).single, '- $_noExtension');
        });
      }

      test('takes the targets of the app and of its tests', () async {
        write(
          _project,
          _xcodeProject(
            targets: [
              _targetOf('com.apple.product-type.application'),
              _targetOf('com.apple.product-type.bundle.unit-test'),
              '// productType = "com.apple.product-type.app-extension";',
            ].join('\n'),
          ),
        );

        final result = await check();

        expect(result.exitCode, 0, reason: result.errors);
      });

      for (final state in [
        'PENDING_DEVELOPER_RELEASE',
        'PENDING_APPLE_RELEASE',
        'PROCESSING_FOR_DISTRIBUTION',
        'READY_FOR_DISTRIBUTION',
        'REPLACED_WITH_NEW_VERSION',
      ]) {
        test('reports a version that Apple closed: $state', () async {
          // Apple gives them in no order that it tells of.
          store.versions[_number] = {'1.1.0': state, '1.2.0': state};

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
        // An app for the Mac may have the same number, and versions of its own.
        store.versionsForMac[_number] = {'9.0.0': 'READY_FOR_DISTRIBUTION'};

        final result = await check();

        expect(result.exitCode, 0, reason: result.errors);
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
          store.trouble[Ask.appIds] = [
            Refuses.error(
              400,
              'PARAMETER_ERROR.INVALID',
              'A parameter has an invalid value',
              'There is no such filter.',
            ),
          ];
          store.versions[_number] = {'1.2.0': 'READY_FOR_DISTRIBUTION'};

          final result = await check();

          // The release needs no answer to it, and the closed version shows.
          expect(problemsOf(result), hasLength(1));
          expect(problemsOf(result).single, contains('approved version 1.2.0'));
          expect(
            notesOf(result).single,
            allOf(
              startsWith('- App Store Connect did not show the App IDs of your '
                  'team: "A parameter has an invalid value There is no such '
                  'filter." (400).'),
              contains('under Identifiers, whether the App ID `$_app` has'),
            ),
          );
        });

        // The report must not say of the role that no check can see it, right
        // below the problem that names it.
        final noRole = isNot(contains(contains('the role Admin')));

        // Apple refuses no question to a key with the role Admin, and signs
        // the app for no other key.
        test('for the role of the key, which is a problem in any answer',
            () async {
          for (final ask in [Ask.appIds, Ask.capabilities, Ask.versions]) {
            store.trouble[ask] = [Refuses.role()];
            store.asked.clear();

            final result = await check();

            expect(result.exitCode, 1);
            expect(
              problemsOf(result).single,
              allOf(
                contains('The API key in use does not allow this request'),
                contains('The key needs the role Admin'),
              ),
            );
            expect(notesOf(result), isEmpty);
            expect(listOf(result, _notSeen), allOf(isNotEmpty, noRole));
            expect(store.asked, contains(Ask.versions));
          }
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

          final result = await check();

          final problems = problemsOf(result);
          expect(problems, hasLength(2));
          expect(problems[0], contains('has no App ID `$_app`'));
          expect(
            problems[1],
            allOf(
              startsWith('- App Store Connect did not show your apps: '),
              contains('The key needs the role Admin'),
              contains('Revoke the old one only when nothing else uses it'),
              endsWith(_toGuide),
            ),
          );
          expect(listOf(result, _notSeen), allOf(isNotEmpty, noRole));
        });

        test('for the role of the key, also when it does not know the app',
            () async {
          fileOf(_project).deleteSync();
          store.trouble[Ask.apps] = [Refuses.role()];

          final result = await check();

          expect(problemsOf(result), hasLength(2));
          expect(
            problemsOf(result)[1],
            contains('The key needs the role Admin'),
          );
          expect(listOf(result, _notSeen), allOf(isNotEmpty, noRole));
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

        test('takes $name for a problem also in a later answer', () async {
          store.trouble[Ask.appIds] = [refusal];

          final result = await check();

          expect(result.exitCode, 1);
          expect(problemsOf(result).single, contains(advice));
          expect(notesOf(result), isEmpty);
          expect(store.asked, [Ask.apps, Ask.appIds]);
        });
      }

      for (final (name, change) in [
        (
          'another key',
          () => newKey('${root.path}/other.p8').readAsStringSync()
        ),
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

  const archived = 'build/ios/testflight/archive/Runner.xcarchive';
  const appInArchive = '$archived/Products/Applications/Runner.app';

  /// The calls of the tools of Xcode, in their order, and the rights of the
  /// file with the key for each tool that gets it.
  List<String> calls() {
    final log = File('${root.path}/calls');
    return log.existsSync() ? log.readAsLinesSync() : const [];
  }

  /// The directories of the scripts that are still there. The key is in one.
  List<String> leftovers() => [
        for (final entry in Directory('${app.path}/tmp').listSync()) entry.path,
      ];

  /// Puts the archive that the build makes into the app, and packs it with the
  /// command of the role. The archive has [bundleId] as the id of its app, and
  /// the app itself [idInApp]. [files] has more files of the archived app, and
  /// [links] the target of each link next to the archive.
  void archive({
    String bundleId = _app,
    String idInApp = _app,
    String plist = _exempt,
    Map<String, String> files = const {},
    Map<String, String> links = const {},
  }) {
    const archive = 'build/ios/archive/Runner.xcarchive';
    write(
      '$archive/Info.plist',
      _plist('''
	<key>ApplicationProperties</key>
	<dict>
		<key>ApplicationPath</key>
		<string>Applications/Runner.app</string>
		<key>CFBundleIdentifier</key>
		<string>$bundleId</string>
		<key>CFBundleShortVersionString</key>
		<string>1.2.0</string>
		<key>CFBundleVersion</key>
		<string>263630906</string>
	</dict>'''),
    );
    const inArchive = '$archive/Products/Applications/Runner.app';
    write(
      '$inArchive/Info.plist',
      _plist(
        '<key>CFBundleIdentifier</key>\n<string>$idInApp</string>\n$plist',
      ),
    );
    write('$inArchive/Runner', 'The app');
    for (final MapEntry(key: path, value: text) in files.entries) {
      write('$inArchive/$path', text);
    }
    for (final MapEntry(key: path, value: target) in links.entries) {
      Link('${app.path}/build/ios/archive/$path')
          .createSync(target, recursive: true);
    }
    final packed = Process.runSync(
      '/bin/sh',
      ['-c', _testFlight.build.last.command],
      workingDirectory: app.path,
    );
    expect(packed.exitCode, 0, reason: '${packed.stderr}');
  }

  /// A file with [text], outside of the app.
  String textFile(String name, String text) =>
      (File('${root.path}/$name')..writeAsStringSync(text)).path;

  /// The environment of the upload: the tools of Xcode, which behave as
  /// [environment] says.
  Map<String, String> withTools(Map<String, String> environment) => {
        ...environmentOf(
          tools,
          log: '${root.path}/calls',
          key: privateKey.path,
          upload: textFile('uploaded', uploadSucceeded),
        ),
        ...environment,
      };

  Future<ReleaseRun> upload({
    Map<String, String> environment = const {},
  }) async {
    final log = File('${root.path}/calls');
    if (log.existsSync()) log.deleteSync();
    final process = await scripts.start(
      _testFlight.publish.single,
      app: app,
      port: store.port,
      values: values,
      environment: withTools(environment),
    );
    final run = await scripts.resultOf(process, app: app);
    expectNoSecretOf(run);
    expect(leftovers(), isEmpty);
    // No other user of the machine could read the key.
    expect(
      calls().where((call) => call.startsWith('-')),
      everyElement('-rw-------'),
    );
    return run;
  }

  /// The names of the tools that [calls] has, without the rights of the key.
  List<String> toolsOf(List<String> calls) => [
        for (final call in calls)
          if (!call.startsWith('-')) call.split(' ').first,
      ];

  group(
    'the upload to TestFlight',
    () {
      test(
          'signs the libraries and then the app, exports it with the key, '
          'looks at the result and sends it', () async {
        archive(
          files: {
            'Frameworks/App.framework/App': 'The Dart code',
            'Frameworks/Flutter.framework/Flutter': 'The engine',
            'Frameworks/libswift.dylib': 'A library',
          },
        );

        final result = await upload();

        expect(result.exitCode, 0, reason: result.errors);
        expect(store.asked, [Ask.apps]);
        final all = calls();
        expect(all.sublist(0, 3).toSet(), {
          for (final library in [
            'App.framework',
            'Flutter.framework',
            'libswift.dylib',
          ])
            'codesign --force --sign - $appInArchive/Frameworks/$library',
        });
        expect(
          all[3],
          'codesign --force --sign - --entitlements '
          '${AppEntryRole.iosEntitlementsFile} $appInArchive',
        );
        final keyFile = RegExp(r'-authenticationKeyPath (\S+)')
            .firstMatch(all.join('\n'))![1]!;
        expect(keyFile, endsWith('/AuthKey_${store.keyId}.p8'));
        expect(
          all[4],
          'xcodebuild -exportArchive -archivePath $archived '
          '-exportPath build/ios/testflight/export '
          '-exportOptionsPlist build/ios/testflight/options.plist '
          '-allowProvisioningUpdates '
          '-authenticationKeyPath $keyFile '
          '-authenticationKeyID ${store.keyId} '
          '-authenticationKeyIssuerID ${store.issuer}',
        );
        // The two calls that the export makes come first.
        const exported = 'build/ios/testflight/package/Payload/Runner.app';
        final sent = 'xcrun altool --upload-package '
            'build/ios/testflight/export/Runner.ipa '
            '--platform ios --apple-id $_number --bundle-id $_app '
            '--bundle-version 263630906 --bundle-short-version-string 1.2.0 '
            '--api-key ${store.keyId} --api-issuer ${store.issuer}';
        expect(all.sublist(all.length - 4), [
          'codesign --verify --strict --verbose=2 $exported',
          'codesign --display --entitlements - --xml $exported',
          sent,
          '-rw-------',
        ]);
        expect(
          result.summary,
          startsWith('Build 263630906 of version 1.2.0 is in App Store '
              'Connect. '),
        );
        expect(result.summary, isNot(contains(_encryptionQuestion)));
        // The log has what the tools of Xcode say, line by line.
        expect(result.output, contains('** EXPORT SUCCEEDED **'));
        expect(result.output, contains('UPLOAD SUCCEEDED with no errors'));
      });

      test('gives Xcode the options of an export for the App Store', () async {
        archive();

        await upload();

        final options = XmlDocument.parse(
          fileOf('build/ios/testflight/options.plist').readAsStringSync(),
        ).rootElement.getElement('dict')!.childElements.toList();
        expect(
          {
            for (var i = 0; i < options.length; i += 2)
              options[i].innerText: options[i + 1].innerText.isEmpty
                  ? options[i + 1].localName
                  : options[i + 1].innerText,
          },
          {
            'method': 'app-store-connect',
            'teamID': _team,
            'signingStyle': 'automatic',
            'manageAppVersionAndBuildNumber': 'false',
          },
        );
      });

      test('signs the app with the entitlements that `prod` has for itself',
          () async {
        write(_project, _xcodeProject(entitlements: _ofProd));
        write(AppEntryRole.iosEntitlementsFile, _plist(''));
        write(_prodEntitlements, _plist(_pushAndSignIn));
        archive();

        final kept = await upload();
        final lost = await upload(environment: {'FAKE_LOST': _appleSignIn});

        expect(kept.exitCode, 0, reason: kept.errors);
        expect(
          calls().first,
          'codesign --force --sign - --entitlements $_prodEntitlements '
          '$appInArchive',
        );
        expect(lost.exitCode, 1);
        expect(
          lost.errors,
          contains('lacks `$_appleSignIn` of $_prodEntitlements'),
        );
      });

      test('sends an app without entitlements and without libraries', () async {
        write(AppEntryRole.iosEntitlementsFile, _plist(''));
        archive();

        final result = await upload();

        expect(result.exitCode, 0, reason: result.errors);
        expect(calls().first, 'codesign --force --sign - $appInArchive');
      });

      for (final (name, plist, asks) in [
        ('the app does not answer it', '', true),
        ('the app answers it with no', _exempt, false),
        ('the app answers it with yes', _notExempt, false),
      ]) {
        test('tells of the question about encryption when $name', () async {
          archive(plist: plist);

          final result = await upload();

          expect(result.exitCode, 0, reason: result.errors);
          expect(
            result.summary.trim().split('\n\n').last,
            asks ? _encryptionQuestion : startsWith('Build 263630906 '),
          );
        });
      }

      test('starts anew after a run that stopped halfway', () async {
        write('build/ios/testflight/export/Old.ipa', 'An old build');
        write('build/ios/testflight/Old.xcarchive/Info.plist', 'Old');
        archive();

        expect((await upload()).exitCode, 0);
        expect((await upload()).exitCode, 0);
      });

      // The code of every package runs in the build, which makes the archive.
      test('writes through no link that the build put next to the archive',
          () async {
        final outside = Directory('${root.path}/outside')..createSync();
        final notes = File('${outside.path}/notes.txt')
          ..writeAsStringSync('Buy milk');
        archive(
          links: {
            'options.plist': notes.path,
            'export': outside.path,
            'package/Payload/Runner.app': outside.path,
          },
        );

        final result = await upload();

        expect(notes.readAsStringSync(), 'Buy milk');
        expect(outside.listSync(), hasLength(1));
        expect(result.exitCode, 0, reason: result.errors);
      });

      group('stops before it asks Apple anything', () {
        Future<void> expectStop(Object text) async {
          final result = await upload();

          expect(result.exitCode, 1);
          expect(result.errors, text);
          expect(store.asked, isEmpty);
          expect(calls(), isEmpty);
        }

        setUp(() => Directory('${app.path}/tmp').createSync());

        test('without the archive', () async {
          await expectStop(
            'There is no ${_testFlight.artifact}. Archive the app first: the '
            'section ${CiRole.readmeHeading} of README.md has the commands.\n',
          );
        });

        for (final name in [_key, _keyId, _issuerId, _teamId]) {
          test('without $name', () async {
            archive();
            values[name] = '';

            await expectStop(startsWith('$name has no value.'));
          });
        }

        test('with a file that is no archive', () async {
          write(_testFlight.artifact, 'x' * 2000);

          await expectStop(startsWith('Could not unpack build/ios/'));
        });

        for (final (where, bundleId, idInApp) in [
          ('the archive', 'com.acme.bank', _app),
          ('the app in it', _app, 'com.acme.bank'),
        ]) {
          test('when $where has the id of another app of the team', () async {
            store.apps['6479013355'] = 'com.acme.bank';
            archive(bundleId: bundleId, idInApp: idInApp);

            await expectStop(
              allOf(
                contains('`com.acme.bank`'),
                contains('`$_app`'),
                contains('nothing was sent'),
              ),
            );
          });
        }

        test('with more than one app, or none', () async {
          archive();
          final apps = fileOf(
            'build/ios/archive/Runner.xcarchive/Products/Applications',
          ).path;
          void pack() => Process.runSync(
                '/bin/sh',
                ['-c', _testFlight.build.last.command],
                workingDirectory: app.path,
              );
          Directory('$apps/Second.app').createSync();
          pack();
          await expectStop(contains('gave 2 files with the ending `.app`'));

          Directory(apps).deleteSync(recursive: true);
          pack();
          await expectStop(contains('gave 0 files with the ending `.app`'));
        });

        // The place of an extension by the two types that Xcode has.
        for (final directory in ['PlugIns', 'Extensions']) {
          test('with an app extension in $directory', () async {
            archive(files: {'$directory/Widget.appex/Info.plist': _plist('')});

            await expectStop('$_noExtension\n');
          });
        }
      });

      test('signs nothing with a variable of Xcode in the entitlements',
          () async {
        write(
          AppEntryRole.iosEntitlementsFile,
          _plist(r'<key>group</key><string>$(TeamIdentifierPrefix)a</string>'),
        );
        archive();

        final result = await upload();

        expect(result.exitCode, 1);
        expect(result.errors, contains('has a variable of Xcode'));
        expect(calls(), isEmpty);
      });

      for (final (name, change, words) in [
        (
          'App Store Connect has only the app of another flavor',
          () => store.apps.remove(_number),
          'has no app with the id `$_app`',
        ),
        (
          'Apple does not take the key',
          () => store.trouble[Ask.apps] = [Refuses.key()],
          'It has to be a team key',
        ),
        (
          'nobody has accepted an agreement',
          () => store.trouble[Ask.apps] = [Refuses.agreement()],
          'The Account Holder of your team has to accept it',
        ),
        (
          'Apple does not answer at all',
          () => store.trouble[Ask.apps] = [
                for (var i = 0; i < 4; i++) const Drops(),
              ],
          'The connection to api.appstoreconnect.apple.com failed',
        ),
      ]) {
        test('signs nothing when $name', () async {
          archive();
          change();

          final result = await upload();

          expect(result.exitCode, 1);
          expect(
            result.errors,
            allOf(contains(words), endsWith(' $_onlyAgain\n')),
          );
          expect(calls(), isEmpty);
        });
      }

      for (final (name, output, words, advice) in [
        (
          'a key without the role Admin',
          '''
error: exportArchive Cloud signing permission error
  You haven't been given access to cloud-managed distribution certificates. Please contact your team's Account Holder or an Admin to give you access.

error: exportArchive No profiles for '$_app' were found
  Xcode couldn't find any iOS App Store provisioning profiles matching '$_app'.

error: exportArchive Cloud signing permission error
''',
          '"Cloud signing permission error", "No profiles for \'$_app\' were '
              'found"',
          'The key needs the role Admin',
        ),
        (
          'an App ID that is missing',
          'error: exportArchive Automatic signing cannot register bundle '
              'identifier "$_app".\n',
          '"Automatic signing cannot register bundle identifier "$_app"."',
          'Your team has no App ID for the app yet.',
        ),
        (
          'a capability that the App ID lacks',
          'error: exportArchive Automatic signing cannot update bundle '
              'identifier "$_app".\n',
          '"Automatic signing cannot update bundle identifier "$_app"."',
          'The App ID lacks a capability',
        ),
        (
          'a key of another team',
          'error: exportArchive Failed to Use Accounts\n'
              '  App Store Connect access for "$_team" is required.\n',
          '"Failed to Use Accounts"',
          'Look whether APPLE_TEAM_ID is the Team ID',
        ),
        (
          'words that nobody knows',
          'error: exportArchive Something new\n',
          '"Something new"',
          null,
        ),
      ]) {
        test('passes on why Xcode did not sign the app: $name', () async {
          archive();

          final result = await upload(
            environment: {'FAKE_EXPORT': textFile('export', output)},
          );

          expect(result.exitCode, 1);
          expect(
            result.errors,
            allOf(
              startsWith(
                'Xcode did not sign the app: $words (exit code 70). The log '
                'has all that it said.',
              ),
              contains(advice ?? 'it said. Nothing was sent.'),
              endsWith(' $_onlyAgain\n'),
            ),
          );
          expect(
            result.output,
            contains(output.split('\n').first.replaceAll(_team, '***')),
          );
          expect(toolsOf(calls()), isNot(contains('xcrun')));
        });
      }

      test('starts no export when codesign cannot sign the app for it',
          () async {
        archive();

        final result = await upload(
          environment: {'FAKE_SIGN': 'internal error in Code Signing'},
        );

        expect(result.exitCode, 1);
        expect(
          result.errors,
          allOf(
            startsWith('Could not sign Runner.app for the export: "'),
            contains('internal error in Code Signing" (exit code 1).'),
          ),
        );
        expect(toolsOf(calls()), ['codesign']);
      });

      test('sends nothing when it cannot unpack the signed app', () async {
        archive();
        final broken = Directory('${root.path}/broken');
        writeFakeXcode(broken);
        final unzip = File('${broken.path}/unzip')
          ..writeAsStringSync('#!/bin/sh\necho "No space left" >&2; exit 1');
        Process.runSync('chmod', ['755', unzip.path]);

        final result = await upload(
          environment: {
            'PATH': '${broken.path}:${Platform.environment['PATH']}',
          },
        );

        expect(result.exitCode, 1);
        expect(
          result.errors,
          startsWith(
            'Could not unpack the signed app: "No space left" (exit code 1).',
          ),
        );
        expect(toolsOf(calls()), isNot(contains('xcrun')));
      });

      test('sends nothing when the export made no file', () async {
        archive();
        final silent = Directory('${root.path}/silent');
        writeFakeXcode(silent, names: ['codesign', 'plutil', 'xcrun']);
        final xcodebuild = File('${silent.path}/xcodebuild')
          ..writeAsStringSync('#!/bin/sh\necho "** EXPORT SUCCEEDED **"');
        Process.runSync('chmod', ['755', xcodebuild.path]);

        final result = await upload(
          environment: {
            'PATH': '${silent.path}:${Platform.environment['PATH']}',
          },
        );

        expect(result.exitCode, 1);
        expect(
          result.errors,
          contains('The export gave 0 files with the ending `.ipa`'),
        );
        expect(toolsOf(calls()), isNot(contains('xcrun')));
      });

      for (final (name, environment, words) in [
        (
          'lost what the app asks for',
          {'FAKE_LOST': _appleSignIn},
          ['The signed app lacks `$_appleSignIn` of ', _toGuide],
        ),
        (
          'keeps push messages for a build on a cable',
          {'FAKE_PUSH': 'development'},
          ['has `development` as its `$_push` and not `production`'],
        ),
        (
          'has a signature that is not right, as with an accent in the name of '
              'the team',
          {'FAKE_VERIFY': 'invalid signature (code or signature modified)'},
          [
            'The signature of the app is not right, and nothing was sent: "',
            'invalid signature (code or signature modified)" (exit code 1).',
            'a letter with an accent',
          ],
        ),
      ]) {
        test('sends nothing when the signed app $name', () async {
          archive();

          final result = await upload(environment: environment);

          expect(result.exitCode, 1);
          expect(result.errors, stringContainsInOrder(words));
          expect(result.errors, contains('nothing was sent'));
          expect(toolsOf(calls()), isNot(contains('xcrun')));
        });
      }

      test('counts an upload that worked, also when altool crashed after it',
          () async {
        archive();

        final result = await upload(environment: {'FAKE_UPLOAD_EXIT': '134'});

        expect(result.exitCode, 0, reason: result.errors);
        expect(result.output, contains('altool ended with exit code 134'));
        expect(result.summary, startsWith('Build 263630906 '));
      });

      for (final (name, output, words, advice) in [
        (
          'a used build number',
          '2026-12-29 09:06:23.846 ERROR: [altool.600003A1C0] Failed to upload '
              'package.\n'
              '2026-12-29 09:06:23.847 ERROR: [altool.600003A1C0] The provided '
              'entity includes an attribute with a value that has already been '
              'used (-19232) The bundle version must be higher than the '
              "previously uploaded version: '263630906'.\n",
          '"Failed to upload package.", "The provided entity includes an ',
          'whether an earlier run has sent this build: then nothing is left',
        ),
        (
          'a version that Apple closed',
          'ERROR: [altool.1] Invalid Pre-Release Train. The train version '
              "'1.2.0' is closed for new build submissions (90186)\n",
          '"Invalid Pre-Release Train. ',
          'Raise `version` in pubspec.yaml',
        ),
        (
          'a version that Apple closed, in other words',
          'ERROR: [altool.1] This bundle is invalid. The value for key '
              'CFBundleShortVersionString [1.2.0] in the Info.plist file must '
              'contain a higher version than that of the previously approved '
              'version [1.2.0]. (90062)\n',
          '"This bundle is invalid. ',
          'Raise `version` in pubspec.yaml',
        ),
        (
          'encryption without its code',
          'ERROR: [altool.1] Invalid Export Compliance Code. (90592)\n',
          '"Invalid Export Compliance Code. (90592)"',
          'under `ITSEncryptionExportComplianceCode`',
        ),
        (
          'a team with an accent in its name',
          'ERROR: [altool.1] Invalid Signature. The binary with bundle '
              "identifier '$_app' contains an invalid signature. (90035)\n",
          '"Invalid Signature. ',
          'ask Apple Developer Support to write that name in ASCII letters',
        ),
        (
          'words that nobody knows',
          'ERROR: Something new\nERROR: Something new\n',
          '"Something new" (exit code 0 of altool)',
          null,
        ),
      ]) {
        test('fails when altool ends with 0 after a refusal: $name', () async {
          archive();

          final result = await upload(
            environment: {
              'FAKE_UPLOAD': textFile(
                'refused',
                '${uploadSucceeded.split('\n')[2]}\n$output\n'
                    'UPLOAD FAILED with 1 error\n',
              ),
            },
          );

          expect(result.exitCode, 1);
          expect(
            result.errors,
            startsWith('App Store Connect did not take the app: $words'),
          );
          expect(
            result.errors,
            advice == null
                ? endsWith('The log has all that altool said.\n')
                : contains(advice),
          );
          // Another line with ERROR, which is there in every run.
          expect(result.errors, isNot(contains('CDUploaderStateInfo')));
          expect(result.output, contains(output.split('\n').first));
          expect(result.summary, isNot(contains('is in App Store Connect')));
        });
      }

      test('fails when altool says nothing at all', () async {
        archive();

        final result = await upload(
          environment: {
            'FAKE_UPLOAD': textFile('nothing', ''),
            'FAKE_UPLOAD_EXIT': '1',
          },
        );

        expect(
          result.errors,
          'App Store Connect did not take the app (exit code 1 of altool). The '
          'log has all that altool said.\n',
        );
      });

      test('prints no line of the key that a tool prints', () async {
        archive();
        final lines = privateKey.readAsStringSync();

        final exported = await upload(
          environment: {
            'FAKE_EXPORT': textFile('export', 'error: exportArchive $lines'),
          },
        );
        final sent = await upload(
          environment: {'FAKE_UPLOAD': textFile('echo', 'ERROR: $lines')},
        );

        for (final run in [exported, sent]) {
          expect(run.exitCode, 1);
          expect(run.errors, contains('***'));
        }
      });

      for (final missing in ['codesign', 'xcodebuild', 'xcrun']) {
        test('says that it needs Xcode on a machine without $missing',
            () async {
          archive();
          final path = Directory('${root.path}/without_$missing');
          writeFakeXcode(
            path,
            names: ['codesign', 'plutil', 'xcodebuild', 'xcrun']
                .where((name) => name != missing),
          );
          // The other commands, since a Mac has those of Xcode next to them.
          for (final name in [
            'cat', 'chmod', 'cmp', 'cp', 'cut', 'ls', 'mkdir', 'openssl', //
            'rm', 'sed', 'tar', 'unzip', 'zip',
          ]) {
            final found = Process.runSync('which', [name]).stdout as String;
            Link('${path.path}/$name').createSync(found.trim());
          }

          final result = await upload(environment: {'PATH': path.path});

          expect(result.exitCode, 1);
          expect(
            result.errors,
            '$missing did not start. The upload to TestFlight needs a Mac with '
            'Xcode.\n',
          );
        });
      }

      for (final signal in [
        ProcessSignal.sigint,
        ProcessSignal.sigterm,
        ProcessSignal.sighup,
      ]) {
        test('deletes the key and stops Xcode on a $signal', () async {
          archive();
          final waiting = File('${root.path}/waiting');
          if (waiting.existsSync()) waiting.deleteSync();
          final process = await scripts.start(
            _testFlight.publish.single,
            app: app,
            port: store.port,
            values: values,
            environment: withTools({'FAKE_WAIT': waiting.path}),
          );
          final run = scripts.resultOf(process, app: app);
          while (!waiting.existsSync() ||
              waiting.readAsStringSync().trim().isEmpty) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
          expect(leftovers(), hasLength(1));

          process.kill(signal);

          expect((await run).exitCode, 1);
          expect((await run).output, contains('The script was stopped.'));
          expect(leftovers(), isEmpty);
          expectNoSecretOf(await run);
          final xcode = waiting.readAsStringSync().trim();
          // It ends right after the script. The test fails when it runs on.
          while (Process.runSync('ps', ['-p', xcode]).exitCode == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
        });
      }
    },
    skip: needsOpenssl,
  );

  test(
    'the upload gives an app and its libraries a signature that codesign '
    'takes, with everything that the app asks for',
    () async {
      // An app from nothing, as the build leaves one: neither its code nor its
      // framework, one as CocoaPods builds it, has a signature.
      const inBuild =
          'build/ios/archive/Runner.xcarchive/Products/Applications/Runner.app';
      write('main.c', 'int main(void) { return 0; }');
      write('shop.c', 'int shop(void) { return 1; }');
      const framework = '''
	<key>CFBundleExecutable</key>
	<string>Shop</string>
	<key>CFBundleIdentifier</key>
	<string>com.acme.framework</string>''';
      const ofApp = '''
	<key>CFBundleExecutable</key>
	<string>Runner</string>''';
      archive(
        plist: ofApp,
        files: {'Frameworks/Shop.framework/Info.plist': _plist(framework)},
      );
      ProcessResult run(String tool, List<String> arguments) => Process.runSync(
            tool,
            arguments,
            workingDirectory: app.path,
          );
      void expectDone(String tool, List<String> arguments) {
        final done = run(tool, arguments);
        expect(done.exitCode, 0, reason: '$tool: ${done.stderr}');
      }

      expectDone('xcrun', [
        'clang', '-Wl,-no_adhoc_codesign', 'main.c', '-o', '$inBuild/Runner', //
      ]);
      expectDone('xcrun', [
        'clang', '-Wl,-no_adhoc_codesign', '-dynamiclib', 'shop.c', //
        '-o', '$inBuild/Frameworks/Shop.framework/Shop',
      ]);
      // Xcode writes the Info.plist of an app in a binary form.
      expectDone('plutil', ['-convert', 'binary1', '$inBuild/Info.plist']);
      expect(run('codesign', ['--verify', inBuild]).exitCode, isNot(0));
      expectDone('/bin/sh', ['-c', _testFlight.build.last.command]);
      final only = Directory('${root.path}/only');
      writeFakeXcode(only, names: ['xcodebuild', 'xcrun']);

      final result = await upload(
        environment: {'PATH': '${only.path}:${Platform.environment['PATH']}'},
      );

      expect(result.exitCode, 0, reason: result.errors);
      expect(result.summary.trim(), endsWith(_encryptionQuestion));
      const exported = 'build/ios/testflight/package/Payload/Runner.app';
      for (final (signed, push) in [
        (appInArchive, 'development'),
        (exported, 'production'),
      ]) {
        expectDone('codesign', ['--verify', '--deep', '--strict', signed]);
        const shown = ['--display', '--entitlements', '-', '--xml'];
        final asks = run('codesign', [...shown, signed]).stdout as String;
        expect(
          XmlDocument.parse(asks)
              .findAllElements('dict')
              .single
              .childElements
              .map((element) => element.innerText),
          [_push, push, _appleSignIn, 'Default'],
        );
        final library = '$signed/Frameworks/Shop.framework';
        expectDone('codesign', ['--verify', '--strict', library]);
        expect(run('codesign', [...shown, library]).stdout, isEmpty);
      }
    },
    testOn: 'mac-os',
  );
}
