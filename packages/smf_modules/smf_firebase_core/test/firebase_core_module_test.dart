@TestOn('vm')
library;

import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_firebase_core/smf_firebase_core.dart';
import 'package:smf_firebase_core/src/agents.dart';
import 'package:smf_firebase_core/src/configure.dart';
import 'package:smf_firebase_core/src/preflight/flutterfire_cli.dart';
import 'package:smf_firebase_core/src/readme.dart';
import 'package:smf_firebase_core/src/store_checks.dart';
import 'package:smf_flutter_core/smf_flutter_core.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'support/flutterfire.dart';

/// The modules of the tests: flutter_core, which creates the app, and this
/// module.
const List<SmfModule> _modules = [FlutterCoreModule(), FirebaseCoreModule()];

/// A provider of the CI role for the tests, in a format of no host: each
/// command, each environment and each file on a line of its own.
final class _CiModule extends SmfModule {
  const _CiModule();

  static const id = ModuleId('ci_of_test');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'CI in a format of no host (test)',
        kind: ModuleKinds.infrastructure,
        providers: [_CiProvider()],
      );
}

final class _CiProvider extends RoleProvider<CiData> {
  const _CiProvider();

  @override
  Role<CiData> get role => ciRole;

  @override
  RoleOutput render(RoleHookInput<CiData> input) {
    final CiPipeline(:checks, :build, :release) = ciRole.pipelineIn(input);
    return RoleOutput(
      files: {
        'ci.txt': [
          for (final command in [...checks, ...build.prepare]) command.command,
          for (final environment in build.environments) ...[
            environment,
            build.command.of(environment),
            build.artifact.of(environment),
          ],
          for (final CiStoreRelease(:check, :build, :publish, :artifact)
              in release.stores) ...[
            for (final command in [check, ...build, ...publish])
              command.command,
            artifact,
          ],
        ].join('\n'),
      },
    );
  }
}

/// The path of the options of the Firebase apps of [flavor].
String _optionsOf(AppFlavor flavor) =>
    'lib/firebase_options_${flavor.name}.dart';

/// The files that the module adds to an app.
final Set<String> _files = {
  FirebaseCoreModule.optionsSelectorFile,
  FirebaseCoreModule.configureScript,
  for (final flavor in AppEntryRole.flavors) _optionsOf(flavor),
};

/// What the contract harness finds for the app of [modules], which has no
/// errors and is rendered.
Future<ContractResult> _resultOf(List<ModuleId> modules) async {
  final result = await ContractHarness(ModuleRegistry(_modules)).check(
    ContractCase(modules.join(', '), requested: modules),
  );
  if (result.errors.isNotEmpty || result.app == null) {
    throw StateError(
      'The app of $modules has errors: ${result.errors.join('\n')}',
    );
  }
  return result;
}

/// Whether the pipeline put code of this module into [file], whose imports
/// it added to the file.
bool _holdsCodeOfModule(RenderedFile file) => file.addedImports.any(
      (added) => added.contributor == const ModuleOrigin(FirebaseCoreModule.id),
    );

/// The pubspec [text] as plain maps and lists.
Map<String, Object?> _yamlOf(String text) {
  Object? plain(Object? node) => switch (node) {
        final YamlMap map => {
            for (final MapEntry(:key, :value) in map.entries)
              '$key': plain(value),
          },
        final YamlList list => [for (final item in list) plain(item)],
        _ => node,
      };
  return plain(loadYaml(text))! as Map<String, Object?>;
}

/// The places of a flavor among the files of [owner] in [app]: each file
/// whose path names a flavor of the role, with `<flavor>` in place of the
/// name, and each file whose text names every flavor as a word, which a new
/// or renamed flavor changes too.
Set<String> _flavorPlacesOf(RenderedApp app, ContributionOrigin owner) {
  RegExp word(String name) => RegExp('(?<![A-Za-z0-9])$name(?![A-Za-z0-9])');
  final names = [for (final flavor in AppEntryRole.flavors) flavor.name];
  final places = <String>{};
  for (final file in app.files.values.where((file) => file.owner == owner)) {
    final inPath = names.where((name) => word(name).hasMatch(file.path));
    if (inPath.isNotEmpty) {
      places.add(file.path.replaceFirst(word(inPath.first), '<flavor>'));
    } else if (file.isText &&
        names.every((name) => word(name).hasMatch(file.text))) {
      places.add(file.path);
    }
  }
  return places;
}

