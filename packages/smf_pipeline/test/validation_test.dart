import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:test/test.dart';

import 'support.dart';

final class _Check extends PreflightCheck {
  const _Check(this.id);

  @override
  final String id;

  @override
  String get description => id;

  @override
  Future<PreflightStatus> check(SmfEnvironment environment) async =>
      const PreflightPassed();
}

final class _ThrowingProvider extends RoleProvider<String> {
  _ThrowingProvider(this.role);

  @override
  final Role<String> role;

  @override
  List<SmfIssue> validate(RoleHookInput<String> input) =>
      throw StateError('hook broke');
}

String _asIs(String value) => value;

/// A module that finds [problems] in every app, or throws [thrown], with
/// [contributions], such as the module `core` of the steps below.
final class _Validating extends SmfModule {
  _Validating(
    String id, {
    this.problems = const [],
    this.thrown,
    this.contributions = const [],
  }) : descriptor = ModuleDescriptor(
          id: ModuleId(id),
          description: 'The module $id',
          kind: plainKind,
        );

  @override
  final ModuleDescriptor descriptor;

  final List<SmfIssue> problems;
  final Error? thrown;
  final List<Contribution> contributions;

  @override
  List<Contribution> contribute(ModuleContext context) => contributions;

  @override
  List<SmfIssue> validate(ModuleContext context) {
    if (thrown case final thrown?) throw thrown;
    return problems;
  }
}

/// The tag of the minimum iOS version.
const _ios = '{{{smf_app_entry__ios_deployment_target}}}';

/// Validates an app of [modules], all requested.
ValidationResult _validate(List<SmfModule> modules) {
  final registry = ModuleRegistry(modules);
  final resolution = resolutionOf(modules);
  return validate(
    registry: registry,
    resolution: resolution,
    collection: collect(resolution, testContext),
    context: testContext,
  );
}

List<String> _messages(ValidationResult result) =>
    [for (final issue in result.issues) '${issue.origin}: ${issue.message}'];

/// The root of an app, with the tags of what the template of the app entry
/// role puts around every route and around the root: a scaffold without them
/// would lose it.
BrickContribution _root() => BrickContribution(
      bundle(
        'root',
        files: {
          'lib/app.dart': '{{{smf_app_entry__app_builder_open}}}child'
              '{{{smf_app_entry__app_builder_close}}}',
          'lib/main.dart': '''
void main() {
  runApp({{{smf_app_entry__root_wrappers_open}}}app{{{smf_app_entry__root_wrappers_close}}});
}
''',
          'README.md': '{{{smf_app_entry__readme_sections}}}',
        },
      ),
    );

