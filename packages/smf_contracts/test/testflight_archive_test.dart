// The release of a generated app to TestFlight, from the archive on, with the
// scripts of the app itself. The tests of the scripts build a small app from
// nothing, and only an archive of Flutter and Xcode shows whether the scripts
// take what those two write: the Xcode project, the frameworks and the bundles
// of the packages, and the entitlements of an app with every module.
//
// Everything that needs no account of Apple is real: the checks that the
// modules have for a store, the command that packs the archive, codesign,
// plutil, and the zip of the app. Stand-ins take the place of
// xcodebuild -exportArchive and of altool alone (fake_xcode.dart), and an App
// Store Connect on this machine that of the real one
// (fake_app_store_connect.dart). So the test signs with no certificate, and
// sends nothing to Apple.
//
// Each command runs in a fresh copy of the app, as in a job of its own: with
// the files that git takes and no other, so without the packages.
//
// An archive takes minutes, so the test makes none. A job of CI archives an app
// for a test of a module, and then runs this one with the app in
// SMF_ARCHIVED_APP, from .github/scripts/each_app.sh --env SMF_ARCHIVED_APP. It
// fails when that app has no archive. It leaves the app as it was.
@TestOn('mac-os')
library;

import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

import 'fake_app_store_connect.dart';
import 'fake_xcode.dart';
import 'release_scripts.dart';
import 'role_support.dart';

final CiStoreRelease _testFlight = ciRole
    .pipelineIn(inputOf(ciRole))
    .release
    .stores
    .singleWhere((store) => store.id == 'testflight');

const _number = '6479013344';
const String _push = PushRole.apsEnvironment;

/// What the checks of [script], the file [AppEntryRole.iosStoreChecksFile] of
/// an app, say of an app that is not ready for a store: the text of each error
/// up to what only a run knows of it. An error on `SRCROOT` is not one of them:
/// it tells of a check that looks at no app.
List<String> _errorsIn(String script) => [
      for (final error in RegExp(r'echo "error: ([^"\\$]+)').allMatches(script))
        if (!error[1]!.contains('SRCROOT')) error[1]!.trimRight(),
    ];

/// The entries of [plist], a property list: the text of each value, or its name
/// for one without a text, such as `true`.
Map<String, String> _entriesOf(String plist) {
  final all = XmlDocument.parse(plist)
      .rootElement
      .getElement('dict')!
      .childElements
      .toList();
  return {
    for (var i = 0; i < all.length; i += 2)
      all[i].innerText: switch (all[i + 1].innerText.trim()) {
        '' => all[i + 1].localName,
        final text => text,
      },
  };
}

