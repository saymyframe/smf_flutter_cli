import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:mirrors';

import 'package:path/path.dart' as p;
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_flutter_cli/smf_flutter_cli.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';

/// The package of [moduleOrRole], a module or a role: the package of the
/// library that declares its class.
String _packageOf(Object moduleOrRole) =>
    (reflect(moduleOrRole).type.owner! as LibraryMirror).uri.pathSegments.first;

/// The directory of the package of [module].
Future<String> _packageDirectoryOf(SmfModule module) async {
  final lib = await Isolate.resolvePackageUri(
    Uri.parse('package:${_packageOf(module)}/'),
  );
  return p.dirname(p.fromUri(lib));
}

/// The words of [text] in lower case, in their order: its runs of letters
/// and digits, split at the humps of camelCase, such as `crashlytics`,
/// `phase` and `fix` of `crashlyticsPhaseFix`.
List<String> _wordsOf(String text) => [
      for (final match
          in RegExp('[A-Z]+(?![a-z])|[A-Z]?[a-z]+|[0-9]+').allMatches(text))
        match[0]!.toLowerCase(),
    ];

/// Where [words] stand one after another, in their order, among [line], the
/// words of a line: the index of the first of them, or -1.
int _indexOfRun(List<String> line, List<String> words) {
  for (var start = 0; start + words.length <= line.length; start++) {
    var at = 0;
    while (at < words.length && line[start + at] == words[at]) {
      at++;
    }
    if (at == words.length) return start;
  }
  return -1;
}

/// The lines of the package in [directory] of [module] that name a module of
/// [modules] that depends on it, which it knows nothing of, each as
/// `<path>:<line>: <words> of <module>`, by the path from [directory], in the
/// order of the paths, of the lines and of where the words stand: a line of a
/// file of its `lib/` but its bundles, which its bricks generate, of its
/// `bricks/`, of its `example/`, which pub.dev shows, or of its `README.md`
/// whose words have the words of the id of such a module that are not words
/// of the id of [module] one after another, in their order, whatever their
/// case. So `crashlytics` of `firebase_crashlytics` in the package of
/// `firebase_core` is found as before, and `remote config` of
/// `firebase_remote_config` in `Remote Config` and `remoteConfig`, but not in
/// `a remote machine` or `npm config`. A file that is not text, such as an
/// image of a brick, has no lines.
List<String> _dependentsNamedIn(
  String directory,
  ModuleDescriptor module,
  List<SmfModule> modules,
) {
  final own = module.id.value.split('_').toSet();
  final dependents = <(ModuleId, List<String>)>[
    for (final other in modules)
      if (other.descriptor.dependsOn.contains(module.id))
        (
          other.descriptor.id,
          [
            for (final word in other.descriptor.id.value.split('_'))
              if (!own.contains(word)) word,
          ],
        ),
  ];
  final bundles = p.join(directory, 'lib', 'bundles');
  final files = [
    for (final root in ['lib', 'bricks', 'example'])
      if (Directory(p.join(directory, root)) case final tree
          when tree.existsSync())
        for (final entity in tree.listSync(recursive: true))
          if (entity is File && !p.isWithin(bundles, entity.path)) entity,
    if (File(p.join(directory, 'README.md')) case final readme
        when readme.existsSync())
      readme,
  ];
  final paths = {
    for (final file in files)
      file: p.split(p.relative(file.path, from: directory)).join('/'),
  };
  final named = <String>[];
  for (final file in files..sort((a, b) => paths[a]!.compareTo(paths[b]!))) {
    final String text;
    try {
      text = utf8.decode(file.readAsBytesSync());
    } on FormatException {
      continue;
    }
    final path = paths[file]!;
    for (final (index, line) in const LineSplitter().convert(text).indexed) {
      final words = _wordsOf(line);
      final found = <(int, String)>[];
      for (final (dependent, rest) in dependents) {
        final at = rest.isEmpty ? -1 : _indexOfRun(words, rest);
        if (at >= 0) {
          found.add(
            (at, '$path:${index + 1}: ${rest.join(' ')} of $dependent'),
          );
        }
      }
      found.sort((a, b) => a.$1.compareTo(b.$1));
      named.addAll([for (final (_, entry) in found) entry]);
    }
  }
  return named;
}