void main() {
  final entry = scaffold();

  test('a valid app has no issues', () {
    final result = _validate([
      scaffold(
        contributions: [
          const SocketContribution.code(
            AppEntryRole.bootstrapEarly,
            Fragment('early();'),
          ),
          const PubspecContribution.sdk('flutter'),
        ],
      ),
    ]);

    expect(result.issues, isEmpty);
    expect(result.hasErrors, isFalse);
    // The last four are what the template of the app entry role gives every
    // app: its note for coding agents, the widgets for the icons of the status
    // bar and for less motion, and the section of the README on the flavors.
    expect(result.socketOrders.keys, [
      AppEntryRole.iosDeploymentTarget,
      AppEntryRole.bootstrapEarly,
      AppEntryRole.agentSections,
      AppEntryRole.appBuilder,
      AppEntryRole.rootWrappers,
      AppEntryRole.readmeSections,
    ]);
    expect(result.pubspec.dependencies.keys, ['flutter']);
    expect(result.postGenOrder.contributions, isEmpty);
  });

  test(
      'warns of each option on the command line of a role that the app '
      'lacks, since nothing reads it, and of no option of a present role', () {
    TestRole<String> withOption(String id, String option) => TestRole<String>(
          id,
          options: [RoleOption(name: option, help: '')],
          template: TestTemplate(),
        );
    final present = withOption('present', 'entry');
    final absent = withOption('absent', 'chime');
    final modules = [
      scaffold(),
      TestModule('prov', providers: [RoleProvider.plain(present)]),
      TestModule('other', providers: [RoleProvider.plain(absent)]),
    ];
    final resolution = resolutionOf(modules.take(2).toList());

    final result = validate(
      registry: ModuleRegistry(modules),
      resolution: resolution,
      collection: collect(resolution, testContext),
      context: testContext,
      optionValues: const {'entry': '/home', 'chime': null, 'flavor': 'x'},
    );

    const unused = 'warning pipeline.unused_option: --chime has no effect: '
        'no module of the app provides the absent role.';
    expect([for (final issue in result.issues) '$issue'], [unused]);
  });

  group('access', () {
    final nav = TestRole<String>('nav');
    final navSocket =
        SocketRef<CodeSocket>.role(nav, 'observers', const CodeSocket());

    test('when lists only the roles of the contributor', () {
      final result = _validate([
        entry,
        TestModule(
          'home',
          contributions: [
            CodegenRequest(when: {nav}),
          ],
        ),
      ]);

      expect(
        _messages(result),
        [
          equals(
            'home: home lists the nav role in the condition of a '
            'contribution, but does not provide, require or use it.',
          ),
        ],
      );
    });

    test('data goes only to the roles of the contributor', () {
      final template = TestTemplate<String>();
      final routes = TestRole<String>('routes', template: template);
      final result = _validate([
        entry,
        TestModule(
          'home',
          contributions: [routes.data('x')],
        ),
        TestModule('prov', providers: [RoleProvider.plain(routes)]),
      ]);

      expect(
        _messages(result).single,
        'home: home contributes data to the routes role, but does not provide, '
        'require, use or feed it.',
      );
      expect(
        result.issues.single.hint,
        'Add the role to the feeds of the contributor if it gives the role '
        'data alone, and to its uses otherwise.',
      );
      // The template does not see it.
      expect(template.validated.single.data, isEmpty);
    });

    test('data of the wrong type is reported and not passed to hooks', () {
      final template = TestTemplate<String>();
      final typed = TestRole<String>('typed', template: template);
      final result = _validate([
        entry,
        TestModule(
          'home',
          uses: {typed},
          contributions: [RoleData<Object>(typed, 42)],
        ),
        TestModule('prov', providers: [RoleProvider.plain(typed)]),
      ]);

      expect(
        _messages(result),
        [
          equals(
            'home: home contributes a int to the typed role, which takes '
            'other data.',
          ),
        ],
      );
      expect(template.validated.single.data, isEmpty);
    });

    test('sockets of roles the contributor has, or of open roles', () {
      final sockets = <SocketRef>[];
      final role = TestRole<NoDsl>('owned', sockets: sockets);
      final socket =
          SocketRef<CodeSocket>.role(role, 'code', const CodeSocket());
      sockets.add(socket);
      final undeclared =
          SocketRef<CodeSocket>.role(role, 'other', const CodeSocket());
      final result = _validate([
        entry,
        TestModule(
          'user',
          uses: {role},
          contributions: [
            SocketContribution.code(socket, const Fragment('a();')),
            SocketContribution.code(undeclared, const Fragment('b();')),
            const SocketContribution.code(
              AppEntryRole.bootstrapLate,
              Fragment('late();'),
            ),
          ],
        ),
        TestModule(
          'stranger',
          contributions: [
            SocketContribution.code(socket, const Fragment('c();')),
          ],
        ),
      ]);

      expect(_messages(result), [
        'user: The owned role has no socket owned.other.',
        equals(
            'stranger: stranger puts code into the socket owned.code, but does '
            'not provide, require or use the owned role.'),
      ]);
    });

    test('sockets of modules only for direct dependents', () {
      const parent = SocketRef<CodeSocket>.module(
        ModuleId('parent'),
        'hook',
        CodeSocket(),
      );
      const missing = SocketRef<CodeSocket>.module(
        ModuleId('parent'),
        'missing',
        CodeSocket(),
      );
      final result = _validate([
        entry,
        TestModule('parent', sockets: const [parent]),
        TestModule(
          'child',
          dependsOn: {
            'parent',
          },
          contributions: [
            const SocketContribution.code(parent, Fragment('a();')),
            const SocketContribution.code(missing, Fragment('b();')),
          ],
        ),
        TestModule(
          'grandchild',
          dependsOn: {
            'child',
          },
          contributions: [
            const SocketContribution.code(parent, Fragment('c();')),
          ],
        ),
      ]);

      expect(_messages(result), [
        'child: The module parent has no socket parent.missing.',
        equals(
            'grandchild: grandchild puts code into the socket parent.hook, but '
            'only modules that depend on parent directly may.'),
      ]);
    });

    test('a role template puts no code into a socket of a module', () {
      const parent = SocketRef<CodeSocket>.module(
        ModuleId('parent'),
        'hook',
        CodeSocket(),
      );
      final shelf = TestRole<NoDsl>(
        'shelf',
        template: TestTemplate(
          contributions: [
            const SocketContribution.code(parent, Fragment('a();')),
          ],
        ),
      );

      final result = _validate([
        entry,
        TestModule('parent', sockets: const [parent]),
        TestModule('store', providers: [RoleProvider.plain(shelf)]),
      ]);

      expect(_messages(result), [
        equals(
          'role:shelf: role:shelf puts code into the socket parent.hook, but '
          'only modules that depend on parent directly may.',
        ),
      ]);
    });

    test('socket families accept their members', () {
      final families = <SocketFamily<Object?, SocketKind>>[];
      final familyRole = TestRole<NoDsl>('family', socketFamilies: families);
      final family = SocketFamily<String, CodeSocket>.role(
        familyRole,
        'screens',
        const CodeSocket(),
        keyOf: (key) => [key],
        segments: 1,
      );
      families.add(family);
      final moduleFamily = SocketFamily<String, CodeSocket>.module(
        const ModuleId('parent'),
        'items',
        const CodeSocket(),
        keyOf: (key) => [key],
      );
      final unknown = SocketFamily<String, CodeSocket>.role(
        familyRole,
        'other',
        const CodeSocket(),
        keyOf: (key) => [key],
      );
      final result = _validate([
        entry,
        TestModule(
          'parent',
          socketFamilies: [moduleFamily],
          contributions: [
            BrickContribution(
              bundle(
                'parent',
                files: {'lib/parent.dart': '{{{smf_parent__items__x}}}\n'},
              ),
            ),
          ],
        ),
        TestModule(
          'home',
          dependsOn: {'parent'},
          uses: {familyRole},
          contributions: [
            BrickContribution(
              bundle(
                'home',
                files: {'lib/home.dart': '{{{smf_family__screens__home}}}\n'},
              ),
            ),
            SocketContribution.code(family('home'), const Fragment('@A()')),
            SocketContribution.code(unknown('home'), const Fragment('@B()')),
            SocketContribution.code(moduleFamily('x'), const Fragment('y')),
          ],
        ),
      ]);

      expect(_messages(result), [
        'home: The family role has no socket family.other.home.',
      ]);
    });

    test(
        'socket families accept a member whose key ends like the end of a '
        'tag', () {
      final families = <SocketFamily<Object?, SocketKind>>[];
      final shelf = TestRole<NoDsl>('shelf', socketFamilies: families);
      final wrappers = SocketFamily<String, WrapperSocket>.role(
        shelf,
        'wrappers',
        const WrapperSocket(),
        keyOf: (key) => [key],
      );
      final versions = SocketFamily<String, ValueSocket<String>>.role(
        shelf,
        'versions',
        const ValueSocket.places(
          policy: MaxPolicy(),
          places: {'library': _asIs},
        ),
        keyOf: (key) => [key],
      );
      families.addAll([wrappers, versions]);
      final result = _validate([
        entry,
        TestModule(
          'drawer',
          uses: {shelf},
          contributions: [
            BrickContribution(
              bundle(
                'drawer',
                files: {
                  'lib/drawer.dart':
                      '{{{smf_shelf__wrappers__drawer_open_open}}}\n'
                          '{{{smf_shelf__wrappers__drawer_open_close}}}\n'
                          '{{{smf_shelf__versions__drawer_library_library}}}\n',
                },
              ),
            ),
            SocketContribution.wrap(
              wrappers('drawer_open'),
              const Fragment.wrap('W(', ')'),
            ),
            versions('drawer_library').value('1.0.0'),
          ],
        ),
      ]);

      expect(_messages(result), isEmpty);
    });

    test('a role template may use the sockets of its visible roles', () {
      final di = TestRole<NoDsl>('di_like');
      final service = TestRole<NoDsl>(
        'service',
        uses: {di},
        template: TestTemplate(
          contributions: [
            const SocketContribution.code(
              AppEntryRole.bootstrapPlatform,
              Fragment('init();'),
            ),
            CodegenRequest(when: {di}),
            CodegenRequest(when: {nav}),
            SocketContribution.code(navSocket, const Fragment('x')),
          ],
        ),
      );
      final result = _validate([
        entry,
        TestModule('prov', providers: [RoleProvider.plain(service)]),
      ]);

      expect(_messages(result), [
        equals(
          'role:service: role:service lists the nav role in the condition of '
          'a contribution, but does not provide, require or use it.',
        ),
        equals('role:service: role:service puts code into the socket '
            'nav.observers, but does not provide, require or use the nav '
            'role.'),
      ]);
    });
  });

  group('a role that a module or the template of a role feeds', () {
    /// The data of [input], each as `<origin>: <value>`.
    List<String> dataOf(RoleHookInput<String> input) =>
        [for (final data in input.data) '${data.origin}: ${data.value}'];

    test(
        'takes data alone from a module or the template of a role that feeds '
        'it, and its module rules check the modules among them', () {
      final template = TestTemplate<String>();
      final bridges = TestRole<String>(
        'bridges',
        template: template,
        moduleRules: const [
          ModuleRule(id: 'bridges.count', description: 'Counts', check: _count),
        ],
      );
      final provider = TestProvider<String>(bridges);
      final theme = TestRole<NoDsl>(
        'theme',
        feeds: {bridges},
        template: TestTemplate<NoDsl>(
          contributions: [bridges.data('from theme')],
        ),
      );
      final home = TestModule(
        'home',
        feeds: {bridges},
        contributions: [bridges.data('from home')],
      );
      final material = TestModule(
        'material',
        providers: [RoleProvider.plain(theme)],
      );

      final result = _validate([
        entry,
        home,
        material,
        TestModule('riverpod', providers: [provider]),
      ]);

      // The rule of the role checks home, and nothing else speaks.
      expect(_messages(result), ['home: home has 1 data']);
      expect(result.hasErrors, isFalse);
      const fed = ['home: from home', 'role:theme: from theme'];
      expect(dataOf(template.validated.single), fed);
      expect(dataOf(provider.validated.single), fed);
      // Without a provider of the role, the data does not apply.
      expect(_validate([entry, home, material]).issues, isEmpty);
    });

    test(
        'gives a module or the template of a role that feeds it no '
        'condition, variable, socket, presence flag or step by hand of it', () {
      final sockets = <SocketRef>[];
      final bridges = TestRole<String>('bridges', sockets: sockets);
      final listeners =
          SocketRef<CodeSocket>.role(bridges, 'listeners', const CodeSocket());
      sockets.add(listeners);
      final chosen = ChoiceCondition(
        bridges,
        'the bridges are lazy',
        holdsFor: (choice) => choice == 'lazy',
        withoutRole: false,
      );
      final theme = TestRole<NoDsl>(
        'theme',
        feeds: {bridges},
        template: TestTemplate<NoDsl>(
          contributions: [
            bridges.data('from theme'),
            CodegenRequest(when: {bridges}),
          ],
        ),
      );

      final result = _validate([
        entry,
        TestModule('material', providers: [RoleProvider.plain(theme)]),
        TestModule(
          'home',
          feeds: {bridges},
          contributions: [
            bridges.data('from home'),
            CodegenRequest(when: {bridges}),
            BrickContribution(
              bundle('lazy', paths: ['lib/lazy.dart']),
              whenChosen: {chosen},
            ),
            BrickContribution(
              bundle(
                'home',
                files: {
                  'lib/home.dart': '{{#has_bridges}}a{{/has_bridges}}\n'
                      '{{{of_bridges}}}\n',
                },
              ),
              vars: {
                'of_bridges': RoleVar(bridges, present: 'a', absent: 'b'),
              },
            ),
            SocketContribution.code(listeners, const Fragment('listen();')),
            ManualStep(ManualStepId.role(bridges, 'key'), 'Add the key'),
          ],
        ),
      ]);

      expect(_messages(result), [
        equals(
          'home: home lists the bridges role in the condition of a '
          'contribution, but does not provide, require or use it.',
        ),
        equals(
          'home: home makes a contribution depend on what the bridges role '
          'chose (the bridges are lazy), but does not provide, require or '
          'use it.',
        ),
        equals(
          'home: The variable of_bridges of the brick home of home depends '
          'on the bridges role, but home does not provide, require or use '
          'it.',
        ),
        equals(
          'home: home puts code into the socket bridges.listeners, but does '
          'not provide, require or use the bridges role.',
        ),
        equals(
          'home: home lists the step by hand bridges.key of the bridges '
          'role, but does not provide, require or use it.',
        ),
        equals(
          'role:theme: role:theme lists the bridges role in the condition of '
          'a contribution, but does not provide, require or use it.',
        ),
        equals(
          'home: The section has_bridges in lib/home.dart:1 of home is the '
          'flag of the bridges role, which home does not provide, require or '
          'use, so the pipeline does not set it.',
        ),
      ]);
    });
  });

  group('conditions on what roles chose', () {
    final clock = TestRole<String>('clock', template: TestTemplate());
    final twelve = ChoiceCondition(
      clock,
      'the clock shows 12 hours',
      holdsFor: (choice) => choice == '12',
      withoutRole: false,
    );
    ChoiceCondition chose(Role role) => ChoiceCondition(
          role,
          'the ${role.id} role chose',
          holdsFor: (choice) => true,
          withoutRole: false,
        );

    test(
        'make no contribution apply less: validation checks it as one of '
        'every app that may have it', () {
      final template = TestTemplate<String>();
      final labels = TestRole<String>(
        'labels',
        template: template,
        moduleRules: const [
          ModuleRule(id: 'labels.count', description: 'Counts', check: _count),
        ],
      );
      final result = _validate([
        entry,
        TestModule(
          'face',
          uses: {clock, labels},
          contributions: [
            labels.data('noon', whenChosen: {twelve}),
            BrickContribution(
              bundle('dial', paths: ['lib/dial.dart']),
              whenChosen: {twelve},
            ),
          ],
        ),
        TestModule(
          'other',
          contributions: [
            BrickContribution(bundle('other', paths: ['lib/dial.dart'])),
          ],
        ),
        TestModule(
          'prov',
          providers: [RoleProvider.plain(clock), RoleProvider.plain(labels)],
        ),
      ]);

      expect(_messages(result), [
        equals(
          'other: Both face and other generate lib/dial.dart; every file has '
          'one brick.',
        ),
        'face: face has 1 data',
      ]);
      expect(template.validated.single.data.single.value, 'noon');
    });

    test('are of the roles of their contributor', () {
      final hidden = TestRole<String>('hidden', template: TestTemplate());
      final ofTemplate = <Contribution>[];
      final labels = TestRole<String>(
        'labels',
        uses: {clock},
        template: TestTemplate(contributions: ofTemplate),
      );
      ofTemplate.addAll([
        // The template of a role names its role and its visible roles.
        BrickContribution(
          bundle('own', paths: ['lib/own.dart']),
          whenChosen: {chose(labels)},
        ),
        BrickContribution(
          bundle('visible', paths: ['lib/visible.dart']),
          whenChosen: {twelve},
        ),
        BrickContribution(
          bundle('hidden', paths: ['lib/hidden.dart']),
          whenChosen: {chose(hidden)},
        ),
      ]);
      final result = _validate([
        entry,
        TestModule(
          'face',
          uses: {labels},
          contributions: [
            labels.data('noon', whenChosen: {twelve}),
            BrickContribution(
              bundle('dial', paths: ['lib/dial.dart']),
              whenChosen: {twelve},
            ),
          ],
        ),
        TestModule(
          'prov',
          providers: [
            RoleProvider.plain(clock),
            RoleProvider.plain(labels),
            RoleProvider.plain(hidden),
          ],
        ),
      ]);

      expect(_messages(result), [
        for (var i = 0; i < 2; i++)
          equals(
            'face: face makes a contribution depend on what the clock role '
            'chose (the clock shows 12 hours), but does not provide, require '
            'or use it.',
          ),
        equals(
          'role:labels: role:labels makes a contribution depend on what the '
          'hidden role chose (the hidden role chose), but does not provide, '
          'require or use it.',
        ),
      ]);
      expect(result.issues.first.hint, contains('uses of the module'));
    });

    test('of a role are not on its own data, which it chooses from', () {
      final result = _validate([
        entry,
        TestModule(
          'face',
          uses: {clock},
          contributions: [
            clock.data('noon', whenChosen: {twelve}),
            // A brick may depend on what a role of the module chose.
            BrickContribution(
              bundle('dial', paths: ['lib/dial.dart']),
              whenChosen: {twelve},
            ),
          ],
        ),
        TestModule('prov', providers: [RoleProvider.plain(clock)]),
      ]);

      expect(_messages(result), [
        equals(
          'face: face gives the clock role data that depends on what the '
          'clock role chose (the clock shows 12 hours), but the clock role '
          'chooses from its data.',
        ),
      ]);
      expect(result.issues.single.hint, contains('without the condition'));
    });

    test('on the data of roles may not form a cycle', () {
      final a = TestRole<String>('a', template: TestTemplate());
      final b = TestRole<String>('b', template: TestTemplate());
      final c = TestRole<String>('c', template: TestTemplate());
      final result = _validate([
        entry,
        TestModule(
          'face',
          uses: {a, b, c},
          contributions: [
            a.data('of a', whenChosen: {chose(b)}),
            c.data('of c', whenChosen: {chose(a)}),
          ],
        ),
        TestModule(
          'more',
          uses: {a, b},
          contributions: [
            b.data('of b', whenChosen: {chose(a)}),
          ],
        ),
        TestModule(
          'prov',
          providers: [
            RoleProvider.plain(a),
            RoleProvider.plain(b),
            RoleProvider.plain(c),
          ],
        ),
      ]);

      expect(_messages(result), [
        equals(
          'null: The roles cannot choose one after another, because the data '
          'of each depends on what the next one chose: a role → b role → a '
          'role. The data with these conditions comes from face, more.',
        ),
      ]);
      expect(result.hasErrors, isTrue);
      expect(result.issues.single.hint, 'Leave one of the conditions out.');

      // The order of the choices, which the data allows without the cycle.
      expect(
        _validate([
          entry,
          TestModule(
            'face',
            uses: {a, b, c},
            contributions: [
              a.data('of a', whenChosen: {chose(b)}),
              c.data('of c', whenChosen: {chose(a)}),
            ],
          ),
          TestModule(
            'prov',
            providers: [
              RoleProvider.plain(a),
              RoleProvider.plain(b),
              RoleProvider.plain(c),
            ],
          ),
        ]).issues,
        isEmpty,
      );
    });
  });

  group('bricks', () {
    test('without hooks, reserved variables or files outside the kind', () {
      const feature = ModuleKind(
        id: 'feature',
        label: 'Features',
        fileRoots: ['lib/features/<id>/'],
      );
      final result = _validate([
        entry,
        TestModule(
          'home',
          kind: feature,
          contributions: [
            BrickContribution(
              bundle(
                'home',
                paths: ['lib/features/home/a.dart', 'lib/core/home.dart'],
                hooks: true,
              ),
              vars: const {
                'app_name': 1,
                'smf_x': 1,
                'has_y': 1,
                'snakeCase': 1,
                'fine': 1,
              },
            ),
          ],
        ),
      ]);

      expect(_messages(result), [
        equals(
            'home: The brick home of home has mason hooks, which the pipeline '
            'does not run.'),
        equals('home: The brick home of home sets the variable app_name, which '
            'the pipeline sets itself.'),
        equals(
            'home: The brick home of home sets the variable smf_x, which the '
            'pipeline sets itself.'),
        equals(
            'home: The brick home of home sets the variable has_y, which the '
            'pipeline sets itself.'),
        equals(
            'home: The brick home of home sets the variable snakeCase, which '
            'the pipeline sets itself.'),
        equals(
            'home: The module home generates lib/core/home.dart, where modules '
            'of the feature kind may not.'),
      ]);
      expect(result.issues.last.path, 'lib/core/home.dart');
    });

    test('variables that mason would change are errors', () {
      final result = _validate([
        entry,
        TestModule(
          'home',
          contributions: [
            BrickContribution(
              bundle('home', paths: ['lib/a.dart']),
              vars: {
                'text': 'a\\\nb',
                'items': const ['fine', r'caf\é'],
                'map': const {'k': 'fine'},
                'number': 1,
                'lambda': (Object? context) => 'x',
                'object': Object(),
              },
            ),
          ],
        ),
      ]);

      expect(_messages(result), [
        equals(
          'home: The variable text of the brick home of home has a backslash '
          'before a line break or a non-ASCII character, which mason removes.',
        ),
        equals(
          'home: The variable items of the brick home of home has a '
          'backslash before a line break or a non-ASCII character, which '
          'mason removes.',
        ),
        equals(
          'home: The variable lambda of the brick home of home is not plain '
          'data: strings, numbers, booleans, and lists and maps of them.',
        ),
        equals(
          'home: The variable object of the brick home of home is not plain '
          'data: strings, numbers, booleans, and lists and maps of them.',
        ),
      ]);
    });

    test('a variable that depends on a role names a role of its contributor',
        () {
      final nav = TestRole<NoDsl>('nav');
      final other = TestRole<NoDsl>('other');
      // The template of a role may name the roles that its role uses.
      final shelf = TestRole<String>(
        'shelf',
        uses: {nav},
        template: TestTemplate<String>(
          contributions: [
            BrickContribution(
              bundle('shelf', paths: ['lib/shelf.dart']),
              vars: {
                'of_nav': RoleVar(nav, present: 'a', absent: 'b'),
                'of_other': RoleVar(other, present: 'a', absent: 'b'),
              },
            ),
          ],
        ),
      );
      final result = _validate([
        entry,
        TestModule('go', providers: [RoleProvider.plain(nav)]),
        TestModule('elsewhere', providers: [RoleProvider.plain(other)]),
        TestModule('store', providers: [RoleProvider.plain(shelf)]),
        TestModule(
          'home',
          uses: {nav},
          contributions: [
            BrickContribution(
              bundle('home', paths: ['lib/home.dart']),
              vars: {
                'of_nav': RoleVar(nav, present: 'a', absent: 'b'),
                'of_other': RoleVar(other, present: 'a', absent: 'b'),
                // A role open to all modules gives every module its
                // sockets and its presence flag, but a condition names
                // only a role that the module lists.
                'of_entry': const RoleVar(
                  appEntryRole,
                  present: 'a',
                  absent: 'b',
                ),
              },
            ),
          ],
        ),
      ]);

      expect(_messages(result), [
        equals(
          'home: The variable of_other of the brick home of home depends on '
          'the other role, but home does not provide, require or use it.',
        ),
        equals(
          'home: The variable of_entry of the brick home of home depends on '
          'the app entry role, but home does not provide, require or use it.',
        ),
        equals(
          'role:shelf: The variable of_other of the brick shelf of '
          'role:shelf depends on the other role, but role:shelf does not '
          'provide, require or use it.',
        ),
      ]);
      expect(
        result.issues.first.hint,
        'Add the role to the uses of the module.',
      );
    });

    test(
        'the values of a variable that depends on a role are code: fragments '
        'or strings', () {
      final nav = TestRole<NoDsl>('nav');
      const zeta = ImportRef('package:zeta/zeta.dart');
      final result = _validate([
        entry,
        TestModule(
          'home',
          uses: {nav},
          contributions: [
            BrickContribution(
              bundle('home', paths: ['lib/a.dart']),
              vars: {
                // Code: a fragment, or a string that needs no imports.
                'code': RoleVar(
                  nav,
                  present: const Fragment('Zeta()', imports: [zeta]),
                  absent: "'none'",
                ),
                'fragments': RoleVar(
                  nav,
                  present: const Fragment('a();'),
                  absent: const Fragment(''),
                ),
                'strings': RoleVar(nav, present: 'a();', absent: ''),
                'has_x': RoleVar(nav, present: 'a', absent: 'b'),
                'slash': RoleVar(
                  nav,
                  present: const Fragment('a\\\nb'),
                  absent: 'c',
                ),
                'accent': RoleVar(nav, present: 'c', absent: r'caf\é'),
                // Plain data that a template would test or iterate.
                'flag': RoleVar(nav, present: true, absent: false),
                'number': RoleVar(nav, present: 'a', absent: 1),
                'list': RoleVar(nav, present: const ['a'], absent: 'a'),
                'map': RoleVar(nav, present: 'a', absent: const {'k': 'v'}),
                'object': RoleVar(nav, present: Object(), absent: 'a'),
                'nested': RoleVar(
                  nav,
                  present: 'a',
                  absent: RoleVar(nav, present: 'a', absent: 'b'),
                ),
                'wrapper': RoleVar(
                  nav,
                  present: const Fragment.wrap('Wrap(child: ', ')'),
                  absent: '',
                ),
                'import': RoleVar(
                  nav,
                  present: '',
                  absent: const Fragment('x', imports: [ImportRef('z.dart')]),
                ),
                // Only the whole value of a variable depends on a role.
                'items': [RoleVar(nav, present: 'a', absent: 'b')],
              },
            ),
          ],
        ),
      ]);

      String notCode(String name, String state) =>
          'home: The value of the variable $name of the brick home of home '
          '$state the nav role is not code: give a fragment, or a string of '
          'code that needs no imports.';
      expect(_messages(result), [
        equals(
          'home: The brick home of home sets the variable has_x, which the '
          'pipeline sets itself.',
        ),
        equals(
          'home: The variable slash of the brick home of home has a backslash '
          'before a line break or a non-ASCII character, which mason removes.',
        ),
        equals(
          'home: The variable accent of the brick home of home has a '
          'backslash before a line break or a non-ASCII character, which '
          'mason removes.',
        ),
        equals(
          'home: The variable items of the brick home of home is not plain '
          'data: strings, numbers, booleans, and lists and maps of them.',
        ),
        notCode('flag', 'with'),
        notCode('flag', 'without'),
        notCode('number', 'without'),
        notCode('list', 'with'),
        notCode('map', 'without'),
        notCode('object', 'with'),
        notCode('nested', 'without'),
        equals(
          'home: The value of the variable wrapper of the brick home of home '
          'with the nav role is a Fragment.wrap, but a variable takes a '
          'Fragment of code.',
        ),
        startsWith(
          'home: The value of the variable import of the brick home of home '
          'without the nav role has an invalid import. The import "z.dart" '
          'must be a dart: or package: URI',
        ),
      ]);
    });

    test('files of one machine or build are errors', () {
      final result = _validate([
        entry,
        TestModule(
          'ios',
          contributions: [
            BrickContribution(
              bundle(
                'ios',
                paths: [
                  'ios/Runner.xcodeproj/xcuserdata/me.xcuserdatad/x.plist',
                  'lib/.DS_Store',
                  'ios/Pods/Manifest.lock',
                  'lib/{{name}}/.DS_Store',
                  'lib/ios.dart',
                ],
              ),
            ),
          ],
        ),
      ]);

      expect(_messages(result), [
        equals('ios: The brick ios of ios generates '
            'ios/Runner.xcodeproj/xcuserdata/me.xcuserdatad/x.plist, which '
            'holds the Xcode settings of one user.'),
        equals('ios: The brick ios of ios generates lib/.DS_Store, which is '
            'left behind by the operating system.'),
        equals('ios: The brick ios of ios generates ios/Pods/Manifest.lock, '
            'which is written when the pods of the app are installed.'),
      ]);
      expect(result.issues.first.path, startsWith('ios/Runner.xcodeproj/'));
      expect(result.issues.first.hint, 'Remove the file from the brick.');
    });

    test('paths with variables are left to the rendering', () {
      final result = _validate([
        entry,
        TestModule(
          'a',
          contributions: [
            BrickContribution(bundle('a', paths: ['lib/{{name}}.dart'])),
          ],
        ),
        TestModule(
          'b',
          contributions: [
            BrickContribution(bundle('b', paths: ['lib/{{name}}.dart'])),
          ],
        ),
      ]);

      expect(result.issues, isEmpty);
    });

    test('every file has one brick', () {
      final result = _validate([
        // Its brick generates lib/main.dart.
        scaffold(),
        TestModule(
          'other',
          contributions: [
            BrickContribution(bundle('b', paths: ['lib/main.dart'])),
            BrickContribution(bundle('c', paths: ['lib/c.dart'])),
            BrickContribution(bundle('d', paths: ['lib/c.dart'])),
          ],
        ),
      ]);

      expect(_messages(result), [
        equals(
          'other: Both scaffold and other generate lib/main.dart; every file '
          'has one brick.',
        ),
        equals(
          'other: Two bricks of other generate lib/c.dart; every file has one '
          'brick.',
        ),
      ]);
    });
  });

  test('preflight checks need snake_case ids unique for the module', () {
    final result = _validate([
      scaffold(
        contributions: const [
          Preflight([_Check('tool'), _Check('Bad')]),
          Preflight([_Check('tool')]),
        ],
      ),
      TestModule(
        'other',
        contributions: const [
          Preflight([_Check('tool')]),
        ],
      ),
    ]);

    expect(_messages(result), [
      contains('"Bad" of scaffold'),
      contains('"tool" of scaffold'),
    ]);
  });

  test('a post-generation step needs checks of its own module', () {
    final nav = TestRole<String>('nav');
    final result = _validate([
      scaffold(
        contributions: const [
          Preflight([_Check('tool')]),
          PostGenStep(ToolRef('tool'), ['a'], needs: ['tool']),
          PostGenStep(
            ToolRef('tool'),
            ['b'],
            description: 'Step b',
            needs: ['login'],
          ),
        ],
      ),
      TestModule(
        'other',
        uses: {nav},
        contributions: [
          const Preflight([_Check('login')]),
          // A check that does not apply is still one of the module.
          Preflight(const [_Check('late')], when: {nav}),
          const PostGenStep(ToolRef('x'), ['c'], needs: ['login', 'late']),
          const PostGenStep(ToolRef('x'), ['d'], needs: ['tool']),
        ],
      ),
    ]);

    expect(_messages(result), [
      equals('scaffold: The step Step b of scaffold needs the preflight check '
          '"login", which scaffold does not have.'),
      equals('other: The step x of other needs the preflight check "tool", '
          'which other does not have.'),
    ]);
  });

  group('the problems that a module finds in the app', () {
    test('are errors of the module, whatever they say of themselves', () {
      final result = _validate([
        entry,
        _Validating(
          'core',
          problems: const [
            SmfIssue('The org is refused.', hint: 'Use another.'),
            SmfIssue.warning(
              'The name is long.',
              code: 'other.long',
              origin: ModuleOrigin(ModuleId('other')),
              path: 'README.md',
            ),
          ],
        ),
      ]);

      expect(result.issues.map((issue) => '$issue'), [
        'error [core]: The org is refused. (Use another.)',
        'error [core] README.md: The name is long.',
      ]);
    });

    test('are an error of the module when its hook throws', () {
      final result = _validate([
        entry,
        _Validating('core', thrown: StateError('boom')),
      ]);

      expect(_messages(result), [
        'core: core failed to validate the app: Bad state: boom',
      ]);
    });

    test(
        'leave its contributions to the app, so that a module that builds on '
        'them has no problem of its own', () {
      const configure = PostGenStepId(ModuleId('core'), 'configure');
      final result = _validate([
        entry,
        _Validating(
          'core',
          problems: const [SmfIssue('The org is refused.')],
          contributions: const [
            PostGenStep(ToolRef('configure'), [], id: configure),
          ],
        ),
        TestModule(
          'crash',
          dependsOn: {'core'},
          contributions: const [
            PostGenStep(ToolRef('fix'), [], followUpOf: configure),
          ],
        ),
      ]);

      expect(_messages(result), ['core: The org is refused.']);
    });
  });

  group('steps that continue other steps', () {
    const configure = PostGenStepId(ModuleId('core'), 'configure');
    const fix = PostGenStepId(ModuleId('crash'), 'fix');

    /// The module core, with its step [configure], which runs the tool
    /// configure, and [more].
    TestModule core({List<Contribution> more = const []}) => TestModule(
          'core',
          contributions: [
            const PostGenStep(ToolRef('configure'), [], id: configure),
            ...more,
          ],
        );

    /// The tools of the steps that apply in [result], in their order.
    List<String> tools(ValidationResult result) => [
          for (final collected in result.postGenOrder.contributions)
            (collected.contribution as PostGenStep).tool.executable,
        ];

    test(
        'continue the steps of their module and of the modules that it '
        'depends on directly', () {
      final result = _validate([
        entry,
        core(
          more: const [
            PostGenStep(ToolRef('check'), [], followUpOf: configure),
          ],
        ),
        TestModule(
          'crash',
          dependsOn: {'core'},
          contributions: const [
            PostGenStep(ToolRef('fix'), [], id: fix, followUpOf: configure),
            PostGenStep(ToolRef('verify'), [], followUpOf: fix),
          ],
        ),
      ]);

      expect(result.issues, isEmpty);
      expect(tools(result), ['configure', 'check', 'fix', 'verify']);
    });

    test(
        'may not continue the steps of a module that their module does not '
        'depend on directly', () {
      final nav = TestRole<String>(
        'nav',
        template: TestTemplate(
          contributions: const [
            PostGenStep(ToolRef('t'), [], followUpOf: configure),
          ],
        ),
      );
      final result = _validate([
        entry,
        core(),
        TestModule('crash', dependsOn: {'core'}),
        TestModule(
          'other',
          contributions: const [
            PostGenStep(
              ToolRef('a'),
              [],
              description: 'Step a',
              followUpOf: configure,
            ),
          ],
        ),
        TestModule(
          'indirect',
          dependsOn: {'crash'},
          contributions: const [
            PostGenStep(ToolRef('b'), [], followUpOf: configure),
          ],
        ),
        TestModule('prov', providers: [RoleProvider.plain(nav)]),
      ]);

      expect(_messages(result), [
        equals(
          'other: The step Step a of other continues the step '
          'core.configure, but only core and the modules that depend on it '
          'directly may.',
        ),
        equals(
          'indirect: The step b of indirect continues the step '
          'core.configure, but only core and the modules that depend on it '
          'directly may.',
        ),
        equals(
          'role:nav: The step t of role:nav continues the step '
          'core.configure, but only core and the modules that depend on it '
          'directly may.',
        ),
      ]);
    });

    test('continue a step that the module whose step it is has', () {
      final result = _validate([
        entry,
        core(),
        TestModule(
          'crash',
          dependsOn: {'core'},
          contributions: const [
            PostGenStep(
              ToolRef('fix'),
              [],
              description: 'Fix',
              followUpOf: PostGenStepId(ModuleId('core'), 'deploy'),
            ),
            PostGenStep(
              ToolRef('check'),
              [],
              followUpOf: PostGenStepId(ModuleId('crash'), 'missing'),
            ),
          ],
        ),
      ]);

      expect(_messages(result), [
        equals(
          'crash: The step Fix of crash continues the step core.deploy, but '
          'core has no step with that id.',
        ),
        equals(
          'crash: The step check of crash continues the step crash.missing, '
          'but crash has no step with that id.',
        ),
      ]);
      expect(tools(result), ['configure']);
    });

    test(
        'do not apply when the step they continue does not, and need '
        'nothing of the run then', () {
      final nav = TestRole<String>('nav');
      final modules = [
        entry,
        TestModule(
          'core',
          uses: {nav},
          contributions: [
            PostGenStep(
              const ToolRef('configure'),
              const [],
              id: configure,
              when: {nav},
            ),
          ],
        ),
        TestModule(
          'crash',
          dependsOn: {'core'},
          contributions: const [
            PostGenStep(
              ToolRef('fix'),
              [],
              id: fix,
              followUpOf: configure,
              interactive: true,
            ),
            PostGenStep(ToolRef('check'), [], followUpOf: fix, external: true),
          ],
        ),
      ];
      final resolution = resolutionOf(modules);
      final result = validate(
        registry: ModuleRegistry(modules),
        resolution: resolution,
        collection: collect(resolution, testContext),
        context: testContext,
        run: (interactive: false, skipExternalSetup: true),
      );

      expect(result.issues, isEmpty);
      expect(result.postGenOrder.contributions, isEmpty);
    });

    test('have no conditions of their own', () {
      final nav = TestRole<String>('nav');
      final result = _validate([
        entry,
        TestModule(
          'core',
          uses: {nav},
          contributions: [
            PostGenStep(
              const ToolRef('configure'),
              const [],
              id: configure,
              when: {nav},
            ),
          ],
        ),
        TestModule(
          'crash',
          dependsOn: {'core'},
          uses: {nav},
          contributions: [
            const PostGenStep(ToolRef('fix'), [], followUpOf: configure),
            PostGenStep(
              const ToolRef('check'),
              const [],
              description: 'Check',
              followUpOf: configure,
              when: {nav},
            ),
          ],
        ),
      ]);

      expect(
        _messages(result).single,
        'crash: The step Check of crash continues another step, but has '
        'conditions of its own.',
      );
      expect(
        result.issues.single.hint,
        'A step that continues another applies whenever that step does.',
      );
    });

    test('need checks of their own module', () {
      final result = _validate([
        entry,
        core(
          more: const [
            Preflight([_Check('login')]),
          ],
        ),
        TestModule(
          'crash',
          dependsOn: {'core'},
          contributions: const [
            Preflight([_Check('tool')]),
            PostGenStep(
              ToolRef('fix'),
              [],
              followUpOf: configure,
              needs: ['tool'],
            ),
            PostGenStep(
              ToolRef('check'),
              [],
              description: 'Check',
              followUpOf: configure,
              needs: ['login'],
            ),
          ],
        ),
      ]);

      expect(
        _messages(result).single,
        'crash: The step Check of crash needs the preflight check "login", '
        'which crash does not have.',
      );
    });

    test('continue each other in a cycle, and would never run', () {
      const a = PostGenStepId(ModuleId('core'), 'a');
      const b = PostGenStepId(ModuleId('core'), 'b');
      const self = PostGenStepId(ModuleId('core'), 'self');
      final result = _validate([
        entry,
        core(
          more: const [
            PostGenStep(ToolRef('a'), [], id: a, followUpOf: b),
            PostGenStep(ToolRef('b'), [], id: b, followUpOf: a),
            PostGenStep(ToolRef('self'), [], id: self, followUpOf: self),
            // It continues a step of the cycle, but is not on it.
            PostGenStep(ToolRef('c'), [], followUpOf: a),
          ],
        ),
      ]);

      expect(_messages(result), [
        equals(
          'core: The steps core.a and core.b of core continue each other in a '
          'cycle, so none of them would run.',
        ),
        equals(
          'core: The step core.self of core continues itself, so it would '
          'never run.',
        ),
      ]);
      expect(tools(result), ['configure']);
    });
  });

  test(
      'a post-generation step has an id of its own module, which no other '
      'step has', () {
    const configure = PostGenStepId(ModuleId('core'), 'configure');
    final nav = TestRole<String>(
      'nav',
      template: TestTemplate(
        contributions: const [
          PostGenStep(
            ToolRef('t'),
            [],
            id: PostGenStepId(ModuleId('nav'), 'setup'),
          ),
        ],
      ),
    );
    final result = _validate([
      entry,
      TestModule(
        'core',
        contributions: const [
          PostGenStep(ToolRef('configure'), [], id: configure),
          PostGenStep(ToolRef('again'), [], id: configure),
        ],
      ),
      TestModule(
        'other',
        contributions: const [
          PostGenStep(ToolRef('mine'), [], description: 'Mine', id: configure),
        ],
      ),
      TestModule('prov', providers: [RoleProvider.plain(nav)]),
    ]);

    expect(_messages(result), [
      equals(
        'other: The step Mine of other has the id core.configure, but only '
        'core gives its steps the ids of core.',
      ),
      equals(
        'role:nav: The step t of role:nav has the id nav.setup, but only '
        'nav gives its steps the ids of nav.',
      ),
      equals(
        'core: Two steps of core have the id core.configure; a step '
        'continues the one step with its id.',
      ),
      equals(
        'other: Both core and other have a step with the id '
        'core.configure; a step continues the one step with its id.',
      ),
    ]);
  });

  test('kinds require and forbid data', () {
    final nav = TestRole<String>('nav');
    final feature = ModuleKind(
      id: 'feature',
      label: 'Features',
      requiredData: {nav},
    );
    final infra = ModuleKind(
      id: 'infra',
      label: 'Infrastructure',
      forbiddenData: {nav},
    );
    final result = _validate([
      entry,
      TestModule('home', kind: feature, uses: {nav}),
      TestModule(
        'sneaky',
        kind: infra,
        uses: {
          nav,
        },
        contributions: [
          nav.data('/x'),
        ],
      ),
    ]);

    expect(_messages(result), [
      equals(
          'home: The module home is of the feature kind, so it must contribute '
          'data to the nav role.'),
      equals('sneaky: The module sneaky is of the infra kind, so it must not '
          'contribute data to the nav role.'),
    ]);
  });

  group('packages of providers', () {
    final state = TestRole<String>('state');
    final nav = TestRole<String>('nav');
    const pinned = PubspecContribution.hosted('flutter_bloc', '^9.1.1');
    const taken = PubspecContribution.hosted('flutter_bloc', 'any');

    TestModule provider(
      String id,
      Role<Object> role, {
      Set<String> dependsOn = const {},
      List<Contribution> contributions = const [],
    }) =>
        TestModule(
          id,
          dependsOn: dependsOn,
          providers: [RoleProvider.plain(role)],
          contributions: contributions,
        );

    /// Validates an app of [modules], all requested, in which the module
    /// named by a key of [variants] has its variant for the provider of the
    /// value.
    ValidationResult validateWith(
      List<SmfModule> modules, {
      Map<String, String> variants = const {},
    }) {
      final resolution = Resolution([
        for (final module in modules)
          ResolvedModule(
            module,
            const Requested(),
            variant: switch (variants[module.descriptor.id.value]) {
              final id? => ModuleId(id),
              null => null,
            },
          ),
      ]);
      return validate(
        registry: ModuleRegistry(modules),
        resolution: resolution,
        collection: collect(resolution, testContext),
        context: testContext,
      );
    }

    test('a module takes one in its variant for it or by depending on it', () {
      final base = TestRole<String>('base');
      final theme = TestRole<String>('theme');
      final result = validateWith(
        [
          entry,
          provider('bloc', state, contributions: const [pinned]),
          TestModule(
            'feature',
            variants: Variants(
              role: state,
              byProvider: {
                const ModuleId('bloc'): (_) => const [taken],
              },
            ),
          ),
          TestModule('direct', dependsOn: {'bloc'}, contributions: [taken]),
          TestModule(
            'through',
            dependsOn: {'direct'},
            contributions: const [
              PubspecContribution.hosted('flutter_bloc', '^9.1.0', dev: true),
            ],
          ),
          // A variant for a provider that depends on the provider of the
          // package.
          provider(
            'router_base',
            base,
            contributions: const [
              PubspecContribution.hosted('router_lib', '^1.0.0'),
            ],
          ),
          provider('auto', nav, dependsOn: {'router_base'}),
          TestModule(
            'page',
            variants: Variants(
              role: nav,
              byProvider: {
                const ModuleId('auto'): (_) => const [
                      PubspecContribution.hosted('router_lib', 'any'),
                    ],
              },
            ),
          ),
          // A provider whose variant for bloc has a constraint of its own:
          // a variant brings nothing, so the package stays of bloc.
          TestModule(
            'styles',
            providers: [RoleProvider.plain(theme)],
            variants: Variants(
              role: state,
              byProvider: {
                const ModuleId('bloc'): (_) => const [
                      PubspecContribution.hosted('flutter_bloc', '^9.1.0'),
                    ],
              },
            ),
          ),
        ],
        variants: {'feature': 'bloc', 'page': 'auto', 'styles': 'bloc'},
      );

      expect(result.issues, isEmpty);
    });

    test('any other module that contributes one is at fault', () {
      final absent = TestRole<String>('absent');
      final result = validateWith(
        [
          entry,
          provider('bloc', state, contributions: const [pinned]),
          provider('go', nav),
          TestModule('rogue', contributions: [taken]),
          // With a constraint of its own, as a dev dependency, and in a
          // contribution that does not apply in the app.
          TestModule(
            'pinned',
            uses: {absent},
            contributions: [
              PubspecContribution.hosted(
                'flutter_bloc',
                '^9.1.1',
                dev: true,
                when: {absent},
              ),
            ],
          ),
          // Twice, as a dependency and as a dev dependency: one problem.
          TestModule(
            'twice',
            contributions: const [
              taken,
              PubspecContribution.hosted('flutter_bloc', 'any', dev: true),
            ],
          ),
          // In its variant for another provider.
          TestModule(
            'page',
            variants: Variants(
              role: nav,
              byProvider: {
                const ModuleId('go'): (_) => const [taken],
              },
            ),
          ),
          // Outside its variant for the provider.
          TestModule(
            'feature',
            variants: Variants(
              role: state,
              byProvider: {
                const ModuleId('bloc'): (_) => const [taken],
              },
            ),
            contributions: [taken],
          ),
        ],
        variants: {'page': 'go', 'feature': 'bloc'},
      );

      String problem(String origin, String module) =>
          '$origin: $origin contributes flutter_bloc, a package of bloc, '
          'which provides the state role, but $module neither has a variant '
          'for it nor depends on it.';
      expect(_messages(result), [
        problem('rogue', 'rogue'),
        problem('pinned', 'pinned'),
        problem('twice', 'twice'),
        problem('page (go)', 'page'),
        equals(
          'feature: feature contributes flutter_bloc, a package of bloc, '
          'which provides the state role, outside its variant for bloc.',
        ),
      ]);
      expect(
        result.issues.first.hint,
        'A module takes the package of a provider of a role only in its '
        'variant for the provider, with the constraint any, or by depending '
        'on the provider.',
      );
      expect(
        result.issues[3].origin,
        const ModuleOrigin(ModuleId('page'), variant: ModuleId('go')),
      );
      expect(
        result.issues.last.hint,
        'Contribute flutter_bloc in the variant of feature for bloc, with the '
        'constraint any.',
      );
      expect(
        result.issues.last.origin,
        const ModuleOrigin(ModuleId('feature')),
      );
    });

    test('packages that no provider of a role brings are shared', () {
      final result = validateWith([
        entry,
        provider(
          'go',
          nav,
          contributions: const [
            PubspecContribution.hosted('collection', 'any'),
            PubspecContribution.sdk('flutter_localizations'),
          ],
        ),
        TestModule(
          'a',
          contributions: const [
            PubspecContribution.hosted('collection', 'any'),
            PubspecContribution.hosted('json_annotation', '^4.9.0'),
            PubspecContribution.sdk('flutter_localizations'),
          ],
        ),
        TestModule(
          'b',
          contributions: const [
            PubspecContribution.hosted('json_annotation', '^4.9.0'),
          ],
        ),
      ]);

      expect(result.issues, isEmpty);
    });

    test('a provider that repeats a package of its dependency does not own it',
        () {
      final tracking = TestRole<String>(
        'tracking',
        cardinality: RoleCardinality.many,
      );
      final crashes = TestRole<String>(
        'crashes',
        cardinality: RoleCardinality.many,
      );
      const core = PubspecContribution.hosted('firebase_core', '^4.15.0');
      final result = validateWith([
        entry,
        TestModule('firebase', contributions: const [core]),
        provider(
          'analytics',
          tracking,
          dependsOn: {'firebase'},
          contributions: const [core],
        ),
        provider(
          'crash',
          crashes,
          dependsOn: {'firebase'},
          contributions: const [core],
        ),
      ]);

      expect(result.issues, isEmpty);
    });

    test('two providers that bring a package take it from each other', () {
      const shared = PubspecContribution.hosted('shared_lib', '^1.0.0');
      const user = PubspecContribution.hosted('shared_lib', 'any');
      final result = validateWith([
        entry,
        provider('bloc', state, contributions: const [shared]),
        provider('go', nav, contributions: const [shared]),
        TestModule('user', contributions: const [user]),
        // Depends on one of the two: enough.
        TestModule('near', dependsOn: {'go'}, contributions: const [user]),
      ]);

      expect(_messages(result), [
        equals(
          'bloc: bloc contributes shared_lib, a package of go, which provides '
          'the nav role, but bloc neither has a variant for it nor depends on '
          'it.',
        ),
        equals(
          'go: go contributes shared_lib, a package of bloc, which provides '
          'the state role, but go neither has a variant for it nor depends on '
          'it.',
        ),
        equals(
          'user: user contributes shared_lib, a package of bloc, which '
          'provides the state role, and of go, which provides the nav role, '
          'but user '
          'neither has a variant for any of them nor depends on any of them.',
        ),
      ]);

      // Once one depends on the other, the package is of the other alone.
      expect(
        validateWith([
          entry,
          provider('bloc', state, contributions: const [shared]),
          provider(
            'go',
            nav,
            dependsOn: {'bloc'},
            contributions: const [shared],
          ),
          TestModule('user', dependsOn: {'go'}, contributions: const [user]),
        ]).issues,
        isEmpty,
      );
    });

    test('names every role of a provider', () {
      final result = validateWith([
        entry,
        TestModule(
          'kit',
          providers: [
            RoleProvider.plain(state),
            RoleProvider.plain(nav),
            RoleProvider.plain(TestRole<String>('theme')),
          ],
          contributions: const [pinned],
        ),
        TestModule('rogue', contributions: [taken]),
      ]);

      expect(
        result.issues.single.message,
        'rogue contributes flutter_bloc, a package of kit, which provides the '
        'state role, the nav role and the theme role, but rogue neither has a '
        'variant for it nor depends on it.',
      );
    });
  });

  test('the app may not be named like a dependency', () {
    final registry = ModuleRegistry([
      scaffold(
        contributions: const [PubspecContribution.hosted('my_app', 'any')],
      ),
    ]);
    final resolution = resolutionOf(registry.modules);

    final result = validate(
      registry: registry,
      resolution: resolution,
      collection: collect(resolution, testContext),
      context: testContext,
    );

    expect(
      result.issues.single.message,
      'The app is named my_app, like its dependency from scaffold, and a '
      'package cannot depend on itself.',
    );
    expect(result.issues.single.origin, isNull);
  });

  test('the pubspec needs a Dart SDK constraint', () {
    final result = _validate([
      TestModule(
        'bare',
        kind: ModuleKinds.scaffold,
        providers: [const RoleProvider.plain(appEntryRole)],
        contributions: [
          AppEntryRole.iosDeploymentTarget.value('13.0'),
          BrickContribution(
            bundle('ios', files: {'ios/Podfile': "platform :ios, '$_ios'"}),
          ),
          _root(),
        ],
      ),
    ]);

    expect(
      result.issues.single.message,
      'No module sets the Dart SDK constraint of the app, which pub needs in '
      'every pubspec.yaml.',
    );
    expect(result.issues.single.origin, isNull);
  });

  test('a section of the pubspec with entries needs its tag', () {
    BrickContribution pubspec(String text) =>
        BrickContribution(bundle('app', files: {'pubspec.yaml': text}));
    const withoutFlutter = 'name: app\n'
        '{{{smf_pubspec_environment}}}\n'
        '{{{smf_pubspec_dependencies}}}\n'
        '{{{smf_pubspec_dev_dependencies}}}\n';

    final podfile = BrickContribution(
      bundle('ios', files: {'ios/Podfile': "platform :ios, '$_ios'"}),
    );
    final root = _root();
    expect(
      _messages(
        _validate([
          scaffold(
            bricks: false,
            contributions: [
              pubspec(withoutFlutter),
              podfile,
              root,
              const PubspecContribution.flutter(assets: ['assets/']),
            ],
          ),
        ]),
      ),
      [
        equals(
          'scaffold: The pubspec.yaml of scaffold has no tag '
          'smf_pubspec_flutter, so that section of the pubspec would be '
          'lost.',
        ),
      ],
    );
    expect(
      _validate([
        scaffold(
          bricks: false,
          contributions: [pubspec(withoutFlutter), podfile, root],
        ),
      ]).issues,
      isEmpty,
    );
  });

  test('the outputs of code generation are Dart files inside the app', () {
    String problem(String output) =>
        'scaffold: The output $output of the code generation of scaffold is '
        'not the path of a Dart file inside the app, such as '
        'lib/core/di/dependencies.config.dart.';

    expect(
      _messages(
        _validate([
          scaffold(
            contributions: const [
              CodegenRequest(
                outputs: [
                  'lib/di.config.dart',
                  '../outside.dart',
                  'lib/notes.txt',
                  r'lib\win.dart',
                ],
              ),
            ],
          ),
        ]),
      ),
      [
        problem('../outside.dart'),
        problem('lib/notes.txt'),
        problem(r'lib\win.dart'),
      ],
    );
  });

  test('code generation adds build_runner to the dev dependencies', () {
    final result = _validate([
      scaffold(
        contributions: const [
          CodegenRequest(),
          PubspecContribution.hosted('json_serializable', '^6.9.0', dev: true),
        ],
      ),
    ]);
    final without = _validate([entry]);

    expect(result.issues, isEmpty);
    final builder = result.pubspec.devDependencies['build_runner']!;
    expect(builder.constraintText, '^2.10.0');
    expect(builder.origins, [const PipelineOrigin()]);
    expect(without.pubspec.devDependencies, isNot(contains('build_runner')));

    // A module that needs an older build_runner is at fault.
    final older = _validate([
      scaffold(
        contributions: const [
          CodegenRequest(),
          PubspecContribution.hosted(
            'build_runner',
            '>=2.4.0 <2.10.0',
            dev: true,
          ),
        ],
      ),
    ]);
    expect(older.issues.single.message, contains('have no version in common'));
    expect(
      older.issues.single.origin,
      const ModuleOrigin(ModuleId('scaffold')),
    );
  });

  test('a constraint that is not one is reported once, by the merge', () {
    final result = _validate([
      entry,
      TestModule(
        'store',
        contributions: const [PubspecContribution.hosted('y', 'not a version')],
      ),
    ]);

    expect(_messages(result), [
      'store: The constraint "not a version" of y is invalid.',
    ]);
  });

  test('pubspec problems are reported', () {
    final result = _validate([
      scaffold(
        contributions: const [
          PubspecContribution.hosted('x', '^1.0.0'),
          PubspecContribution.hosted('x', '^2.0.0'),
        ],
      ),
    ]);

    expect(result.issues.single.message, contains('no version in common'));
  });

  test('two default flavors are a problem of the later module', () {
    final result = _validate([
      entry,
      TestModule(
        'second',
        contributions: const [PubspecContribution.flutter(defaultFlavor: 'b')],
      ),
    ]);

    expect(result.issues.single.origin, const ModuleOrigin(ModuleId('second')));
    expect(
      result.issues.single.message,
      'The default flavors "dev" (from scaffold) and "b" (from second) differ.',
    );
  });

  group('hooks', () {
    test('runs the template, providers and module rules of present roles', () {
      final template = TestTemplate<String>(
        issues: const [SmfIssue('template says no')],
      );
      final hooked = TestRole<String>(
        'hooked',
        template: template,
        moduleRules: const [
          ModuleRule(id: 'hooked.count', description: 'Counts', check: _count),
        ],
      );
      final provider = TestProvider<String>(
        hooked,
        issues: const [
          SmfIssue.warning('provider says maybe', code: 'hooked.maybe'),
        ],
      );
      final result = _validate([
        entry,
        TestModule(
          'home',
          requires: {
            hooked,
          },
          contributions: [
            hooked.data('from home'),
          ],
        ),
        TestModule('prov', providers: [provider]),
      ]);

      expect(_messages(result), [
        'role:hooked: template says no',
        'prov: provider says maybe',
        'home: home has 1 data',
      ]);
      expect(result.issues[1].isError, isFalse);
      // The pipeline gives a warning the origin of its check, and keeps its
      // code.
      expect(result.issues[1].code, 'hooked.maybe');
      expect(result.issues[2].code, 'hooked.count');
      expect(template.validated.single.data.single.value, 'from home');
      expect(provider.validated.single.data.single.value, 'from home');
    });

    test(
        'a warning of a hook or a rule with a code of another role, or of '
        'another form, or about the machine, is an error of its owner', () {
      final role = TestRole<String>(
        'hooked',
        template: TestTemplate<String>(
          issues: const [
            SmfIssue.warning('Fine.', code: 'hooked.fine'),
            SmfIssue.warning('Borrowed.', code: 'router.no_start'),
            SmfIssue.warning('Shouting.', code: 'hooked.Loud'),
            SmfIssue.warning('Bare.', code: 'hooked'),
            SmfIssue.machineWarning('No tool.'),
          ],
        ),
        moduleRules: const [
          ModuleRule(id: 'hooked.wrong', description: '', check: _wrongCode),
        ],
      );
      final result = _validate([
        entry,
        TestModule('home', requires: {role}, contributions: [role.data('x')]),
        TestModule('prov', providers: [RoleProvider.plain(role)]),
      ]);

      const code = 'A code of the hooked role is hooked.<name>, with a name '
          'in lower snake_case.';
      expect(
        [for (final issue in result.issues) '$issue'],
        [
          'warning [role:hooked] hooked.fine: Fine.',
          equals(
            'error [role:hooked]: The template of the hooked role reported a '
            'warning with the code "router.no_start", which is not a code of '
            'the hooked role: Borrowed. ($code)',
          ),
          equals(
            'error [role:hooked]: The template of the hooked role reported a '
            'warning with the code "hooked.Loud", which is not a code of the '
            'hooked role: Shouting. ($code)',
          ),
          equals(
            'error [role:hooked]: The template of the hooked role reported a '
            'warning with the code "hooked", which is not a code of the '
            'hooked role: Bare. ($code)',
          ),
          equals(
            'error [role:hooked]: The template of the hooked role reported a '
            'warning about the machine, which only the preflight checks of '
            'the pipeline report: No tool. (Report a warning about what the '
            'app is made of, with a code of the hooked role.)',
          ),
          // The error is of the module whose rule ran, as when the rule
          // throws, though the warning names another origin.
          equals(
            'error [home]: A check of home reported a warning with the code '
            '"other.thing", which is not a code of the hooked role: Not '
            'mine. ($code)',
          ),
        ],
      );
    });

    test('a hook that throws is an issue of its owner', () {
      final role = TestRole<String>('broken');
      final result = _validate([
        entry,
        TestModule('prov', providers: [_ThrowingProvider(role)]),
      ]);

      expect(
        _messages(result).single,
        startsWith('prov: A check of prov failed: Bad state: hook broke'),
      );
    });
  });

  test('a step that cannot run must be skippable', () {
    const d = PostGenStepId(ModuleId('scaffold'), 'd');
    final modules = [
      scaffold(
        contributions: const [
          PostGenStep(ToolRef('a'), [], interactive: true),
          PostGenStep(ToolRef('b'), [], external: true, description: 'Log in'),
          PostGenStep(ToolRef('c'), [], interactive: true, skippable: true),
          PostGenStep(ToolRef('d'), [], id: d, skippable: true),
        ],
      ),
      // Steps that continue a step of the module that they depend on.
      TestModule(
        'other',
        dependsOn: {'scaffold'},
        contributions: const [
          PostGenStep(
            ToolRef('e'),
            [],
            followUpOf: d,
            external: true,
            skippable: true,
          ),
          PostGenStep(ToolRef('f'), [], followUpOf: d, interactive: true),
        ],
      ),
    ];
    final registry = ModuleRegistry(modules);
    final resolution = resolutionOf(modules);
    ValidationResult run({required bool interactive, bool skip = false}) =>
        validate(
          registry: registry,
          resolution: resolution,
          collection: collect(resolution, testContext),
          context: testContext,
          run: (interactive: interactive, skipExternalSetup: skip),
        );

    expect(run(interactive: true).issues, isEmpty);
    expect(
      run(interactive: false, skip: true).issues.map((i) => i.message),
      [
        equals(
          'The step a of scaffold cannot run without a terminal, and the app '
          'is not complete without it.',
        ),
        equals(
          'The step Log in of scaffold cannot run with --skip-external-setup, '
          'and the app is not complete without it.',
        ),
        // A step that continues another too, of its own module.
        equals(
          'The step f of other cannot run without a terminal, and the app is '
          'not complete without it.',
        ),
      ],
    );
  });

  test('a step with a notice must be skippable', () {
    const d = PostGenStepId(ModuleId('scaffold'), 'd');
    final nav = TestRole<String>('nav');
    final result = _validate([
      scaffold(
        contributions: const [
          PostGenStep(ToolRef('a'), [], notice: 'It changes the project.'),
          PostGenStep(
            ToolRef('b'),
            [],
            notice: 'It changes the project.',
            skippable: true,
          ),
          PostGenStep(ToolRef('c'), []),
          PostGenStep(ToolRef('d'), [], id: d),
        ],
      ),
      TestModule(
        'other',
        dependsOn: {'scaffold'},
        uses: {nav},
        contributions: [
          // Steps that continue a step of the module that they depend on.
          const PostGenStep(
            ToolRef('e'),
            [],
            followUpOf: d,
            description: 'Enable',
            notice: 'It registers an app.',
          ),
          const PostGenStep(
            ToolRef('f'),
            [],
            followUpOf: d,
            notice: 'It registers an app.',
            skippable: true,
          ),
          // A step that does not apply to the app.
          PostGenStep(
            const ToolRef('g'),
            const [],
            notice: 'It registers an app.',
            when: {nav},
          ),
        ],
      ),
    ]);

    expect(_messages(result), [
      equals(
        'scaffold: The step a of scaffold has a notice, so it runs only once '
        'the user agreed to it, but the app is not complete without it.',
      ),
      equals(
        'other: The step Enable of other has a notice, so it runs only once '
        'the user agreed to it, but the app is not complete without it.',
      ),
      equals(
        'other: The step g of other has a notice, so it runs only once the '
        'user agreed to it, but the app is not complete without it.',
      ),
    ]);
    expect(
      result.issues.map((issue) => issue.hint).toSet().single,
      'Make the step skippable, or tell what it does in its description.',
    );
  });

  test('the notice of a step is one line of text', () {
    const d = PostGenStepId(ModuleId('scaffold'), 'd');
    PostGenStep step(String tool, String notice, {PostGenStepId? of}) =>
        PostGenStep(
          ToolRef(tool),
          const [],
          followUpOf: of,
          notice: notice,
          skippable: true,
        );
    final result = _validate([
      scaffold(
        contributions: [
          const PostGenStep(ToolRef('d'), [], id: d),
          step('fine', 'It registers an app. See the console.'),
          step('empty', ''),
          step('blank', ' \t'),
          step('two', 'It registers an app.\nSee the console.'),
          step('windows', 'It registers an app.\r\nSee the console.'),
          step('return', 'It registers an app.\rSee the console.'),
          // Only a line break, which is no text either.
          step('break', '\n'),
        ],
      ),
      TestModule(
        'other',
        dependsOn: {'scaffold'},
        contributions: [
          // Steps that continue a step of the module that they depend on.
          step('e', '', of: d),
          step('f', 'It registers an app.\nSee the console.', of: d),
          step('g', 'It registers an app.', of: d),
        ],
      ),
    ]);

    String blank(String step, String module) =>
        '$module: The notice of the step $step of $module is blank, but the '
        'user is asked to agree to what it tells.';
    String broken(String step, String module) =>
        '$module: The notice of the step $step of $module has a line break, '
        'but it goes into the question about the step, which is one line.';
    expect(_messages(result), [
      blank('empty', 'scaffold'),
      blank('blank', 'scaffold'),
      broken('two', 'scaffold'),
      broken('windows', 'scaffold'),
      broken('return', 'scaffold'),
      blank('break', 'scaffold'),
      blank('e', 'other'),
      broken('f', 'other'),
    ]);
    expect(
      {
        for (final issue in result.issues)
          issue.message.contains('is blank') ? 'blank' : 'broken': issue.hint,
      },
      {
        'blank': 'Leave the notice out, or tell what the user has to know '
            'before the step runs.',
        'broken': 'Write the notice on one line: it is also printed after '
            'the command of a step that is left for later, and under the '
            'command by --explain.',
      },
    );
  });

  group('sockets', () {
    test('code for a socket without a tag is an error of its owner', () {
      final sockets = <SocketRef>[];
      final nav = TestRole<NoDsl>('tabs', sockets: sockets);
      final observers = SocketRef<FactoryListSocket>.role(
        nav,
        'observers',
        const FactoryListSocket(),
      );
      sockets.add(observers);
      const hook = SocketRef<CodeSocket>.module(
        ModuleId('parent'),
        'hook',
        CodeSocket(),
      );

      expect(
        _messages(
          _validate([
            entry,
            TestModule('go', providers: [RoleProvider.plain(nav)]),
            TestModule('parent', sockets: const [hook]),
            TestModule(
              'child',
              dependsOn: {'parent'},
              uses: {nav},
              contributions: [
                SocketContribution.item(
                  observers,
                  const Fragment('() => Watcher()'),
                ),
                const SocketContribution.code(hook, Fragment('a();')),
              ],
            ),
          ]),
        ),
        [
          equals(
            'go: child contributes to the socket tabs.observers, but no '
            'template of the app has its tag smf_tabs__observers, so what '
            'they contribute would be lost.',
          ),
          equals(
            'parent: child contributes to the socket parent.hook, but no '
            'template of the app has its tag smf_parent__hook, so what they '
            'contribute would be lost.',
          ),
        ],
      );
    });

    test(
        'a pattern of .gitignore is an error of the provider of the app '
        'entry whose .gitignore lacks the tag of the socket', () {
      final store = TestModule(
        'store',
        contributions: [
          AppEntryRole.gitignore.entry('/store/', 'What the store keeps'),
        ],
      );
      final withoutTag = {...entryFiles}..remove(AppEntryRole.gitignoreFile);

      expect(
        _messages(
          _validate([
            scaffold(
              bricks: false,
              contributions: [
                BrickContribution(bundle('entry', files: withoutTag)),
                fallbackBrick(),
              ],
            ),
            store,
          ]),
        ),
        [
          equals(
            'scaffold: store contributes to the socket app_entry.gitignore, '
            'but no template of the app has its tag smf_app_entry__gitignore, '
            'so what they contribute would be lost.',
          ),
        ],
      );
      // Every module may contribute a pattern, since the role is open to
      // all, and a provider with the tag takes it.
      expect(_validate([entry, store]).issues, isEmpty);
    });

    test('a required value of a module is an error of the module', () {
      const version = SocketRef<ValueSocket<String>>.module(
        ModuleId('lib_x'),
        'version',
        ValueSocket(policy: MaxPolicy(), renderer: _asIs, required: true),
      );

      expect(
        _messages(
          _validate([
            entry,
            TestModule('lib_x', sockets: const [version]),
          ]),
        ),
        [
          equals(
            'lib_x: The socket lib_x.version needs a value, but nothing '
            'contributes one; the module lib_x contributes its base value.',
          ),
        ],
      );
    });

    test(
        'a required value that nothing contributes is an error of the '
        'provider', () {
      final result = _validate([
        TestModule(
          'bare',
          kind: ModuleKinds.scaffold,
          providers: [const RoleProvider.plain(appEntryRole)],
          contributions: [
            const PubspecContribution.environment(sdk: '^3.8.1'),
            _root(),
          ],
        ),
      ]);

      expect(
        _messages(result).single,
        'bare: The ${AppEntryRole.iosDeploymentTarget} needs a value, but '
        'nothing contributes one; the provider of the app entry role '
        'contributes '
        'its base value.',
      );
      expect(result.hasErrors, isTrue);
    });

    test('are ordered, and conflicts name their contributors', () {
      final result = _validate([
        entry,
        TestModule(
          'a',
          contributions: [
            AppEntryRole.iosDeploymentTarget.value('13.0'),
            AppEntryRole.infoPlist.entry(
              'Name',
              const PlistString('A'),
            ),
          ],
        ),
        TestModule(
          'b',
          contributions: [
            AppEntryRole.iosDeploymentTarget.value('15.0'),
            AppEntryRole.infoPlist.entry(
              'Name',
              const PlistString('B'),
            ),
          ],
        ),
      ]);

      expect(
        result.socketOrders[AppEntryRole.iosDeploymentTarget]!.contributions
            .map((c) => '${c.origin}'),
        ['a', 'b', 'scaffold'],
      );
      expect(result.issues.single.origin, const ModuleOrigin(ModuleId('b')));
      expect(result.issues.single.message, contains('from a and b'));
    });

    test('invalid contributions are reported once and not rendered', () {
      final result = _validate([
        scaffold(
          contributions: [
            AppEntryRole.iosDeploymentTarget.value('not a version'),
          ],
        ),
      ]);

      expect(result.issues.single.message, contains('cannot be compared'));
    });

    test('text that mason would change once joined is an error', () {
      final result = _validate([
        scaffold(
          contributions: [
            const SocketContribution.code(
              AppEntryRole.bootstrapLate,
              Fragment(r'a \\'),
            ),
            const SocketContribution.code(
              AppEntryRole.bootstrapLate,
              Fragment('b'),
            ),
          ],
        ),
      ]);

      expect(
        result.issues.single.message,
        contains('socket app_entry.bootstrap_late cannot be rendered'),
      );
    });

    test('edges both ways between two modules are no cycle', () {
      final x = TestRole<NoDsl>('x');
      final y = TestRole<NoDsl>('y');
      final result = _validate([
        entry,
        TestModule(
          'a',
          requires: {x},
          providers: [RoleProvider.plain(y)],
          contributions: [
            const SocketContribution.code(
              AppEntryRole.bootstrapLate,
              Fragment('a();'),
            ),
            const PostGenStep(ToolRef('a'), []),
          ],
        ),
        TestModule(
          'b',
          requires: {y},
          providers: [RoleProvider.plain(x)],
          contributions: [
            const SocketContribution.code(
              AppEntryRole.bootstrapLate,
              Fragment('b();'),
            ),
            const PostGenStep(ToolRef('b'), []),
          ],
        ),
      ]);

      // Edges both ways cancel out, so two modules never form a cycle.
      expect(result.issues, isEmpty);
      expect(
        result.postGenOrder.contributions.map((c) => '${c.origin}'),
        ['a', 'b'],
      );
    });

    test(
        'a cycle among the contributors of a socket that does not follow '
        'the order edges is no issue', () {
      final result = _validate(_notesOnACycle());

      expect(_messages(result), isEmpty);
      final order = result.socketOrders[AppEntryRole.agentSections]!;
      expect(
        [for (final collected in order.contributions) '${collected.origin}'],
        [
          'material_theme',
          'material_theme',
          'role:app_entry',
          'role:nav',
          'role:nav',
        ],
      );
      expect(order.edges, isEmpty);
      expect(order.cycle, isEmpty);
    });

    test('a cycle of three is reported for sockets and steps', () {
      final x = TestRole<NoDsl>('x');
      final y = TestRole<NoDsl>('y');
      final z = TestRole<NoDsl>('z');
      List<Contribution> both(String name) => [
            SocketContribution.code(
              AppEntryRole.bootstrapLate,
              Fragment('$name();'),
            ),
            PostGenStep(ToolRef(name), const []),
          ];
      final result = _validate([
        entry,
        TestModule(
          'a',
          requires: {x},
          providers: [RoleProvider.plain(z)],
          contributions: both('a'),
        ),
        TestModule(
          'b',
          requires: {y},
          providers: [RoleProvider.plain(x)],
          contributions: both('b'),
        ),
        TestModule(
          'c',
          requires: {z},
          providers: [RoleProvider.plain(y)],
          contributions: both('c'),
        ),
      ]);

      expect(result.issues, hasLength(2));
      expect(result.issues.first.message, contains('socket app_entry'));
      expect(result.issues.last.message, contains('post-generation steps'));
    });
  });
}

