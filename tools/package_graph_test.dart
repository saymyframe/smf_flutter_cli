// Checks that the published packages of the workspace depend on each other
// without a cycle, dev dependencies included: pub.dev resolves the dev
// dependencies of a package when it analyzes it, so a cycle would keep the
// first of its packages to be published from being analyzed. The modules
// test with the modules they need, such as smf_flutter_core for the app
// entry of their apps, so their dev dependencies could close one.
//
// It also checks that the CLI takes each published package of the
// workspace that it reaches with the version of that package in the tree,
// which a hotfix that runs `melos version --no-dependent-constraints` does
// not raise.
import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'workspace_members.dart';

/// A package of the workspace, as its pubspec describes it.
final class _Package {
  const _Package(
    this.name, {
    required this.published,
    required this.uses,
    this.version,
    this.dependencies = const {},
  });

  /// Reads the pubspec [text] as YAML, as pub reads it.
  factory _Package.parse(String text) {
    final pubspec = loadYaml(text) as YamlMap;
    return _Package(
      pubspec['name'] as String,
      published: pubspec['publish_to'] != 'none',
      uses: {
        for (final section in ['dependencies', 'dev_dependencies'])
          if (pubspec[section] case final YamlMap packages)
            ...packages.keys.cast<String>(),
      },
      version: pubspec['version'] as String?,
      dependencies: {
        if (pubspec['dependencies'] case final YamlMap packages)
          for (final MapEntry(:key, :value) in packages.entries)
            key as String: value is String ? value : null,
      },
    );
  }

  final String name;

  /// Whether pub.dev gets the package.
  final bool published;

  /// The packages it depends on, dev dependencies included.
  final Set<String> uses;

  /// The version of the package, if its pubspec has one.
  final String? version;

  /// The constraint of each package that it depends on, without the dev
  /// dependencies, or `null` for one that a map describes, such as an SDK.
  final Map<String, String?> dependencies;
}

/// The problems of the constraints with which the CLI, `smf_flutter_cli`
/// of [packages], takes the published packages of the workspace that it
/// reaches through its dependencies, dev dependencies left out: each must
/// be a dependency of its own with `^` and the version of the package in
/// the tree. A package that the CLI reaches only through another one would
/// get its floor from the constraint of that one, which a hotfix does not
/// raise either.
List<String> _cliBoundProblems(List<_Package> packages) {
  final published = {
    for (final package in packages)
      if (package.published) package.name: package,
  };
  final cli = published['smf_flutter_cli'];
  if (cli == null) return const [];
  final reached = <String>{};
  void reach(_Package package) {
    for (final name in package.dependencies.keys) {
      if (published[name] case final used? when reached.add(name)) reach(used);
    }
  }

  reach(cli);
  final problems = <String>[];
  for (final name in reached.toList()..sort()) {
    final bound = '^${published[name]!.version}';
    final constraint = cli.dependencies[name];
    if (constraint == bound) continue;
    problems.add(
      cli.dependencies.containsKey(name)
          ? 'smf_flutter_cli takes $name with $constraint, but the tree has '
              '${published[name]!.version}: raise it to $bound. `melos '
              'version` does so unless it runs with '
              '--no-dependent-constraints, as for a hotfix.'
          : 'smf_flutter_cli reaches $name only through another package: '
              'depend on it with $bound, so that the CLI takes the version '
              'of the tree.',
    );
  }
  return problems;
}

/// The cycles of [graph], the packages each package uses by name: each is
/// the packages of a cycle in order, the first one again at the end.
List<List<String>> cyclesOf(Map<String, Set<String>> graph) {
  final cycles = <List<String>>[];
  final done = <String>{};
  final path = <String>[];
  void visit(String package) {
    if (done.contains(package)) return;
    final at = path.indexOf(package);
    if (at >= 0) {
      cycles.add([...path.sublist(at), package]);
      return;
    }
    path.add(package);
    ((graph[package]?.toList() ?? <String>[])..sort()).forEach(visit);
    path.removeLast();
    done.add(package);
  }

  (graph.keys.toList()..sort()).forEach(visit);
  return cycles;
}

/// The published packages of the workspace at [root] and the published
/// packages of the workspace each one uses.
Map<String, Set<String>> _workspaceGraph(String root) {
  final pubspec = File('$root/pubspec.yaml').readAsStringSync();
  final packages = [
    for (final member in workspaceMembers(pubspec))
      _Package.parse(File('$root/$member/pubspec.yaml').readAsStringSync()),
  ];
  final published = {
    for (final package in packages)
      if (package.published) package.name,
  };
  return {
    for (final package in packages)
      if (package.published) package.name: package.uses.intersection(published),
  };
}