/// The paragraph or the item of a list of [markdown] that tells what a new
/// or renamed flavor changes.
String _newFlavorPartOf(String markdown) {
  final parts = [
    for (final part in markdown.split(RegExp(r'\n\n|\n(?=- )')))
      if (part.contains('new or renamed flavor')) part,
  ];
  expect(parts, hasLength(1), reason: 'What a new or renamed flavor changes');
  return parts.single;
}

void main() {
  const module = FirebaseCoreModule();

  group('FirebaseCoreModule', () {
    test('is infrastructure without dependencies, which only feeds the CI role',
        () {
      final descriptor = module.descriptor;

      expect(descriptor.id, const ModuleId('firebase_core'));
      expect(descriptor.kind, ModuleKinds.infrastructure);
      expect(descriptor.providers, isEmpty);
      expect(descriptor.dependsOn, isEmpty);
      expect(descriptor.requires, isEmpty);
      expect(descriptor.uses, isEmpty);
      expect(descriptor.feeds, {ciRole});
      expect(descriptor.variants, isNull);
    });

    test('forms a valid registry with the app entry', () {
      expect(ModuleRegistry.problemsOf(_modules), isEmpty);
    });

    test(
        'has the FlutterFire CLI of its check installed before the iOS build '
        'of CI, whose phases call it, whichever module provides CI', () async {
      Future<ContractResult> appOf(List<ModuleId> modules) =>
          ContractHarness(ModuleRegistry([..._modules, const _CiModule()]))
              .check(ContractCase(modules.join(', '), requested: modules));
      List<String> buildIn(ContractResult result) => [
            for (final command in ciRole
                .pipelineIn(ciRole.hookInput(result.hook!))
                .release
                .stores
                .singleWhere((store) => store.needsXcode)
                .build)
              command.command,
          ];

      final app = await appOf([FirebaseCoreModule.id, _CiModule.id]);
      final withoutModule = await appOf([_CiModule.id]);

      expect(app.errors.map((issue) => '$issue'), isEmpty);
      final build = buildIn(app);
      const install =
          'dart pub global activate flutterfire_cli $flutterfireVersion';
      expect(build, contains(install));
      expect(
        build.indexOf(install),
        build.indexWhere((text) => text.startsWith('flutter build ipa ')) - 1,
      );
      expect([...build]..remove(install), buildIn(withoutModule));
      expect(app.app!.files['ci.txt']!.text, contains('\n$install\n'));
    });

    test(
        'contributes its brick, firebase_core, the initialization of '
        'Firebase at start-up and iOS 15', () {
      final contributions = module.contribute(ContractHarness.defaultContext);

      expect(
        contributions.whereType<BrickContribution>().single.bundle.name,
        'firebase_core',
      );
      final dependency = contributions.whereType<PubspecDependency>().single;
      expect(dependency.package, 'firebase_core');
      expect(dependency.constraint, '^4.15.0');
      expect(dependency.dev, isFalse);

      final sockets = contributions.whereType<SocketContribution>().toList();
      final start = sockets
          .where((c) => c.socket == AppEntryRole.bootstrapPlatform)
          .single;
      expect(
        start.fragment!.code,
        'await Firebase.initializeApp(options: firebaseOptionsOfFlavor);',
      );
      expect(start.fragment!.imports, const [
        ImportRef('package:firebase_core/firebase_core.dart'),
        ImportRef.app('firebase_options_of_flavor.dart'),
      ]);
      expect(start.when, isEmpty);
      final ios = sockets
          .where((c) => c.socket == AppEntryRole.iosDeploymentTarget)
          .single;
      expect(ios.entryValue, '15.0');
      expect(FirebaseCoreModule.minimumIosVersion, '15.0');
    });

    test(
        'configures Firebase for the default flavor after generation, with '
        'the script of the app, in a step that the modules which depend on it '
        'may continue', () {
      final step = module
          .contribute(ContractHarness.defaultContext)
          .whereType<PostGenStep>()
          .single;

      expect(step.id, FirebaseCoreModule.configureStep);
      expect(FirebaseCoreModule.configureStep.module, FirebaseCoreModule.id);
      expect(step.tool.executable, 'dart');
      expect(step.tool.prefixArgs, isEmpty);
      expect(step.arguments, [
        'tool/configure_firebase.dart',
        AppEntryRole.defaultFlavor.name,
      ]);
      expect(step.description, 'Configuring Firebase with flutterfire');
      // It asks for the Firebase project, reaches the account of the user,
      // and the app compiles without it.
      expect(step.interactive, isTrue);
      expect(step.external, isTrue);
      expect(step.skippable, isTrue);
      expect(step.when, isEmpty);
      // flutterfire fails without them, so a run that lacks one leaves the
      // step for later without asking. It changes the Xcode project only on
      // macOS, so it runs elsewhere without it.
      expect(step.needs, [
        'firebase_cli',
        'firebase_login',
        'flutterfire_cli',
        'xcode_project_tools',
      ]);
    });

    test(
        'is its only step: no step of the module continues it, which the '
        'modules that depend on it may do', () {
      final steps = module
          .contribute(ContractHarness.defaultContext)
          .whereType<PostGenStep>();

      expect(steps.map((step) => step.id), [FirebaseCoreModule.configureStep]);
      expect(steps.single.followUpOf, isNull);
    });
  });

  group('the script gets the ids of each flavor', () {
    /// The value of the constant map that the module gives the script for the
    /// app with [identity], as data.
    Map<String, Object?> flavorsOf(AppIdentity identity) {
      final code = flavorIdsCode(identity);
      // It has to be code that the script can hold in a constant.
      final index = DartFileIndexer.index(
        'tool/x.dart',
        'const Object flavors = $code;\n',
      );
      expect(index.declarations.single.name, 'flavors');
      return {
        for (final match
            in RegExp(r"'(\w+)': \(android: ([^,]+), ios: ([^,]+), "
                    r'configurations: \[([^\]]*)\]\)')
                .allMatches(code))
          match[1]!: [match[2], match[3], match[4]],
      };
    }

    test('for each flavor of the role, and its build configurations', () {
      final identity = ContractHarness.defaultContext.appIdentity;

      expect(flavorsOf(identity), {
        for (final flavor in AppEntryRole.flavors)
          flavor.name: [
            "'${flavor.applicationIdIn(identity)}'",
            "'${flavor.bundleIdIn(identity)}'",
            flavor.xcodeConfigurations.map((name) => "'$name'").join(', '),
          ],
      });
    });

    test('with null for a platform that the app does not have', () {
      AppIdentity onlyOn(String platform) => AppIdentity(
            platforms: [platform],
            androidApplicationId: 'com.example.my_app',
            iosBundleId: 'com.example.my-app',
            androidNamespace: 'com.example.my_app',
          );

      final android = flavorsOf(onlyOn('android'))['dev']! as List<Object?>;
      expect(android.take(2), ["'com.example.my_app.dev'", 'null']);
      final ios = flavorsOf(onlyOn('ios'))['dev']! as List<Object?>;
      expect(ios.take(2), ['null', "'com.example.my-app.dev'"]);
    });
  });

  group('the contract harness', () {
    late List<ContractResult> results;

    setUpAll(() async {
      results = await ContractHarness(ModuleRegistry(_modules)).checkAll();
    });

    test('builds the app with Firebase and the one without', () {
      expect(results.map((result) => result.contractCase.name), [
        'flutter_core',
        'firebase_core',
      ]);
    });

    test('finds no errors in any app, rendered code included', () {
      for (final result in results) {
        expect(
          result.errors.map((issue) => '$issue'),
          isEmpty,
          reason: '${result.contractCase}',
        );
        expect(result.app, isNotNull, reason: '${result.contractCase}');
      }
    });
  });

  group('an app with Firebase', () {
    late ContractResult result;
    late RenderedApp withFirebase;
    late RenderedApp without;

    setUpAll(() async {
      result = await _resultOf(const [FirebaseCoreModule.id]);
      withFirebase = result.app!;
      without = (await _resultOf(const [FlutterCoreModule.id])).app!;
    });

    test(
        'is the app without Firebase but for its options, script, start-up, '
        'checks of a build for a store, README, guide for coding agents and '
        'firebase_core', () {
      final checks = {
        AppEntryRole.gradleAppFile: androidStoreCheck,
        AppEntryRole.iosStoreChecksFile: iosStoreCheck,
      };
      expect(
        withFirebase.files.keys.toSet(),
        {...without.files.keys, ..._files},
      );
      for (final path in _files) {
        expect(
          withFirebase.files[path]!.owner,
          const ModuleOrigin(FirebaseCoreModule.id),
          reason: path,
        );
      }
      for (final MapEntry(key: path, value: file) in without.files.entries) {
        // The file that starts Firebase, which the tests below check.
        if (path == 'pubspec.yaml' ||
            path == AppEntryRole.readmeFile ||
            path == AppEntryRole.agentsFile ||
            _holdsCodeOfModule(withFirebase.files[path]!)) {
          continue;
        }
        if (checks.remove(path) case final check?) {
          final text = withFirebase.files[path]!.text;
          expect('$check\n'.allMatches(text), hasLength(1), reason: path);
          expect(text.replaceFirst('$check\n', ''), file.text, reason: path);
          continue;
        }
        expect(withFirebase.files[path]!.bytes, file.bytes, reason: path);
        expect(withFirebase.files[path]!.owner, file.owner, reason: path);
      }
      expect(checks, isEmpty);

      final pubspec = _yamlOf(withFirebase.files['pubspec.yaml']!.text);
      final dependencies = {
        ...pubspec['dependencies']! as Map<String, Object?>,
      };
      expect(dependencies.remove('firebase_core'), '^4.15.0');
      expect(
        {...pubspec, 'dependencies': dependencies},
        _yamlOf(without.files['pubspec.yaml']!.text),
      );
    });

    test('tells in the README how to configure Firebase', () {
      final readme = withFirebase.files[AppEntryRole.readmeFile]!;

      expect(readme.owner, const ModuleOrigin(FlutterCoreModule.id));
      expect(
        readme.text,
        '${without.files[AppEntryRole.readmeFile]!.text}'
        '\n'
        '## Firebase\n'
        '\n'
        '$readmeSection',
      );
      expect(
        readme.text,
        allOf(
          contains(
            '```bash\n'
            'dart pub global activate flutterfire_cli 1.5.0\n'
            'firebase login\n'
            'dart tool/configure_firebase.dart staging --project=<id>\n'
            '```\n',
          ),
          contains('`smf create` offers to configure `dev`'),
          contains('flutterfire_cli 1.5.0 or a later 1.x'),
          contains('`lib/firebase_options_of_flavor.dart`'),
          // The screen of the app entry role, which shows the error with
          // the command in a debug build.
          contains(
            'A debug build shows that error on the screen of a failed start.',
          ),
        ),
      );
      expect(
        readme.text,
        allOf(
          contains('runs `flutterfire` from `~/.pub-cache/bin`'),
          contains('rather than `flutterfire configure`'),
          contains('one configuration that every flavor then shares'),
          isNot(contains('no flavor reads')),
          // A run from Xcode, whose flavor the file of Flutter tells.
          contains('`ios/Flutter/Generated.xcconfig`'),
          contains('`flutter build ios --config-only --flavor <flavor>`'),
          contains('Ignore it unless you ran `flutterfire configure` yourself'),
        ),
      );
      // The same text with CI and without it: the module does not see the role.
      expect(
        readme.text,
        contains('that CI activates 1.5.0 itself before it builds the app'),
      );
      // flutterfire says that it left the file among the resources of the
      // app, whether it is there or not.
      expect(
        withFirebase.files[AppEntryRole.xcodeProjectFile]!.text,
        isNot(contains('GoogleService-Info.plist')),
      );
      expect(
        AppEntryRole.flavors.map((flavor) => flavor.name),
        contains('staging'),
      );
      // Nothing of the build phases that flutterfire adds for other
      // packages, which the modules of those packages tell of.
      expect(
        readme.text.substring(
          without.files[AppEntryRole.readmeFile]!.text.length,
        ),
        isNot(anyOf(contains('ruby -e'), contains('flutter build ipa'))),
      );
    });

    test(
        'names in the README what each check of the step needs, since the '
        'script also runs on machines that smf create did not check', () {
      final step = module
          .contribute(ContractHarness.defaultContext)
          .whereType<PostGenStep>()
          .single;
      final readme = withFirebase.files[AppEntryRole.readmeFile]!.text;
      // What the README says of each check, by its id.
      const named = {
        'firebase_cli': '[Firebase CLI](https://firebase.google.com/docs/cli)',
        'firebase_login': '\nfirebase login\n',
        'flutterfire_cli': 'dart pub global activate flutterfire_cli 1.5.0',
        'xcode_project_tools': 'On macOS it also needs Ruby and its gem '
            'xcodeproj 1.23.0 or newer, with which it changes the Xcode '
            'project, and the script checks them before it runs flutterfire: '
            'install the gem with `gem install xcodeproj`, with a Ruby '
            'version manager or, for the Ruby of macOS, with sudo.',
      };

      expect(step.needs, unorderedEquals(named.keys));
      for (final MapEntry(key: check, value: text) in named.entries) {
        expect(
          readme,
          contains(text),
          reason: 'The README names what $check looks for: the script of '
              'another machine fails without it.',
        );
      }
    });

    test(
        'has a section of its own in the guide for coding agents, which '
        'names the options and the section of the README as the app has '
        'them', () {
      const firebase = ModuleOrigin(FirebaseCoreModule.id);
      final notes = withFirebase.entriesOf(AppEntryRole.agentSections);

      // The guide of the app without Firebase, and the section of Firebase.
      expect(
        notes.where((note) => note.$1 != firebase),
        without.entriesOf(AppEntryRole.agentSections),
      );
      expect(
        notes.where((note) => note.$1 == firebase),
        [(firebase, 'Firebase', AgentNote(agentNote))],
      );
      expect(
        module
            .contribute(ContractHarness.defaultContext)
            .whereType<SocketContribution>()
            .singleWhere((c) => c.socket == AppEntryRole.agentSections)
            .when,
        isEmpty,
      );
      expect(
        withFirebase.files[AppEntryRole.agentsFile]!.text,
        endsWith('\n## Firebase\n\n$agentNote'),
      );
      // The selector of the options in its file, the placeholders of each
      // flavor, and the section of the README with the command.
      const selector = FirebaseCoreModule.optionsSelectorFile;
      expect(
        DartFileIndexer.index(selector, withFirebase.files[selector]!.text)
            .declaration('firebaseOptionsOfFlavor')
            ?.kind,
        isNotNull,
      );
      expect(
        agentNote,
        contains('with `firebaseOptionsOfFlavor` of `$selector`'),
      );
      for (final flavor in AppEntryRole.flavors) {
        final options = withFirebase.files[_optionsOf(flavor)]!.text;
        expect(options, contains('throw UnsupportedError('));
        expect(agentNote, contains('`${_optionsOf(flavor)}`'));
      }
      expect(
        agentNote,
        contains('`${FirebaseCoreModule.configureScript}` needs a Firebase'),
      );
      expect(
        agentNote,
        allOf(
          contains('one configuration that every flavor then shares'),
          isNot(contains('no flavor reads')),
        ),
      );
      expect(
        agentNote,
        contains('stops at start-up with an `UnsupportedError`'),
      );
      expect(
        withFirebase.files[AppEntryRole.readmeFile]!.text,
        contains('\n## $readmeHeading\n'),
      );
      expect(
        agentNote,
        contains(
          'the section $readmeHeading of `${AppEntryRole.readmeFile}`.',
        ),
      );
    });

    test(
        'tells in the README and in the guide which of its files a new or '
        'renamed flavor changes', () {
      const owner = ModuleOrigin(FirebaseCoreModule.id);
      final places = _flavorPlacesOf(withFirebase, owner);

      expect(places, {
        FirebaseCoreModule.optionsSelectorFile,
        'lib/firebase_options_<flavor>.dart',
        FirebaseCoreModule.configureScript,
      });
      for (final text in [readmeSection, agentNote]) {
        final part = _newFlavorPartOf(text);
        for (final place in places) {
          expect(part, contains('`$place`'), reason: place);
        }
        expect(part, contains('`_flavors`'));
      }
    });

    test(
        'tells in the README to commit all that a run of the script changes, '
        'not only the files of the flavor: without the Gradle files, a build '
        'from a clone has no Google services plugin', () {
      expect(
        readmeSection,
        allOf(
          contains('flutterfire also changes the Gradle files and, on macOS, '
              'the Xcode project, so commit every file that the run wrote or '
              'changed: once the app is in git, `git status` shows them.'),
          isNot(contains('Commit them.')),
        ),
      );
    });

    test(
        'tells in the README what stops a build for a store until the flavor '
        'for a release is configured, and in the README and the guide that a '
        'new name of that flavor changes the checks', () {
      final release = AppEntryRole.releaseFlavor.name;
      final checks = {
        AppEntryRole.gradleAppFile: androidStoreCheck,
        AppEntryRole.iosStoreChecksFile: iosStoreCheck,
      };

      // The file of the flavor that each check says is missing.
      final files = [
        for (final check in checks.values)
          RegExp(r'(\S+) is missing').firstMatch(check)![1]!,
      ];
      expect(files, everyElement(contains('/$release/')));
      for (final file in files) {
        expect(readmeSection, contains('while `$file` is missing'));
      }
      // The other file that the check for Android reads.
      final options = _optionsOf(AppEntryRole.releaseFlavor);
      expect(
        androidStoreCheck,
        contains('or $options has no options for Android.'),
      );
      expect(
        readmeSection,
        contains('or `$options` has no options for Android'),
      );
      expect(
        agentNote,
        contains('A build of `$release` for a store stops until the script '
            'has configured `$release`.'),
      );
      for (final text in [readmeSection, agentNote]) {
        final part = _newFlavorPartOf(text);
        for (final file in checks.keys) {
          expect(part, contains('`$file`'), reason: file);
        }
      }
    });

    test('initializes Firebase with the options of the flavor in bootstrap()',
        () {
      // The platform phase of start-up, which the provider of the app entry
      // runs in bootstrap(), whichever module it is.
      final start = result.app!.socketOrders[AppEntryRole.bootstrapPlatform]!
          .contributions.single;
      expect(start.origin, const ModuleOrigin(FirebaseCoreModule.id));
      final code = (start.contribution as SocketContribution).fragment!.code;
      expect(
        code,
        'await Firebase.initializeApp(options: firebaseOptionsOfFlavor);',
      );
      // One statement that awaits the call, as code.
      final call = DartFileIndexer.index(
        'lib/start.dart',
        'Future<void> start() async {\n$code\n}\n',
      ).invocations.single;
      expect(call.name, 'initializeApp');
      expect(call.target, 'Firebase');
      expect(call.awaited, isTrue);
      expect(call.namedArguments, ['options']);
      // The pipeline adds its imports to the file of the app entry with the
      // phase.
      final entry = result.resolution!.providersOf(appEntryRole).single.id;
      expect(
        [
          for (final file in withFirebase.files.values)
            for (final added in file.addedImports)
              if (added.contributor ==
                  const ModuleOrigin(FirebaseCoreModule.id))
                ('${file.owner}', added.import.uri),
        ],
        [
          ('$entry', 'package:firebase_core/firebase_core.dart'),
          ('$entry', 'package:contract_app/firebase_options_of_flavor.dart'),
        ],
      );
    });

    test(
        'has for each flavor the options that flutterfire writes for no '
        'platform, which name no Firebase project', () {
      for (final flavor in AppEntryRole.flavors) {
        final path = _optionsOf(flavor);
        final options = withFirebase.files[path]!.text;

        expect(options, flutterfirePlaceholderOf(flavor.name));
        final index = DartFileIndexer.index(path, options);
        expect(
          index.declarations.map((d) => d.name),
          ['DefaultFirebaseOptions'],
        );
        expect(options, isNot(contains('static const FirebaseOptions')));
        expect(
          'throw UnsupportedError('.allMatches(options),
          // The web, each of the five platforms of the switch, and the rest.
          hasLength(7),
        );
      }
    });

    test('has the selector, with a case for each flavor of the role', () {
      const path = FirebaseCoreModule.optionsSelectorFile;
      final selector = withFirebase.files[path]!.text;

      expect(
        DartFileIndexer.index(path, selector).declarations.map((d) => d.name),
        ['firebaseOptionsOfFlavor'],
      );
      for (final flavor in AppEntryRole.flavors) {
        final name = flavor.name;
        final prefix = '${name}_options';
        const options = 'DefaultFirebaseOptions.currentPlatform';
        expect(
          selector,
          allOf(
            contains("import 'firebase_options_$name.dart' as $prefix;"),
            contains("'$name' => $prefix.$options"),
          ),
        );
      }
    });
  });

  group('an app whose ids flutterfire refuses', () {
    /// The context of the app `org_app` with the Android application id
    /// [android] and the iOS bundle id [ios], each without the suffix of a
    /// flavor, on [platforms].
    ModuleContext contextOf(
      String android,
      String ios, {
      List<String> platforms = const ['android', 'ios'],
    }) =>
        ModuleContext(
          appName: 'org_app',
          orgName: android.substring(0, android.lastIndexOf('.')),
          appIdentity: AppIdentity(
            platforms: platforms,
            androidApplicationId: android,
            iosBundleId: ios,
            androidNamespace: android,
          ),
        );

    /// The errors of the app of [requested] with [context], before it is
    /// rendered.
    Future<List<SmfIssue>> errorsOf(
      ModuleContext context,
      ModuleId requested,
    ) async {
      final result = await ContractHarness(
        ModuleRegistry(_modules),
        context: context,
        render: false,
      ).check(ContractCase('$requested', requested: [requested]));
      return result.errors;
    }

    // The ids that smf create gives the orgs my-company, com.acme- and one
    // with a part of 64 characters, by the id of the flavor dev that
    // flutterfire refuses.
    final refused = {
      'my_company.org_app.dev': contextOf(
        'my_company.org_app',
        'my-company.org-app',
      ),
      'com.acme-.org-app.dev': contextOf(
        'com.acme_.org_app',
        'com.acme-.org-app',
      ),
      'com.${'a' * 64}.org-app.dev': contextOf(
        'com.${'a' * 64}.org_app',
        'com.${'a' * 64}.org-app',
      ),
    };

    test(
        'is refused before it is rendered, with the id of the flavor that '
        'flutterfire refuses and what to do, as a problem of the module', () {
      return Future.forEach(refused.entries, (entry) async {
        final MapEntry(key: id, value: context) = entry;

        final errors = await errorsOf(context, FirebaseCoreModule.id);

        expect(
          errors.map((error) => error.origin),
          [const ModuleOrigin(FirebaseCoreModule.id)],
          reason: '$id: $errors',
        );
        expect(
          errors.single.message,
          allOf(contains(id), contains('another org')),
        );
        // The app without the module takes the same ids.
        expect(await errorsOf(context, FlutterCoreModule.id), isEmpty);
      });
    });

    test('is refused only for a platform of the app', () async {
      final onlyAndroid = contextOf(
        'com.acme_.org_app',
        'com.acme-.org-app',
        platforms: const ['android'],
      );
      final onlyIos = contextOf(
        'my_company.org_app',
        'my-company.org-app',
        platforms: const ['ios'],
      );

      expect(await errorsOf(onlyAndroid, FirebaseCoreModule.id), isEmpty);
      expect(await errorsOf(onlyIos, FirebaseCoreModule.id), isEmpty);
    });

    test('gives an error for each platform whose ids flutterfire refuses',
        () async {
      // The Android id has an underscore in its first part, and a part of
      // the iOS id ends with a hyphen.
      final both = contextOf('my_.org_app', 'my-.org-app');

      expect(
        [
          for (final error in await errorsOf(both, FirebaseCoreModule.id))
            error.message,
        ],
        [
          allOf(contains('Android'), contains('my_.org_app.dev')),
          allOf(contains('iOS'), contains('my-.org-app.dev')),
        ],
      );
    });
  });
}
