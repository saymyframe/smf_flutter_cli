@TestOn('vm')
library;

import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:smf_contracts/bundles/ci_role_env_bundle.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';

import 'role_support.dart';
import 'support.dart';

const _shopKey = EnvKey('SHOP_KEY', description: 'The public key of the shop');
const _feedUrl = EnvKey('FEED_URL', description: 'The address of the feed');

/// The data of an app with the env role: two keys and the tool arguments of
/// its provider, each given as one argument.
final List<RoleData<Object>> _envData = [
  dataOf<EnvData>(envRole, _shopKey, module: 'shop'),
  dataOf<EnvData>(envRole, _feedUrl, module: 'feed'),
  dataOf<EnvData>(
    envRole,
    const EnvToolArguments(['--dart-define-from-file=.env']),
    module: 'env_provider',
  ),
];

/// The input of the hooks of the role in an app with the env role and the
/// keys and arguments of [_envData].
RoleHookInput<CiData> _withEnv() =>
    inputOf(ciRole, data: _envData, present: {envRole});

const _phaseTool = CiDartTool('phase_cli', '1.5.0');

/// The tools of an app where one module gives the role one.
const Map<String, List<CiDartTool>> _phases = {
  'phases': [_phaseTool],
};

/// The input of the hooks of the role in an app without the env role, where
/// each module of [tools] gives the role its tools, in this order.
RoleHookInput<CiData> _withTools(Map<String, List<CiDartTool>> tools) =>
    inputOf(
      ciRole,
      data: [
        for (final MapEntry(key: module, value: given) in tools.entries)
          for (final tool in given)
            dataOf<CiData>(ciRole, tool, module: module),
      ],
    );

/// The commands of [commands].
List<String> _commandsOf(List<CiCommand> commands) => [
      for (final command in commands) command.command,
    ];

/// The variables of each of [commands] that reads any, each as its name and
/// its description, by the text of the command.
Map<String, List<(String, String)>> _variablesOf(List<CiCommand> commands) => {
      for (final command in commands)
        if (command.variables.isNotEmpty)
          command.command: [
            for (final CiVariable(:name, :description) in command.variables)
              (name, description),
          ],
    };

/// The commands of [store], in the order in which a release runs them.
List<CiCommand> _releaseOf(CiStoreRelease store) =>
    [store.check, ...store.build, ...store.publish];

/// The release to the store with the id [store] in the app of [input].
CiStoreRelease _releaseTo(String store, RoleHookInput<CiData> input) => ciRole
    .pipelineIn(input)
    .release
    .stores
    .singleWhere((release) => release.id == store);

/// The variables of each of [commands] that reads any, by the text of the
/// command: the name of each, and whether its value is a secret.
Map<String, Map<String, bool>> _secretsOf(List<CiCommand> commands) => {
      for (final command in commands)
        if (command.variables.isNotEmpty)
          command.command: {
            for (final CiVariable(:name, :secret) in command.variables)
              name: secret,
          },
    };

/// The commands of [pipeline] that tell which variables they read: all but the
/// command that builds the app for an environment, which reads none.
List<CiCommand> _everyCommandOf(CiPipeline pipeline) => [
      ...pipeline.checks,
      ...pipeline.build.prepare,
      for (final store in pipeline.release.stores) ..._releaseOf(store),
    ];

/// The text of every command of [pipeline].
List<String> _everyTextOf(CiPipeline pipeline) => [
      ..._commandsOf(_everyCommandOf(pipeline)),
      for (final environment in pipeline.build.environments)
        pipeline.build.command.of(environment),
    ];

/// The names of the variables that [commands] read.
Set<String> _namesIn(List<CiCommand> commands) => {
      for (final command in commands)
        for (final variable in command.variables) variable.name,
    };

/// The names of the secrets that [commands] read.
Set<String> _secretsIn(List<CiCommand> commands) => {
      for (final command in commands)
        for (final variable in command.variables)
          if (variable.secret) variable.name,
    };

const _ciFile = 'pipelines/ci.txt';

/// A provider with a format of its own: a step of a list for each command,
/// with a list of the variables that it reads, the environments on one line,
/// and a variable of its host in place of the name of the environment. Its file
/// has the path of the artifact inside a list on one line, and quotes around a
/// command. A release has three jobs for each store. The last takes the file of
/// the second, and the two ask for a Mac when they need Xcode.
String _listsOfCommands(CiPipeline pipeline) {
  final CiPipeline(:build, :release) = pipeline;
  List<String> stepsOf(List<CiCommand> commands) => [
        for (final command in commands) ...[
          '    - ${command.command}',
          if (command.variables.isNotEmpty)
            '      with: [${command.variables.map((v) => v.name).join(', ')}]',
        ],
      ];
  return [
    '# The CI of the app.',
    'on_push:',
    '  script:',
    for (final check in pipeline.checks) '    - "${check.command}"',
    'on_request:',
    '  environments: [${build.environments.join(', ')}]',
    '  script:',
    ...stepsOf(build.prepare),
    '    - ${build.command.of(r'$ENVIRONMENT')}',
    '  keep: { paths: ["${build.artifact.of(r'$ENVIRONMENT')}"] }',
    for (final store in release.stores) ...[
      'check_${store.id}:',
      '  script:',
      ...stepsOf([store.check]),
      'build_${store.id}:',
      if (store.needsXcode) '  machine: mac',
      '  after: check_${store.id}',
      '  script:',
      ...stepsOf(store.build),
      '  keep: { paths: ["${store.artifact}"] }',
      'publish_${store.id}:',
      if (store.needsXcode) '  machine: mac',
      '  after: build_${store.id}',
      '  take: { paths: ["${store.artifact}"] }',
      '  script:',
      ...stepsOf(store.publish),
    ],
    '',
  ].join('\n');
}

/// A provider with another format: a block for each environment, which has
/// the name of its environment in its commands, and a comment of the other
/// kind. It names no variable, as a file of a host that gives a job all the
/// variables of its environment, and runs a release on one machine.
String _blocksOfEnvironments(CiPipeline pipeline) {
  final CiPipeline(:build, :release) = pipeline;
  return [
    '// The CI of the app.',
    'push',
    for (final check in pipeline.checks) '  ${check.name} = ${check.command}',
    for (final environment in build.environments) ...[
      'request $environment',
      for (final command in build.prepare)
        '  ${command.name} = ${command.command}',
      '  ${build.name} = ${build.command.of(environment)}',
      '  keep ${build.artifact.of(environment)}',
    ],
    for (final store in release.stores) ...[
      'release ${store.title}${store.needsXcode ? ' with Xcode' : ''}',
      for (final command in _releaseOf(store))
        '  ${command.name} = ${command.command}',
      '  keep ${store.artifact}',
    ],
    '',
  ].join('\n');
}

/// A provider for the tests of the rule, whose hook writes what [write] makes
/// of the pipeline of the app into [_ciFile], or nothing for `null`.
final class _Provider extends RoleProvider<CiData> {
  const _Provider(this.write);

  final String Function(CiPipeline pipeline)? write;

  @override
  Role<CiData> get role => ciRole;

  @override
  RoleOutput render(RoleHookInput<CiData> input) => RoleOutput(
        files: {
          if (write case final write?) _ciFile: write(ciRole.pipelineIn(input)),
        },
      );
}

const _providerId = ModuleId('ci_provider');

/// What the rule says of the file that [write] makes for an app with [input].
/// Each problem is its message.
List<String> _problemsOf(
  String Function(CiPipeline pipeline)? write,
  RoleHookInput<CiData> input, {
  required bool hasEnv,
  List<RoleData<Object>>? data,
}) {
  final provider = _Provider(write);
  final files = provider.render(input).files;
  final issues = ciRole.checkStructure(
    StructuralRuleRequest(
      hook: RoleHookRequest(
        data: data ?? (hasEnv ? _envData : const []),
        presentRoles: {ciRole, if (hasEnv) envRole},
        context: testContext,
      ),
      files: const {},
      texts: files,
      owners: {
        for (final path in files.keys) path: const ModuleOrigin(_providerId),
      },
      modules: [
        ModuleDescriptor(
          id: _providerId,
          description: 'A provider of the role',
          kind: plainKind,
          providers: [provider],
        ),
      ],
    ),
  );
  for (final issue in issues) {
    expect(issue.origin, const ModuleOrigin(_providerId));
  }
  return [for (final issue in issues) issue.message];
}

const _prefix = 'The files of the provider of the CI role have';

/// What the rule says of [command], which no line of the files ends with.
String _noLineWith(String command) =>
    '$_prefix no line that ends with `$command`.';

/// What the rule says of the files of a provider without the command of the
/// build, in an app with the arguments of [_envData].
const _noBuildCommand = '$_prefix no line that ends with the command of the '
    'build, `flutter build apk --release --flavor <environment> '
    '--dart-define-from-file=.env`.';

/// What the rule says of [what] in the files of a provider, which has a place
/// for the environments [written] and none for the environments [left].
String _onlyFor(String what, String written, String left) =>
    '$_prefix $what only for $written, and none for $left, so a choice of one '
    'of those would not give what it asks for.';

/// What the rule says of the files of a provider without the file of the
/// build.
const _noArtifact = '$_prefix no line with the file of the build, '
    '`build/app/outputs/flutter-apk/app-<environment>-release.apk`.';

/// The command that builds the app bundle of a release, without the tool
/// arguments of the env role.
const _buildBundle = 'flutter build appbundle --release --flavor prod '
    r'--build-number $(date -u +%y%j%H%M)';

/// The command that archives the iOS app of a release without a signature,
/// without the tool arguments of the env role.
const _archiveApp = 'flutter build ipa --release --no-codesign --flavor prod '
    r'--build-number $(date -u +%y%j%H%M)';

