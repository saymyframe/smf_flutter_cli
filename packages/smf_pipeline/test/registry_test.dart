import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:test/test.dart';

import 'support.dart';

List<String> _problems(List<SmfModule> modules) =>
    ModuleRegistry.problemsOf(modules);

Matcher _hasProblem(String part) => contains(contains(part));

void main() {
  test('a valid registry lists its modules and roles', () {
    final router = TestRole<NoDsl>('nav');
    final layout = TestRole<NoDsl>('shell', requires: {router});
    final registry = ModuleRegistry([
      scaffold(),
      TestModule('tabs', providers: [RoleProvider.plain(layout)]),
      TestModule('home', requires: {router}),
    ]);

    expect(registry.modules, hasLength(3));
    // The app entry uses the router, which brings the roles that it uses,
    // and those bring theirs. The state management, which roles of these
    // only feed, comes last.
    expect(registry.roles, [
      appEntryRole,
      routerRole,
      layoutRole,
      localizationRole,
      preferencesRole,
      diRole,
      settingsScreenRole,
      layout,
      router,
      stateManagementRole,
    ]);
    expect(registry[const ModuleId('home')], isNotNull);
    expect(registry[const ModuleId('nope')], isNull);
    expect(registry.ids.map((id) => id.value), ['scaffold', 'tabs', 'home']);
    expect(
      registry.providersOf(layout).map((m) => m.descriptor.id.value),
      ['tabs'],
    );
    expect(registry.openRoles, {appEntryRole});
  });

  test(
      'rolesOf follows kinds, variants, the roles that modules feed and the '
      'roles of roles', () {
    final used = TestRole<NoDsl>('used');
    final state = TestRole<NoDsl>('state', uses: {used});
    final bridges = TestRole<NoDsl>('bridges');
    final follower = TestRole<NoDsl>('follower');
    final theme = TestRole<NoDsl>('theme', feeds: {follower});
    final roles = ModuleRegistry.rolesOf([
      TestModule(
        'feature',
        kind: ModuleKinds.feature,
        variants: Variants(role: state, byProvider: const {}),
        feeds: {bridges},
      ),
      TestModule('material', providers: [RoleProvider.plain(theme)]),
    ]);

    expect(
      roles,
      containsAll([routerRole, layoutRole, state, used, bridges, follower]),
    );
  });

  test(
      'rolesOf gives a role the place of the first module that provides, '
      'requires or uses it, wherever modules and roles feed it, and puts one '
      'that they only feed at the end, with the roles that it feeds', () {
    final last = TestRole<NoDsl>('last');
    final onlyFed = TestRole<NoDsl>('only_fed', feeds: {last});
    final analytics = TestRole<NoDsl>('analytics');
    final store = TestRole<NoDsl>('store', feeds: {analytics});
    final events = TestRole<NoDsl>('events');
    final roles = ModuleRegistry.rolesOf([
      TestModule('intro', feeds: {analytics, onlyFed}),
      TestModule('shop', providers: [RoleProvider.plain(store)]),
      TestModule('bus', providers: [RoleProvider.plain(events)]),
      TestModule('tracker', providers: [RoleProvider.plain(analytics)]),
    ]);

    expect(roles, [store, events, analytics, onlyFed, last]);
  });

  test('an invalid registry throws with every problem', () {
    expect(
      () => ModuleRegistry([
        TestModule('a', dependsOn: {'missing'}),
        TestModule('a'),
      ]),
      throwsA(
        isA<RegistryException>()
            .having((e) => e.problems, 'problems', hasLength(2))
            .having((e) => '$e', 'toString', contains('missing')),
      ),
    );
  });

  group('module ids', () {
    test('must be lower snake_case', () {
      expect(_problems([TestModule('Home')]), _hasProblem('not lower'));
    });

    test('must be unique', () {
      expect(
        _problems([TestModule('home'), TestModule('home')]),
        _hasProblem('Two modules have the id home'),
      );
    });

    test('must not become reserved words or members of Object', () {
      expect(_problems([TestModule('class')]), _hasProblem('reserved'));
      expect(_problems([TestModule('hash_code')]), _hasProblem('reserved'));
    });

    test('must not be pipeline', () {
      expect(
        _problems([TestModule('pipeline')]),
        _hasProblem('The module id pipeline names the pipeline'),
      );
    });

    test('must not become the same Dart name', () {
      expect(
        _problems([TestModule('a_b1'), TestModule('a_b_1')]),
        _hasProblem('both become the Dart name aB1'),
      );
    });
  });

  group('role ids', () {
    test('must be lower snake_case and unique', () {
      final bad = TestRole<NoDsl>('Bad');
      final one = TestRole<NoDsl>('twin');
      final two = TestRole<NoDsl>('twin');

      expect(
        _problems([
          TestModule('a', uses: {bad, one, two}),
        ]),
        allOf(
          _hasProblem('"Bad" is not lower snake_case'),
          _hasProblem('Two different roles have the id twin'),
        ),
      );
    });

    test('must differ from module ids', () {
      final role = TestRole<NoDsl>('home');

      expect(
        _problems([
          TestModule('home', uses: {role}),
        ]),
        _hasProblem('have the same id'),
      );
    });

    test('must not be pipeline, which the codes of its warnings name', () {
      final role = TestRole<NoDsl>('pipeline');

      expect(
        _problems([
          TestModule('a', uses: {role}),
        ]),
        _hasProblem(
          'The role id pipeline names the pipeline in the codes of warnings',
        ),
      );
    });
  });

  group('dependencies', () {
    test('must be registered and not the module itself', () {
      expect(
        _problems([
          TestModule('a', dependsOn: {'a', 'b'}),
        ]),
        allOf(_hasProblem('depends on itself'), _hasProblem('b, which is not')),
      );
    });

    test('must not form a cycle', () {
      final problems = _problems([
        TestModule('a', dependsOn: {'b'}),
        TestModule('b', dependsOn: {'c'}),
        TestModule('c', dependsOn: {'a'}),
      ]);

      expect(
        problems.where((p) => p.contains('depend on each other')),
        hasLength(1),
      );
    });
  });

  group('descriptors', () {
    test('provide each role once and what their kind requires', () {
      final role = TestRole<NoDsl>('thing');

      expect(
        _problems([
          TestModule(
            'a',
            kind: ModuleKinds.scaffold,
            providers: [RoleProvider.plain(role), RoleProvider.plain(role)],
          ),
        ]),
        allOf(
          _hasProblem('two providers of the thing role'),
          _hasProblem('must provide the app entry role'),
        ),
      );
    });

    test('do not require or use a role they provide', () {
      final role = TestRole<NoDsl>('thing');

      expect(
        _problems([
          TestModule(
            'a',
            requires: {role},
            providers: [RoleProvider.plain(role)],
          ),
        ]),
        _hasProblem('must not also require or use it'),
      );
    });

    test(
        'do not feed a role they provide, require or use, to which they have '
        'more than data already', () {
      final role = TestRole<NoDsl>('thing');
      final used = TestRole<NoDsl>('used');
      final shell = TestRole<NoDsl>('shell', uses: {used});

      expect(
        _problems([
          TestModule(
            'maker',
            feeds: {role},
            providers: [RoleProvider.plain(role)],
          ),
          TestModule('needer', feeds: {role}, requires: {role}),
          TestModule('user', feeds: {role}, uses: {role}),
          // A provider uses what its role uses.
          TestModule(
            'tabs',
            feeds: {used},
            providers: [RoleProvider.plain(shell)],
          ),
          TestModule('feeder', feeds: {role}),
        ]),
        [
          equals(
            'The module maker provides the thing role, so it must not also '
            'feed it.',
          ),
          equals(
            'The module needer requires the thing role, so it must not also '
            'feed it.',
          ),
          'The module user uses the thing role, so it must not also feed it.',
          'The module tabs uses the used role, so it must not also feed it.',
        ],
      );
    });

    test('have valid variants', () {
      final many = TestRole<NoDsl>('many', cardinality: RoleCardinality.many);
      final state = TestRole<NoDsl>('state');
      List<Contribution> none(ModuleContext context) => const [];

      final problems = _problems([
        TestModule(
          'infra',
          kind: ModuleKinds.infrastructure,
          variants: Variants(role: many, byProvider: const {}),
        ),
        TestModule(
          'self',
          providers: [RoleProvider.plain(state)],
          variants: Variants(
            role: state,
            byProvider: {
              const ModuleId('self'): none,
            },
          ),
        ),
        TestModule(
          'feature',
          variants: Variants(
            role: state,
            byProvider: {
              const ModuleId('blok'): none,
            },
          ),
        ),
      ]);

      expect(
        problems,
        allOf([
          _hasProblem('which has no variants'),
          _hasProblem('variants need a role with at most one'),
          _hasProblem('declares variants but has none'),
          _hasProblem('cannot have variants for it'),
          _hasProblem('variant for blok, which is not a registered provider'),
        ]),
      );
    });
  });

  group('sockets', () {
    test('belong to their owner and have valid names', () {
      final other = TestRole<NoDsl>('other');
      final role = TestRole<NoDsl>(
        'owner',
        sockets: [
          SocketRef<CodeSocket>.role(other, 'code', const CodeSocket()),
          const SocketRef<CodeSocket>.role(
            appEntryRole,
            'Bad Name',
            CodeSocket(),
          ),
        ],
        socketFamilies: [
          SocketFamily<String, CodeSocket>.role(
            other,
            'family',
            const CodeSocket(),
            keyOf: (key) => [key],
          ),
        ],
      );
      final problems = _problems([
        TestModule(
          'a',
          uses: {role},
          sockets: const [
            SocketRef<CodeSocket>.module(ModuleId('b'), 'x', CodeSocket()),
          ],
          socketFamilies: [
            SocketFamily<String, CodeSocket>.module(
              const ModuleId('b'),
              'family',
              const CodeSocket(),
              keyOf: (key) => [key],
            ),
          ],
        ),
      ]);

      expect(
        problems,
        allOf([
          _hasProblem('owner role declares the socket other.code'),
          _hasProblem('owner role declares the socket app_entry.Bad Name'),
          _hasProblem('declares the socket family family of other'),
          _hasProblem('module a declares the socket b.x'),
          _hasProblem('module a declares the socket family family of b'),
        ]),
      );
    });

    test('have unique tags, also against wrapper tags and families', () {
      final role = TestRole<NoDsl>(
        'owner',
      );
      const wrapper = SocketRef<WrapperSocket>.module(
        ModuleId('a'),
        'wrap',
        WrapperSocket(),
      );
      const clash = SocketRef<CodeSocket>.module(
        ModuleId('a'),
        'wrap_open',
        CodeSocket(),
      );
      const member = SocketRef<CodeSocket>.module(
        ModuleId('a'),
        'fam__x',
        CodeSocket(),
      );
      final problems = _problems([
        TestModule(
          'a',
          uses: {role},
          sockets: [wrapper, clash, member],
          socketFamilies: [
            SocketFamily<String, CodeSocket>.module(
              const ModuleId('a'),
              'fam',
              const CodeSocket(),
              keyOf: (key) => [key],
            ),
            SocketFamily<String, CodeSocket>.module(
              const ModuleId('a'),
              'Fam',
              const CodeSocket(),
              keyOf: (key) => [key],
            ),
            SocketFamily<String, CodeSocket>.module(
              const ModuleId('a'),
              'fam',
              const CodeSocket(),
              keyOf: (key) => [key],
            ),
          ],
        ),
      ]);

      expect(
        problems,
        allOf([
          _hasProblem('have the same tag smf_a__wrap_open'),
          _hasProblem('starts like the members of the socket family a.fam'),
          _hasProblem('"Fam" of a is not lower snake_case'),
          _hasProblem('have overlapping tags'),
        ]),
      );
    });

    test('of a family are those that its kind takes', () {
      String library(String version) => version;
      final problems = _problems([
        TestModule(
          'a',
          socketFamilies: [
            SocketFamily<String, ValueSocket<String>>.module(
              const ModuleId('a'),
              'versions',
              ValueSocket.places(
                policy: const MaxPolicy(),
                places: {'On': library},
              ),
              keyOf: (key) => [key],
            ),
            SocketFamily<String, ValueSocket<String>>.module(
              const ModuleId('a'),
              'nowhere',
              const ValueSocket.places(policy: MaxPolicy(), places: {}),
              keyOf: (key) => [key],
            ),
          ],
        ),
      ]);

      expect(
        problems,
        allOf([
          _hasProblem(
            'The place "On" of the value of the socket family a.versions is '
            'not lower snake_case.',
          ),
          _hasProblem(
            'The socket family a.nowhere has no place for its value, so it '
            'has no tag.',
          ),
        ]),
      );
    });
  });

  group('role options', () {
    test('are kebab-case, unique and not options of the pipeline', () {
      final a = TestRole<NoDsl>(
        'a',
        options: const [
          RoleOption(name: 'Start', help: ''),
          RoleOption(name: 'modules', help: ''),
          RoleOption(name: 'verbose', help: ''),
          RoleOption(name: 'shared', help: ''),
        ],
      );
      final b = TestRole<NoDsl>(
        'b',
        options: const [RoleOption(name: 'shared', help: '')],
      );

      expect(
        _problems([
          TestModule('m', uses: {a, b}),
        ]),
        allOf([
          _hasProblem('--Start of the a role is not lower kebab-case'),
          _hasProblem('--modules of the a role is an option of the pipeline'),
          _hasProblem('--verbose of the a role is an option of the pipeline'),
          _hasProblem(
            'The a role and the b role both have the option --shared',
          ),
        ]),
      );
    });

    group('with modes', () {
      /// The problems of a registry whose one role has a mode option with
      /// [values].
      List<String> problemsOf(List<String> values) => _problems([
            TestModule(
              'm',
              uses: {
                TestRole<NoDsl>(
                  'a',
                  options: [
                    RoleOption.mode(name: 'access', help: '', values: values),
                  ],
                  template: TestTemplate(),
                ),
              },
            ),
          ]);

      test('have at least two values, the first of them the default', () {
        const least = 'a mode has at least two values, the first of them the '
            'default.';

        expect(problemsOf(const ['members', 'guests']), isEmpty);
        // Digits alone are a value too, as in the hours of a clock.
        expect(problemsOf(const ['24', '12', 'sign-in', 'v2']), isEmpty);
        expect(
          problemsOf(const []).single,
          'The mode option --access of the a role has no value: $least',
        );
        expect(
          problemsOf(const ['members']).single,
          'The mode option --access of the a role has one value, members: '
          '$least',
        );
      });

      test('have each value once', () {
        expect(problemsOf(const ['members', 'guests', 'members', 'guests']), [
          'The mode option --access of the a role has the value members twice.',
          'The mode option --access of the a role has the value guests twice.',
        ]);
      });

      test(
          'have values of lower-case letters and digits with single hyphens '
          'between them, which name the apps of the tests', () {
        for (final value in ['Guests', 'all_users', 'a b', '-a', 'a--b', '']) {
          expect(
            problemsOf(['members', value]).single,
            'The value "$value" of the mode option --access of the a role is '
            'not of lower-case letters and digits with single hyphens between '
            'them.',
            reason: value,
          );
        }
      });

      test('an option with allowed values that is no mode takes any', () {
        final role = TestRole<NoDsl>(
          'a',
          options: const [
            RoleOption(name: 'flavor', help: '', allowed: ['Dev']),
          ],
          template: TestTemplate(),
        );

        expect(
          _problems([
            TestModule('m', uses: {role}),
          ]),
          isEmpty,
        );
      });
    });
  });

  test('role options need a template and must not start with no-', () {
    final role = TestRole<NoDsl>(
      'a',
      options: const [RoleOption(name: 'no-input', help: '')],
    );

    expect(
      _problems([
        TestModule('m', uses: {role}),
      ]),
      allOf(
        _hasProblem('starts with no-, which negates its flags'),
        _hasProblem('has the option --no-input but no template'),
      ),
    );
  });

  group('symbols that depend on what a role chose', () {
    final nav = TestRole<NoDsl>('nav', template: TestTemplate());
    final hidden = TestRole<NoDsl>('hidden', template: TestTemplate());
    final tabs = ChoiceCondition(
      nav,
      'the nav shows tabs',
      holdsFor: (choice) => choice == 'tabs',
      withoutRole: false,
    );
    final secret = ChoiceCondition(
      hidden,
      'the hidden role chose',
      holdsFor: (choice) => choice != null,
      withoutRole: false,
    );
    List<String> problemsOf(List<RequiredSymbol> symbols) => _problems([
          scaffold(),
          TestModule('nav_provider', providers: [RoleProvider.plain(nav)]),
          TestModule(
            'hidden_provider',
            providers: [RoleProvider.plain(hidden)],
          ),
          TestModule(
            'tabs',
            providers: [
              RoleProvider.plain(
                TestRole<NoDsl>(
                  'shell',
                  uses: {nav},
                  interface: RoleInterface(symbols: symbols),
                ),
              ),
            ],
          ),
        ]);

    test('share a file only with symbols of the same conditions', () {
      expect(
        problemsOf([
          RequiredClass('Dial', path: 'lib/dial.dart', whenChosen: {tabs}),
          const RequiredFunction('makeDial', path: 'lib/dial.dart'),
          RequiredFunction('tick', path: 'lib/tick.dart', whenChosen: {tabs}),
          RequiredClass('Tick', path: 'lib/tick.dart', whenChosen: {tabs}),
          const RequiredFunction('plain', path: 'lib/plain.dart'),
          const RequiredClass('Plain', path: 'lib/plain.dart'),
        ]),
        [
          equals(
            'The symbols of the shell role at lib/dial.dart depend on '
            'different conditions on what roles chose: class Dial (the nav '
            'shows tabs), function makeDial() (no condition). An app has '
            'the file or not, so all its symbols have the same conditions.',
          ),
        ],
      );
    });

    test('depend only on the role or on a role that it requires or uses', () {
      expect(
        problemsOf([
          RequiredClass('Dial', path: 'lib/dial.dart', whenChosen: {tabs}),
          RequiredClass('Vault', path: 'lib/vault.dart', whenChosen: {secret}),
        ]),
        [
          equals(
            'The class Vault of the shell role depends on what the hidden role '
            'chose (the hidden role chose), but the shell role neither '
            'requires nor uses the hidden role, so its providers may not '
            'name the condition.',
          ),
        ],
      );
      // A condition of the role itself.
      expect(
        _problems([
          scaffold(),
          TestModule('lock', providers: [const RoleProvider.plain(_dialRole)]),
        ]),
        isEmpty,
      );
    });
  });

  test('a role feeds neither itself nor a role that it requires or uses', () {
    final needed = TestRole<NoDsl>('needed');
    final used = TestRole<NoDsl>('used');
    final fed = TestRole<NoDsl>('fed');
    final itself = <Role>{};
    final loop = TestRole<NoDsl>('loop', feeds: itself);
    itself.add(loop);
    final theme = TestRole<NoDsl>(
      'theme',
      requires: {needed},
      uses: {used},
      feeds: {needed, used, fed},
    );

    expect(
      _problems([
        TestModule('a', providers: [RoleProvider.plain(loop)]),
        TestModule('b', providers: [RoleProvider.plain(theme)]),
      ]),
      [
        equals(
          'The loop role feeds itself, but the template of a role gives its '
          'own role data without feeding it.',
        ),
        equals(
          'The theme role requires the needed role, so it must not also feed '
          'it.',
        ),
        'The theme role uses the used role, so it must not also feed it.',
      ],
    );
  });

  test('two different kinds must not share an id', () {
    expect(
      _problems([
        TestModule('a', kind: const ModuleKind(id: 'same', label: 'A')),
        TestModule('b', kind: const ModuleKind(id: 'same', label: 'B')),
      ]),
      _hasProblem('Two different module kinds have the id same'),
    );
  });

  test('a role every app needs must have a provider', () {
    expect(
      _problems([
        TestModule('home', uses: {appEntryRole}),
      ]),
      _hasProblem(
        'Every app needs the app entry role, but no module provides it',
      ),
    );
  });

  test('the built-in roles pass', () {
    expect(
      _problems([
        scaffold(),
        TestModule(
          'home',
          kind: ModuleKinds.feature,
          requires: {diRole, stateManagementRole},
          uses: {analyticsRole, crashReportingRole, eventsRole},
        ),
      ]),
      isEmpty,
    );
  });
}

/// A role with a symbol that depends on its own choice.
const _dialRole = _DialRole();

final class _DialRole extends Role<NoDsl> {
  const _DialRole();

  static const twelve = ChoiceCondition(
    _dialRole,
    'the dial shows 12 hours',
    holdsFor: _isTwelve,
    withoutRole: false,
  );

  @override
  String get id => 'dial';

  @override
  String get description => 'Dial';

  @override
  RoleCardinality get cardinality => RoleCardinality.atMostOne;

  @override
  RoleInterface get interface => const RoleInterface(
        symbols: [
          RequiredClass('Dial', path: 'lib/dial.dart', whenChosen: {twelve}),
        ],
      );
}

bool _isTwelve(Object? choice) => choice == '12';