void main() {
  test('reads the errors of the checks for a store, and a property list', () {
    expect(
      _errorsIn(r'''
if [ ! -d "$SRCROOT" ]; then
  echo "error: Set SRCROOT."
fi
echo "error: Put the id of the shop there: see README.md."
echo "error: The id \"$id\" is of another shop."
'''),
      ['Put the id of the shop there: see README.md.', 'The id'],
    );
    expect(
      _entriesOf(
        '<plist><dict><key>a</key><true/><key>b</key><array>'
        '<string>c</string></array></dict></plist>',
      ),
      {'a': 'true', 'b': 'c'},
    );
  });

  final archived = Platform.environment['SMF_ARCHIVED_APP'];

  group(
    'the release of an archived app to TestFlight',
    () {
      late String app;
      late Directory root;
      late ReleaseScripts scripts;
      late File key;
      late String publicKey;
      late FakeAppStoreConnect store;
      late Map<String, String> values;

      /// The output of [tool] in [directory], by default the app, which has to
      /// succeed.
      String outputOf(
        String tool,
        List<String> arguments, {
        String? directory,
      }) {
        final result = Process.runSync(
          tool,
          arguments,
          workingDirectory: directory ?? app,
        );
        expect(result.exitCode, 0, reason: '$tool: ${result.stderr}');
        return result.stdout as String;
      }

      /// The path of the one archive of the app, where the build of a release
      /// leaves it.
      String onlyArchive() {
        final directory = Directory('$app/build/ios/archive');
        final archives = [
          if (directory.existsSync())
            for (final entry in directory.listSync())
              if (entry.path.endsWith('.xcarchive')) entry.path,
        ];
        expect(
          archives,
          hasLength(1),
          reason: 'The app in SMF_ARCHIVED_APP needs one archive in '
              '${directory.path}, which the step of CI before this test makes.',
        );
        return archives.single;
      }

      /// What Xcode wrote into [archive] of the app in it.
      Map<String, String> propertiesOf(String archive) => _entriesOf(
            outputOf('plutil', [
              '-extract', 'ApplicationProperties', 'xml1', '-o', '-', //
              '$archive/Info.plist',
            ]),
          );

      /// Puts an id of its own in place of the id of an example, which the
      /// scripts refuse. As the matrix tool generates it, the app has such one.
      String withOwnId(String text) =>
          text.replaceAll('${AppIdentity.exampleOrg}.', 'com.acme.');

      /// Gives the app in [copy] an id of its own.
      void giveOwnId(Directory copy) {
        final project = File('${copy.path}/${AppEntryRole.xcodeProjectFile}');
        project.writeAsStringSync(withOwnId(project.readAsStringSync()));
      }

      /// A copy of the app with the files that git takes, as a job gets it.
      Directory freshCopy(String name) {
        final copy = Directory('${root.path}/$name')..createSync();
        final repository = '--git-dir=${copy.path}/.git';
        outputOf('git', ['init', '--quiet', copy.path]);
        outputOf('git', [
          // The files that the user of this machine ignores are not those of
          // the app.
          '-c', 'core.excludesFile=/dev/null', //
          repository, '--work-tree=$app', 'add', '--all',
        ]);
        outputOf('git', [
          repository, '--work-tree=${copy.path}', 'checkout-index', '--all', //
        ]);
        return copy;
      }

      /// Runs [command] of the release in [copy], and looks for the values of
      /// the developer and for the tokens in all that it prints.
      Future<ReleaseRun> run(
        CiCommand command,
        Directory copy, {
        Map<String, String> environment = const {},
      }) async {
        final process = await scripts.start(
          command,
          app: copy,
          port: store.port,
          values: values,
          environment: environment,
        );
        final result = await scripts.resultOf(process, app: copy);
        expectNoneOf(
          {...values.values, ...store.secrets},
          '${result.output}\n${result.errors}\n${result.summary}',
        );
        expect(Directory('${copy.path}/tmp').listSync(), isEmpty);
        return result;
      }

      setUpAll(() async {
        app = archived!;
        root = Directory.systemTemp.createTempSync('smf release é ');
        scripts = await ReleaseScripts.compile(
          {
            for (final path in ciRole.interface.files)
              path: File('$app/$path').readAsStringSync(),
          },
          Directory('${root.path}/scripts')..createSync(),
        );
        key = newKey('${root.path}/private.p8');
        publicKey = publicPartOf(key);
      });

      tearDownAll(() => root.deleteSync(recursive: true));

      setUp(() async {
        store = await FakeAppStoreConnect.start(
          publicKey: publicKey,
          keyId: 'A1B2C3D4E5',
          issuer: '69a6de7f-0c3b-47e3-e053-5b8c7c11a4d1',
        );
        values = {
          'APPLE_API_KEY': key.readAsStringSync(),
          'APPLE_API_KEY_ID': store.keyId,
          'APPLE_API_ISSUER_ID': store.issuer,
          'APPLE_TEAM_ID': FakeAppStoreConnect.team,
        };
      });

      tearDown(() async {
        await store.close();
        expect(store.wrong, isEmpty);
      });

      test(
          'stops a new app before the build with what a module asks for, and '
          'lets it pass once it has that and an id of its own', () async {
        final copy = freshCopy('check');
        final project = File('${copy.path}/${AppEntryRole.xcodeProjectFile}');
        final checks = File('${copy.path}/${AppEntryRole.iosStoreChecksFile}');
        final errors = _errorsIn(checks.readAsStringSync());
        expect(errors, isNotEmpty);

        const example = '${AppIdentity.exampleOrg}.';
        final isExample = project.readAsStringSync().contains(example);
        final first = await run(_testFlight.check, copy);

        expect(first.exitCode, 1);
        final problems = problemsOf(first);
        expect(problems.first, isExample ? contains(example) : anything);
        expect(
          errors.where((error) => problems.last.startsWith('- $error')),
          hasLength(1),
          reason: first.errors,
        );

        giveOwnId(copy);
        checks.deleteSync();
        final id =
            withOwnId(propertiesOf(onlyArchive())['CFBundleIdentifier']!);
        store
          ..apps.addAll({'6479013341': '$id.dev', _number: id})
          ..appIds.add(
            (
              id: 'PROD',
              identifier: id,
              capabilities: [
                'PUSH_NOTIFICATIONS',
                'APPLE_ID_AUTH',
                'ASSOCIATED_DOMAINS',
              ],
            ),
          )
          ..versions[_number] = {};
        store.asked.clear();
        final ready = await run(_testFlight.check, copy);

        expect(ready.exitCode, 0, reason: ready.errors);
        expect(store.asked, [
          Ask.apps,
          Ask.appIds,
          Ask.capabilities,
          Ask.versions,
        ]);
      });

      test(
          'packs the archive, signs the app in a fresh copy with everything '
          'that it asks for, and sends it', () async {
        final archive = onlyArchive();
        final properties = propertiesOf(archive);
        final name = archive.split('/').last;
        final id = withOwnId(properties['CFBundleIdentifier']!);
        final pack = _testFlight.build.last.command;
        expect(
          File('$app/${AppEntryRole.readmeFile}').readAsLinesSync(),
          contains(pack),
        );
        // The upload takes only an app with the id of the repository, so the
        // archive gets that id where Xcode wrote the other one, in a copy.
        final built = Directory('${root.path}/built/build/ios/archive')
          ..parent.createSync(recursive: true);
        outputOf('cp', ['-pR', '$app/build/ios/archive', built.path]);
        for (final (key, plist) in [
          ('ApplicationProperties.CFBundleIdentifier', 'Info.plist'),
          (
            'CFBundleIdentifier',
            'Products/${properties['ApplicationPath']}/Info.plist',
          ),
        ]) {
          outputOf('plutil', [
            '-replace', key, '-string', id, '${built.path}/$name/$plist', //
          ]);
        }
        outputOf('/bin/sh', ['-c', pack], directory: '${root.path}/built');

        // As a host brings the file of the build into the next job.
        final packed = File('${root.path}/built/${_testFlight.artifact}');
        final copy = freshCopy('publish');
        giveOwnId(copy);
        final there = File('${copy.path}/${_testFlight.artifact}');
        there.parent.createSync(recursive: true);
        packed.copySync(there.path);
        store.apps.addAll({'6479013341': '$id.dev', _number: id});
        final tools = Directory('${root.path}/tools');
        writeFakeXcode(tools, names: ['xcodebuild', 'xcrun']);
        final log = File('${root.path}/calls');
        final result = await run(
          _testFlight.publish.single,
          copy,
          environment: environmentOf(
            tools,
            log: log.path,
            key: key.path,
            upload: (File('${root.path}/uploaded')
                  ..writeAsStringSync(uploadSucceeded))
                .path,
          ),
        );

        expect(result.exitCode, 0, reason: '${result.output}${result.errors}');
        final build = properties['CFBundleVersion'];
        final version = properties['CFBundleShortVersionString'];
        expect(
          log.readAsLinesSync().singleWhere((call) => call.contains('altool')),
          contains(
            '--apple-id $_number --bundle-id $id --bundle-version $build '
            '--bundle-short-version-string $version ',
          ),
        );
        expect(
          result.summary,
          startsWith('Build $build of version $version is in App Store '),
        );

        final asked = _entriesOf(
          File('$app/${AppEntryRole.iosEntitlementsFile}').readAsStringSync(),
        );
        expect(asked, isNotEmpty, reason: 'An export would lose nothing.');
        final work = '${copy.path}/build/ios/testflight';
        for (final (signed, expected) in [
          ('$work/archive/$name/Products/Applications', asked),
          (
            '$work/package/Payload',
            {...asked, if (asked.containsKey(_push)) _push: 'production'},
          ),
        ]) {
          final bundle = Directory(signed)
              .listSync()
              .singleWhere((entry) => entry.path.endsWith('.app'))
              .path;
          outputOf('codesign', ['--verify', '--deep', '--strict', bundle]);
          const shown = ['--display', '--entitlements', '-', '--xml'];
          expect(
            _entriesOf(outputOf('codesign', [...shown, bundle])),
            expected,
          );
          final libraries = Directory('$bundle/Frameworks').listSync();
          expect(libraries, isNotEmpty);
          for (final library in libraries) {
            outputOf('codesign', ['--verify', '--strict', library.path]);
            expect(outputOf('codesign', [...shown, library.path]), isEmpty);
          }
        }
      });
    },
    skip: archived == null
        ? 'Needs an app with an archive of its flavor for a release in '
            'SMF_ARCHIVED_APP.'
        : false,
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