/// The command that makes one file of the archive of the iOS app.
const _packArchive = 'tar -C build/ios/archive -cf build/ios/archive.tar .';

/// What the rule says of the files of a provider that hands the archive of the
/// iOS app to no upload.
const _noArchive = '$_prefix no line with the file of the release to '
    'TestFlight, `build/ios/archive.tar`.';

/// What the rule says of the files of a provider without the file that the
/// build of a release hands to the upload.
const _noBundle = '$_prefix no line with the file of the release to Google '
    'Play, `build/app/outputs/bundle/prodRelease/app-prod-release.aab`.';

/// The problems of what [edit] leaves of the file of [_listsOfCommands], in an
/// app with the env role, whose text has to change for the test to mean
/// anything.
List<String> _problemsAfter(String Function(String text) edit) => _problemsOf(
      (pipeline) {
        final text = _listsOfCommands(pipeline);
        final edited = edit(text);
        expect(edited, isNot(text));
        return edited;
      },
      _withEnv(),
      hasEnv: true,
    );

/// Whether [directory] is a brick of the template of the role, by its name.
bool _isBrickOfRole(Directory directory) =>
    directory.uri.pathSegments.lastWhere((s) => s.isNotEmpty).startsWith(
          'ci_role',
        );

/// The number of a build that starts at [time], which is in UTC: the year, the
/// day of the year, the hour and the minute.
int _numberAt(DateTime time) {
  final day = time.difference(DateTime.utc(time.year)).inDays + 1;
  String digits(int value, int width) => '$value'.padLeft(width, '0');
  return int.parse(
    '${digits(time.year % 100, 2)}${digits(day, 3)}'
    '${digits(time.hour, 2)}${digits(time.minute, 2)}',
  );
}