/// The lines of the tests of the package in [directory] that take more of
/// the class of a module of [others] than its id, each as
/// `<path>:<line>: <class>.<member> of <module>`, by the path from
/// [directory], in the order of the paths and of the lines. [others] has the
/// modules of other packages that the module of the package does not depend
/// on, by the names of their classes.
///
/// A test names such a module by its id, to have it in an app as the
/// provider of a role. What else its class publishes, such as the directory
/// in which it writes its files, is for its own package, for the modules
/// that depend on it and for the CLI.
List<String> _membersOfOthersIn(
  String directory,
  Map<String, ModuleId> others,
) {
  final tests = Directory(p.join(directory, 'test'));
  if (others.isEmpty || !tests.existsSync()) return const [];
  final member = RegExp('\\b(${others.keys.join('|')})\\.([A-Za-z_]\\w*)');
  final paths = {
    for (final entity in tests.listSync(recursive: true))
      if (entity is File && p.extension(entity.path) == '.dart')
        p.split(p.relative(entity.path, from: directory)).join('/'): entity,
  };
  return [
    for (final path in paths.keys.toList()..sort())
      for (final (index, line) in paths[path]!.readAsLinesSync().indexed)
        for (final match in member.allMatches(line))
          if (match[2] != 'id')
            '$path:${index + 1}: ${match[0]} of ${others[match[1]]}',
  ];
}

/// The texts among [texts] that lack a translation into one of
/// [languages], each as `<text> has no translation into <language>`.
List<String> _untranslated(List<AppText> texts, List<String> languages) => [
      for (final text in texts)
        for (final language in languages)
          if (text.text.textIn(language) == null)
            '$text has no translation into $language',
    ];

/// A module [id] of the tests with [texts], which it gives the localization
/// role.
final class _TextsOwner extends SmfModule {
  const _TextsOwner(this.id, this.texts);

  final ModuleId id;
  final List<LocalizedText> texts;

  @override
  ModuleDescriptor get descriptor => ModuleDescriptor(
        id: id,
        description: 'The module $id',
        kind: ModuleKinds.infrastructure,
        uses: const {localizationRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) =>
      [localizationRole.data(TextsData(texts))];
}

/// A module [id] of the tests that depends on the modules [dependsOn].
final class _Module extends SmfModule {
  const _Module(this.id, {this.dependsOn = const {}});

  final ModuleId id;
  final Set<ModuleId> dependsOn;

  @override
  ModuleDescriptor get descriptor => ModuleDescriptor(
        id: id,
        description: 'The module $id',
        kind: ModuleKinds.infrastructure,
        dependsOn: dependsOn,
      );
}

/// A module [id] of the tests that provides [role].
final class _Provider extends SmfModule {
  const _Provider(this.id, this.role);

  final ModuleId id;
  final Role role;

  @override
  ModuleDescriptor get descriptor => ModuleDescriptor(
        id: id,
        description: 'The module $id',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(role)],
      );
}

/// A feature [id] of the tests with a variant for each of the providers
/// [variants] of the state management role.
final class _WithVariants extends SmfModule {
  const _WithVariants(this.id, this.variants);

  final ModuleId id;
  final Set<ModuleId> variants;

  @override
  ModuleDescriptor get descriptor => ModuleDescriptor(
        id: id,
        description: 'The module $id',
        kind: ModuleKinds.feature,
        variants: Variants(
          role: stateManagementRole,
          byProvider: {
            for (final provider in variants)
              provider: (context) => const <Contribution>[],
          },
        ),
      );
}

/// The providers among [modules] that a module of [modules] with variants
/// has no variant for, each as "`<module>` has no variant for `<provider>`
/// of the `<role>`": an app with the two cannot be generated, so a user who
/// picks that provider cannot have the module.
List<String> _missingVariantsOf(List<SmfModule> modules) => [
      for (final module in modules)
        if (module.descriptor.variants case final variants?)
          for (final provider in modules)
            if (provider.descriptor.provides.contains(variants.role) &&
                !variants.byProvider.containsKey(provider.descriptor.id))
              _missingVariant(module, provider, variants.role),
    ];

/// The line of [_missingVariantsOf] for [module], which has no variant for
/// [provider] of [role].
String _missingVariant(SmfModule module, SmfModule provider, Role role) =>
    '${module.descriptor.id} has no variant for ${provider.descriptor.id} of '
    'the $role';

