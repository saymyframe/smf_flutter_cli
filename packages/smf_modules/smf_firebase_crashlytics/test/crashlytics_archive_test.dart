// flutter build ipa of the flavor that a user ships, for an app with
// Crashlytics, with the build phases that `flutterfire configure` adds on macOS
// and the phase for Crashlytics fixed by the command of the README of the app,
// as the script that configures a flavor runs it. It needs Flutter, Xcode and
// the gem xcodeproj, so it runs only with an app generated with
// firebase_crashlytics in SMF_CRASHLYTICS_APP, as CI gives it; the test changes
// the app, and leaves the archive in it, with which the next step of CI goes
// on. CI gives it the app with every module of each provider of the app entry,
// one in each job, and it skips an app that does not depend on
// firebase_crashlytics, to which flutterfire adds no such phase. The archive is
// a release build, which an app with values in .env builds only with the
// arguments of the flutter tool that give it them: CI gives the test those of
// the app in SMF_TOOL_ARGUMENTS, one on each line.
//
// The phases run the FlutterFire CLI, which no machine of a host has. So the
// test installs it as the CI of the app does before the archive, with the
// commands of the README, into a pub cache of its own that had nothing before:
// a CLI that the machine already has never helps. The test needs no Firebase
// project, since the two commands of the phases read only the files that
// flutterfire configure leaves in the app, which the test writes with an app id
// that it made up.
@TestOn('mac-os')
library;

import 'dart:convert';
import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_firebase_crashlytics/src/crashlytics_phase.dart';
import 'package:test/test.dart';

import 'support/app_pubspec.dart';
import 'support/crashlytics_phases.dart';
import 'support/ruby.dart';

/// What a build phase of the app asked of the FlutterFire CLI, as
/// [_flutterfire] noted it.
typedef _Call = ({
  String command,
  String configuration,

  /// The upload script of Crashlytics that the phase names, or nothing.
  String script,

  /// The bytes of the debug symbols of the app as the phase began.
  int symbols,

  /// The exit code of the CLI.
  int exitCode,
});

/// A `flutterfire` that notes in [log] what a phase asks of it, with a line for
/// [_callsIn], and runs [cli], the FlutterFire CLI that CI installs, whose
/// output goes to [output].
///
/// It notes the size of the debug symbols because the CLI also succeeds when
/// Xcode has not written them yet, and they then never reach Crashlytics. It
/// never fails the phase, even when the CLI fails: Flutter would hide what the
/// CLI says and blame a missing Development Team instead.
///
/// The CLI and the upload script that it runs get no network, so the symbols of
/// a test never leave the machine. The CLI succeeds all the same: its exit code
/// covers only what the script validates, before it starts the upload in the
/// background and throws the output of it away.
String _flutterfire({
  required String cli,
  required String log,
  required String output,
}) =>
    """
#!/bin/sh
for argument in "\$@"; do
  case "\$argument" in
    --upload-symbols-script-path=*) script="\${argument#*=}" ;;
    --build-configuration=*) configuration="\${argument#*=}" ;;
    --env-dwarf-dsym-folder-path=*) folder="\${argument#*=}" ;;
    --env-dwarf-dsym-file-name=*) name="\${argument#*=}" ;;
  esac
done
symbols="\$(stat -f %z "\$folder/\$name/Contents/Resources/DWARF/Runner" 2> /dev/null || echo 0)"
/usr/bin/sandbox-exec -p '(version 1)(allow default)(deny network*)' "$cli" "\$@" >> "$output" 2>&1
printf '%s\\t%s\\t%s\\t%s\\t%s\\n' "\$1" "\$configuration" "\$script" "\$symbols" "\$?" >> "$log"
""";

/// The calls that [_flutterfire] noted in [log], in their order.
List<_Call> _callsIn(File log) => [
      if (log.existsSync())
        for (final line in log.readAsLinesSync())
          if (line.split('\t')
              case [
                final command,
                final configuration,
                final script,
                final symbols,
                final exitCode,
              ])
            (
              command: command,
              configuration: configuration,
              script: script,
              symbols: int.parse(symbols),
              exitCode: int.parse(exitCode),
            )
          else
            throw FormatException('No call of flutterfire', line),
    ];