void main() {
  group('the CI role', () {
    test(
        'has at most one provider, since a repository lives on one host, and '
        'works with the env role when the app has it', () {
      expect(ciRole.id, 'ci');
      expect(ciRole.description, 'CI');
      expect('$ciRole', 'CI role');
      expect(ciRole.presenceFlag, 'has_ci');
      expect(ciRole.cardinality, RoleCardinality.atMostOne);
      expect(ciRole.requires, isEmpty);
      expect(ciRole.uses, {envRole});
      expect(ciRole.openToAllModules, isFalse);
      expect(ciRole.sockets, isEmpty);
      expect(ciRole.options, isEmpty);
      expect(
        [for (final rule in ciRole.moduleRules) rule.id],
        ['ci.dart_tools'],
      );
      expect(CiRole.readmeHeading, 'Continuous integration');
      expect(CiRole.writeEnvFile, 'tool/write_env.dart');
      expect(CiRole.releaseSummaryVariable, 'RELEASE_SUMMARY');
    });

    test(
        'has the scripts of a release in its interface, and names no file and '
        'no symbol that a provider has to generate', () {
      expect(ciRole.interface.files, [
        CiRole.checkReleaseFile,
        CiRole.writeUploadKeyFile,
        CiRole.uploadToGooglePlayFile,
        CiRole.uploadToTestFlightFile,
        'tool/release/app_store_connect.dart',
        'tool/release/google_play.dart',
        'tool/release/ios_app.dart',
        'tool/release/release_tools.dart',
      ]);
      expect(ciRole.interface.providerFiles, isEmpty);
      expect(ciRole.interface.symbols, isEmpty);
    });

    test('names no host, in its code and in the scripts of its template', () {
      final host = RegExp(
        r'github|gitlab|codemagic|bitrise|\bgh\b|workflow|actions/|'
        r'(?<!pubspec\.)yaml|\.yml',
        caseSensitive: false,
      );
      final files = [
        File('lib/src/roles/ci.dart'),
        ...Directory('lib/src/roles/ci').listSync().whereType<File>(),
        for (final brick in Directory('bricks').listSync())
          if (brick is Directory && _isBrickOfRole(brick))
            ...brick.listSync(recursive: true).whereType<File>(),
      ];
      expect(files, hasLength(greaterThan(4)));
      for (final file in files) {
        expect(
          file.readAsStringSync(),
          isNot(contains(host)),
          reason: '${file.path} names a host. The provider of the role knows '
              'its host, and the role does not.',
        );
      }
    });
  });

  group('CiRole.pipelineIn', () {
    test(
        'in an app with the env role, starts each job from what the role '
        'gives it, and passes the tool arguments of its provider on', () {
      final pipeline = ciRole.pipelineIn(_withEnv());

      expect(_commandsOf(pipeline.checks), [
        '[ -f .env ] || cp .env.example .env',
        'flutter pub get',
        'dart format --output=none --set-exit-if-changed lib test',
        'flutter analyze',
        'flutter test --dart-define-from-file=.env',
      ]);
      final build = pipeline.build;
      expect(build.environments, ['dev', 'staging', 'prod']);
      expect(_commandsOf(build.prepare), [
        'dart tool/write_env.dart',
        'flutter pub get',
      ]);
      expect(
        build.command.of('staging'),
        'flutter build apk --release --flavor staging '
        '--dart-define-from-file=.env',
      );
      expect(
        build.artifact.of('staging'),
        'build/app/outputs/flutter-apk/app-staging-release.apk',
      );
    });

    test(
        'gives the script of a build, and no other command, a variable for '
        'each key of the app, with what the developer gives as its value', () {
      final pipeline = ciRole.pipelineIn(_withEnv());

      expect(_variablesOf(pipeline.checks), isEmpty);
      expect(_variablesOf(pipeline.build.prepare), {
        'dart tool/write_env.dart': [
          (_shopKey.name, _shopKey.description),
          (_feedUrl.name, _feedUrl.description),
        ],
      });
    });

    test(
      'starts the checks with a command that gives a fresh copy of the app '
      'its .env and keeps the values of a developer',
      () {
        final first = ciRole.pipelineIn(_withEnv()).checks.first.command;
        final directory = Directory.systemTemp.createTempSync('ci_first_check');
        addTearDown(() => directory.deleteSync(recursive: true));
        final example = File('${directory.path}/${EnvRole.exampleFile}')
          ..writeAsStringSync('SHOP_KEY=\n');
        final env = File('${directory.path}/${EnvRole.dotEnvFile}');

        ProcessResult run() => Process.runSync(
              'sh',
              ['-c', first],
              workingDirectory: directory.path,
            );

        expect(run().exitCode, 0);
        expect(env.readAsStringSync(), example.readAsStringSync());

        env.writeAsStringSync('SHOP_KEY=mine\n');
        expect(run().exitCode, 0);
        expect(env.readAsStringSync(), 'SHOP_KEY=mine\n');
      },
      testOn: '!windows',
    );

    test('in an app without the env role, has nothing of its files', () {
      final pipeline = ciRole.pipelineIn(inputOf(ciRole));

      expect(_commandsOf(pipeline.checks), [
        'flutter pub get',
        'dart format --output=none --set-exit-if-changed lib test',
        'flutter analyze',
        'flutter test',
      ]);
      final build = pipeline.build;
      expect(_commandsOf(build.prepare), ['flutter pub get']);
      expect(_variablesOf(build.prepare), isEmpty);
      expect(
        build.command.of('prod'),
        'flutter build apk --release --flavor prod',
      );
    });

    test(
        'takes the environments from the flavors of the app, with the '
        'flavor that the app builds by default first', () {
      final environments =
          ciRole.pipelineIn(inputOf(ciRole)).build.environments;

      expect(environments, [
        for (final flavor in AppEntryRole.flavors) flavor.name,
      ]);
      expect(environments.first, AppEntryRole.defaultFlavor.name);
    });

    test('gives tool arguments of two parts as they are', () {
      final input = inputOf(
        ciRole,
        data: [
          dataOf<EnvData>(
            envRole,
            const EnvToolArguments(['--dart-define-from-file', '.env']),
            module: 'env_provider',
          ),
        ],
        present: {envRole},
      );
      final pipeline = ciRole.pipelineIn(input);

      expect(
        pipeline.checks.last.command,
        'flutter test --dart-define-from-file .env',
      );
      expect(
        pipeline.build.command.of('dev'),
        'flutter build apk --release --flavor dev --dart-define-from-file '
        '.env',
      );
      expect(_variablesOf(pipeline.build.prepare), isEmpty);
    });

    group('gives an argument with a character of the shell as one word:', () {
      const arguments = [
        '--plain=a,b/c:d@e%f+g.h',
        '--dart-define=GREETING=hello world',
        r"--name=it's $HOME",
        '--mark=#1;`x`&*',
      ];

      RoleHookInput<CiData> input() => inputOf(
            ciRole,
            data: [
              dataOf<EnvData>(
                envRole,
                const EnvToolArguments(arguments),
                module: 'env_provider',
              ),
            ],
            present: {envRole},
          );

      test('in quotes, and only where it needs them', () {
        const quoted = '--plain=a,b/c:d@e%f+g.h '
            "'--dart-define=GREETING=hello world' "
            r"'--name=it'\''s $HOME' "
            "'--mark=#1;`x`&*'";
        final pipeline = ciRole.pipelineIn(input());

        expect(pipeline.checks.last.command, 'flutter test $quoted');
        expect(
          pipeline.build.command.of('dev'),
          'flutter build apk --release --flavor dev $quoted',
        );
      });

      test(
        'which a shell reads back as the argument',
        () {
          final pipeline = ciRole.pipelineIn(input());
          for (final (line, words) in [
            (pipeline.checks.last.command, ['test']),
            (
              pipeline.build.command.of('dev'),
              ['build', 'apk', '--release', '--flavor', 'dev'],
            ),
          ]) {
            final result = Process.runSync(
              'sh',
              ['-c', 'flutter() { printf "%s\\n" "\$@"; }; $line'],
              environment: const {'HOME': '/expanded'},
            );

            expect(result.exitCode, 0, reason: '${result.stderr}');
            expect(
              (result.stdout as String).trimRight().split('\n'),
              [...words, ...arguments],
            );
          }
        },
        testOn: '!windows',
      );

      test('which the rule finds in the files of a provider', () {
        expect(
          _problemsOf(
            _listsOfCommands,
            input(),
            hasEnv: true,
            data: [
              dataOf<EnvData>(
                envRole,
                const EnvToolArguments(arguments),
                module: 'env_provider',
              ),
            ],
          ),
          isEmpty,
        );
      });
    });

    test('takes an env role whose provider needs no tool arguments', () {
      final pipeline = ciRole.pipelineIn(
        inputOf(ciRole, present: {envRole}),
      );

      expect(
        pipeline.checks.first.command,
        '[ -f .env ] || cp .env.example .env',
      );
      expect(pipeline.checks.last.command, 'flutter test');
      expect(
        pipeline.build.command.of('dev'),
        'flutter build apk --release --flavor dev',
      );
    });

    test('names each command, for a host that shows the names of its steps',
        () {
      final pipeline = ciRole.pipelineIn(_withEnv());

      expect(
        [for (final check in pipeline.checks) check.name],
        [
          'Copy .env.example to .env',
          'Get the packages',
          'Check the format',
          'Analyze',
          'Test',
        ],
      );
      expect(
        [for (final command in pipeline.build.prepare) command.name],
        [
          'Write .env from the variables of the environment',
          'Get the packages',
        ],
      );
      expect(pipeline.build.name, 'Build the Android app');
      expect(
        {
          for (final store in pipeline.release.stores)
            store.title: [
              for (final command in _releaseOf(store)) command.name,
            ],
        },
        {
          'Google Play': [
            'Check the setup for Google Play',
            'Write .env from the variables of the environment',
            'Get the packages',
            'Write the upload key',
            'Build the app bundle',
            'Send the app bundle to Google Play',
          ],
          'TestFlight': [
            'Check the setup for TestFlight',
            'Write .env from the variables of the environment',
            'Get the packages',
            'Archive the iOS app',
            'Pack the archive into one file',
            'Sign the app and send it to TestFlight',
          ],
        },
      );
    });
  });

  group('the release of CiRole.pipelineIn', () {
    test(
        'builds prod for the testers of each store, and tells which build and '
        'upload need a Mac', () {
      final release = ciRole.pipelineIn(_withEnv()).release;

      expect(release.environment, AppEntryRole.releaseFlavor.name);
      expect(
        [
          for (final CiStoreRelease(:id, :title, :needsXcode) in release.stores)
            (id, title, needsXcode),
        ],
        [
          ('google_play', 'Google Play', false),
          ('testflight', 'TestFlight', true),
        ],
      );
    });

    test(
        'gives Google Play the app bundle of prod: a check, a build that '
        'starts as every build does, and an upload', () {
      final store = _releaseTo('google_play', _withEnv());

      expect(store.check.command, 'dart tool/release/check.dart google_play');
      expect(_commandsOf(store.build), [
        'dart tool/write_env.dart',
        'flutter pub get',
        'dart tool/release/write_upload_key.dart',
        '$_buildBundle --dart-define-from-file=.env',
      ]);
      expect(
        store.artifact,
        'build/app/outputs/bundle/prodRelease/app-prod-release.aab',
      );
      expect(
        _commandsOf(store.publish),
        ['dart tool/release/upload_to_google_play.dart'],
      );
    });

    test(
        'gives TestFlight the archive of prod, which nobody has signed: '
        'the upload signs the app, away from the code of the packages', () {
      final store = _releaseTo('testflight', _withEnv());

      expect(store.check.command, 'dart tool/release/check.dart testflight');
      expect(_commandsOf(store.build), [
        'dart tool/write_env.dart',
        'flutter pub get',
        '$_archiveApp --dart-define-from-file=.env',
        _packArchive,
      ]);
      expect(store.artifact, 'build/ios/archive.tar');
      expect(
        _commandsOf(store.publish),
        ['dart tool/release/upload_to_testflight.dart'],
      );
    });

    test('has nothing of .env in an app without the env role', () {
      expect(_commandsOf(_releaseTo('google_play', inputOf(ciRole)).build), [
        'flutter pub get',
        'dart tool/release/write_upload_key.dart',
        _buildBundle,
      ]);
      expect(_commandsOf(_releaseTo('testflight', inputOf(ciRole)).build), [
        'flutter pub get',
        _archiveApp,
        _packArchive,
      ]);
    });

    test(
        'installs a Dart tool of the app before it archives the iOS app, and '
        'gives the command no value', () {
      final store = _releaseTo('testflight', _withTools(_phases));

      expect(_commandsOf(store.build), [
        'flutter pub get',
        'dart pub global activate phase_cli 1.5.0',
        _archiveApp,
        _packArchive,
      ]);
      final install = store.build[1];
      expect(install.name, 'Install phase_cli');
      expect(install.variables, isEmpty);
    });

    test(
        'installs a tool only for a build that needs Xcode, and nowhere else '
        'in CI', () {
      final withTool = ciRole.pipelineIn(_withTools(_phases));
      final without = ciRole.pipelineIn(inputOf(ciRole));
      const install = 'dart pub global activate phase_cli 1.5.0';

      for (final (index, store) in withTool.release.stores.indexed) {
        expect(
          _commandsOf(_releaseOf(store)).where((text) => text == install),
          hasLength(store.needsXcode ? 1 : 0),
          reason: store.title,
        );
        expect(
          _commandsOf(store.build).contains(install),
          store.needsXcode,
          reason: store.title,
        );
        expect(
          [..._commandsOf(_releaseOf(store))]..remove(install),
          _commandsOf(_releaseOf(without.release.stores[index])),
        );
      }
      expect(_commandsOf(withTool.checks), _commandsOf(without.checks));
      expect(
        _commandsOf(withTool.build.prepare),
        _commandsOf(without.build.prepare),
      );
    });

    test(
        'installs the tools of every module in the order of the modules, and '
        'one that two of them name once', () {
      final store = _releaseTo(
        'testflight',
        _withTools({
          'phases': const [_phaseTool],
          'assets': const [CiDartTool('assets_cli', '0.3.0-dev.1'), _phaseTool],
        }),
      );

      expect(_commandsOf(store.build), [
        'flutter pub get',
        'dart pub global activate phase_cli 1.5.0',
        'dart pub global activate assets_cli 0.3.0-dev.1',
        _archiveApp,
        _packArchive,
      ]);
    });

    test('gives each command the values that it reads, and tells the secrets',
        () {
      const ofEnv = {
        'dart tool/write_env.dart': {'SHOP_KEY': false, 'FEED_URL': false},
      };
      final googlePlay = _releaseTo('google_play', _withEnv());
      expect(_secretsOf([googlePlay.check]), {
        'dart tool/release/check.dart google_play': {
          'ANDROID_UPLOAD_KEYSTORE': true,
          'ANDROID_UPLOAD_KEYSTORE_PASSWORD': true,
          'GOOGLE_PLAY_SERVICE_ACCOUNT': true,
        },
      });
      expect(_secretsOf(googlePlay.build), {
        ...ofEnv,
        'dart tool/release/write_upload_key.dart': {
          'ANDROID_UPLOAD_KEYSTORE': true,
          'ANDROID_UPLOAD_KEYSTORE_PASSWORD': true,
        },
      });
      expect(_secretsOf(googlePlay.publish), {
        'dart tool/release/upload_to_google_play.dart': {
          'GOOGLE_PLAY_SERVICE_ACCOUNT': true,
        },
      });

      // The two ids and the team are on pages of Apple and in the app, so they
      // are no secrets.
      const ofApple = {
        'APPLE_API_KEY': true,
        'APPLE_API_KEY_ID': false,
        'APPLE_API_ISSUER_ID': false,
        'APPLE_TEAM_ID': false,
      };
      final testFlight = _releaseTo('testflight', _withEnv());
      expect(_secretsOf([testFlight.check]), {
        'dart tool/release/check.dart testflight': ofApple,
      });
      expect(_secretsOf(testFlight.build), ofEnv);
      expect(_secretsOf(testFlight.publish), {
        'dart tool/release/upload_to_testflight.dart': ofApple,
      });
    });

    test(
        'tells the alias of the upload key where the keystore goes, since no '
        'variable asks for it', () {
      final keystore = _releaseTo('google_play', inputOf(ciRole))
          .check
          .variables
          .singleWhere((variable) => variable.name.endsWith('_KEYSTORE'));

      expect(
        keystore.description,
        allOf(
          contains('the alias ${AppEntryRole.uploadKeyAlias},'),
          endsWith('in base64'),
        ),
      );
    });

    test(
        'tells the role that the key of App Store Connect needs, and what '
        'whoever has it can do, where the key goes', () {
      final key = _releaseTo('testflight', inputOf(ciRole))
          .check
          .variables
          .singleWhere((variable) => variable.secret);

      expect(
        key.description,
        allOf(
          startsWith('The text of the .p8 file'),
          contains('a team key'),
          contains('the role Admin'),
          contains('every app of your team'),
          contains('add and remove its users'),
        ),
      );
    });

    test(
      'numbers a build for every store by the clock in UTC, in digits that '
      'each takes',
      () {
        for (final store in ciRole.pipelineIn(_withEnv()).release.stores) {
          final build = store.build
              .singleWhere((command) => command.command.contains('--release'));
          final before = DateTime.now().toUtc();

          final result = Process.runSync(
            'sh',
            [
              '-c',
              'flutter() { printf "%s\\n" "\$@"; }; ${build.command}',
            ],
            environment: const {'TZ': 'Pacific/Kiritimati'},
          );

          final after = DateTime.now().toUtc();
          expect(result.exitCode, 0, reason: '${result.stderr}');
          final words = (result.stdout as String).trimRight().split('\n');
          expect(
            int.parse(words[words.indexOf('--build-number') + 1]),
            inInclusiveRange(_numberAt(before), _numberAt(after)),
            reason: store.title,
          );
        }
        expect(_numberAt(DateTime.utc(2026, 12, 29, 12, 15)), 263631215);
        expect(
          _numberAt(DateTime.utc(2099, 12, 31, 23, 59)),
          lessThanOrEqualTo(2100000000),
        );
      },
      testOn: '!windows',
    );

    test(
      'packs the archive of the iOS app into the file that it hands to the '
      'upload, with the rights and the links that a signature needs',
      () {
        final store = _releaseTo('testflight', inputOf(ciRole));
        final directory = Directory.systemTemp.createTempSync('ci_archive');
        addTearDown(() => directory.deleteSync(recursive: true));
        // What Xcode writes, as far as a copy of the files alone would lose it.
        const app = 'Runner.xcarchive/Products/Applications/Runner.app';
        final archive = '${directory.path}/build/ios/archive';
        File('$archive/$app/Runner')
          ..createSync(recursive: true)
          ..writeAsStringSync('the program');
        Link('$archive/$app/Current').createSync('Runner');
        Process.runSync('chmod', ['755', '$archive/$app/Runner']);

        final packed = Process.runSync(
          'sh',
          ['-c', store.build.last.command],
          workingDirectory: directory.path,
        );
        expect(packed.exitCode, 0, reason: '${packed.stderr}');

        final unpacked = Directory('${directory.path}/unpacked')..createSync();
        final result = Process.runSync(
          'tar',
          ['-C', unpacked.path, '-xf', '${directory.path}/${store.artifact}'],
        );
        expect(result.exitCode, 0, reason: '${result.stderr}');
        final program = File('${unpacked.path}/$app/Runner');
        expect(program.readAsStringSync(), 'the program');
        expect(program.statSync().modeString(), 'rwxr-xr-x');
        expect(Link('${unpacked.path}/$app/Current').targetSync(), 'Runner');
      },
      testOn: '!windows',
    );
  });

  group('every command of the role', () {
    final pipelines = {
      'with the env role': ciRole.pipelineIn(_withEnv()),
      'without the env role': ciRole.pipelineIn(inputOf(ciRole)),
      'with a Dart tool': ciRole.pipelineIn(_withTools(_phases)),
    };

    for (final MapEntry(key: app, value: pipeline) in pipelines.entries) {
      group('in an app $app', () {
        test('fits into the format of any host as it is', () {
          // `||` is no pipe.
          final pipe = RegExp(r'(?<!\|)\|(?!\|)');
          final stateOfShell = RegExp(
            r'(?:^|[;&|(]\s*)(?:cd|export|set|source|\.)\s|^\w+=',
          );
          for (final text in _everyTextOf(pipeline)) {
            expect(text, isNot(anyOf(contains('\n'), contains('\r'))));
            expect(text, isNot(contains(pipe)));
            expect(text, isNot(contains('"')));
            expect(text, isNot(contains(stateOfShell)));
          }
        });

        test('has no value in its text, which a host may print', () {
          final names = _namesIn(_everyCommandOf(pipeline));
          for (final text in _everyTextOf(pipeline)) {
            // What stands behind a `$` is a command, such as the clock.
            expect(text, isNot(contains(RegExp(r'\$(?!\()'))));
            for (final name in names) {
              expect(text, isNot(contains(name)));
            }
          }
        });

        test('that reads a value of another command describes it alike', () {
          final described = <String, (String, bool)>{};
          var shared = 0;
          for (final command in _everyCommandOf(pipeline)) {
            for (final CiVariable(:name, :description, :secret)
                in command.variables) {
              final first = described[name];
              if (first != null) shared++;
              described[name] ??= (description, secret);
              expect(
                (description, secret),
                described[name],
                reason: '${command.command} lists $name in another way, so a '
                    'provider cannot tell the developer of it once.',
              );
              expect(description, isNot(contains('\n')));
              expect(description, description.trim());
            }
          }
          expect(shared, greaterThan(0));
        });

        test(
            'of the build of a release reads no secret of the account of the '
            'store, since the packages of the app run there', () {
          for (final store in pipeline.release.stores) {
            final ofAccount = _secretsIn(store.publish);
            expect(ofAccount, isNotEmpty);
            expect(_namesIn(store.build).intersection(ofAccount), isEmpty);
          }
        });

        test(
            'of a release reads no value that the check of its store does not '
            'see before the build, but for the keys of .env', () {
          for (final store in pipeline.release.stores) {
            final keys = _namesIn(pipeline.build.prepare);
            expect(
              _namesIn([...store.build, ...store.publish]).difference(keys),
              _namesIn([store.check]),
            );
          }
        });

        test('of the checks and of a build for testers reads no secret', () {
          expect(
            _secretsIn([...pipeline.checks, ...pipeline.build.prepare]),
            isEmpty,
          );
        });
      });
    }

    test('reads values under names that no host sets itself', () {
      // What the hosts and the tools of their own fill in, so that a command
      // would read a value that nobody gave the app.
      final ofHost = RegExp(
        '^(?:CI|GITHUB|RUNNER|ACTIONS|GITLAB|CM|FCI|BITRISE|BITRISEIO|'
        r'APP_STORE_CONNECT|SUPPLY|FASTLANE)(?:_|$)'
        r'|^(?:BUILD|PROJECT_BUILD|RUN)_NUMBER$'
        r'|^GOOGLE_APPLICATION_CREDENTIALS$',
      );
      final names = {
        ..._namesIn(_everyCommandOf(pipelines['without the env role']!)),
        CiRole.releaseSummaryVariable,
      };

      expect(names, hasLength(greaterThan(1)));
      for (final name in names) {
        expect(name, matches(RegExp(r'^[A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+$')));
        expect(name, isNot(matches(ofHost)));
      }
    });

    test('lists no variable for the summary, which the host gives', () {
      for (final pipeline in pipelines.values) {
        expect(
          _namesIn(_everyCommandOf(pipeline)),
          isNot(contains(CiRole.releaseSummaryVariable)),
        );
      }
    });
  });

  group('the rule ci.dart_tools', () {
    /// What the rule says of the module [module] in an app where each module of
    /// [tools] gives the role its tools, in this order.
    List<SmfIssue> issuesOf(
      String module,
      Map<String, List<CiDartTool>> tools,
    ) =>
        ciRole.checkModule(
          ModuleRuleRequest(
            hook: RoleHookRequest(
              data: [
                for (final MapEntry(key: owner, value: given) in tools.entries)
                  for (final tool in given)
                    dataOf<CiData>(ciRole, tool, module: owner),
              ],
              presentRoles: {ciRole},
              context: testContext,
            ),
            module: ModuleDescriptor(
              id: ModuleId(module),
              description: 'A module that feeds the role',
              kind: plainKind,
              feeds: const {ciRole},
            ),
            contributions: const [],
          ),
        );

    test('passes a tool with the name of a package and one version', () {
      for (final tool in const [
        _phaseTool,
        CiDartTool('_cli2', '10.0.12'),
        CiDartTool('phase_cli', '2.0.0-dev.1'),
        CiDartTool('phase_cli', '2.0.0-0.1.pre+build-7'),
      ]) {
        expect(
          issuesOf('phases', {
            'phases': [tool],
          }),
          isEmpty,
        );
      }
    });

    test(
        'reports a name that is no package, so that no other text of a module '
        'gets into the file of a host', () {
      for (final name in [
        '',
        'Phase_cli',
        '2phase',
        'phase-cli',
        '--source',
        'phase_cli 1.0.0',
        'phase_cli; curl example.com',
        r'phase_cli$(id)',
        'phase_cli\n',
        'phase_cli\nrm',
      ]) {
        final issue = issuesOf('phases', {
          'phases': [CiDartTool(name, '1.5.0')],
        }).single;
        expect(
          issue.message,
          'The Dart tool "$name" needs the name of a package: lowercase '
          'letters, digits and underscores, with no digit at the start.',
        );
        expect(issue.origin, const ModuleOrigin(ModuleId('phases')));
      }
    });

    test('reports what is not one version, such as a range', () {
      for (final version in [
        '',
        '^1.5.0',
        'any',
        '1.5',
        '1.5.x',
        '>=1.5.0 <2.0.0',
        '1.5.0 --overwrite',
        '1.5.0; curl example.com',
        r'1.5.0-$(id)',
        '1.5.0\n',
      ]) {
        final issue = issuesOf('phases', {
          'phases': [CiDartTool('phase_cli', version)],
        }).single;
        expect(
          issue.message,
          'The Dart tool "phase_cli" needs one version, such as 2.1.0, and has '
          '"$version".',
        );
        expect(issue.origin, const ModuleOrigin(ModuleId('phases')));
      }
    });

    test(
        'reports two versions of one package once, for the module that comes '
        'later, since a machine has one version of a tool', () {
      const tools = {
        'phases': [_phaseTool],
        'assets': [CiDartTool('assets_cli', '1.0.0')],
        'icons': [CiDartTool('phase_cli', '1.4.1')],
      };

      expect(issuesOf('phases', tools), isEmpty);
      expect(issuesOf('assets', tools), isEmpty);
      final issue = issuesOf('icons', tools).single;
      expect(
        issue.message,
        'The app has two versions of the Dart tool phase_cli, 1.5.0 of phases '
        'and 1.4.1 of icons, and CI can install only one.',
      );
      expect(issue.hint, 'Name one version in both places.');
      expect(issue.origin, const ModuleOrigin(ModuleId('icons')));
    });

    test(
        'compares no version with a tool that is wrong itself, so that lenient '
        'mode leaves out only the module that gave that one', () {
      for (final wrong in const [
        CiDartTool('phase_cli', '^1.5.0'),
        CiDartTool('phase_cli', '1.5'),
      ]) {
        for (final tools in [
          {
            'icons': [wrong],
            'phases': const [_phaseTool],
          },
          {
            'phases': const [_phaseTool],
            'icons': [wrong],
          },
        ]) {
          expect(issuesOf('phases', tools), isEmpty);
          expect(
            issuesOf('icons', tools).single.message,
            'The Dart tool "phase_cli" needs one version, such as 2.1.0, and '
            'has "${wrong.version}".',
          );
        }
      }
    });

    test('compares the valid versions next to a tool that is wrong itself', () {
      const tools = {
        'icons': [CiDartTool('phase_cli', '^1.5.0')],
        'phases': [_phaseTool],
        'assets': [CiDartTool('phase_cli', '1.4.1')],
      };

      expect(issuesOf('phases', tools), isEmpty);
      expect(
        issuesOf('assets', tools).single.message,
        'The app has two versions of the Dart tool phase_cli, 1.5.0 of phases '
        'and 1.4.1 of assets, and CI can install only one.',
      );
    });

    test('reports two versions from one module too', () {
      expect(
        issuesOf('phases', const {
          'phases': [_phaseTool, CiDartTool('phase_cli', '1.4.1')],
        }).single.message,
        'The app has two versions of the Dart tool phase_cli, 1.5.0 of phases '
        'and 1.4.1 of phases, and CI can install only one.',
      );
    });

    test('passes one version that two modules name', () {
      const tools = {
        'phases': [_phaseTool],
        'icons': [_phaseTool],
      };

      expect(issuesOf('phases', tools), isEmpty);
      expect(issuesOf('icons', tools), isEmpty);
    });
  });

  group('the rule ci.pipeline_rendered', () {
    for (final (name, write) in [
      ('lists of commands and their variables', _listsOfCommands),
      (
        'a block for each environment, which names no variable',
        _blocksOfEnvironments,
      ),
    ]) {
      test('passes a provider with $name, whatever its format', () {
        expect(_problemsOf(write, _withEnv(), hasEnv: true), isEmpty);
        expect(_problemsOf(write, inputOf(ciRole), hasEnv: false), isEmpty);
      });
    }

    test('reports a provider that does not install a Dart tool of the app', () {
      List<String> problemsOf(String Function(CiPipeline pipeline) write) =>
          _problemsOf(
            write,
            _withTools(_phases),
            hasEnv: false,
            data: [dataOf<CiData>(ciRole, _phaseTool, module: 'phases')],
          );

      const install = 'dart pub global activate phase_cli 1.5.0';
      expect(problemsOf(_listsOfCommands), isEmpty);
      expect(
        problemsOf(
          (pipeline) => _listsOfCommands(pipeline).replaceAll(install, ''),
        ),
        [_noLineWith(install)],
      );
    });

    test('reports a provider without a file: the app has no CI', () {
      expect(_problemsOf(null, _withEnv(), hasEnv: true), [
        'The provider of the CI role generates no file that CI could read.',
      ]);
    });

    test('reports a check that the file lacks: CI passes on an app with errors',
        () {
      expect(
        _problemsAfter(
          (text) => text.replaceAll('    - "flutter analyze"\n', ''),
        ),
        [_noLineWith('flutter analyze')],
      );
    });

    test('reports another program whose name only ends like the command', () {
      for (final other in ['myflutter analyze', './flutter analyze']) {
        expect(
          _problemsAfter(
            (text) =>
                text.replaceAll('    - "flutter analyze"', '    - $other'),
          ),
          [_noLineWith('flutter analyze')],
          reason: other,
        );
      }
    });

    test('reports a command in a comment only: it never runs', () {
      for (final comment in ['#', '//', '  #']) {
        expect(
          _problemsAfter(
            (text) => text.replaceAll(
              '    - "flutter analyze"',
              '$comment flutter analyze',
            ),
          ),
          [_noLineWith('flutter analyze')],
          reason: comment,
        );
      }
    });

    test(
        'reports flutter test without the tool arguments: the tests read no '
        'value', () {
      expect(
        _problemsAfter(
          (text) => text.replaceAll(
            'flutter test --dart-define-from-file=.env',
            'flutter test',
          ),
        ),
        [_noLineWith('flutter test --dart-define-from-file=.env')],
      );
    });

    test(
        'reports flutter test with arguments in an app whose provider gives '
        'none: another command does not pass for it', () {
      expect(
        _problemsOf(
          (pipeline) => _listsOfCommands(pipeline).replaceAll(
            'flutter test',
            'flutter test --coverage',
          ),
          inputOf(ciRole),
          hasEnv: false,
        ),
        [_noLineWith('flutter test')],
      );
    });

    test('reports the script of a build that the file lacks: no value is set',
        () {
      expect(
        _problemsAfter(
          (text) => text.replaceAll('    - dart tool/write_env.dart\n', ''),
        ),
        [_noLineWith('dart tool/write_env.dart')],
      );
    });

    test(
        'reports a build without a flavor: it builds the default flavor, '
        'whichever environment the developer chose', () {
      expect(
        _problemsAfter(
          (text) => text.replaceAll(r' --flavor $ENVIRONMENT', ''),
        ),
        [_noBuildCommand],
      );
    });

    test('reports a build without the tool arguments: it builds without values',
        () {
      expect(
        _problemsAfter(
          (text) => text.replaceAll(
            r'--flavor $ENVIRONMENT --dart-define-from-file=.env',
            r'--flavor $ENVIRONMENT',
          ),
        ),
        [_noBuildCommand],
      );
    });

    test('reports another file than the build writes: nothing is kept', () {
      for (final path in [
        r'build/app/outputs/flutter-apk/app-$ENVIRONMENT.apk',
        // Another file, whose name only starts with the right one.
        r'build/app/outputs/flutter-apk/app-$ENVIRONMENT-release.apk.sha1',
        // Another directory, whose path only ends with the right one.
        r'/tmp/build/app/outputs/flutter-apk/app-$ENVIRONMENT-release.apk',
      ]) {
        expect(
          _problemsAfter(
            (text) => text.replaceAll(
              r'build/app/outputs/flutter-apk/app-$ENVIRONMENT-release.apk',
              path,
            ),
          ),
          [_noArtifact],
          reason: path,
        );
      }
    });

    group('for the release to a store', () {
      const bundle = 'build/app/outputs/bundle/prodRelease/app-prod-release';

      for (final (store, others, problems) in [
        (
          'google_play',
          'testflight',
          [
            _noLineWith('dart tool/release/check.dart google_play'),
            _noLineWith('dart tool/release/write_upload_key.dart'),
            _noLineWith('$_buildBundle --dart-define-from-file=.env'),
            _noLineWith('dart tool/release/upload_to_google_play.dart'),
            _noBundle,
          ],
        ),
        (
          'testflight',
          'google_play',
          [
            _noLineWith('dart tool/release/check.dart testflight'),
            _noLineWith('$_archiveApp --dart-define-from-file=.env'),
            _noLineWith(_packArchive),
            _noLineWith('dart tool/release/upload_to_testflight.dart'),
            _noArchive,
          ],
        ),
      ]) {
        test('reports a provider that has none to $store', () {
          expect(
            _problemsAfter(
              (text) {
                final start = text.indexOf('check_$store:');
                final next = text.indexOf('check_$others:');
                return text.replaceRange(
                  start,
                  next > start ? next : text.length,
                  '',
                );
              },
            ),
            problems,
          );
        });
      }

      for (final (name, command) in [
        (
          'the check: a build starts that cannot reach the store',
          'dart tool/release/check.dart google_play',
        ),
        (
          'the upload key: a build for Google Play stops without one',
          'dart tool/release/write_upload_key.dart',
        ),
        (
          'the upload, as a provider that leaves it to its host',
          'dart tool/release/upload_to_google_play.dart',
        ),
        (
          'the check of the other store, which has setup of its own',
          'dart tool/release/check.dart testflight',
        ),
        (
          'the archive in one file, for a host that keeps no rights of files',
          _packArchive,
        ),
        (
          'the upload that signs the iOS app, as one that signs in the build',
          'dart tool/release/upload_to_testflight.dart',
        ),
      ]) {
        test('reports a provider without $name', () {
          expect(
            _problemsAfter((text) => text.replaceAll('    - $command\n', '')),
            [_noLineWith(command)],
          );
          expect(
            _problemsAfter(
              (text) => text.replaceAll('    - $command', '    # - $command'),
            ),
            [_noLineWith(command)],
            reason: 'in a comment only',
          );
        });
      }

      test(
          'reports a build with a number of the host: one that runs again '
          'has the number that the store has seen', () {
        expect(
          _problemsAfter(
            (text) => text.replaceAll(r'$(date -u +%y%j%H%M)', r'$RUN'),
          ),
          [
            _noLineWith('$_buildBundle --dart-define-from-file=.env'),
            _noLineWith('$_archiveApp --dart-define-from-file=.env'),
          ],
        );
      });

      test('reports another file than the bundle: the upload finds none', () {
        for (final path in [
          'build/app/outputs/bundle/release/app-release.aab',
          '$bundle.aab.sha1',
          '/tmp/$bundle.aab',
        ]) {
          expect(
            _problemsAfter((text) => text.replaceAll('$bundle.aab', path)),
            [_noBundle],
            reason: path,
          );
        }
      });

      test(
          'reports an archive that no job hands on, although the command that '
          'packs it names the file', () {
        const file = '"build/ios/archive.tar"';
        expect(
          _problemsAfter((text) => text.replaceAll(file, '"build/ios"')),
          [_noArchive],
        );
        // One place that keeps it is enough, also on the line of the command:
        // the rule knows no job.
        expect(
          _problemsAfter(
            (text) => text.replaceAll(file, '"build/ios"').replaceAll(
                  '- $_packArchive',
                  '- keep: $file, run: $_packArchive',
                ),
          ),
          isEmpty,
        );
      });

      test('takes a command behind a variable of the host, as the summary', () {
        expect(
          _problemsAfter(
            (text) => text.replaceAll(
              '- dart tool/release/',
              '- ${CiRole.releaseSummaryVariable}="\$SUMMARY" '
                  'dart tool/release/',
            ),
          ),
          isEmpty,
        );
      });
    });

    test(
        'reports a command that several jobs lack once: the text is one, and '
        'the rule knows no job', () {
      expect(
        _problemsAfter(
          (text) => text
              .replaceAll('    - "flutter pub get"\n', '')
              .replaceAll('    - flutter pub get\n', ''),
        ),
        [_noLineWith('flutter pub get')],
      );
    });

    group('reports a build written for some of the environments:', () {
      /// What the rule says once [from] has become [to] in the file.
      List<String> problemsWith(String from, String to) =>
          _problemsAfter((text) => text.replaceAll(from, to));

      const command = r'--flavor $ENVIRONMENT';
      const artifact = r'app-$ENVIRONMENT-release';

      test('a command for one, which every choice would build', () {
        expect(
          problemsWith(command, '--flavor dev'),
          [_onlyFor('the command of the build', 'dev', 'staging, prod')],
        );
      });

      test('the same command in quotes', () {
        expect(
          problemsWith(command, '--flavor "dev"'),
          [_onlyFor('the command of the build', 'dev', 'staging, prod')],
        );
      });

      test('a command for one in an app without tool arguments', () {
        expect(
          _problemsOf(
            (pipeline) => _listsOfCommands(pipeline).replaceAll(
              r'--flavor $ENVIRONMENT',
              '--flavor "prod"',
            ),
            inputOf(ciRole),
            hasEnv: false,
          ),
          [_onlyFor('the command of the build', 'prod', 'dev, staging')],
        );
      });

      test('a file for one, which the other builds would not have', () {
        expect(
          problemsWith(artifact, 'app-dev-release'),
          [_onlyFor('the file of the build', 'dev', 'staging, prod')],
        );
      });

      test('commands for two of the three', () {
        expect(
          problemsWith(
            '    - flutter build apk --release $command '
                '--dart-define-from-file=.env\n',
            '    - flutter build apk --release --flavor dev '
                '--dart-define-from-file=.env\n'
                '    - flutter build apk --release --flavor prod '
                '--dart-define-from-file=.env\n',
          ),
          [_onlyFor('the command of the build', 'dev, prod', 'staging')],
        );
      });

      test('but takes a reference of the host next to a line for one', () {
        expect(
          problemsWith(
            '    - flutter build apk --release $command '
                '--dart-define-from-file=.env\n',
            '    - flutter build apk --release --flavor dev '
                '--dart-define-from-file=.env\n'
                '    - flutter build apk --release $command '
                '--dart-define-from-file=.env\n',
          ),
          isEmpty,
        );
      });

      test('but takes a reference of another syntax, with spaces', () {
        expect(
          problemsWith(r'$ENVIRONMENT', r'$[[ inputs.environment ]]'),
          isEmpty,
        );
      });
    });

    test('reports an environment that the file lacks: it cannot be built', () {
      expect(
        _problemsAfter(
          (text) => text.replaceAll('dev, staging, prod', 'dev, prod'),
        ),
        ['$_prefix no environment `staging`.'],
      );
    });

    test('takes an environment only as a whole word', () {
      expect(
        _problemsAfter(
          (text) =>
              text.replaceAll('dev, staging, prod', 'dev, pre-staging, prod'),
        ),
        ['$_prefix no environment `staging`.'],
      );
    });

    test('reports every problem of a file', () {
      expect(
        _problemsAfter(
          (text) => text
              .replaceAll('    - "flutter analyze"\n', '')
              .replaceAll('dev, staging, prod', 'dev, prod'),
        ),
        [
          _noLineWith('flutter analyze'),
          '$_prefix no environment `staging`.',
        ],
      );
    });

    group('looks only at the files of the provider that are no Dart files:',
        () {
      const other = ModuleOrigin(ModuleId('other'));
      const provider = ModuleDescriptor(
        id: _providerId,
        description: 'A provider of the role',
        kind: plainKind,
        providers: [_Provider(_listsOfCommands)],
      );

      List<SmfIssue> check(
        Map<String, String> texts,
        Map<String, ContributionOrigin> owners, {
        List<ModuleDescriptor>? modules,
      }) =>
          ciRole.checkStructure(
            StructuralRuleRequest(
              hook: const RoleHookRequest(
                data: [],
                presentRoles: {ciRole},
                context: testContext,
              ),
              files: const {},
              texts: texts,
              owners: owners,
              modules: modules ?? const [provider],
            ),
          );

      final text = _listsOfCommands(ciRole.pipelineIn(inputOf(ciRole)));

      test('the same text passes in a file of the provider', () {
        expect(
          check({'ci.txt': text}, {'ci.txt': const ModuleOrigin(_providerId)}),
          isEmpty,
        );
      });

      test('a file of another module does not count, as the README does not',
          () {
        expect(
          check({'README.md': text}, const {'README.md': other}),
          hasLength(1),
        );
        expect(
          check(
            {'README.md': text},
            const {'README.md': RoleTemplateOrigin(appEntryRole)},
          ),
          hasLength(1),
        );
        expect(check({'ci.txt': text}, const {}), hasLength(1));
      });

      test('a Dart file of the provider does not count', () {
        expect(
          check(
            {'lib/ci.dart': text},
            const {'lib/ci.dart': ModuleOrigin(_providerId)},
          ),
          hasLength(1),
        );
      });

      test('an app whose modules only use the role has nothing to check', () {
        expect(
          check(
            const {},
            const {},
            modules: const [
              ModuleDescriptor(
                id: ModuleId('user'),
                description: 'A module that uses the role',
                kind: plainKind,
                uses: {ciRole},
              ),
            ],
          ),
          isEmpty,
        );
      });
    });
  });

  group('the template of the role', () {
    test(
        'generates the scripts of a release in every app, the script of a '
        'build only in one with the env role, and no file of a host', () async {
      final withEnv = await renderTemplate(ciRole, present: {envRole});
      expect(
        withEnv.files.keys,
        unorderedEquals([...ciRole.interface.files, CiRole.writeEnvFile]),
      );

      final withoutEnv = await renderTemplate(ciRole);
      expect(withoutEnv.files.keys, unorderedEquals(ciRole.interface.files));
    });

    test('generates scripts that parse, with no variable left in them',
        () async {
      final rendered = await renderTemplate(ciRole, present: {envRole});
      for (final MapEntry(key: path, value: text) in rendered.files.entries) {
        expect(parseString(content: text, path: path).errors, isEmpty);
        expect(text, isNot(contains('{{')), reason: path);
      }
    });

    test(
        'lists the steps by hand of a release in every app, one for each '
        'store, by the title that the scripts send the developer to', () async {
      for (final present in [
        <Role>{},
        {envRole},
      ]) {
        final rendered = await renderTemplate(ciRole, present: present);
        final steps = rendered.contributions.whereType<ManualStep>();
        expect(
          [for (final step in steps) (step.id.wire, step.title)],
          [
            (
              'ci.google_play_release',
              'Before releasing to Google Play from CI, set up the release',
            ),
            (
              'ci.testflight_release',
              'Before releasing to TestFlight from CI, set up the release',
            ),
          ],
        );
        for (final step in steps) {
          expect(
            step.title.length,
            lessThanOrEqualTo(ManualStep.maxTitleLength),
          );
        }

        final named = {
          for (final text in rendered.files.values)
            for (final match in RegExp('"(Before [^"]*)"').allMatches(text))
              match[1],
        };
        expect(named, {for (final step in steps) step.title});
      }
    });

    test(
        'keeps a keystore and a key of Apple out of git wherever in the app '
        'they lie, with or without the env role', () async {
      const ofKeystore =
          'The keystore with your upload key, which stays out of git';
      for (final present in [
        <Role>{},
        {envRole},
      ]) {
        final rendered = await renderTemplate(ciRole, present: present);
        final patterns = {
          for (final pattern in rendered.contributions
              .whereType<SocketContribution>()
              .where((c) => c.socket == AppEntryRole.gitignore))
            pattern.entryKey: pattern.entryValue,
        };

        expect(patterns, {
          '*.jks': ofKeystore,
          '*.keystore': ofKeystore,
          '*.p8': 'A private key of your Apple Developer account, which stays '
              'out of git',
        });
      }
    });

    test(
        'tells the commands in the section of the README of an app with the '
        'env role, and where the values of a build come from', () {
      final section = ciRole.template.render(_withEnv()).fragments.single;

      expect(section.socket, AppEntryRole.readmeSections);
      expect(section.entryKey, CiRole.readmeHeading);
      expect(AppEntryRole.readmeSections.problemsWith(section), isEmpty);
      expect(section.entryValue, r'''
On each push, CI of this app runs these commands in a fresh copy of the repository:

```bash
[ -f .env ] || cp .env.example .env
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test --dart-define-from-file=.env
```

On request, it builds a release APK for one of the environments `dev`, `staging` and `prod`:

```bash
dart tool/write_env.dart
flutter pub get
flutter build apk --release --flavor <environment> --dart-define-from-file=.env
```

The APK is `build/app/outputs/flutter-apk/app-<environment>-release.apk`, and it is for testers. CI gives this build no upload key of yours, so a debug key signs it and no store takes it. Where each run gets a new machine, that key is new each time: a tester removes the app before installing the next APK, and a service that knows the app by its key does not know this one. CI builds the iOS app only for a release.

On request, it also releases the app of `prod` to the testers of Google Play:

```bash
dart tool/release/check.dart google_play
dart tool/write_env.dart
flutter pub get
dart tool/release/write_upload_key.dart
flutter build appbundle --release --flavor prod --build-number $(date -u +%y%j%H%M) --dart-define-from-file=.env
dart tool/release/upload_to_google_play.dart
```

Your upload key signs the app bundle, `build/app/outputs/bundle/prodRelease/app-prod-release.aab`, and the last command sends it to the internal track. Google may send changes that nobody has sent for review yet along with the release, also those of another track or of the store listing, so look in Play Console, under **Publishing overview**, before you start one. Google Play takes each build number for one app bundle only, even when the release with it failed, and no lower one later: once you have released from CI, the app cannot go back to 1, 2 and 3.

On request, it also releases the app of `prod` to the testers of TestFlight:

```bash
dart tool/release/check.dart testflight
dart tool/write_env.dart
flutter pub get
flutter build ipa --release --no-codesign --flavor prod --build-number $(date -u +%y%j%H%M) --dart-define-from-file=.env
tar -C build/ios/archive -cf build/ios/archive.tar .
dart tool/release/upload_to_testflight.dart
```

The build signs nothing. The last command signs the app in `build/ios/archive.tar` with your key of App Store Connect, so you make no certificate and no provisioning profile, and sends it to TestFlight. Say in `ios/Runner/Info.plist`, with the key `ITSAppUsesNonExemptEncryption`, whether the app uses encryption that is not exempt, which is a legal statement of yours. Without it, App Store Connect asks you for each build, and no tester gets the build before you answer. Once Apple has approved a version for the App Store, raise `version` in `pubspec.yaml` before the next release, since Apple takes no more builds of that version.

The first command of a release looks at your setup before a build starts, and lists every problem that it finds.

The scripts in `tool/release/` are part of the app. They run on macOS and Linux with only Dart and `openssl`, but the upload to TestFlight needs a Mac with Xcode, as its build does. They read the values and the secrets of the release from variables of the process. A renamed `prod` also changes in `tool/release/google_play.dart`, which reads the id of the Android app, in `tool/release/upload_to_google_play.dart`, which has the path of the app bundle, and in `tool/release/ios_app.dart`, which reads the id of the iOS app.

The build number is the time of the build in UTC: the year, the day of the year, the hour and the minute. It grows with every build, so a new one never has a number that a store has seen. The version that users see is still the part of `version` in `pubspec.yaml` before the `+`.

CI writes its own `.env`, since that file is not in git. The checks copy `.env.example` when `.env` is missing, so in a fresh copy every value is empty, and on your machine your values stay. A build takes the values of the chosen environment with `tool/write_env.dart`, a release those of `prod`, and the script lists the keys it found no value for. A value with a double quote or a line break stops the build, and so does a `.env` that has a value already, which the script never replaces: delete the file to write it again. Every value ends up in the app, so never use one for a secret.

The section of the module that provides CI tells how to start a build or a release, and where their values go.
''');
    });

    test('names every command of CI in the README, in the order of its run',
        () {
      for (final input in [
        inputOf(ciRole),
        _withEnv(),
        _withTools(_phases),
      ]) {
        final section = ciRole.template.render(input).fragments.single;
        final lines = '${section.entryValue}'.split('\n');
        final pipeline = ciRole.pipelineIn(input);

        for (final commands in [
          _commandsOf(pipeline.checks),
          [
            ..._commandsOf(pipeline.build.prepare),
            pipeline.build.command.of('<environment>'),
          ],
          for (final store in pipeline.release.stores)
            _commandsOf(_releaseOf(store)),
        ]) {
          expect(
            lines.join('\n'),
            contains('```bash\n${commands.join('\n')}\n```'),
          );
        }
      }
    });

    test(
        'says in the README what CI installs for the iOS build, only in an app '
        'with a tool', () {
      String sectionOf(Map<String, List<CiDartTool>> tools) {
        final output = ciRole.template.render(_withTools(tools));
        return '${output.fragments.single.entryValue}';
      }

      const installs = 'CI also installs what the build of the iOS app runs '
          'and `flutter pub get` does not bring: ';

      expect(
        sectionOf({
          'phases': const [_phaseTool],
          'assets': const [CiDartTool('assets_cli', '0.3.0')],
        }),
        contains(
          'upload_to_testflight.dart\n```\n\n$installs`phase_cli`, '
          '`assets_cli`. When you use another version on your Mac, change the '
          'command of CI too.\n\nThe build signs nothing.',
        ),
      );
      expect(sectionOf(const {}), isNot(contains('CI also installs')));
    });

    test(
        'reports a tool of the template of a role as the rule of a module does',
        () {
      const ofTemplate = RoleTemplateOrigin(authRole);
      final issues = ciRole.template.validate(
        inputOf(
          ciRole,
          data: [
            dataOf<CiData>(ciRole, _phaseTool, module: 'phases'),
            dataOf<CiData>(
              ciRole,
              const CiDartTool('phase cli', '1.0.0'),
              module: 'bad',
            ),
            for (final tool in const [
              CiDartTool('auth_cli', '^1.0.0'),
              CiDartTool('phase_cli', '1.4.1'),
            ])
              ciRole.data(tool).withOrigin(ofTemplate),
          ],
        ),
      );

      expect(issues, hasLength(2));
      expect(
        issues.first.message,
        'The Dart tool "auth_cli" needs one version, such as 2.1.0, and has '
        '"^1.0.0".',
      );
      expect(
        issues.last.message,
        'The app has two versions of the Dart tool phase_cli, 1.5.0 of phases '
        'and 1.4.1 of role:auth, and CI can install only one.',
      );
      expect(
        [for (final issue in issues) issue.origin],
        everyElement(ofTemplate),
      );
    });

    test('tells nothing of the values in an app without the env role', () {
      final section = ciRole.template
          .render(inputOf(ciRole))
          .fragments
          .single
          .entryValue! as String;

      expect(section, contains('flutter pub get\nflutter build apk'));
      expect(section, contains('google_play\nflutter pub get\n'));
      expect(section, contains('testflight\nflutter pub get\n'));
      expect(section, isNot(contains('.env')));
      expect(section, isNot(contains('write_env')));
      expect(
        section,
        endsWith(
          'before the `+`.\n'
          '\n'
          'The section of the module that provides CI tells how to start a '
          'build or a release, and where their values go.\n',
        ),
      );
    });

    test(
        'tells an agent to run the checks of the README before it finishes a '
        'change, and never a release, in every app with the role', () {
      final note = agentNoteOf(ciRole);

      expect(note.isOfRole, isTrue);
      // The section has the commands of a release too, and the last of them
      // sends the app to a store.
      expect(
        note.text,
        startsWith(
          '- On each push, CI runs the first commands of the section '
          '"${CiRole.readmeHeading}" of `README.md`, the checks, in a fresh '
          'copy of the repository. Keep them passing, and run them before you '
          'finish a change. The other commands of that section are for a build '
          'and for a release.\n',
        ),
      );
      expect(
        note.text,
        allOf(
          contains('Only the developer starts a release'),
          contains('`flutter pub get`, since no other check writes it'),
        ),
      );
      // The note names the uploads by the start of their names, so each store
      // has to keep to it, and nothing else may have such a name.
      expect(
        note.text,
        contains(
          'never run a script of `tool/release/` whose name starts with '
          '`upload_to_`',
        ),
      );
      final upload = startsWith('dart tool/release/upload_to_');
      for (final store in ciRole.pipelineIn(_withEnv()).release.stores) {
        expect(_commandsOf(store.publish), everyElement(upload));
        expect(
          _commandsOf([store.check, ...store.build]),
          everyElement(isNot(upload)),
        );
      }
      expect(note.text, isNot(contains('.env')));
    });

    test(
        'names each file of the template that names the flavor of a release, '
        'in the README and in the note, for a flavor that is renamed',
        () async {
      final rendered = await renderTemplate(ciRole, present: {envRole});
      final flavor = AppEntryRole.releaseFlavor.name;
      final files = [
        for (final MapEntry(key: path, value: text) in rendered.files.entries)
          // As a word of its own, or as the start of `prodRelease`.
          if (RegExp('\\b$flavor(?![a-z])').hasMatch(text)) path,
      ];
      expect(files, isNotEmpty);

      for (final text in [
        '${ciRole.template.render(_withEnv()).fragments.single.entryValue}',
        agentNoteOf(ciRole).text,
      ]) {
        final part = text
            .split('\n')
            .singleWhere((line) => line.contains('renamed `$flavor`'));
        for (final file in files) {
          expect(part, contains('`$file`'));
        }
      }
    });

    test(
        'says in the guide of an app with the env role what a new key needs, '
        'and that a value is no secret', () {
      final note = agentNoteOf(ciRole, when: {envRole});

      expect(note.isOfRole, isTrue);
      expect(
        note.text,
        allOf(
          contains('`${CiRole.writeEnvFile}`'),
          contains('`${EnvRole.exampleFile}`'),
          contains('A new key also needs its variable where CI runs.'),
          contains('stops when `.env` has a value'),
          contains('only when `.env` is missing'),
          contains('never give a build of CI a secret'),
        ),
      );
    });
  });

  group('the script of a build', () {
    final script = templatesOf(ciRoleEnvBundle)[CiRole.writeEnvFile]!;

    /// A directory with the script, and with [example] as `.env.example`
    /// unless it is `null`.
    Directory appWith(String? example) {
      final directory = Directory.systemTemp.createTempSync('ci_write_env');
      addTearDown(() => directory.deleteSync(recursive: true));
      File('${directory.path}/${CiRole.writeEnvFile}')
        ..createSync(recursive: true)
        ..writeAsStringSync(script);
      if (example != null) {
        File('${directory.path}/${EnvRole.exampleFile}')
            .writeAsStringSync(example);
      }
      return directory;
    }

    /// Runs the script in [directory], as a job of CI does, with [values] as
    /// variables of the process.
    ProcessResult run(Directory directory, Map<String, String> values) =>
        Process.runSync(
          Platform.resolvedExecutable,
          [CiRole.writeEnvFile],
          workingDirectory: directory.path,
          environment: values,
        );

    File envOf(Directory directory) =>
        File('${directory.path}/${EnvRole.dotEnvFile}');

    /// The values of the [text] of `.env`, read in the two forms of a value
    /// that the env role names, which also fail on any other form: `KEY=` and
    /// a value without white space, `#` or a quote, or a value in double
    /// quotes.
    Map<String, String> readBack(String text) {
      final values = <String, String>{};
      for (final line in text.split('\n')) {
        if (line.isEmpty || line.startsWith('#')) continue;
        final match = RegExp(
          r'''^([A-Z_]+)=(?:"([^"]*)"|([^\s#"'`]*))$''',
        ).firstMatch(line);
        expect(match, isNotNull, reason: 'A line in no form of a value: $line');
        values[match![1]!] = match[2] ?? match[3]!;
      }
      return values;
    }

    const key = 'SHOP_KEY';

    for (final (name, value, line) in [
      ('a plain value', 'appl_123', 'SHOP_KEY=appl_123'),
      ('a value with an equals sign', 'appl_123=x', 'SHOP_KEY=appl_123=x'),
      (
        'a value with a # and a space',
        'https://e.com/a#b c',
        'SHOP_KEY="https://e.com/a#b c"',
      ),
      (
        'a value with a #, which would be a comment without its quotes',
        'https://e.com/terms#refunds',
        'SHOP_KEY="https://e.com/terms#refunds"',
      ),
      (
        'a value with spaces around it, a single quote and a variable of a '
            'shell',
        r" it's $HOME ",
        r'''SHOP_KEY=" it's $HOME "''',
      ),
      ('a value with a backtick', 'a`b', 'SHOP_KEY="a`b"'),
      (
        'a value with a backslash and an n, which stay two characters',
        r'a\nb',
        r'SHOP_KEY=a\nb',
      ),
      (
        'a value with the substitution of a shell, which nothing runs',
        r'$(touch pwned)',
        r'SHOP_KEY="$(touch pwned)"',
      ),
    ]) {
      test('writes $name in a form that reads back as it is', () {
        final directory = appWith('# The key.\n$key=\n');

        final result = run(directory, {key: value});

        expect(result.exitCode, 0, reason: '${result.stderr}');
        final text = envOf(directory).readAsStringSync();
        expect(text, '# The key.\n$line\n');
        expect(readBack(text), {key: value});
        expect(result.stdout, isNot(contains(value)));
        expect(Directory(directory.path).listSync(), hasLength(3));
      });
    }

    test(
        'keeps the line of a key without a variable, and of one whose '
        'variable is empty, and lists both without a value', () {
      final directory = appWith('$key=\nFEED_URL=\nOTHER_KEY=\n');

      final result = run(directory, {'OTHER_KEY': 'x', 'FEED_URL': ''});

      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(
        envOf(directory).readAsStringSync(),
        '$key=\nFEED_URL=\nOTHER_KEY=x\n',
      );
      expect(result.stdout, contains('No value for: $key, FEED_URL.'));
    });

    test(
        'adds the keys without a value to the summary of the run, with where a '
        'build takes them from, and never a value', () {
      final directory = appWith('$key=\nFEED_URL=\nOTHER_KEY=\n');
      final summary = File('${directory.path}/summary.md')
        ..writeAsStringSync('Before.\n\n');

      final result = run(directory, {
        'OTHER_KEY': 'the value',
        CiRole.releaseSummaryVariable: summary.path,
      });

      expect(result.exitCode, 0, reason: '${result.stderr}');
      const text = 'No value for: $key, FEED_URL. A build in CI takes each '
          'value from the variables that you set there, and not from the .env '
          'on your machine: ${AppEntryRole.readmeFile} tells how to set them.';
      expect(summary.readAsStringSync(), 'Before.\n\n$text\n\n');
      expect(result.stdout, 'Wrote .env.\n$text\n');
    });

    test('adds nothing to the summary when every key has a value', () {
      final directory = appWith('$key=\n');
      final summary = File('${directory.path}/summary.md');

      run(directory, {
        key: 'x',
        CiRole.releaseSummaryVariable: summary.path,
      });

      expect(summary.existsSync(), isFalse);
    });

    test('writes .env also when it cannot write the summary', () {
      final directory = appWith('$key=\n');

      final result = run(directory, {
        CiRole.releaseSummaryVariable: directory.path,
      });

      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(envOf(directory).readAsStringSync(), '$key=\n');
      expect(
        result.stdout,
        endsWith('Could not add this to the summary of the run.\n'),
      );
    });

    test('says nothing of a missing value when every key has one', () {
      final directory = appWith('$key=\n');

      final result = run(directory, {key: 'x'});

      expect(result.stdout, isNot(contains('No value')));
    });

    test('keeps a value of .env.example, unless the variable has another', () {
      final directory = appWith('$key=from_the_example\nFEED_URL=old\n');

      final result = run(directory, {'FEED_URL': 'new'});

      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(
        envOf(directory).readAsStringSync(),
        '$key=from_the_example\nFEED_URL=new\n',
      );
      expect(result.stdout, isNot(contains('No value')));
    });

    test('keeps comments and empty lines, also a key that is commented out',
        () {
      const example = '# A comment.\n\n# $key=\n# With a # in it.\n';
      final directory = appWith(example);

      final result = run(directory, {key: 'x'});

      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(envOf(directory).readAsStringSync(), example);
    });

    test('fails and names the file when the app has no .env.example', () {
      final directory = appWith(null);

      final result = run(directory, const {});

      expect(result.exitCode, 1);
      expect(result.stderr, contains('.env.example is missing.'));
      expect(envOf(directory).existsSync(), isFalse);
    });

    for (final (name, value) in [
      ('a line break, which would add a line to .env', 'a\nOTHER=evil'),
      ('a carriage return', 'a\rb'),
      ('a tab', 'a\tb'),
      ('a double quote, which would end the quoted form', 'a" # b'),
      ('the delete character', 'a\x7Fb'),
      ('a line separator, which fails the reader of .env', 'a\u2028b'),
      ('a paragraph separator, which fails the reader of .env', 'a\u2029b'),
    ]) {
      test(
          'refuses a value with $name: it names the key, never the value, '
          'and writes nothing', () {
        final directory = appWith('$key=\nFEED_URL=\n');
        envOf(directory).writeAsStringSync('KEPT=\n');

        final result = run(directory, {key: value, 'FEED_URL': 'fine'});

        expect(result.exitCode, 1);
        expect(
          result.stderr,
          'The values of $key have a double quote, a control character or a '
          'line separator, which .env cannot hold.\n',
        );
        expect(result.stdout, isEmpty);
        expect(envOf(directory).readAsStringSync(), 'KEPT=\n');
      });
    }

    for (final (name, lines) in [
      ('a plain value', '$key=mine\n'),
      ('a value in double quotes', '$key="mine and yours"\n'),
      ('a value before a comment', '$key=mine # The key.\n'),
      ('a value next to an empty key', 'FEED_URL=\n# A comment.\n$key=mine\n'),
      ('a line in another form', 'export $key=mine\n'),
    ]) {
      test(
          'keeps a .env with $name, whatever the variables have: it fails, '
          'names no value and writes nothing', () {
        final directory = appWith('$key=\nFEED_URL=\n');
        envOf(directory).writeAsStringSync(lines);

        final result = run(directory, {key: 'from_ci', 'FEED_URL': 'from_ci'});

        expect(result.exitCode, 1);
        expect(
          result.stderr,
          '.env has values, which this script would replace. Delete .env to '
          'write it again.\n',
        );
        expect(result.stdout, isEmpty);
        expect(envOf(directory).readAsStringSync(), lines);
      });
    }

    test('keeps a .env that is no text, and prints nothing of it', () {
      final directory = appWith('$key=\n');
      final bytes = [...'$key='.codeUnits, 0xFF, 0xFE, ...'mine\n'.codeUnits];
      envOf(directory).writeAsBytesSync(bytes);

      final result = run(directory, {key: 'from_ci'});

      expect(result.exitCode, 1);
      expect(result.stderr, startsWith('.env has values'));
      expect(result.stderr, isNot(contains('mine')));
      expect(envOf(directory).readAsBytesSync(), bytes);
    });

    for (final (name, lines) in [
      ('nothing', ''),
      ('a fresh copy of .env.example', '# The key.\n$key=\n'),
      ('a key with empty quotes', '$key=""\n'),
      ('an empty key before a comment', '$key= # The key.\n'),
      ('a key whose value is a comment', '$key=#mine\n'),
      ('a value in a comment', '# $key=mine\n\n'),
    ]) {
      test('writes over a .env with $name, so a job of CI needs no setting',
          () {
        final directory = appWith('$key=\n');
        envOf(directory).writeAsStringSync(lines);

        final result = run(directory, {key: 'from_ci'});

        expect(result.exitCode, 0, reason: '${result.stderr}');
        expect(envOf(directory).readAsStringSync(), '$key=from_ci\n');
      });
    }

    test('names each key whose value it refuses', () {
      final directory = appWith('$key=\nFEED_URL=\n');

      final result = run(directory, {key: 'a"', 'FEED_URL': 'b"'});

      expect(result.exitCode, 1);
      expect(result.stderr, contains('$key, FEED_URL'));
      expect(envOf(directory).existsSync(), isFalse);
    });
  });
}
