import 'dart:convert';

import 'package:file/memory.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';

import '../support.dart';

/// The one role of the tests, of the package `acme_badge`, which has
/// modules too.
final _badge = TestRole<String>('badge');

/// The modules of the tests, each in the package of [_packages].
final _modules = [
  TestModule('core'),
  // Its package depends on that of core, which it depends on.
  TestModule('analytics', dependsOn: {'core'}),
  TestModule('router'),
  TestModule('badge_clock', providers: [RoleProvider.plain(_badge)]),
  TestModule('badge_user', uses: {_badge}),
  // Its package depends on that of the badge role, which it uses, and
  // not on a module of that package.
  TestModule('feature', uses: {_badge}),
  // Its package depends on that of the badge role, which it gives data
  // alone.
  TestModule('badge_feed', feeds: {_badge}),
  // Of the two modules of a package, the first depends on core.
  TestModule('messaging', dependsOn: {'core'}),
  TestModule('auth'),
  // Its package depends on that of router and of the badge role, and on
  // smf_pipeline, though it depends on no module and declares no role.
  TestModule('crash'),
  // Its package has no dependencies.
  TestModule('bare'),
];

/// The package of each module of [_modules], by its id.
const _packages = {
  'core': 'acme_core',
  'analytics': 'acme_analytics',
  'router': 'acme_router',
  'badge_clock': 'acme_badge',
  'badge_user': 'acme_badge',
  'feature': 'acme_feature',
  'badge_feed': 'acme_feed',
  'messaging': 'acme_firebase',
  'auth': 'acme_firebase',
  'crash': 'acme_crash',
  'bare': 'acme_bare',
};

/// The package of a module of [_modules] or of [_badge].
String _packageOf(Object moduleOrRole) => switch (moduleOrRole) {
      SmfModule(:final descriptor) => _packages[descriptor.id.value]!,
      Role() => 'acme_badge',
      _ => throw ArgumentError.value(moduleOrRole),
    };

/// The pubspecs of the packages of the tests, by their names: those of
/// [_packages], and `smf_contracts` and `smf_pipeline`, packages of the
/// module model, and `mason` and `yaml`, packages of no module.
const _pubspecs = {
  'acme_core': 'dependencies:\n'
      '  smf_contracts: any\n',
  'acme_analytics': 'dependencies:\n'
      '  acme_core: any\n'
      '  mason: any\n'
      '  smf_contracts: any\n',
  'acme_router': 'dependencies:\n'
      '  smf_contracts: any\n',
  'acme_badge': 'dependencies:\n'
      '  smf_contracts: any\n',
  'acme_feature': 'dependencies:\n'
      '  acme_badge: any\n'
      '  smf_contracts: any\n',
  'acme_feed': 'dependencies:\n'
      '  acme_badge: any\n'
      '  smf_contracts: any\n',
  'acme_firebase': 'dependencies:\n'
      '  acme_core: any\n'
      '  smf_contracts: any\n',
  'acme_crash': 'dependencies:\n'
      '  yaml: any\n'
      '  smf_pipeline: any\n'
      '  smf_contracts: any\n'
      '  acme_router: any\n'
      '  acme_badge: any\n',
  'acme_bare': '',
  'mason': '',
  'smf_contracts': '',
  'smf_pipeline': 'dependencies:\n'
      '  smf_contracts: any\n',
  'yaml': '',
};

/// A file system with the packages of [_pubspecs], but those of [without],
/// resolved at the root of the workspace `/work` as `dart pub get` does:
/// the packages `acme_*` in the workspace and the others in the pub cache
/// `/pub`. The current directory is the one of `acme_core`, as when
/// `dart test` runs its tests.
MemoryFileSystem _workspace({Set<String> without = const {}}) {
  final fileSystem = MemoryFileSystem();
  String rootOf(String package) =>
      package.startsWith('acme_') ? '/work/packages/$package' : '/pub/$package';
  for (final MapEntry(key: package, value: text) in _pubspecs.entries) {
    if (without.contains(package)) continue;
    fileSystem.file('${rootOf(package)}/pubspec.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync('name: $package\n$text');
  }
  fileSystem.file('/work/.dart_tool/package_config.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(
      jsonEncode({
        'configVersion': 2,
        'packages': [
          for (final package in _pubspecs.keys)
            {
              'name': package,
              'rootUri': package.startsWith('acme_')
                  ? '../packages/$package'
                  : 'file://${rootOf(package)}',
              'packageUri': 'lib/',
            },
        ],
      }),
    );
  fileSystem.currentDirectory = '/work/packages/acme_core';
  return fileSystem;
}

/// The problem of `acme_crash`, which depends on [package], when [modules]
/// are the modules of the registry in [package].
String _problem(String package, [String modules = '']) =>
    'acme_crash depends on $package, but none of its modules depends on a '
    'module of $package$modules or declares or feeds a role of it: a module '
    'knows only the modules of its dependsOn.';

void main() {
  test(
      'finds the dependencies on the packages of the module model that no '
      'module of the package depends on a module of, or declares or feeds a '
      'role of', () {
    expect(
      modulePackageDependencyProblems(
        ModuleRegistry(_modules),
        packageOf: _packageOf,
        fileSystem: _workspace(),
      ),
      [
        _problem('acme_badge', ' (badge_clock and badge_user)'),
        _problem('acme_router', ' (router)'),
        _problem('smf_pipeline'),
      ],
    );
  });

  test(
      'checks the packages of the modules of the registry only, so a package '
      'of no module of it may depend on any package', () {
    expect(
      modulePackageDependencyProblems(
        ModuleRegistry([
          for (final module in _modules)
            if (module.descriptor.id != const ModuleId('crash')) module,
        ]),
        packageOf: _packageOf,
        fileSystem: _workspace(),
      ),
      isEmpty,
    );
  });

  test(
      'asks to run dart pub get for a package without its pubspec, whose '
      'dependencies it cannot read and which it takes for a package of no '
      'module', () {
    expect(
      modulePackageDependencyProblems(
        ModuleRegistry(_modules),
        packageOf: _packageOf,
        fileSystem: _workspace(without: {'acme_router'}),
      ),
      [
        equals(
          'The package config /work/.dart_tool/package_config.json has no '
          'package acme_router with a pubspec.yaml: run dart pub get.',
        ),
        _problem('acme_badge', ' (badge_clock and badge_user)'),
        _problem('smf_pipeline'),
      ],
    );
  });

  test('asks to run dart pub get without the package config', () {
    expect(
      modulePackageDependencyProblems(
        ModuleRegistry(_modules),
        packageOf: _packageOf,
        root: '/elsewhere',
        fileSystem: MemoryFileSystem(),
      ),
      [
        equals(
          'Neither the directory /elsewhere nor one above it has '
          '.dart_tool/package_config.json: run dart pub get.',
        ),
      ],
    );
  });
}