void main() {
  test('finds the cycles of a graph', () {
    expect(
      cyclesOf({
        'a': {'b'},
        'b': {'c'},
        'c': {'a'},
        'd': {'a', 'd'},
        'e': {'a'},
      }),
      [
        ['a', 'b', 'c', 'a'],
        ['d', 'd'],
      ],
    );
    expect(
      cyclesOf({
        'cli': {'core', 'router'},
        'router': {'core'},
        'home': {'router', 'core'},
        'core': {},
      }),
      isEmpty,
    );
  });

  test('reads the packages a pubspec uses, and whether it is published', () {
    final package = _Package.parse(
      'name: smf_router\n'
      'publish_to: none\n'
      'environment:\n'
      '  sdk: ">=3.6.0 <4.0.0"\n'
      'dependencies:\n'
      '  smf_contracts: ^0.2.0\n'
      '  flutter:\n'
      '    sdk: flutter\n'
      'dev_dependencies:\n'
      '  # A comment.\n'
      '  smf_pipeline: ^0.2.0\n',
    );

    expect(package.name, 'smf_router');
    expect(package.published, isFalse);
    expect(package.uses, {'smf_contracts', 'flutter', 'smf_pipeline'});
  });

  test('reads a pubspec as YAML, with quotes, comments and flow maps', () {
    final package = _Package.parse(
      'name: "smf_router" # The router.\n'
      "publish_to: 'none'\n"
      'dependencies: {smf_contracts: ^0.2.0}\n'
      'dev_dependencies: # For its tests.\n'
      '  smf_pipeline: any\n',
    );

    expect(package.name, 'smf_router');
    expect(package.published, isFalse);
    expect(package.uses, {'smf_contracts', 'smf_pipeline'});
  });

  test(
      'reads the members that the root pubspec lists, with comments and '
      'quotes, into the graph of the published ones', () {
    final root = Directory.systemTemp.createTempSync('package_graph_');
    addTearDown(() => root.deleteSync(recursive: true));
    File('${root.path}/pubspec.yaml').writeAsStringSync(
      'name: root\n'
      'workspace: # The packages of the repository.\n'
      '  - packages/a\n'
      '  - "packages/b"\n'
      '  - packages/c\n',
    );
    void write(String path, String text) => File('${root.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(text);
    write(
      'packages/a/pubspec.yaml',
      'name: a\ndependencies:\n  b: any\n  c: any\n',
    );
    write('packages/b/pubspec.yaml', 'name: b\ndev_dependencies:\n  a: any\n');
    write('packages/c/pubspec.yaml', 'name: c\npublish_to: none\n');

    final graph = _workspaceGraph(root.path);

    expect(graph, {
      'a': {'b'},
      'b': {'a'},
    });
    expect(cyclesOf(graph), [
      ['a', 'b', 'a'],
    ]);
  });

  test(
      'the published packages of the workspace depend on each other without '
      'a cycle, dev dependencies included', () {
    final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
    expect(top.exitCode, 0, reason: '${top.stderr}');
    final graph = _workspaceGraph('${top.stdout}'.trim());

    expect(graph.keys, containsAll(['smf_contracts', 'smf_pipeline']));
    expect(graph['smf_pipeline'], contains('smf_contracts'));
    expect(cyclesOf(graph), isEmpty);
  });

  group('the bounds of the CLI', () {
    _Package package(
      String name,
      String version, {
      Map<String, String?> dependencies = const {},
      bool published = true,
    }) =>
        _Package(
          name,
          published: published,
          uses: dependencies.keys.toSet(),
          version: version,
          dependencies: dependencies,
        );

    test('holds nothing against a CLI that takes the versions of the tree', () {
      expect(
        _cliBoundProblems([
          package(
            'smf_flutter_cli',
            '0.9.0',
            dependencies: {
              'smf_contracts': '^0.9.1',
              'smf_go_router': '^0.7.0',
              'flutter': null,
            },
          ),
          package('smf_contracts', '0.9.1'),
          package(
            'smf_go_router',
            '0.7.0',
            dependencies: {'smf_contracts': '^0.9.0'},
          ),
        ]),
        isEmpty,
      );
    });

    test(
        'reports a bound below the version of the tree, as a hotfix leaves '
        'it', () {
      expect(
        _cliBoundProblems([
          package(
            'smf_flutter_cli',
            '0.8.1',
            dependencies: {'smf_gen_l10n': '^0.6.0'},
          ),
          package('smf_gen_l10n', '0.6.1'),
        ]),
        [
          equals(
            'smf_flutter_cli takes smf_gen_l10n with ^0.6.0, but the tree has '
            '0.6.1: raise it to ^0.6.1. `melos version` does so unless it '
            'runs with --no-dependent-constraints, as for a hotfix.',
          ),
        ],
      );
    });

    test('reports a package that the CLI reaches only through another', () {
      expect(
        _cliBoundProblems([
          package(
            'smf_flutter_cli',
            '0.9.0',
            dependencies: {'smf_paywall': '^0.8.0'},
          ),
          package(
            'smf_paywall',
            '0.8.0',
            dependencies: {'smf_contracts': '^0.9.0'},
          ),
          package('smf_contracts', '0.9.1'),
        ]),
        [
          equals(
            'smf_flutter_cli reaches smf_contracts only through another '
            'package: depend on it with ^0.9.1, so that the CLI takes the '
            'version of the tree.',
          ),
        ],
      );
    });

    test(
        'leaves out dev dependencies, unpublished packages and packages '
        'outside the workspace', () {
      final cli = _Package.parse(
        'name: smf_flutter_cli\n'
        'version: 0.9.0\n'
        'dependencies:\n'
        '  args: ^2.4.0\n'
        '  fixture_registry: any\n'
        'dev_dependencies:\n'
        '  smf_pipeline: ^0.1.0\n',
      );

      expect(cli.dependencies, {'args': '^2.4.0', 'fixture_registry': 'any'});
      expect(
        _cliBoundProblems([
          cli,
          package('smf_pipeline', '0.9.0'),
          package('fixture_registry', '0.0.1', published: false),
        ]),
        isEmpty,
      );
    });

    test(
        'the CLI takes each published package of the workspace that it '
        'reaches with the version of that package in the tree', () {
      final top = Process.runSync('git', ['rev-parse', '--show-toplevel']);
      expect(top.exitCode, 0, reason: '${top.stderr}');
      final root = '${top.stdout}'.trim();
      final packages = [
        for (final member in workspaceMembers(
          File('$root/pubspec.yaml').readAsStringSync(),
        ))
          _Package.parse(File('$root/$member/pubspec.yaml').readAsStringSync()),
      ];

      expect(
        packages.map((package) => package.name),
        contains('smf_flutter_cli'),
      );
      expect(_cliBoundProblems(packages), isEmpty);
    });
  });
}