/// An app whose notes for coding agents are under conditions that put their
/// contributors on a cycle of order edges: the template of the role `nav`
/// has a note for an app with a theme, the provider of the theme has one
/// for an app with a settings screen, and the module of the settings
/// screen requires `nav`.
List<SmfModule> _notesOnACycle() {
  final theme = TestRole<NoDsl>('theme');
  // Not the ids of the real roles, which every registry has: the app entry
  // uses the router, which brings the settings screen with the roles that
  // it uses.
  final settingsScreen = TestRole<NoDsl>('options_screen');
  final nav = TestRole<NoDsl>(
    'nav',
    uses: {theme},
    template: TestTemplate(
      contributions: [
        AppEntryRole.agentSections.entry(
          'Nav',
          AgentNote.ofRole('Navigate with the router.'),
        ),
        AppEntryRole.agentSections.entry(
          'Nav',
          AgentNote.ofRole('A route takes its colors from the theme.'),
          when: {theme},
        ),
      ],
    ),
  );
  return [
    scaffold(),
    TestModule('navigator', providers: [RoleProvider.plain(nav)]),
    TestModule(
      'material_theme',
      uses: {settingsScreen},
      providers: [RoleProvider.plain(theme)],
      contributions: [
        AppEntryRole.agentSections.entry(
          'Theme',
          AgentNote('Change the colors in the theme.'),
        ),
        AppEntryRole.agentSections.entry(
          'Theme',
          AgentNote('The settings screen has an entry for the theme.'),
          when: {settingsScreen},
        ),
      ],
    ),
    TestModule(
      'settings',
      requires: {nav},
      providers: [RoleProvider.plain(settingsScreen)],
    ),
  ];
}

List<SmfIssue> _count(ModuleRuleInput<String> input) => [
      if (input.data.isNotEmpty)
        SmfIssue.warning(
          '${input.module.id} has ${input.data.length} data',
          code: '${input.roleInput.role.id}.count',
        ),
    ];

List<SmfIssue> _wrongCode(ModuleRuleInput<String> input) => [
      if (input.data.isNotEmpty)
        const SmfIssue.warning(
          'Not mine.',
          code: 'other.thing',
          origin: ModuleOrigin(ModuleId('prov')),
        ),
    ];