/// The commands that install the Dart tools which the build phases of an iOS
/// app run, as its CI does: those of the release for TestFlight in [readme],
/// the README of the app, between the one that gets the packages and the one
/// that archives the app.
List<String> toolCommandsOf(String readme) {
  final section = RegExp(
    '\n## ${CiRole.readmeHeading}\n(.*?)(\n## |\$)',
    dotAll: true,
  ).firstMatch(readme)?[1];
  for (final block
      in RegExp(r'```bash\n(.*?)```', dotAll: true).allMatches(section ?? '')) {
    final commands = const LineSplitter().convert(block[1]!);
    final archive = commands
        .indexWhere((command) => command.startsWith('flutter build ipa '));
    final packages = commands.indexOf('flutter pub get');
    if (archive != -1 && packages != -1) {
      return commands.sublist(packages + 1, archive);
    }
  }
  fail('The README of the app has no release for TestFlight from its CI.');
}

/// The arguments of the `flutter` tool that build [app] with its values,
/// one on each line of [given], as CI gives them in `SMF_TOOL_ARGUMENTS`
/// from the file that its matrix tool writes next to the app.
///
/// Without them, it fails for an app that has a line of a key in its
/// `.env`, whose archive needs them, and gives none to any other app.
List<String> toolArgumentsOf(String app, String? given) {
  if (given != null) {
    return [
      for (final line in const LineSplitter().convert(given))
        if (line.isNotEmpty) line,
    ];
  }
  final values = File('$app/${EnvRole.dotEnvFile}');
  if (values.existsSync() &&
      RegExp(r'^[A-Za-z_]\w*=', multiLine: true)
          .hasMatch(values.readAsStringSync())) {
    fail(
      'The app in SMF_CRASHLYTICS_APP has keys in ${EnvRole.dotEnvFile}, so '
      'its archive, a release build, needs the arguments of the flutter tool '
      'that give it their values. Give them in SMF_TOOL_ARGUMENTS, one on '
      'each line, as .github/scripts/each_app.sh --tool-arguments does with '
      'the file that the --create of the matrix tool writes next to the app.',
    );
  }
  return const [];
}