void main() {
  group('the apps of every module', () {
    late List<ContractResult> results;

    setUpAll(() async {
      results = await ContractHarness(ModuleRegistry(smfModules)).checkAll();
    });

    test('follow the rules of the roles of their modules', () {
      expect(results, isNotEmpty);
      for (final result in results) {
        expect(
          result.errors.map((issue) => '$issue'),
          isEmpty,
          reason: '$result',
        );
        expect(result.app, isNotNull, reason: '$result');
      }
    });

    test(
        'ignore what Flutter 3.50 deprecates of its material and cupertino '
        'libraries, so that flutter analyze finds no issue in an app on '
        'every Flutter that the apps allow, and dart fix of Flutter 3.50 '
        'leaves the app on the material library of its root', () {
      expect(
        {
          for (final result in results)
            if (result.app case final app?) ...flutterDeprecationProblems(app),
        },
        isEmpty,
        reason: 'Put // ignore: deprecated_member_use on the line above '
            'each, or import the library of a fragment with '
            "ImportRef(..., ignore: ['deprecated_member_use']).",
      );
    });

    test(
        'give each title that is a header a heading level, without which '
        'TalkBack, and VoiceOver from Flutter 3.47 on, does not announce it '
        'as a heading', () {
      expect(
        {
          for (final result in results)
            if (result.app case final app?) ...screenHeadingProblems(app),
        },
        isEmpty,
        reason: 'Give Semantics both header: true and headingLevel: 1 for '
            'the title of a screen or a sheet, 2 for that of a part of it.',
      );
    });
  });

  test(
      'every module is checked with each provider of each role it requires or '
      'uses', () async {
    expect(
      await ContractHarness(ModuleRegistry(smfModules)).uncheckedProviders(),
      isEmpty,
    );
  });

  test(
      'a module with variants has one for each provider of their role that '
      'the CLI offers, such as the sign-in for each state manager, so a user '
      'gets the module whichever of them the app has', () {
    expect(_missingVariantsOf(smfModules), isEmpty);
    // The check is not empty-handed: the CLI has a module with variants,
    // and its role has several providers.
    expect(
      {
        for (final module in smfModules)
          if (module.descriptor.variants case final variants?)
            '${module.descriptor.id} for the ${variants.role}':
                variants.byProvider.keys.toList(),
      },
      {
        'sign_in for the state management role': const [
          ModuleId('bloc'),
          ModuleId('riverpod'),
        ],
        'paywall for the state management role': const [
          ModuleId('bloc'),
          ModuleId('riverpod'),
        ],
      },
    );
  });

  test(
      'a module with variants that has none for a provider of their role is '
      'found, by its id and that of the provider', () {
    const bloc = ModuleId('bloc');
    const riverpod = ModuleId('riverpod');
    const providers = [
      _Provider(bloc, stateManagementRole),
      _Provider(riverpod, stateManagementRole),
      // A provider of another role needs no variant.
      _Provider(ModuleId('router'), routerRole),
    ];

    expect(
      _missingVariantsOf(const [
        ...providers,
        _WithVariants(ModuleId('both'), {bloc, riverpod}),
        _WithVariants(ModuleId('one'), {bloc}),
        _WithVariants(ModuleId('none'), {}),
        _Module(ModuleId('plain')),
      ]),
      const [
        'one has no variant for riverpod of the state management role',
        'none has no variant for bloc of the state management role',
        'none has no variant for riverpod of the state management role',
      ],
    );
  });

  group('the texts of the modules', () {
    /// The languages that every text of a module of the CLI is in, besides
    /// English, which a text always has.
    const languages = ['uk'];

    test(
        'are in English and in Ukrainian, those of the templates of the '
        'roles too, in each app with every module', () async {
      final harness = ContractHarness(ModuleRegistry(smfModules));
      final cases = harness.casesOfAll();

      expect(cases, isNotEmpty);
      for (final contractCase in cases) {
        final result = await harness.check(contractCase);
        // The app has a provider of the localization, so the role has the
        // texts of every module of the app.
        expect(
          result.hook!.presentRoles,
          contains(localizationRole),
          reason: '$contractCase',
        );
        expect(
          _untranslated(
            localizationRole.textsIn(localizationRole.hookInput(result.hook!)),
            languages,
          ),
          isEmpty,
          reason: 'A text of a module that the CLI offers has a translation '
              'into each of $languages ($contractCase).',
        );
      }
    });

    test('lack a translation only when their owner gave none', () async {
      // The modules of the CLI and a module with texts, in each app with
      // every module, whichever modules provide its roles.
      final harness = ContractHarness(
        ModuleRegistry([
          ...smfModules,
          const _TextsOwner(ModuleId('cart'), [
            LocalizedText(
              'title',
              en: 'Your cart',
              translations: {'uk': 'Ваш кошик'},
            ),
            LocalizedText('empty', en: 'Nothing here'),
            LocalizedText('pay', en: 'Pay', translations: {'de': 'Zahlen'}),
          ]),
        ]),
      );
      final cases = harness.casesOfAll();

      expect(cases, isNotEmpty);
      for (final contractCase in cases) {
        final result = await harness.check(contractCase);

        expect(result.errors, isEmpty, reason: '$contractCase');
        expect(
          _untranslated(
            localizationRole.textsIn(localizationRole.hookInput(result.hook!)),
            languages,
          ),
          [
            'text empty of the module cart has no translation into uk',
            'text pay of the module cart has no translation into uk',
          ],
          reason: '$contractCase',
        );
      }
    });
  });

  test(
      'a module package depends on the package of another module only when '
      'one of its modules depends on that module', () {
    // The check is not empty-handed: it finds the package of a module by
    // the library of its class, such as the package of a module of Firebase
    // that depends on firebase_core, as its package depends on the package
    // of firebase_core.
    expect(
      {
        for (final module in smfModules)
          if (module.descriptor.dependsOn.isNotEmpty)
            module.descriptor.id.value: _packageOf(module),
      },
      containsPair('firebase_analytics', 'smf_firebase_analytics'),
    );
    expect(
      modulePackageDependencyProblems(
        ModuleRegistry(smfModules),
        packageOf: _packageOf,
      ),
      isEmpty,
      reason: 'A module knows only the modules of its dependsOn, so its '
          'package depends on the package of another module only when the '
          'module declares that module there. ModulePackage, which the '
          'package checks itself with, does not see dependsOn.',
    );
  });

  test(
      'a module package does not name the modules that depend on it, which '
      'it knows nothing of', () async {
    final named = [
      for (final module in smfModules)
        for (final line in _dependentsNamedIn(
          await _packageDirectoryOf(module),
          module.descriptor,
          smfModules,
        ))
          '${module.descriptor.id}: $line',
    ];

    expect(
      named,
      isEmpty,
      reason: 'A module knows only the modules it depends on, and a module '
          'that depends on it adds what the package names:\n'
          '${named.join('\n')}',
    );
  });

  group('the names of the modules that depend on a package', () {
    const id = ModuleId('firebase_core');
    const core = _Module(id);
    const modules = [
      core,
      _Module(ModuleId('firebase_crashlytics'), dependsOn: {id}),
      _Module(ModuleId('firebase_analytics'), dependsOn: {id}),
      // Of its id, two words are not words of the id of core.
      _Module(ModuleId('firebase_remote_config'), dependsOn: {id}),
      // It does not depend on core, which may name it.
      _Module(ModuleId('event_logger')),
    ];
    late Directory package;

    /// Writes [text] into the file at [path] of [package].
    void write(String path, String text) => File(p.join(package.path, path))
      ..createSync(recursive: true)
      ..writeAsStringSync(text);

    setUp(() => package = Directory.systemTemp.createTempSync('smf_names_'));
    tearDown(() => package.deleteSync(recursive: true));

    test(
        'are found in its lib, its bricks, its example and its README, in any '
        'case and in identifiers', () {
      write(
        'README.md',
        'Sets up Firebase with firebase_core.\n'
            'On macOS, it fixes the phase of Crashlytics.\n',
      );
      write(
        'lib/src/fix.dart',
        'const crashlyticsPhaseFix = 1;\n'
            '// Logs with the event logger.\n'
            "const upload = 'upload-crashlytics-symbols';\n",
      );
      write(
        'bricks/core/__brick__/lib/options.dart',
        '// Also for FirebaseAnalytics.\n',
      );
      write(
        'example/README.md',
        '# Firebase\n'
            '\n'
            'firebase_analytics depends on it.\n',
      );

      expect(
        _dependentsNamedIn(package.path, core.descriptor, modules),
        [
          'README.md:2: crashlytics of firebase_crashlytics',
          equals(
            'bricks/core/__brick__/lib/options.dart:1: analytics of '
            'firebase_analytics',
          ),
          'example/README.md:3: analytics of firebase_analytics',
          'lib/src/fix.dart:1: crashlytics of firebase_crashlytics',
          'lib/src/fix.dart:3: crashlytics of firebase_crashlytics',
        ],
      );
    });

    test(
        'are not looked for in its bundles and tests, in files that are not '
        'text, or in a word that only contains them', () {
      write('lib/bundles/core_bundle.dart', '// firebase_crashlytics\n');
      write('test/fix_test.dart', '// crashlytics\n');
      write('lib/src/options.dart', '// Superanalytics.\n');
      File(p.join(package.path, 'bricks/core/__brick__/icon.png'))
        ..createSync(recursive: true)
        ..writeAsBytesSync([0xFF, 0xD8, ...utf8.encode('crashlytics')]);

      expect(
        _dependentsNamedIn(package.path, core.descriptor, modules),
        isEmpty,
      );
    });

    test(
        'of two words or more are found where the words stand one after '
        'another in their order, in any case and in identifiers', () {
      write(
        'README.md',
        'Reads remoteConfig after Firebase.\n'
            'Set up Remote Config in the console.\n'
            'Configures the app on a remote machine.\n'
            'Runs npm config get prefix.\n'
            'Passes --ios-build-config to flutterfire.\n'
            'The config of a remote.\n',
      );
      write(
        'lib/src/options.dart',
        '// FirebaseRemoteConfig, firebase_remote_config and Crashlytics.\n',
      );

      expect(
        _dependentsNamedIn(package.path, core.descriptor, modules),
        [
          'README.md:1: remote config of firebase_remote_config',
          'README.md:2: remote config of firebase_remote_config',
          equals(
            'lib/src/options.dart:1: remote config of '
            'firebase_remote_config',
          ),
          'lib/src/options.dart:1: crashlytics of firebase_crashlytics',
        ],
      );
    });

    test('are none of a package that no module depends on', () {
      write('README.md', 'Crashlytics and Analytics.\n');

      expect(
        _dependentsNamedIn(
          package.path,
          modules.last.descriptor,
          modules,
        ),
        isEmpty,
      );
    });
  });

  test(
      'the tests of a module package take only the id of a module of another '
      'package, unless their module depends on it', () async {
    final directories = {
      for (final module in smfModules)
        module: await _packageDirectoryOf(module),
    };
    final taken = [
      for (final module in smfModules)
        for (final line in _membersOfOthersIn(directories[module]!, {
          for (final other in smfModules)
            if (directories[other] != directories[module] &&
                !module.descriptor.dependsOn.contains(other.descriptor.id))
              '${other.runtimeType}': other.descriptor.id,
        }))
          '${module.descriptor.id}: $line',
    ];

    expect(
      taken,
      isEmpty,
      reason: 'A test has another module in its apps as the provider of a '
          'role, by its id, and checks what its own module gives the role '
          'through the data of the role. What the other module does with '
          'it, such as the files that it writes, is for the tests of that '
          'module:\n${taken.join('\n')}',
    );
  });

  group('what the tests of a package take of the modules of others', () {
    const others = {
      'TextsModule': ModuleId('texts'),
      'RouterModule': ModuleId('router'),
    };
    late Directory package;

    /// Writes [text] into the file at [path] of [package].
    void write(String path, String text) => File(p.join(package.path, path))
      ..createSync(recursive: true)
      ..writeAsStringSync(text);

    setUp(() => package = Directory.systemTemp.createTempSync('smf_members_'));
    tearDown(() => package.deleteSync(recursive: true));

    test(
        'is found in each Dart file of its tests, also through the prefix '
        'of an import and more than once on a line', () {
      write(
        'test/feature_test.dart',
        'const modules = [FeatureModule(), TextsModule()];\n'
            "final file = app.files['\${TextsModule.directory}/en.arb'];\n"
            'final both = [RouterModule.file, texts.TextsModule.template];\n',
      );
      write('test/support/app.dart', '// See RouterModule.routes.\n');

      expect(_membersOfOthersIn(package.path, others), [
        'test/feature_test.dart:2: TextsModule.directory of texts',
        'test/feature_test.dart:3: RouterModule.file of router',
        'test/feature_test.dart:3: TextsModule.template of texts',
        'test/support/app.dart:1: RouterModule.routes of router',
      ]);
    });

    test(
        'is not the id of a module, a member of another class, or what '
        'another file of the package has', () {
      write(
        'test/feature_test.dart',
        'const ids = [TextsModule.id, RouterModule.id];\n'
            'final name = TextsModule.id.value;\n'
            'final own = [FeatureModule.texts, FakeTextsModule.directory];\n',
      );
      write('test/snapshots/app.txt', 'TextsModule.directory\n');
      write('lib/src/feature.dart', '// TextsModule.directory\n');

      expect(_membersOfOthersIn(package.path, others), isEmpty);
    });

    test('is nothing of a package without tests or without other modules', () {
      expect(_membersOfOthersIn(package.path, others), isEmpty);

      write('test/feature_test.dart', 'final file = TextsModule.directory;\n');

      expect(_membersOfOthersIn(package.path, const {}), isEmpty);
    });
  });
}