void main() {
  final app = Platform.environment['SMF_CRASHLYTICS_APP'];

  group('the arguments of the flutter tool of the app', () {
    late Directory temp;

    setUp(() => temp = Directory.systemTemp.createTempSync('smf_archive_'));
    tearDown(() => temp.deleteSync(recursive: true));

    test('come from the lines of the variable, without the empty ones', () {
      expect(
        toolArgumentsOf(temp.path, '--dart-define-from-file=.env\n\ntwo words'),
        ['--dart-define-from-file=.env', 'two words'],
      );
      expect(toolArgumentsOf(temp.path, ''), isEmpty);
    });

    test(
        'are none without the variable for an app without keys in .env, and '
        'fail the test for an app with them', () {
      expect(toolArgumentsOf(temp.path, null), isEmpty);
      File('${temp.path}/${EnvRole.dotEnvFile}')
          .writeAsStringSync('# The values of the app.\n');
      expect(toolArgumentsOf(temp.path, null), isEmpty);

      File('${temp.path}/${EnvRole.dotEnvFile}')
          .writeAsStringSync('# The key of a service.\nSERVICE_KEY=\n');
      expect(
        () => toolArgumentsOf(temp.path, null),
        throwsA(
          isA<TestFailure>().having(
            (failure) => failure.message,
            'message',
            startsWith(
              'The app in SMF_CRASHLYTICS_APP has keys in .env, so its '
              'archive, a release build, needs the arguments of the flutter '
              'tool that give it their values. Give them in '
              'SMF_TOOL_ARGUMENTS, ',
            ),
          ),
        ),
      );
    });
  });

  test(
      'the flutterfire of the test notes the symbols that Xcode wrote so far, '
      'runs the CLI without a network, and never fails', () async {
    final temp = Directory.systemTemp.createTempSync('smf flutterfire ');
    addTearDown(() => temp.deleteSync(recursive: true));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    var requests = 0;
    server.listen((request) async {
      requests++;
      await request.response.close();
    });
    void write(String name, String script) {
      File('${temp.path}/$name').writeAsStringSync(script);
      Process.runSync('chmod', ['+x', '${temp.path}/$name']);
    }

    write('cli', '''
#!/bin/sh
echo "the CLI got \$1"
/usr/bin/curl --silent http://127.0.0.1:${server.port}/ || exit 3
''');
    final log = File('${temp.path}/calls.log');
    final output = File('${temp.path}/output.log');
    write(
      'flutterfire',
      _flutterfire(
        cli: '${temp.path}/cli',
        log: log.path,
        output: output.path,
      ),
    );
    Future<int> call() async => (await Process.run('${temp.path}/flutterfire', [
          'upload-crashlytics-symbols',
          '--upload-symbols-script-path=/a script/run',
          '--build-configuration=Release-prod',
          '--env-dwarf-dsym-folder-path=${temp.path}',
          '--env-dwarf-dsym-file-name=Runner.app.dSYM',
        ]))
            .exitCode;

    expect(await call(), 0);
    final symbols = File(
      '${temp.path}/Runner.app.dSYM/Contents/Resources/DWARF/Runner',
    )..createSync(recursive: true);
    expect(await call(), 0);
    symbols.writeAsStringSync('symbols');
    expect(await call(), 0);

    expect(_callsIn(log), [
      for (final size in [0, 0, 7])
        (
          command: 'upload-crashlytics-symbols',
          configuration: 'Release-prod',
          script: '/a script/run',
          symbols: size,
          exitCode: 3,
        ),
    ]);
    expect(output.readAsLinesSync(), [
      for (var i = 0; i < 3; i++) 'the CLI got upload-crashlytics-symbols',
    ]);
    expect(requests, 0);
  });

  test(
      'the commands that install the tools of the build phases are those of '
      'the release for TestFlight between the packages and the archive', () {
    String readmeWith(List<String> commands) => """
# app

```bash
flutter build ipa --release
```

## ${CiRole.readmeHeading}

```bash
flutter pub get
flutter test
```

On request, it also releases the app to the testers of TestFlight:

```bash
dart tool/release/check.dart testflight
${commands.join('\n')}
dart tool/release/upload_to_testflight.dart
```

## Firebase
""";

    expect(
      toolCommandsOf(
        readmeWith([
          'flutter pub get',
          'dart pub global activate a_tool 1.0.0',
          'dart pub global activate b_tool 2.0.0',
          'flutter build ipa --release --no-codesign',
        ]),
      ),
      [
        'dart pub global activate a_tool 1.0.0',
        'dart pub global activate b_tool 2.0.0',
      ],
    );
    expect(
      toolCommandsOf(
        readmeWith(['flutter pub get', 'flutter build ipa --release']),
      ),
      isEmpty,
    );
    expect(
      () => toolCommandsOf(readmeWith(['flutter pub get'])),
      throwsA(isA<TestFailure>()),
    );
  });

  test(
    'flutter build ipa of a flavor finds the upload script of Crashlytics once '
    'the command of the README fixed the phase that flutterfire added, runs '
    'the phase once Xcode wrote the debug symbols of the app, and archives the '
    'app with the file of the flavor, all with the FlutterFire CLI that CI of '
    'the app installs',
    () async {
      final toolArguments = toolArgumentsOf(
        app!,
        Platform.environment['SMF_TOOL_ARGUMENTS'],
      );
      const flavor = AppEntryRole.releaseFlavor;
      // The upload script of Crashlytics takes only an app that has the file
      // of Firebase in it already, with an app id.
      const appId = '1:1:ios:1';
      const plist = '''
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
	<key>GOOGLE_APP_ID</key>
	<string>$appId</string>
</dict>
</plist>
''';
      File('$app/ios/flavors/${flavor.name}/GoogleService-Info.plist')
        ..createSync(recursive: true)
        ..writeAsStringSync(plist);
      // flutterfire configure adds the phases with the gem xcodeproj on macOS,
      // those of the version that the README has the developer activate. The
      // one for Crashlytics has the debug symbols of the app as its inputs and
      // is the last one: the archive shows that Xcode runs it once they are
      // written, and that it finds no cycle.
      final readme = File('$app/README.md').readAsStringSync();
      final version = flutterfireVersionsOf(readme).activated;
      final ruby = rubyOnPath()!;
      addBundleServiceFilePhase(ruby, app);
      addCrashlyticsPhase(ruby, app, version);
      expect(
        readme,
        contains('```bash\n$crashlyticsPhaseFixCommand\n```'),
      );

      final fix = Process.runSync(
        '/bin/sh',
        ['-c', crashlyticsPhaseFixCommand],
        workingDirectory: app,
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );
      expect(fix.exitCode, 0, reason: '${fix.stderr}');
      expect(
        fix.stdout,
        'Fixed the Crashlytics phase in ${AppEntryRole.xcodeProjectFile}\n',
      );

      // What flutterfire configure notes of the flavor in the app, which the
      // commands of the phases read.
      final configuration = 'Release-${flavor.name}';
      File('$app/firebase.json').writeAsStringSync(
        jsonEncode({
          'flutter': {
            'platforms': {
              'ios': {
                'buildConfigurations': {
                  configuration: {
                    'projectId': 'smf-test',
                    'appId': appId,
                    'uploadDebugSymbols': true,
                    'fileOutput':
                        'ios/flavors/${flavor.name}/GoogleService-Info.plist',
                  },
                },
              },
            },
          },
        }),
      );

      final temp = Directory.systemTemp.createTempSync('smf_flutterfire_');
      addTearDown(() => temp.deleteSync(recursive: true));
      final cache = '${temp.path}/pub';
      final commands = toolCommandsOf(readme);
      for (final command in commands) {
        final install = await Process.run(
          '/bin/sh',
          ['-c', command],
          workingDirectory: app,
          environment: {'PUB_CACHE': cache},
          stdoutEncoding: utf8,
          stderrEncoding: utf8,
        );
        expect(
          install.exitCode,
          0,
          reason: '$command: ${install.stdout}${install.stderr}',
        );
      }
      final flutterfire = File('$cache/bin/flutterfire');
      expect(
        flutterfire.existsSync(),
        isTrue,
        reason: 'The build phases of the app run flutterfire, and no command '
            'of its CI installs it before the archive: $commands',
      );
      final cli = flutterfire.renameSync('${temp.path}/flutterfire');
      final log = File('${temp.path}/calls.log');
      final output = File('${temp.path}/output.log');
      flutterfire.writeAsStringSync(
        _flutterfire(cli: cli.path, log: log.path, output: output.path),
      );
      Process.runSync('chmod', ['+x', flutterfire.path]);

      // The phases look for flutterfire on the PATH first and in the pub cache
      // then, where the commands of CI put it on every host. The app has its
      // packages already, from another pub cache, where --no-pub leaves them.
      final path = [
        for (final directory in Platform.environment['PATH']!.split(':'))
          if (!File('$directory/flutterfire').existsSync()) directory,
      ];
      final build = await Process.run(
        'flutter',
        [
          'build',
          'ipa',
          '--no-pub',
          '--no-codesign',
          '--flavor',
          flavor.name,
          ...toolArguments,
        ],
        workingDirectory: app,
        environment: {'PATH': path.join(':'), 'PUB_CACHE': cache},
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      );

      expect(build.exitCode, 0, reason: '${build.stdout}${build.stderr}');
      final calls = _callsIn(log);
      expect(
        [
          for (final call in calls)
            (call.command, call.configuration, call.exitCode),
        ],
        unorderedEquals([
          ('bundle-service-file', configuration, 0),
          ('upload-crashlytics-symbols', configuration, 0),
        ]),
        reason: 'The FlutterFire CLI said: '
            '${output.existsSync() ? output.readAsStringSync() : 'nothing'}',
      );
      final upload = calls
          .singleWhere((call) => call.command == 'upload-crashlytics-symbols');
      expect(
        upload.symbols,
        isPositive,
        reason: 'Xcode ran the phase for Crashlytics of flutterfire_cli '
            '$version before it wrote the debug symbols of the app, which '
            'then never reach Crashlytics.',
      );
      expect(
        upload.script,
        endsWith(
          '/ios/../build/ios/SourcePackages/checkouts/firebase-ios-sdk/'
          'Crashlytics/run',
        ),
      );
      expect(
        File(
          '$app/build/ios/archive/Runner.xcarchive/Products/Applications/'
          'Runner.app/GoogleService-Info.plist',
        ).readAsStringSync(),
        plist,
      );
    },
    skip: app == null
        ? 'Needs an app with firebase_crashlytics in SMF_CRASHLYTICS_APP.'
        : !dependsOn(app, 'firebase_crashlytics')
            ? 'The app in SMF_CRASHLYTICS_APP does not depend on '
                'firebase_crashlytics, so flutterfire adds no build phase '
                'for Crashlytics to it.'
            : null,
    timeout: const Timeout(Duration(minutes: 30)),
  );
}
