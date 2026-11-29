import 'dart:convert';
import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';

import '../support.dart';

void main() {
  final state = TestRole<NoDsl>('state');
  final tracking = TestRole<NoDsl>(
    'tracking',
    cardinality: RoleCardinality.many,
  );
  final nav = TestRole<NoDsl>('nav');
  List<Contribution> none(ModuleContext context) => const [];

  final registry = ModuleRegistry([
    scaffold(),
    TestModule(
      'home',
      uses: {tracking, nav},
      variants: Variants(
        role: state,
        byProvider: {
          const ModuleId('bloc'): none,
          const ModuleId('riverpod'): none,
        },
      ),
      contributions: [
        CodegenRequest(when: {tracking}),
      ],
    ),
    TestModule('bloc', providers: [RoleProvider.plain(state)]),
    TestModule('riverpod', providers: [RoleProvider.plain(state)]),
    TestModule('signals', providers: [RoleProvider.plain(state)]),
    TestModule('a1', providers: [RoleProvider.plain(tracking)]),
    TestModule('a2', providers: [RoleProvider.plain(tracking)]),
    TestModule(
      'broken',
      contributions: [
        BrickContribution(bundle('b', files: {'lib/b.dart': '{{{smf_x}}}'})),
      ],
    ),
    TestModule('go', providers: [RoleProvider.plain(nav)]),
    TestModule('auto', providers: [RoleProvider.plain(nav)]),
    TestModule('both', dependsOn: {'go', 'auto'}),
  ]);
  final harness = ContractHarness(registry);

  test(
      'builds a case per subset of used roles, variant and provider of each '
      'used role', () {
    final cases = harness.casesOfModule(const ModuleId('home'));
    const variants = ['bloc', 'riverpod', 'signals'];

    expect(cases.map((c) => '$c'), [
      for (final variant in variants)
        for (final tracker in ['a1', 'a2'])
          for (final router in ['go', 'auto'])
            'home ($variant, $tracker, $router) with tracking, nav',
      for (final variant in variants)
        for (final tracker in ['a1', 'a2'])
          'home ($variant, $tracker) with tracking',
      for (final variant in variants)
        for (final router in ['go', 'auto'])
          'home ($variant, $router) with nav',
      for (final variant in variants) 'home ($variant)',
    ]);
    ContractCase named(String name) => cases.singleWhere((c) => c.name == name);
    expect(
      named('home (bloc, a1, go) with tracking, nav')
          .requested
          .map((id) => id.value),
      ['home', 'a1', 'go'],
    );
    final withSecond = named('home (riverpod, a2, auto) with tracking, nav');
    expect(withSecond.requested.map((id) => id.value), ['home', 'a2', 'auto']);
    expect(withSecond.picks[state], const ModuleId('riverpod'));
    expect(withSecond.picks[tracking], const ModuleId('a2'));
    expect(withSecond.picks[nav], const ModuleId('auto'));
    // A used role left out of the case is not asked for.
    expect(
      named('home (bloc, auto) with nav').requested.map((id) => id.value),
      ['home', 'auto'],
    );
    expect(
      () => harness.casesOfModule(const ModuleId('nope')),
      throwsArgumentError,
    );
  });

  test('builds a case per provider of a role', () {
    expect(harness.casesOfRole(nav).map((c) => '$c'), [
      'nav by go',
      'nav by auto',
    ]);
    expect(harness.casesOfRole(appEntryRole).map((c) => '$c'), [
      'app_entry by scaffold',
    ]);
  });

  test('the cases of every module take each provider of a role that takes one',
      () {
    final cases = harness.casesOfAll();

    expect(cases.map((c) => '$c'), [
      'every module (go, bloc)',
      'every module (go, riverpod)',
      'every module (go, signals)',
      'every module (auto, bloc)',
      'every module (auto, riverpod)',
      'every module (auto, signals)',
    ]);
    ContractCase named(String name) =>
        cases.singleWhere((c) => c.name == 'every module ($name)');
    // Without the other providers, and without both, which depends on two
    // providers of the same role.
    final riverpod = named('auto, riverpod');
    expect(
      riverpod.requested.map((id) => id.value),
      ['scaffold', 'home', 'riverpod', 'a1', 'a2', 'broken', 'auto'],
    );
    expect(riverpod.picks[state], const ModuleId('riverpod'));
    expect(riverpod.picks[nav], const ModuleId('auto'));
    expect(riverpod.picks[tracking], const ModuleId('a1'));
    // Home has no variant for signals.
    expect(
      named('go, signals').requested.map((id) => id.value),
      ['scaffold', 'signals', 'a1', 'a2', 'broken', 'go'],
    );
  });

  test('a combination whose provider cannot be in its app has no case', () {
    final x = TestRole<NoDsl>('x');
    final y = TestRole<NoDsl>('y');
    final cases = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule('p1', providers: [RoleProvider.plain(x)]),
        TestModule(
          'p2',
          dependsOn: {'q2'},
          providers: [RoleProvider.plain(x)],
        ),
        TestModule('q1', providers: [RoleProvider.plain(y)]),
        TestModule('q2', providers: [RoleProvider.plain(y)]),
      ]),
    ).casesOfAll();

    expect(cases.map((c) => '$c'), [
      'every module (p1, q1)',
      'every module (p1, q2)',
      'every module (p2, q2)',
    ]);
    expect(
      ContractHarness(ModuleRegistry([scaffold()]))
          .casesOfAll()
          .map((c) => '$c'),
      ['every module'],
    );
  });

  test('a module that follows the rules passes every case', () async {
    for (final contractCase in [
      for (final contractCase in harness.casesOfModule(const ModuleId('home')))
        if (!contractCase.name.contains('signals')) contractCase,
    ]) {
      final result = await harness.check(contractCase);
      expect(result.errors, isEmpty, reason: '$contractCase');
      expect(result.resolution, isNotNull);
    }
  });

  test('reports the problems of a module', () async {
    final result = await harness.check(
      harness.casesOfModule(const ModuleId('broken')).single,
    );

    expect(result.errors.single.message, contains('names no socket'));
  });

  test('reports usage errors and failed resolutions as issues', () async {
    final usage = await harness.check(
      harness.casesOfModule(const ModuleId('both')).single,
    );
    expect(
      usage.errors.single.message,
      contains('at most one provider of the nav role'),
    );
    expect(usage.resolution, isNull);

    final unresolved = await harness.check(
      const ContractCase('missing', requested: [ModuleId('home')]),
    );
    expect(unresolved.errors, isNotEmpty);
  });

  test(
    'a provider of the role of the variants without a variant fails',
    () async {
      final result = await harness.check(
        harness.casesOfModule(const ModuleId('home')).firstWhere(
              (c) => c.name == 'home (signals)',
            ),
      );

      expect(result.errors.single.message, contains('no variant for signals'));
    },
  );

  test('reports a module that takes the package of a provider', () async {
    final state = TestRole<NoDsl>('state');
    const pinned = PubspecContribution.hosted('flutter_bloc', '^9.1.1');
    const taken = PubspecContribution.hosted('flutter_bloc', 'any');
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule(
          'bloc',
          providers: [RoleProvider.plain(state)],
          contributions: const [pinned],
        ),
        TestModule('riverpod', providers: [RoleProvider.plain(state)]),
        TestModule(
          'feature',
          variants: Variants(
            role: state,
            byProvider: {
              const ModuleId('bloc'): (_) => const [taken],
              const ModuleId('riverpod'): (_) => const [],
            },
          ),
        ),
        TestModule('helper', dependsOn: {'bloc'}, contributions: [taken]),
        TestModule('rogue', contributions: [taken]),
      ]),
    );

    // The modules that take the package in their variant for bloc or by
    // depending on bloc pass in each of their apps, and rogue in its case
    // with bloc, the provider whose package it contributes, does not.
    const rogueTakes =
        'rogue: rogue contributes flutter_bloc, a package of bloc, which '
        'provides the state role, but rogue neither has a variant for it nor '
        'depends on it.';
    final results = await harness.checkAll();
    expect(
      [
        for (final result in results)
          for (final issue in result.errors)
            '${result.contractCase}: ${issue.origin}: ${issue.message}',
      ],
      ['rogue with bloc: $rogueTakes'],
    );
    expect(
      harness.casesOfModule(const ModuleId('rogue')).map((c) => '$c'),
      ['rogue', 'rogue with bloc'],
    );
    // So does the app with every module, which has bloc.
    final every = await harness.check(
      harness.casesOfAll().singleWhere(
            (c) => c.name == 'every module (bloc)',
          ),
    );
    expect(
      [for (final issue in every.errors) '${issue.origin}: ${issue.message}'],
      [rogueTakes],
    );
    expect(every.app, isNull);
    // Without bloc, flutter_bloc is the package of no provider.
    final withRiverpod = await harness.check(
      harness.casesOfAll().singleWhere(
            (c) => c.name == 'every module (riverpod)',
          ),
    );
    expect(withRiverpod.errors, isEmpty);
    expect(withRiverpod.app, isNotNull);
  });

  test('builds a case with each provider whose package a module contributes',
      () async {
    final state = TestRole<NoDsl>('state');
    final tracking = TestRole<NoDsl>(
      'tracking',
      cardinality: RoleCardinality.many,
    );
    final nav = TestRole<NoDsl>('nav');
    PubspecContribution pinned(String package) =>
        PubspecContribution.hosted(package, '^1.0.0');
    PubspecContribution taken(String package) =>
        PubspecContribution.hosted(package, 'any');
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule(
          'bloc',
          providers: [RoleProvider.plain(state)],
          contributions: [pinned('flutter_bloc')],
        ),
        TestModule(
          'riverpod',
          providers: [RoleProvider.plain(state)],
          contributions: [pinned('flutter_riverpod')],
        ),
        // Two providers of other roles that bring the same package both
        // own it.
        TestModule(
          'a1',
          providers: [RoleProvider.plain(tracking)],
          contributions: [pinned('shared')],
        ),
        TestModule('auto', providers: [RoleProvider.plain(nav)]),
        TestModule(
          'go',
          providers: [RoleProvider.plain(nav)],
          contributions: [pinned('shared')],
        ),
        // A provider that leaves the constraint to others, one that repeats
        // the package of a module it depends on, and a module without a
        // role own no package.
        TestModule(
          'a2',
          providers: [RoleProvider.plain(tracking)],
          contributions: [taken('loose'), pinned('base_package')],
          dependsOn: {'base'},
        ),
        TestModule('base', contributions: [pinned('base_package')]),
        TestModule('plain', contributions: [pinned('plain_package')]),
        TestModule(
          'feature',
          variants: Variants(
            role: state,
            byProvider: {
              const ModuleId('bloc'): (_) => [taken('flutter_bloc')],
              const ModuleId('riverpod'): (_) => [taken('flutter_riverpod')],
            },
          ),
          contributions: [
            taken('shared'),
            taken('loose'),
            taken('base_package'),
            taken('plain_package'),
          ],
        ),
        // Only the variant for riverpod takes the package of a1 and go.
        TestModule(
          'picky',
          variants: Variants(
            role: state,
            byProvider: {
              const ModuleId('bloc'): (_) => const [],
              const ModuleId('riverpod'): (_) => [taken('shared')],
            },
          ),
        ),
      ]),
    );

    // A case with a provider of another role has a variant of feature too.
    expect(
      harness.casesOfModule(const ModuleId('feature')).map((c) => '$c'),
      [
        'feature (bloc)',
        'feature (riverpod)',
        'feature with bloc',
        'feature with riverpod',
        'feature (bloc) with a1',
        'feature (bloc) with go',
      ],
    );
    final withGo = harness
        .casesOfModule(const ModuleId('feature'))
        .singleWhere((c) => c.name == 'feature (bloc) with go');
    expect(withGo.requested.map((id) => id.value), ['feature', 'go']);
    expect(withGo.picks[nav], const ModuleId('go'));
    expect(withGo.picks[state], const ModuleId('bloc'));
    // A case with a provider of the role of the variants is the case of the
    // variant, whose package the variant takes.
    final withRiverpod = await harness.check(
      harness
          .casesOfModule(const ModuleId('feature'))
          .singleWhere((c) => c.name == 'feature with riverpod'),
    );
    expect(withRiverpod.errors, isEmpty);
    expect(
      withRiverpod.resolution!.module(const ModuleId('feature'))!.variant,
      const ModuleId('riverpod'),
    );
    // Feature takes the package of a1 and go without a variant for them or
    // a dependency on them.
    final withA1 = await harness.check(
      harness
          .casesOfModule(const ModuleId('feature'))
          .singleWhere((c) => c.name == 'feature (bloc) with a1'),
    );
    const takesShared =
        'feature: feature contributes shared, a package of a1, which '
        'provides the tracking role, but feature neither has a variant for '
        'it nor '
        'depends on it.';
    expect(
      [for (final issue in withA1.errors) '${issue.origin}: ${issue.message}'],
      [takesShared],
    );
    // The case of the variant that takes the package reports it.
    expect(
      harness.casesOfModule(const ModuleId('picky')).map((c) => '$c'),
      [
        'picky (bloc)',
        'picky (riverpod)',
        'picky (riverpod) with a1',
        'picky (riverpod) with go',
      ],
    );
    final pickyWithA1 = await harness.check(
      harness
          .casesOfModule(const ModuleId('picky'))
          .singleWhere((c) => c.name == 'picky (riverpod) with a1'),
    );
    expect(
      [
        for (final issue in pickyWithA1.errors)
          '${issue.origin}: ${issue.message}',
      ],
      [
        equals(
          'picky (riverpod): picky (riverpod) contributes shared, a package '
          'of a1, which provides the tracking role, but picky neither has a '
          'variant for it nor depends on it.',
        ),
      ],
    );
    // The case of feature with bloc builds the app of its case with the
    // variant for bloc, which checkAll checks instead.
    final checked = [
      for (final result in await harness.checkAll()) '${result.contractCase}',
    ];
    expect(checked, containsAll(['feature (bloc)', 'feature (riverpod)']));
    expect(checked, isNot(contains('feature with bloc')));
    expect(checked, isNot(contains('feature with riverpod')));
    // A module that neither contributes a package of another nor has one of
    // its own has no such case.
    expect(
      harness.casesOfModule(const ModuleId('plain')).map((c) => '$c'),
      ['plain'],
    );
    expect(
      harness.casesOfModule(const ModuleId('bloc')).map((c) => '$c'),
      ['bloc'],
    );
  });

  test('a module that contributes the package of a provider passes its case',
      () async {
    final state = TestRole<NoDsl>('state');
    const pinned = PubspecContribution.hosted('flutter_bloc', '^9.1.1');
    const taken = PubspecContribution.hosted('flutter_bloc', 'any');
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule(
          'bloc',
          providers: [RoleProvider.plain(state)],
          contributions: const [pinned],
        ),
        TestModule('riverpod', providers: [RoleProvider.plain(state)]),
        TestModule(
          'feature',
          variants: Variants(
            role: state,
            byProvider: {
              const ModuleId('bloc'): (_) => const [taken],
              const ModuleId('riverpod'): (_) => const [],
            },
          ),
        ),
        TestModule('helper', dependsOn: {'bloc'}, contributions: [taken]),
      ]),
    );

    for (final id in ['feature', 'helper']) {
      final cases = harness.casesOfModule(ModuleId(id));
      expect(cases.map((c) => '$c'), contains('$id with bloc'));
      for (final contractCase in cases) {
        final result = await harness.check(contractCase);
        expect(result.errors, isEmpty, reason: '$contractCase');
      }
    }
  });

  test('builds no case with a provider that cannot be in an app with a module',
      () async {
    final state = TestRole<NoDsl>('state');
    const pinned = PubspecContribution.hosted('flutter_bloc', '^9.1.1');
    const taken = PubspecContribution.hosted('flutter_bloc', 'any');
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        // Two providers of the state that bring the same package both own
        // it, but an app has one of them.
        TestModule(
          'bloc',
          providers: [RoleProvider.plain(state)],
          contributions: const [pinned],
        ),
        TestModule(
          'hydrated',
          providers: [RoleProvider.plain(state)],
          contributions: const [pinned],
        ),
        TestModule('helper', dependsOn: {'bloc'}, contributions: const [taken]),
        TestModule(
          'feature',
          variants: Variants(
            role: state,
            byProvider: {
              const ModuleId('bloc'): (_) => const [taken],
            },
          ),
        ),
      ]),
    );

    expect(
      {
        for (final id in ['bloc', 'hydrated', 'helper', 'feature'])
          id: [
            for (final contractCase in harness.casesOfModule(ModuleId(id)))
              '$contractCase',
          ],
      },
      {
        'bloc': ['bloc'],
        'hydrated': ['hydrated'],
        'helper': ['helper', 'helper with bloc'],
        // Its case without a variant for hydrated reports that already.
        'feature': [
          'feature (bloc)',
          'feature (hydrated)',
          'feature with bloc',
        ],
      },
    );
    for (final id in ['bloc', 'hydrated', 'helper']) {
      for (final contractCase in harness.casesOfModule(ModuleId(id))) {
        final result = await harness.check(contractCase);
        expect(result.errors, isEmpty, reason: '$contractCase');
      }
    }
  });

  test('a module whose contributions fail has no case with a provider',
      () async {
    final state = TestRole<NoDsl>('state');
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule(
          'bloc',
          providers: [RoleProvider.plain(state)],
          contributions: const [
            PubspecContribution.hosted('flutter_bloc', '^9.1.1'),
          ],
        ),
        _FailingModule('broken'),
      ]),
    );

    expect(
      harness.casesOfModule(const ModuleId('broken')).map((c) => '$c'),
      ['broken'],
    );
    final result = await harness.check(
      harness.casesOfModule(const ModuleId('broken')).single,
    );
    expect(result.errors.single.message, contains('failed to contribute'));
  });

  test('checks every module and role, each app once', () async {
    final results = await harness.checkAll();

    expect(
      {
        for (final result in results)
          if (result.errors.isNotEmpty) '${result.contractCase}',
      },
      {
        'broken',
        'both',
        'home (signals)',
        for (final tracker in ['a1', 'a2']) ...[
          'home (signals, $tracker) with tracking',
          for (final router in ['go', 'auto'])
            'home (signals, $tracker, $router) with tracking, nav',
        ],
        for (final router in ['go', 'auto']) 'home (signals, $router) with nav',
      },
    );
    final keys = [
      for (final result in results)
        if (result.appKey case final key?) key,
    ];
    expect(keys.toSet(), hasLength(keys.length));
  });

  test('keeps the case that names every role its app has', () async {
    final clock = TestRole<NoDsl>('clock');
    final badge = TestRole<NoDsl>('badge');
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule('user', uses: {clock, badge}),
        TestModule(
          'both',
          providers: [RoleProvider.plain(clock), RoleProvider.plain(badge)],
        ),
      ]),
    );

    final results = await harness.checkAll();

    expect(
      [
        for (final result in results)
          if (result.contractCase.name.startsWith('user'))
            '${result.contractCase}',
      ],
      ['user with clock, badge', 'user'],
    );
  });

  test(
      'a role that uses another builds a case per subset and provider of each '
      'role it uses', () {
    final tracking = TestRole<NoDsl>(
      'tracking',
      cardinality: RoleCardinality.many,
    );
    final nav = TestRole<NoDsl>('nav', uses: {tracking});
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule('go', providers: [RoleProvider.plain(nav)]),
        TestModule('a1', providers: [RoleProvider.plain(tracking)]),
        TestModule('a2', providers: [RoleProvider.plain(tracking)]),
      ]),
    );

    final cases = harness.casesOfRole(nav);
    expect(cases.map((c) => '$c'), [
      'nav by go (a1) with tracking',
      'nav by go (a2) with tracking',
      'nav by go',
    ]);
    expect(cases[1].requested.map((id) => id.value), ['go', 'a2']);
    expect(cases[1].picks[nav], const ModuleId('go'));
  });

  test('a required role with several providers takes each', () {
    final session = TestRole<NoDsl>('session');
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule('auth', requires: {session}),
        TestModule('keys', providers: [RoleProvider.plain(session)]),
        TestModule('vault', providers: [RoleProvider.plain(session)]),
      ]),
    );

    expect(
      harness.casesOfModule(const ModuleId('auth')).map((c) => '$c'),
      ['auth (keys)', 'auth (vault)'],
    );
    expect(
      harness.casesOfRole(session).map((c) => '$c'),
      ['session by keys', 'session by vault'],
    );
  });

  /// The errors of [results], each with its case.
  List<String> errorsOf(List<ContractResult> results) => [
        for (final result in results)
          for (final issue in result.errors) '${result.contractCase}: $issue',
      ];

  test(
      'builds no case with another provider of a role that a module gets '
      'from a module it depends on', () async {
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule('go', providers: [RoleProvider.plain(nav)]),
        TestModule('auto', providers: [RoleProvider.plain(nav)]),
        // Add-ons of go: one uses the role that go provides, the other
        // requires it.
        TestModule('addon', dependsOn: {'go'}, uses: {nav}),
        TestModule('plugin', dependsOn: {'go'}, requires: {nav}),
      ]),
    );

    expect(
      harness.casesOfModule(const ModuleId('addon')).map((c) => '$c'),
      ['addon (go) with nav', 'addon'],
    );
    expect(
      harness.casesOfModule(const ModuleId('plugin')).map((c) => '$c'),
      ['plugin (go)'],
    );
    expect(errorsOf(await harness.checkAll()), isEmpty);
  });

  test(
      'builds no case of a role with another provider of a role that the '
      'provider of the role provides too', () async {
    final shell = TestRole<NoDsl>('shell', uses: {nav});
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule(
          'frame',
          providers: [RoleProvider.plain(shell), RoleProvider.plain(nav)],
        ),
        TestModule('auto', providers: [RoleProvider.plain(nav)]),
      ]),
    );

    expect(harness.casesOfRole(shell).map((c) => '$c'), [
      'shell by frame (frame) with nav',
      'shell by frame',
    ]);
    expect(errorsOf(await harness.checkAll()), isEmpty);
  });

  test('builds no case whose picked providers cannot be in one app', () async {
    final store = TestRole<NoDsl>('store');
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule('feature', requires: {store}, uses: {nav}),
        TestModule('disk', providers: [RoleProvider.plain(store)]),
        // Cloud brings go, a provider of the nav role, through its
        // dependency, and hub provides both roles itself.
        TestModule(
          'cloud',
          dependsOn: {'go'},
          providers: [RoleProvider.plain(store)],
        ),
        TestModule(
          'hub',
          providers: [RoleProvider.plain(store), RoleProvider.plain(nav)],
        ),
        TestModule('go', providers: [RoleProvider.plain(nav)]),
        TestModule('auto', providers: [RoleProvider.plain(nav)]),
      ]),
    );

    expect(
      harness.casesOfModule(const ModuleId('feature')).map((c) => '$c'),
      [
        'feature (disk, go) with nav',
        'feature (disk, auto) with nav',
        'feature (cloud, go) with nav',
        'feature (hub, hub) with nav',
        'feature (disk)',
        'feature (cloud)',
        'feature (hub)',
      ],
    );
    expect(errorsOf(await harness.checkAll()), isEmpty);
    // The cases left out take no provider of a role of feature away from
    // its apps.
    expect(await harness.uncheckedProviders(), isEmpty);
  });

  /// The names of the cases of [results] with errors.
  Set<String> failingOf(List<ContractResult> results) => {
        for (final result in results)
          if (result.errors.isNotEmpty) '${result.contractCase}',
      };

  test(
      'keeps every combination of providers for a subset of used roles when '
      'none can be in one app with the module, so that the cases report why',
      () async {
    final store = TestRole<NoDsl>('store');
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule('go', providers: [RoleProvider.plain(nav)]),
        TestModule('auto', providers: [RoleProvider.plain(nav)]),
        // Every provider of the store role brings auto, and each add-on of
        // go needs the store role: one requires it, the other uses it.
        TestModule(
          'disk',
          dependsOn: {'auto'},
          providers: [RoleProvider.plain(store)],
        ),
        TestModule(
          'cloud',
          dependsOn: {'auto'},
          providers: [RoleProvider.plain(store)],
        ),
        TestModule('addon', dependsOn: {'go'}, requires: {store}),
        TestModule('extra', dependsOn: {'go'}, uses: {store}),
      ]),
    );

    expect(
      harness.casesOfModule(const ModuleId('addon')).map((c) => '$c'),
      ['addon (disk)', 'addon (cloud)'],
    );
    // Without the store role, extra can be in an app.
    expect(
      harness.casesOfModule(const ModuleId('extra')).map((c) => '$c'),
      ['extra (disk) with store', 'extra (cloud) with store', 'extra'],
    );
    final results = await harness.checkAll();
    expect(failingOf(results), {
      'addon (disk)',
      'addon (cloud)',
      'extra (disk) with store',
      'extra (cloud) with store',
    });
    expect(
      errorsOf(results),
      everyElement(contains('at most one provider of the nav role')),
    );
  });

  test(
      'keeps every case of a provider of a role when no combination of the '
      'providers it requires can be in one app with it, so that the cases '
      'report why', () async {
    final store = TestRole<NoDsl>('store');
    final shell = TestRole<NoDsl>('shell');
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule('go', providers: [RoleProvider.plain(nav)]),
        TestModule('auto', providers: [RoleProvider.plain(nav)]),
        TestModule(
          'disk',
          dependsOn: {'auto'},
          providers: [RoleProvider.plain(store)],
        ),
        TestModule(
          'cloud',
          dependsOn: {'auto'},
          providers: [RoleProvider.plain(store)],
        ),
        // A provider of the shell role that brings go and requires the
        // store role, whose every provider brings auto.
        TestModule(
          'frame',
          dependsOn: {'go'},
          requires: {store},
          providers: [RoleProvider.plain(shell)],
        ),
      ]),
    );

    expect(harness.casesOfRole(shell).map((c) => '$c'), [
      'shell by frame (disk)',
      'shell by frame (cloud)',
    ]);
    final results = await harness.checkAll();
    expect(failingOf(results), {
      'frame (disk)',
      'frame (cloud)',
      'shell by frame (disk)',
      'shell by frame (cloud)',
    });
    expect(
      errorsOf(results),
      everyElement(contains('at most one provider of the nav role')),
    );
  });

  test(
      'checks each module with every provider of each role it requires or '
      'uses', () async {
    expect(await harness.uncheckedProviders(), isEmpty);
  });

  test(
      'names a provider of a role of a module that no app of its cases has, '
      'but none that cannot be in an app with the module', () async {
    final session = TestRole<NoDsl>('session');
    final store = TestRole<NoDsl>('store');
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule(
          'feature',
          requires: {store},
          uses: {nav},
          variants: Variants(
            role: state,
            byProvider: {const ModuleId('bloc'): none},
          ),
        ),
        TestModule('bloc', providers: [RoleProvider.plain(state)]),
        // Feature has no variant for signals, so the two are in no app.
        TestModule('signals', providers: [RoleProvider.plain(state)]),
        TestModule('disk', providers: [RoleProvider.plain(store)]),
        TestModule('go', providers: [RoleProvider.plain(nav)]),
        // No module provides the session role, so the apps with cloud or
        // auto do not resolve.
        TestModule(
          'cloud',
          providers: [RoleProvider.plain(store)],
          requires: {session},
        ),
        TestModule(
          'auto',
          providers: [RoleProvider.plain(nav)],
          requires: {session},
        ),
      ]),
    );

    expect(await harness.uncheckedProviders(), [
      equals(
        'No case of feature builds an app in which cloud provides the store '
        'role, which feature requires.',
      ),
      equals(
        'No case of feature builds an app in which auto provides the nav '
        'role, which feature uses.',
      ),
    ]);
  });

  test(
      'builds no case of a module or the template of a role for a role that '
      'it only feeds, whose data the apps with every module take', () async {
    final bridges = TestRole<String>('bridges');
    final riverpod = TestProvider<String>(bridges);
    final theme = TestRole<NoDsl>(
      'theme',
      feeds: {bridges},
      template: TestTemplate<NoDsl>(
        contributions: [bridges.data('from theme')],
      ),
    );
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule(
          'home',
          feeds: {bridges},
          contributions: [bridges.data('from home')],
        ),
        TestModule('material', providers: [RoleProvider.plain(theme)]),
        TestModule('riverpod', providers: [riverpod]),
        TestModule('bloc', providers: [RoleProvider.plain(bridges)]),
      ]),
    );

    expect(
      harness.casesOfModule(const ModuleId('home')).map((c) => '$c'),
      ['home'],
    );
    expect(harness.casesOfRole(theme).map((c) => '$c'), ['theme by material']);
    expect(harness.casesOfRole(bridges).map((c) => '$c'), [
      'bridges by riverpod',
      'bridges by bloc',
    ]);
    expect(await harness.uncheckedProviders(), isEmpty);
    expect(errorsOf(await harness.checkAll()), isEmpty);

    // The apps with every module have each feeder with each provider of
    // the role, and there the data reaches the hooks of the provider.
    final every = harness.casesOfAll();
    expect(every.map((c) => '$c'), [
      'every module (riverpod)',
      'every module (bloc)',
    ]);
    expect(errorsOf([await harness.check(every.first)]), isEmpty);
    expect(
      [
        for (final data in riverpod.validated.last.data)
          '${data.origin}: ${data.value}',
      ],
      ['home: from home', 'role:theme: from theme'],
    );
  });

  test('checks rendered code with the structural rules of the roles', () async {
    final result = await harness.check(
      const ContractCase('scaffold', requested: [ModuleId('scaffold')]),
    );
    expect(result.collection, isNotNull);
    expect(result.validation, isNotNull);

    final issues = harness.checkStructure(
      result,
      files: {
        'lib/main.dart': 'Future<void> main() async { runApp(App()); }',
        'lib/bootstrap.dart': 'Future<void> bootstrap() async {',
        'README.md': '# not Dart',
      },
      owners: const {'lib/main.dart': ModuleOrigin(ModuleId('scaffold'))},
    );
    expect(
      () => harness.checkStructure(
        const ContractResult(ContractCase('x', requested: []), []),
        files: const {},
        owners: const {},
      ),
      throwsArgumentError,
    );

    expect(
      [for (final issue in issues) issue.message],
      containsAll([
        startsWith('lib/bootstrap.dart does not parse'),
        'main() does not call WidgetsFlutterBinding.ensureInitialized().',
        'main() does not call bootstrap().',
        contains('lib/core/app/fallback_start_screen.dart is missing'),
      ]),
    );
  });

  test('exposes the steps by hand of a case, whether it renders or not',
      () async {
    const step = ManualStep(
      ManualStepId(ModuleId('fcm'), 'apns_key'),
      'Give Firebase your Apple push key (APNs key)',
    );
    final registry = ModuleRegistry([
      scaffold(),
      TestModule('fcm', contributions: const [step]),
    ]);
    const fcm = ContractCase('fcm', requested: [ModuleId('fcm')]);

    final rendered = await ContractHarness(registry).check(fcm);
    final unrendered =
        await ContractHarness(registry, render: false).check(fcm);

    expect(rendered.errors, isEmpty);
    for (final result in [rendered, unrendered]) {
      expect(
        [for (final planned in result.manualSteps) '$planned'],
        ['fcm.apns_key: Give Firebase your Apple push key (APNs key) (fcm)'],
      );
    }
    expect(unrendered.app, isNull);
    expect(rendered.app!.manualSteps, rendered.manualSteps);
    expect(rendered.hook!.manualSetup.steps, [step]);
    // A case that did not resolve has no steps.
    expect(
      const ContractResult(ContractCase('none', requested: []), []).manualSteps,
      isEmpty,
    );
  });

  test(
      'gives the structural rules of a role open to all modules the steps by '
      'hand, whether the app renders or not, and those of no other role',
      () async {
    final seen = <String, ManualSetup>{};
    TestRole<NoDsl> spy(String id, {bool open = false}) => TestRole<NoDsl>(
          id,
          openToAllModules: open,
          structuralRules: [
            StructuralRule(
              id: '$id.steps',
              description: 'Keeps the steps.',
              check: (input) {
                seen[id] = input.roleInput.manualSetup;
                return const [];
              },
            ),
          ],
        );
    const step = ManualStep(
      ManualStepId(ModuleId('fcm'), 'apns_key'),
      'Give Firebase your Apple push key (APNs key)',
    );
    final registry = ModuleRegistry([
      scaffold(),
      TestModule(
        'fcm',
        providers: [
          RoleProvider.plain(spy('everyone', open: true)),
          RoleProvider.plain(spy('other')),
        ],
        contributions: const [step],
      ),
    ]);
    const fcm = ContractCase('fcm', requested: [ModuleId('fcm')]);

    final rendered = await ContractHarness(registry).check(fcm);

    expect(rendered.errors, isEmpty);
    expect(seen['everyone']!.steps, [step]);
    expect(seen['other'], same(ManualSetup.none));

    seen.clear();
    final unrendering = ContractHarness(registry, render: false);
    final unrendered = await unrendering.check(fcm);
    expect(seen, isEmpty);
    unrendering.checkStructure(unrendered, files: const {}, owners: const {});
    expect(seen['everyone']!.steps, [step]);
    expect(seen['other'], same(ManualSetup.none));
  });

  test(
      'gives the steps by hand of a case the link that its front end names, '
      'in the hooks and the structural rules, whether it renders or not',
      () async {
    final seen = <ManualSetup>[];
    final everyone = TestRole<NoDsl>(
      'everyone',
      openToAllModules: true,
      structuralRules: [
        StructuralRule(
          id: 'everyone.steps',
          description: 'Keeps the steps.',
          check: (input) {
            seen.add(input.roleInput.manualSetup);
            return const [];
          },
        ),
      ],
    );
    const step = ManualStep(
      ManualStepId(ModuleId('fcm'), 'apns_key'),
      'Give Firebase your Apple push key (APNs key)',
    );
    final registry = ModuleRegistry([
      scaffold(),
      TestModule(
        'fcm',
        providers: [RoleProvider.plain(everyone)],
        contributions: const [step],
      ),
    ]);
    const fcm = ContractCase('fcm', requested: [ModuleId('fcm')]);
    final link = Uri.parse('https://guide.example/setup?steps=fcm.apns_key');

    final rendered =
        await ContractHarness(registry, setupLink: guideOf).check(fcm);

    expect(rendered.errors, isEmpty);
    expect(rendered.setupLink, link);
    expect(rendered.hook!.manualSetup.link, link);
    expect(seen.single.steps, [step]);
    expect(seen.single.link, link);

    seen.clear();
    final unrendering =
        ContractHarness(registry, render: false, setupLink: guideOf);
    final unrendered = await unrendering.check(fcm);
    expect(unrendered.setupLink, link);
    unrendering.checkStructure(unrendered, files: const {}, owners: const {});
    expect(seen.single.link, link);

    // Without a link, as for the snapshots of the fixtures, the steps have
    // none.
    seen.clear();
    final unlinked = await ContractHarness(registry).check(fcm);
    expect(unlinked.setupLink, isNull);
    expect(unlinked.hook!.manualSetup.link, isNull);
    expect(seen.single.steps, [step]);
    expect(seen.single.link, isNull);
    // A case that did not resolve has no link.
    expect(
      const ContractResult(ContractCase('none', requested: []), []).setupLink,
      isNull,
    );
  });

  test(
      'reports a note of the guide for coding agents that names a file which '
      'the app does not have', () async {
    final harness = ContractHarness(
      ModuleRegistry([
        scaffold(),
        TestModule(
          'liar',
          contributions: [
            AppEntryRole.agentSections.entry(
              'Liar',
              AgentNote('The screens are in `lib/liar/missing.dart`.'),
            ),
          ],
        ),
      ]),
    );

    // The guide of the app without the module names only files of the app.
    final honest = await harness.check(
      const ContractCase('scaffold', requested: [ModuleId('scaffold')]),
    );
    expect(honest.errors, isEmpty);
    expect(honest.app!.files.keys, contains(AppEntryRole.agentsFile));

    final result = await harness.check(
      const ContractCase('liar', requested: [ModuleId('liar')]),
    );
    final guide = result.app!.files[AppEntryRole.agentsFile]!;
    expect(
      guide.text,
      endsWith('\n## Liar\n\nThe screens are in `lib/liar/missing.dart`.\n'),
    );
    expect(result.app!.files.keys, isNot(contains('lib/liar/missing.dart')));
    // The rule of the app entry role reads the rendered guide, which the
    // template of the role owns.
    expect(
      [for (final issue in result.errors) issue.message],
      [
        equals(
          'The section "Liar" of AGENTS.md names `lib/liar/missing.dart`, '
          'but the app has no such file or directory.',
        ),
      ],
    );
    final issue = result.errors.single;
    expect(issue.path, AppEntryRole.agentsFile);
    expect(issue.origin, guide.owner);
    expect(issue.origin, const RoleTemplateOrigin(appEntryRole));
  });

  group('rendering', () {
    test('renders the app of a case with its role options', () async {
      final pick = TestRole<String>(
        'pick',
        options: const [RoleOption(name: 'pick', help: 'What to pick.')],
        template: _PickTemplate(),
      );
      final harness = ContractHarness(
        ModuleRegistry([
          scaffold(),
          TestModule('picker', providers: [RoleProvider.plain(pick)]),
        ]),
      );

      final result = await harness.check(
        const ContractCase(
          'picker',
          requested: [ModuleId('picker')],
          roleOptions: {'pick': 'blue'},
        ),
      );

      expect(result.errors, isEmpty);
      // The template of the app entry role, which every app has, makes no
      // choice.
      expect(result.choices, {pick: 'blue', appEntryRole: null});
      expect(result.app!.files['lib/pick.dart']!.text, '// blue\n');
      expect(result.app!.files['lib/main.dart'], isNotNull);

      final unchosen = await harness.check(
        const ContractCase('picker', requested: [ModuleId('picker')]),
      );
      expect(unchosen.errors.single.message, 'Give --pick.');
      expect(unchosen.app, isNull);
      expect(unchosen.hook, isNull);
      expect(unchosen.collection, isNotNull);

      // The options of the harness apply to every case, unless the case
      // sets its own.
      final defaults = ContractHarness(
        harness.registry,
        roleOptions: const {'pick': 'red'},
      );
      final byDefault = await defaults.check(
        const ContractCase('picker', requested: [ModuleId('picker')]),
      );
      expect(byDefault.choices, {pick: 'red', appEntryRole: null});
      final overridden = await defaults.check(
        const ContractCase(
          'picker',
          requested: [ModuleId('picker')],
          roleOptions: {'pick': 'blue'},
        ),
      );
      expect(overridden.choices, {pick: 'blue', appEntryRole: null});
    });

    test(
        'reports a value that an option does not take, which the command '
        'line would refuse, and renders no app with it', () async {
      final doors = TestRole<String>(
        'doors',
        options: const [
          RoleOption.mode(
            name: 'access',
            help: 'Who may use the app.',
            values: ['members', 'guests'],
          ),
          RoleOption(name: 'side', help: '', allowed: ['front', 'back']),
          RoleOption(name: 'label', help: ''),
        ],
        template: _ModeTemplate(values: const ['members', 'guests']),
      );
      // A role of the registry that the app of the case lacks.
      final bells = TestRole<String>(
        'bells',
        options: const [
          RoleOption.mode(name: 'chime', help: '', values: ['on', 'off']),
        ],
        template: TestTemplate(),
      );
      final registry = ModuleRegistry([
        scaffold(),
        TestModule('lock', providers: [RoleProvider.plain(doors)]),
        TestModule('tower', uses: {bells}),
      ]);

      /// The result of the app of the doors with [ofCase], the options of
      /// its case, and [ofHarness], those of every case.
      Future<ContractResult> checked({
        Map<String, String?> ofCase = const {},
        Map<String, String?> ofHarness = const {},
      }) =>
          ContractHarness(registry, roleOptions: ofHarness).check(
            ContractCase(
              'lock',
              requested: const [ModuleId('lock')],
              roleOptions: ofCase,
            ),
          );

      // A value of a mode option, from the case and from the harness.
      for (final result in [
        await checked(ofCase: const {'access': 'nobody'}),
        await checked(ofHarness: const {'access': 'nobody'}),
      ]) {
        expect(
          result.errors.single.message,
          '--access=nobody is not a value of the option of the doors role, '
          'which takes members, guests: the command line refuses it.',
        );
        expect(result.errors.single.origin, isNull);
        expect(result.app, isNull);
        expect(result.choices, isNull);
      }
      // The case decides when both give the option.
      expect(
        (await checked(
          ofCase: const {'access': 'guests'},
          ofHarness: const {'access': 'nobody'},
        ))
            .errors,
        isEmpty,
      );

      // A value of any option with a list of values, also of a role that
      // the app lacks: the command line refuses it in every app.
      final both = await checked(
        ofCase: const {'side': 'roof'},
        ofHarness: const {'chime': 'loud'},
      );
      expect(both.errors, hasLength(2));
      expect(
        both.errors.first.message,
        '--side=roof is not a value of the option of the doors role, which '
        'takes front, back: the command line refuses it.',
      );
      expect(
        both.errors.last.message,
        '--chime=loud is not a value of the option of the bells role, which '
        'takes on, off: the command line refuses it.',
      );

      // An option without such a list takes any value, and none.
      final fine = await checked(
        ofCase: const {'label': 'Way in', 'side': 'back', 'access': null},
      );
      expect(fine.errors, isEmpty);
      expect(fine.app, isNotNull);
    });

    test(
        'gives the result the warnings about the app of its validation and '
        'of the choices that the app is rendered with, and renders it',
        () async {
      final watch = TestRole<String>(
        'watch',
        template: TestTemplate(
          issues: const [
            SmfIssue.warning('Of the data.', code: 'watch.of_data'),
          ],
          choice: 'seen',
          warnings: const [
            SmfIssue.warning('Of the choice.', code: 'watch.of_choice'),
          ],
        ),
      );
      final bells = TestRole<String>(
        'bells',
        options: const [RoleOption(name: 'chime', help: '')],
        template: TestTemplate(),
      );
      final registry = ModuleRegistry([
        scaffold(),
        TestModule('watcher', providers: [RoleProvider.plain(watch)]),
        TestModule('tower', uses: {bells}),
      ]);

      final result = await ContractHarness(
        registry,
        roleOptions: const {'chime': 'loud'},
      ).check(
        const ContractCase('watcher', requested: [ModuleId('watcher')]),
      );

      expect(result.errors, isEmpty);
      expect(result.app, isNotNull);
      // An option of every case that the app lacks the role of, which
      // `smf create` warns of with the same options in its validation,
      // comes first.
      expect(
        [for (final warning in result.warnings) '$warning'],
        [
          equals(
            'warning pipeline.unused_option: --chime has no effect: no '
            'module of the app provides the bells role.',
          ),
          'warning [role:watch] watch.of_data: Of the data.',
          'warning [role:watch] watch.of_choice: Of the choice.',
        ],
      );
      expect(result.issues, result.warnings);
    });

    test(
        'is an error when a choice reports a warning with a code of another '
        'role, and the app is not rendered', () async {
      final watch = TestRole<String>(
        'watch',
        template: TestTemplate(
          warnings: const [
            SmfIssue.warning('Borrowed.', code: 'router.no_start'),
          ],
        ),
      );

      final result = await ContractHarness(
        ModuleRegistry([
          scaffold(),
          TestModule('watcher', providers: [RoleProvider.plain(watch)]),
        ]),
      ).check(
        const ContractCase('watcher', requested: [ModuleId('watcher')]),
      );

      expect(
        result.errors.single.message,
        'The template of the watch role reported a warning with the code '
        '"router.no_start", which is not a code of the watch role: Borrowed.',
      );
      expect(result.errors.single.origin, RoleTemplateOrigin(watch));
      expect(result.warnings, isEmpty);
      expect(result.app, isNull);
      expect(result.choices, {watch: null, appEntryRole: null});
    });

    test(
        'gives the result the data and the roles of its app, with the context '
        'of the harness and the choices of the roles', () async {
      final pick = TestRole<String>(
        'pick',
        options: const [RoleOption(name: 'pick', help: 'What to pick.')],
        template: _PickTemplate(),
      );
      const context = ModuleContext(
        appName: 'bird_watch',
        orgName: 'org.example',
        appIdentity: AppIdentity(
          platforms: ['android'],
          androidApplicationId: 'org.example.bird_watch',
          iosBundleId: 'org.example.bird-watch',
          androidNamespace: 'org.example.bird_watch',
        ),
      );
      final harness = ContractHarness(
        ModuleRegistry([
          scaffold(),
          TestModule(
            'picker',
            providers: [RoleProvider.plain(pick)],
            contributions: [pick.data('seeds')],
          ),
        ]),
        context: context,
      );

      final result = await harness.check(
        const ContractCase(
          'picker',
          requested: [ModuleId('picker')],
          roleOptions: {'pick': 'blue'},
        ),
      );

      expect(result.errors, isEmpty);
      final hook = result.hook!;
      expect(hook.presentRoles, result.resolution!.presentRoles);
      expect(hook.presentRoles, containsAll([appEntryRole, pick]));
      expect(hook.context, same(context));
      expect(hook.choices, {pick: 'blue', appEntryRole: null});
      // A role reads from it what its hooks got when the app was rendered.
      final input = pick.hookInput(hook);
      expect([for (final data in input.data) data.value], ['seeds']);
      expect(input.data.single.origin, const ModuleOrigin(ModuleId('picker')));
      expect(input.choice, 'blue');
      expect(input.context.appName, 'bird_watch');
    });

    group('a question of a role', () {
      /// The harness of an app whose one module provides the role [asking]
      /// with the option `--color`.
      ContractHarness harnessOf(TestRole<String> asking) => ContractHarness(
            ModuleRegistry([
              scaffold(),
              TestModule('asker', providers: [RoleProvider.plain(asking)]),
            ]),
          );

      TestRole<String> colors(RoleTemplate<String> template) =>
          TestRole<String>(
            'colors',
            options: const [RoleOption(name: 'color', help: 'The color.')],
            template: template,
          );

      const asker = ContractCase('asker', requested: [ModuleId('asker')]);

      test(
          'gets the answer of a user who presses Enter, and the options that '
          'make the same choice', () async {
        final asking = colors(_AskTemplate());
        final harness = harnessOf(asking);

        final answered = await harness.check(asker);
        expect(answered.errors, isEmpty);
        expect(answered.choices, {asking: 'green', appEntryRole: null});
        expect(answered.answers, {'color': 'green'});
        expect(answered.app, isNotNull);

        // An option decides without a question.
        final given = await harness.check(
          const ContractCase(
            'asker',
            requested: [ModuleId('asker')],
            roleOptions: {'color': 'red'},
          ),
        );
        expect(given.errors, isEmpty);
        expect(given.choices, {asking: 'red', appEntryRole: null});
        expect(given.answers, isEmpty);
      });

      test(
          'is an error when the options of its role cannot make the answer '
          'without a terminal', () async {
        /// The only error of the app of a role with [template].
        Future<String> errorOf(RoleTemplate<String> template) async {
          final result = await harnessOf(colors(template)).check(asker);
          expect(result.app, isNull);
          expect(result.hook, isNull);
          return result.errors.single.message;
        }

        expect(
          await errorOf(_AskTemplate(optionsFor: (choice) => {})),
          'The colors role asks a question, but its template gives no option '
          'for '
          'the answer, green, so a run without a terminal cannot make the '
          'choice.',
        );
        expect(
          await errorOf(
            _AskTemplate(optionsFor: (choice) => {'colour': '$choice'}),
          ),
          'The template of the colors role gives --colour for an answer, but '
          'the colors role has no such option.',
        );
        expect(
          await errorOf(_AskTemplate(optionsFor: (choice) => {'color': 'red'})),
          'With --color red, the colors role makes the choice red in a run '
          'without a terminal, not green, which the harness answered.',
        );
        expect(
          await errorOf(_AskTemplate(needsTerminal: true)),
          'A run without a terminal cannot make the choices that the harness '
          'answered with --color green: The colors needs a terminal.',
        );
      });

      test('is an error when its template asks without a terminal', () async {
        final questions = <String, Future<void> Function(SmfPrompter)>{
          'Sure?': (prompter) => prompter.confirm('Sure?'),
          'Name?': (prompter) => prompter.input('Name?'),
          'Which one?': (prompter) => prompter.select('Which one?', ['a']),
          'Which?': (prompter) => prompter.multiSelect('Which?', ['a']),
        };
        for (final MapEntry(key: question, value: ask) in questions.entries) {
          // The harness answers the question in a terminal, and then makes
          // the choice again without one, where the option decides.
          final result = await harnessOf(
            colors(
              _AskTemplate(
                alsoDoes: (environment) => ask(environment.prompter),
              ),
            ),
          ).check(asker);

          expect(result.app, isNull, reason: question);
          expect(
            result.errors.single.message,
            'The template of the colors role failed to choose: Bad state: The '
            'contract harness cannot ask: $question',
            reason: question,
          );
        }
      });

      test('is an error when its template runs a command', () async {
        for (final run in <Future<void> Function(SmfProcessRunner)>[
          (runner) => runner.run('git', ['config', 'user.name']),
          (runner) => runner.runInteractive('git', ['config', 'user.name']),
        ]) {
          final result = await harnessOf(
            colors(
              _AskTemplate(
                alsoDoes: (environment) => run(environment.processRunner),
              ),
            ),
          ).check(asker);

          expect(
            result.errors.single.message,
            'The template of the colors role failed to choose: Bad state: The '
            'contract harness runs no commands: git',
          );
        }
      });

      test('lets its template report what it does', () async {
        // As a template that reads the themes of the app to choose does.
        final role = colors(
          _AskTemplate(
            alsoDoes: (environment) async {
              final logger = environment.logger
                ..info('Choosing a color')
                ..detail('Reading lib/theme.dart');
              logger.progress('Reading the light theme')
                ..update('Reading the colors of the light theme')
                ..complete('Read the light theme');
              logger.progress('Reading the dark theme').fail('No dark theme');
              logger
                ..error('lib/theme.dart has no dark theme')
                ..success('Read the themes');
            },
          ),
        );

        final result = await harnessOf(role).check(asker);

        expect(result.errors, isEmpty);
        expect(result.choices, {role: 'green', appEntryRole: null});
      });

      test(
          'is an error when its template warns through the logger, in a '
          'terminal or without one, and the app is not rendered', () async {
        for (final terminal in [true, false]) {
          final role = colors(
            _AskTemplate(
              alsoDoes: (environment) async {
                if (environment.interactive == terminal) {
                  environment.logger.warn('Green unless --color says so');
                }
              },
            ),
          );

          final result = await harnessOf(role).check(asker);

          final error = result.errors.single;
          expect(
            error.message,
            'The template of the colors role warned through the logger in '
            'choose(): Green unless --color says so',
            reason: 'terminal: $terminal',
          );
          expect(error.hint, 'Report it with context.warn() and a code.');
          expect(error.origin, RoleTemplateOrigin(role));
          expect(result.app, isNull);
        }
      });

      test('of every kind gets its default or first choice', () async {
        final curious = TestRole<String>(
          'curious',
          options: const [RoleOption(name: 'answers', help: 'The answers.')],
          template: _CuriousTemplate(),
        );

        final result = await harnessOf(curious).check(asker);

        expect(result.errors, isEmpty);
        // The defaults of confirm, input and multiSelect, and the first
        // choice of a select without a default.
        expect(
          result.choices,
          {curious: 'true, typed, b, one', appEntryRole: null},
        );
        expect(result.answers, {'answers': 'true, typed, b, one'});
      });
    });

    group('a warning of a choice', () {
      /// The result of the app of one module that provides [roles], in their
      /// order.
      Future<ContractResult> checked(List<TestRole<String>> roles) =>
          ContractHarness(
            ModuleRegistry([
              scaffold(),
              TestModule(
                'roles',
                providers: [for (final role in roles) RoleProvider.plain(role)],
              ),
            ]),
          ).check(const ContractCase('roles', requested: [ModuleId('roles')]));

      TestRole<String> plain(String id) =>
          TestRole<String>(id, template: TestTemplate(choice: id));

      /// The template of a role whose app has the mode option `--access`,
      /// which it chooses without a question.
      TestRole<String> doors() => TestRole<String>(
            'doors',
            options: const [
              RoleOption.mode(
                name: 'access',
                help: 'Who may use the app.',
                values: ['members', 'guests'],
              ),
            ],
            template: _ModeTemplate(
              values: const ['members', 'guests'],
              asks: false,
            ),
          );

      /// The only error of [result]: that [role] warned of [message]
      /// through the logger.
      void expectLoggedBy(
        ContractResult result,
        Role role, {
        String message = 'Loud.',
      }) {
        final error = result.errors.single;
        expect(
          error.message,
          'The template of the $role warned through the logger in choose(): '
          '$message',
        );
        expect(error.origin, RoleTemplateOrigin(role));
        expect(result.app, isNull);
      }

      test(
          'through the logger is an error of the role that warns, which asks '
          'nothing, and not of the role that chooses after it', () async {
        final loud = TestRole<String>(
          'loud',
          template: _WarningTemplate(
            logsInTerminal: true,
            logsWithoutTerminal: true,
          ),
        );

        expectLoggedBy(await checked([loud, plain('after')]), loud);
      });

      test(
          'through the logger only in a terminal is an error of the role that '
          'warns, after a role that chooses before it', () async {
        final loud = TestRole<String>(
          'loud',
          template: _WarningTemplate(logsInTerminal: true),
        );

        expectLoggedBy(await checked([plain('before'), loud]), loud);
      });

      test(
          'through the logger only without a terminal is an error of the role '
          'that warns, in an app with a mode option', () async {
        final loud = TestRole<String>(
          'loud',
          template: _WarningTemplate(logsWithoutTerminal: true),
        );

        expectLoggedBy(await checked([doors(), plain('before'), loud]), loud);
      });

      test(
          'is an error of its role when the role warns of other codes without '
          'a terminal than in a terminal, which the matrices replay without a '
          'terminal', () async {
        TestRole<String> quiet({
          bool inTerminal = false,
          bool withoutTerminal = false,
        }) =>
            TestRole<String>(
              'quiet',
              template: _WarningTemplate(
                warnsInTerminal: inTerminal,
                warnsWithoutTerminal: withoutTerminal,
              ),
            );
        const hint = 'The matrices generate the app without a terminal, so '
            'the choice has to warn of the same in both runs.';

        // In a run without a terminal in every app, with or without a mode
        // option, and with the answer to a question.
        for (final (roles, run) in [
          ([plain('before')], 'a run without a terminal'),
          ([doors()], 'a run without a terminal'),
          (
            [
              TestRole<String>(
                'colors',
                options: const [RoleOption(name: 'color', help: '')],
                template: _AskTemplate(),
              ),
            ],
            'a run without a terminal with --color green',
          ),
        ]) {
          final late = quiet(withoutTerminal: true);
          final result = await checked([...roles, late]);

          final error = result.errors.single;
          expect(
            error.message,
            'The quiet role warns of quiet.late in $run, and of nothing in a '
            'terminal, where the harness answered as a user who presses '
            'Enter.',
            reason: run,
          );
          expect(error.hint, hint);
          expect(error.origin, RoleTemplateOrigin(late));
          expect(result.app, isNull);
        }

        final early = quiet(inTerminal: true);
        expect(
          (await checked([plain('before'), early])).errors.single.message,
          'The quiet role warns of nothing in a run without a terminal, and '
          'of quiet.late in a terminal, where the harness answered as a user '
          'who presses Enter.',
        );

        // The same codes in both runs are no problem.
        final always = await checked([
          quiet(inTerminal: true, withoutTerminal: true),
        ]);
        expect(always.errors, isEmpty);
        expect(
          [for (final warning in always.warnings) warning.code],
          ['quiet.late'],
        );
      });
    });

    group('a mode option of a role', () {
      const access = RoleOption.mode(
        name: 'access',
        help: 'Who may use the app.',
        values: ['members', 'guests', 'anyone'],
      );

      /// The role `doors` with the mode option `--access`, whose template
      /// is [template].
      TestRole<String> doors(
        RoleTemplate<String> template, {
        Set<Role> uses = const {},
      }) =>
          TestRole<String>(
            'doors',
            uses: uses,
            options: const [access],
            template: template,
          );

      /// The harness of an app whose one module, `lock`, provides [role].
      ContractHarness harnessOf(
        Role role, {
        Map<String, String?> roleOptions = const {},
      }) =>
          ContractHarness(
            ModuleRegistry([
              scaffold(),
              TestModule('lock', providers: [RoleProvider.plain(role)]),
            ]),
            roleOptions: roleOptions,
          );

      const lock = ContractCase('lock', requested: [ModuleId('lock')]);
      const lockForGuests = ContractCase(
        'lock for guests',
        requested: [ModuleId('lock')],
        roleOptions: {'access': 'guests'},
      );

      test(
          'sets the app of a case with a value apart from the app of the same '
          'modules without it', () async {
        final harness = harnessOf(doors(_ModeTemplate()));

        final byDefault = await harness.check(lock);
        final forGuests = await harness.check(lockForGuests);

        expect(byDefault.errors, isEmpty);
        expect(forGuests.errors, isEmpty);
        expect(byDefault.appKey, 'lock(),scaffold()');
        expect(forGuests.appKey, 'lock(),scaffold() --access=guests');
        expect(
          forGuests.app!.files['lib/access.dart']!.text,
          isNot(byDefault.app!.files['lib/access.dart']!.text),
        );
        // The options of the case in the order of their names, without one
        // that has no value. The key needs no rendered app.
        final unrendered = await ContractHarness(
          harness.registry,
          render: false,
        ).check(
          const ContractCase(
            'lock',
            requested: [ModuleId('lock')],
            roleOptions: {'start': '/home', 'access': 'anyone', 'other': null},
          ),
        );
        expect(
          unrendered.appKey,
          'lock(),scaffold() --access=anyone --start=/home',
        );
      });

      test(
          'gives each provider of its role a case for each value after the '
          'first, with every role that the role uses', () async {
        final nav = TestRole<NoDsl>('nav');
        final tracking = TestRole<NoDsl>(
          'tracking',
          cardinality: RoleCardinality.many,
        );
        final role = doors(_ModeTemplate(), uses: {nav, tracking});
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule('lock', providers: [RoleProvider.plain(role)]),
            TestModule('bolt', providers: [RoleProvider.plain(role)]),
            TestModule('go', providers: [RoleProvider.plain(nav)]),
            TestModule('auto', providers: [RoleProvider.plain(nav)]),
            TestModule('a1', providers: [RoleProvider.plain(tracking)]),
          ]),
        );

        final cases = harness.casesOfRole(role);

        expect(cases.map((c) => '$c'), [
          for (final provider in ['lock', 'bolt']) ...[
            'doors by $provider (go) with nav, tracking',
            'doors by $provider (auto) with nav, tracking',
            'doors by $provider (go) with nav',
            'doors by $provider (auto) with nav',
            'doors by $provider with tracking',
            'doors by $provider',
          ],
          // The first case of each provider once more for each other value.
          for (final provider in ['lock', 'bolt'])
            for (final value in ['guests', 'anyone'])
              'doors by $provider (go) with nav, tracking --access=$value',
        ]);
        final withoutValue = cases.first;
        final forAnyone = cases.singleWhere(
          (c) =>
              c.name == 'doors by lock (go) with nav, tracking --access=anyone',
        );
        expect(withoutValue.roleOptions, isEmpty);
        expect(forAnyone.roleOptions, {'access': 'anyone'});
        expect(forAnyone.requested, withoutValue.requested);
        expect(forAnyone.picks, withoutValue.picks);

        // Each of them builds an app of its own, which the harness keeps.
        final results = await harness.checkAll();
        expect(
          [
            for (final result in results)
              for (final issue in result.errors)
                '${result.contractCase}: $issue',
          ],
          isEmpty,
        );
        expect(
          [
            for (final result in results)
              if (result.contractCase.roleOptions.isNotEmpty)
                '${result.contractCase}',
          ],
          [
            for (final provider in ['lock', 'bolt'])
              for (final value in ['guests', 'anyone'])
                'doors by $provider (go) with nav, tracking --access=$value',
          ],
        );
        final keys = [for (final result in results) result.appKey];
        expect(keys.toSet(), hasLength(keys.length));
      });

      test(
          'gives a role with two of them a case for each value of each, not '
          'for each pair of their values', () {
        final clock = TestRole<String>(
          'clock',
          options: const [
            RoleOption.mode(name: 'hours', help: '', values: ['24', '12']),
            RoleOption.mode(
              name: 'hands',
              help: '',
              values: ['two', 'three', 'none'],
            ),
          ],
          template: TestTemplate(),
        );

        final cases = harnessOf(clock).casesOfRole(clock);

        expect(cases.map((c) => '$c'), [
          'clock by lock',
          'clock by lock --hours=12',
          'clock by lock --hands=three',
          'clock by lock --hands=none',
        ]);
        expect(cases.map((c) => c.roleOptions), [
          isEmpty,
          {'hours': '12'},
          {'hands': 'three'},
          {'hands': 'none'},
        ]);
      });

      test('gives the hooks of the app of a case with a value that choice',
          () async {
        final role = doors(_ModeTemplate());
        final harness = harnessOf(role);

        final result = await harness.check(
          harness.casesOfRole(role).singleWhere(
                (c) => c.name == 'doors by lock --access=guests',
              ),
        );

        expect(result.errors, isEmpty);
        expect(result.choices, {role: 'guests', appEntryRole: null});
        // The option decides, so the harness answers nothing.
        expect(result.answers, isEmpty);
        expect(role.hookInput(result.hook!).choice, 'guests');
        expect(
          result.app!.files['lib/access.dart']!.text,
          "const access = 'guests';\n",
        );
      });

      test(
          'has no case of its own for a value that the harness gives every '
          'case', () async {
        final role = doors(_ModeTemplate());
        final harness =
            harnessOf(role, roleOptions: const {'access': 'guests'});

        expect(harness.casesOfRole(role).map((c) => '$c'), ['doors by lock']);
        final results = await harness.checkAll();
        expect(results.map((result) => '${result.contractCase}'), [
          'scaffold',
          'lock',
        ]);
        expect(results.last.errors, isEmpty);
        expect(results.last.choices![role], 'guests');
        // An option without a value fixes nothing.
        expect(
          harnessOf(role, roleOptions: const {'access': null})
              .casesOfRole(role)
              .map((c) => '$c'),
          [
            'doors by lock',
            'doors by lock --access=guests',
            'doors by lock --access=anyone',
          ],
        );
      });

      test(
          'gives each app with every module a case for each other '
          'combination of the values of the options of its roles', () {
        final nav = TestRole<NoDsl>('nav');
        final role = doors(_ModeTemplate());
        final clock = TestRole<String>(
          'clock',
          options: const [
            RoleOption.mode(name: 'hours', help: '', values: ['24', '12']),
            // No mode: a value of it sets no app apart.
            RoleOption(name: 'zone', help: '', allowed: ['utc', 'local']),
          ],
          template: TestTemplate(),
        );
        // A role of the registry that no module provides.
        final bells = TestRole<String>(
          'bells',
          options: const [
            RoleOption.mode(name: 'chime', help: '', values: ['on', 'off']),
          ],
          template: TestTemplate(),
        );
        final modules = [
          scaffold(),
          TestModule('go', providers: [RoleProvider.plain(nav)]),
          TestModule('auto', providers: [RoleProvider.plain(nav)]),
          TestModule('lock', providers: [RoleProvider.plain(role)]),
          TestModule('dial', providers: [RoleProvider.plain(clock)]),
          TestModule('tower', uses: {bells}),
        ];
        final harness = ContractHarness(ModuleRegistry(modules));

        final every = harness.casesOfAll();
        expect(every.map((c) => '$c'), [
          'every module (go)',
          'every module (auto)',
        ]);
        final cases = harness.casesOfModes();

        expect(cases.map((c) => '$c'), [
          for (final app in every) ...[
            '$app --hours=12',
            '$app --access=guests',
            '$app --access=guests --hours=12',
            '$app --access=anyone',
            '$app --access=anyone --hours=12',
          ],
        ]);
        expect(
          cases.map((c) => c.roleOptions),
          [
            for (final _ in every) ...[
              {'hours': '12'},
              {'access': 'guests'},
              {'access': 'guests', 'hours': '12'},
              {'access': 'anyone'},
              {'access': 'anyone', 'hours': '12'},
            ],
          ],
        );
        for (final (index, contractCase) in cases.indexed) {
          final app = every[index ~/ 5];
          expect(contractCase.requested, app.requested);
          expect(contractCase.picks, app.picks);
        }

        // A value that the harness gives every case is no dimension.
        expect(
          ContractHarness(
            ModuleRegistry(modules),
            roleOptions: const {'access': 'guests'},
          ).casesOfModes().map((c) => '$c'),
          ['every module (go) --hours=12', 'every module (auto) --hours=12'],
        );
        // Nor has a registry without such an option any such case.
        expect(
          ContractHarness(ModuleRegistry(modules.sublist(0, 3))).casesOfModes(),
          isEmpty,
        );
      });

      /// The errors of the app of the role with [template], which the
      /// harness does not render with them, for [contractCase].
      Future<List<SmfIssue>> errorsOf(
        RoleTemplate<String> template, [
        ContractCase contractCase = lock,
      ]) async {
        final result = await harnessOf(doors(template)).check(contractCase);
        if (result.errors.isNotEmpty) {
          expect(result.app, isNull);
          expect(result.hook, isNull);
          expect(result.choices, isNotNull);
        }
        return result.errors;
      }

      test('passes with a template that asks, and with one that does not',
          () async {
        final asking = doors(_ModeTemplate());
        final asked = await harnessOf(asking).check(lock);
        expect(asked.errors, isEmpty);
        expect(asked.choices![asking], 'members');
        // The answer of the user who presses Enter.
        expect(asked.answers, {'access': 'members'});

        final silent = doors(_ModeTemplate(asks: false));
        final unasked = await harnessOf(silent).check(lock);
        expect(unasked.errors, isEmpty);
        expect(unasked.choices![silent], 'members');
        expect(unasked.answers, isEmpty);
      });

      /// The origin of an issue of the template of the role `doors`.
      final ofDoors = isA<RoleTemplateOrigin>()
          .having((origin) => origin.role.id, 'role', 'doors');

      test(
          'is an error when the choice without it is not its first value, '
          'the default', () async {
        // The question offers another value first.
        final offered = await errorsOf(_ModeTemplate(enter: 'guests'));
        expect(
          offered.single.message,
          'Without --access, the doors role makes the choice guests when the '
          'user presses Enter at its question, for which its template gives '
          '--access guests, not --access members: the first value of a mode '
          'option is its default.',
        );
        expect(offered.single.origin, ofDoors);
        expect(offered.single.hint, contains('offers first'));

        // The template gives no option for a choice that it made without
        // asking, so nothing tells which value the app has.
        final unnamed = await errorsOf(
          _ModeTemplate(asks: false, optionsFor: (choice) => const {}),
        );
        expect(
          unnamed.single.message,
          'Without --access, the doors role makes the choice members in a '
          'terminal and in a run without a terminal, for which its template '
          'gives no --access, not --access members: the first value of a '
          'mode option is its default.',
        );
        expect(unnamed.single.hint, contains('optionsOf()'));
      });

      test(
          'is an error when a run without a terminal needs it, or chooses '
          'another value than the first without it', () async {
        // As a template that asks in a terminal, and cannot decide without.
        final needed = await errorsOf(_ModeTemplate(needsOption: true));
        expect(
          needed.single.message,
          'The doors role cannot choose in a run without a terminal and '
          'without --access: Give --access.',
        );
        expect(needed.single.origin, ofDoors);
        expect(needed.single.hint, contains('first value'));

        final other = await errorsOf(
          _ModeTemplate(withoutTerminal: 'guests'),
        );
        expect(
          other.single.message,
          'Without --access, the doors role makes the choice guests in a run '
          'without a terminal, for which its template gives --access guests, '
          'not --access members: the first value of a mode option is its '
          'default.',
        );
        expect(other.single.origin, ofDoors);

        // With the option, neither run has a choice to make.
        expect(
          await errorsOf(_ModeTemplate(needsOption: true), lockForGuests),
          isEmpty,
        );
      });

      test(
          'names the role that cannot choose without a terminal, among '
          'roles without a template and roles that chose', () async {
        // The harness answers the question of the colors, so its option is
        // part of the run without a terminal; the doors come after a role
        // without a template and one that makes its choice.
        final nav = TestRole<NoDsl>('nav');
        final colors = TestRole<String>(
          'colors',
          options: const [RoleOption(name: 'color', help: 'The color.')],
          template: _AskTemplate(),
        );
        final role = doors(_ModeTemplate(needsOption: true));
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule('go', providers: [RoleProvider.plain(nav)]),
            TestModule('asker', providers: [RoleProvider.plain(colors)]),
            TestModule('lock', providers: [RoleProvider.plain(role)]),
          ]),
        );

        final result = await harness.check(
          const ContractCase(
            'all',
            requested: [ModuleId('go'), ModuleId('asker'), ModuleId('lock')],
          ),
        );

        expect(
          result.errors.single.message,
          'The doors role cannot choose in a run without a terminal and '
          'without --access: Give --access.',
        );
        expect(result.errors.single.origin, ofDoors);
      });

      test('is an error when the choice with a value is not that value',
          () async {
        // The template does not read the option.
        final ignored = await errorsOf(
          _ModeTemplate(readsOption: false),
          lockForGuests,
        );
        // It asks instead, in a terminal, and chooses its default without
        // one: one problem of both runs.
        expect(
          ignored.single.message,
          'With --access guests, the doors role makes the choice members '
          'when the user presses Enter at its question and in a run without '
          'a terminal, for which its template gives --access members, not '
          '--access guests: the choice of a mode option is its value.',
        );
        expect(ignored.single.origin, ofDoors);
        expect(ignored.single.hint, contains('choose()'));

        // So is the value that the harness gives every case.
        final everywhere = await harnessOf(
          doors(_ModeTemplate(readsOption: false)),
          roleOptions: const {'access': 'anyone'},
        ).check(lock);
        expect(
          everywhere.errors.single.message,
          startsWith('With --access anyone, the doors role makes the choice'),
        );
      });

      test(
          'is an error when the choice with a value is not that value in a '
          'run without a terminal, as the matrices generate every app',
          () async {
        // The template reads the option only in a terminal: without one it
        // chooses the first value before it looks at the option.
        final template = _ModeTemplate(readsOptionWithoutTerminal: false);
        final unread = await errorsOf(template, lockForGuests);
        expect(
          unread.single.message,
          'With --access guests, the doors role makes the choice members in '
          'a run without a terminal, for which its template gives --access '
          'members, not --access guests: the choice of a mode option is its '
          'value.',
        );
        expect(unread.single.origin, ofDoors);

        // So the cases of the other values of its role fail, and render no
        // app with a choice that no run without a terminal makes.
        final results = await harnessOf(doors(template)).checkAll();
        expect(
          {
            for (final result in results)
              '${result.contractCase}': (
                result.errors.length,
                result.app != null,
              ),
          },
          {
            'scaffold': (0, true),
            'lock': (0, true),
            'doors by lock --access=guests': (1, false),
            'doors by lock --access=anyone': (1, false),
          },
        );
      });

      test(
          'is an error when the choice of its role differs between a '
          'terminal and a run without one in a part that is no mode', () async {
        // A role that asks nothing: the harness has no answer of it to make
        // again, with which it holds the choices of the roles that ask to
        // one another.
        final noted = await errorsOf(
          _ModeTemplate(asks: false, notesRun: true),
        );
        expect(
          noted.single.message,
          'The doors role makes the choice members/script in a run without a '
          'terminal, not members/terminal, its choice in a terminal with the '
          'same options: a run without a terminal would generate another app '
          'than the harness renders.',
        );
        expect(noted.single.origin, ofDoors);
        expect(
          noted.single.hint,
          'The choices of a role with a mode option compare by value, and '
          'are the same with a terminal and without one.',
        );

        // With a value of the option, no role has a question to answer.
        final given = await errorsOf(
          _ModeTemplate(notesRun: true),
          lockForGuests,
        );
        expect(
          given.single.message,
          startsWith(
            'The doors role makes the choice guests/script in a run without '
            'a terminal, not guests/terminal, its choice in a terminal',
          ),
        );
      });

      test(
          'reports a choice of another value once when a terminal and a run '
          'without one make it, and tells whether its role asked', () async {
        const rest = 'for which its template gives --access anyone, not '
            '--access members: the first value of a mode option is its '
            'default.';

        // Chosen without a question.
        final silent = await errorsOf(
          _ModeTemplate(
            asks: false,
            enter: 'anyone',
            withoutTerminal: 'anyone',
          ),
        );
        expect(
          silent.single.message,
          'Without --access, the doors role makes the choice anyone in a '
          'terminal and in a run without a terminal, $rest',
        );

        // Offered first in a question.
        final asked = await errorsOf(
          _ModeTemplate(enter: 'anyone', withoutTerminal: 'anyone'),
        );
        expect(
          asked.single.message,
          'Without --access, the doors role makes the choice anyone when the '
          'user presses Enter at its question and in a run without a '
          'terminal, $rest',
        );

        // Another value in each run is a problem of each.
        final two = await errorsOf(
          _ModeTemplate(
            asks: false,
            enter: 'anyone',
            withoutTerminal: 'guests',
          ),
        );
        expect(two, hasLength(2));
        expect(
          two.first.message,
          'Without --access, the doors role makes the choice anyone in a '
          'terminal, $rest',
        );
        expect(
          two.last.message,
          startsWith(
            'Without --access, the doors role makes the choice guests in a '
            'run without a terminal, for which its template gives --access '
            'guests, not --access members',
          ),
        );
      });

      group('with a second role', () {
        const hours = RoleOption.mode(
          name: 'hours',
          help: 'The hours of the clock.',
          values: ['24', '12'],
        );

        /// The role `clock` with the mode option `--hours`.
        TestRole<String> clock(RoleTemplate<String> template) =>
            TestRole<String>(
              'clock',
              options: const [hours],
              template: template,
            );

        _ModeTemplate hoursTemplate({bool needsOption = false}) =>
            _ModeTemplate(
              name: 'hours',
              values: const ['24', '12'],
              needsOption: needsOption,
            );

        /// The errors of the app of the doors with [access], provided by
        /// `lock`, and of [second], provided by `dial`, whose role chooses
        /// after the doors.
        Future<List<SmfIssue>> errorsWith(
          RoleTemplate<String> access,
          Role second,
        ) async {
          final result = await ContractHarness(
            ModuleRegistry([
              scaffold(),
              TestModule(
                'lock',
                providers: [RoleProvider.plain(doors(access))],
              ),
              TestModule('dial', providers: [RoleProvider.plain(second)]),
            ]),
          ).check(
            const ContractCase(
              'both',
              requested: [ModuleId('lock'), ModuleId('dial')],
            ),
          );
          expect(result.app, isNull);
          expect(result.choices, isNotNull);
          return result.errors;
        }

        test(
            'that cannot choose without a terminal, names the options of '
            'that role only', () async {
          final errors = await errorsWith(
            _ModeTemplate(),
            clock(hoursTemplate(needsOption: true)),
          );

          expect(
            errors.single.message,
            'The clock role cannot choose in a run without a terminal and '
            'without --hours: Give --hours.',
          );
          expect(errors.single.hint, contains('first value'));
          expect(
            errors.single.origin,
            isA<RoleTemplateOrigin>()
                .having((origin) => origin.role.id, 'role', 'clock'),
          );
        });

        test(
            'that has no mode option and cannot choose without a terminal, '
            'says so without the advice for a mode option', () async {
          // No role asks, so the harness has no answers to make again in
          // a run without a terminal, where it would find this already.
          final errors = await errorsWith(
            _ModeTemplate(asks: false),
            TestRole<String>(
              'colors',
              options: const [RoleOption(name: 'color', help: 'The color.')],
              template: _TerminalOnlyTemplate(),
            ),
          );

          expect(
            errors.single.message,
            'The colors role cannot choose in a run without a terminal: Give '
            '--color.',
          );
          expect(errors.single.hint, isNull);
          expect(
            errors.single.origin,
            isA<RoleTemplateOrigin>()
                .having((origin) => origin.role.id, 'role', 'colors'),
          );
        });

        test(
            'that cannot choose without a terminal, still holds the roles '
            'that chose before it to their options', () async {
          final errors = await errorsWith(
            _ModeTemplate(withoutTerminal: 'guests'),
            clock(hoursTemplate(needsOption: true)),
          );

          expect(errors, hasLength(2));
          expect(
            errors.first.message,
            'The clock role cannot choose in a run without a terminal and '
            'without --hours: Give --hours.',
          );
          expect(
            errors.last.message,
            'Without --access, the doors role makes the choice guests in a '
            'run without a terminal, for which its template gives --access '
            'guests, not --access members: the first value of a mode option '
            'is its default.',
          );
        });
      });

      test(
          'is an error of its role when the template asks in a run without '
          'a terminal', () async {
        final errors = await errorsOf(_ModeTemplate(asksWithoutTerminal: true));

        expect(
          errors.single.message,
          'The doors role cannot choose in a run without a terminal and '
          'without --access: The template of the doors role failed to '
          'choose: Bad state: The contract harness cannot ask: Which access?',
        );
        expect(errors.single.origin, ofDoors);
        expect(errors.single.hint, contains('asks nothing'));
      });
    });

    test('a harness that does not render leaves the app out', () async {
      final harness = ContractHarness(registry, render: false);
      final result = await harness.check(
        const ContractCase('scaffold', requested: [ModuleId('scaffold')]),
      );

      expect(result.errors, isEmpty);
      expect(result.app, isNull);
      expect(result.choices, isNull);
      expect(result.hook, isNull);
    });

    test('problems of rendering become issues', () async {
      final harness = ContractHarness(
        ModuleRegistry([
          scaffold(),
          TestModule(
            'broken',
            contributions: [
              BrickContribution(bundle('b', files: {'lib/b.dart': '{{x}}'})),
            ],
          ),
        ]),
      );

      final result = await harness.check(
        const ContractCase('broken', requested: [ModuleId('broken')]),
      );

      expect(result.app, isNull);
      expect(
        result.errors.single.message,
        startsWith('The template lib/b.dart in the brick b of broken reads '
            'x, which neither the brick nor a render hook of broken sets'),
      );
    });

    group('checkRendered', () {
      final nav = TestRole<NoDsl>('nav');
      BrickContribution dart(String path, String text) =>
          BrickContribution(bundle(path, files: {path: text}));
      final modules = <SmfModule>[
        scaffold(),
        TestModule(
          'lib_a',
          contributions: [dart('lib/a/a.dart', 'class A {}\n')],
        ),
        TestModule(
          'go',
          providers: [RoleProvider.plain(nav)],
          contributions: [dart('lib/nav/nav.dart', 'class Nav {}\n')],
        ),
        TestModule(
          'user',
          uses: {nav},
          contributions: [
            dart(
              'lib/user/user.dart',
              // A library of the SDK is always there.
              "import 'dart:async';\n"
                  "import 'package:contract_app/a/a.dart';\n"
                  "import 'package:contract_app/nowhere.dart';\n"
                  "import 'package:zeta/zeta.dart';\n"
                  "import '../nav/nav.dart';\n"
                  "import '../main.dart';\n"
                  '\n'
                  'final a = A();\n',
            ),
            const SocketContribution.code(
              AppEntryRole.bootstrapLate,
              Fragment('A();', imports: [ImportRef.app('a/a.dart')]),
            ),
          ],
        ),
        TestModule(
          'dependent',
          dependsOn: {'lib_a'},
          contributions: [
            dart(
              'lib/dependent/dependent.dart',
              "import '../a/a.dart';\n\nfinal a = A();\n",
            ),
          ],
        ),
      ];

      test('reports imports outside the reach of their user', () async {
        final harness = ContractHarness(ModuleRegistry(modules));
        final result = await harness.check(
          const ContractCase(
            'user',
            requested: [
              ModuleId('user'),
              ModuleId('lib_a'),
              ModuleId('go'),
              ModuleId('dependent'),
            ],
          ),
        );

        expect(
          [for (final issue in result.errors) issue.message],
          [
            equals(
              'lib/bootstrap.dart imports lib/a/a.dart for a fragment of user, '
              'but that file is of lib_a, which user neither depends on nor '
              'knows through a role.',
            ),
            equals(
              'lib/user/user.dart imports lib/a/a.dart in the template of '
              'user, but that file is of lib_a, which user neither depends '
              'on nor knows through a role.',
            ),
            equals(
              'lib/user/user.dart imports package:contract_app/nowhere.dart '
              'in the template of user, but the app has no lib/nowhere.dart.',
            ),
            equals(
              'lib/user/user.dart imports package:zeta/zeta.dart in the '
              'template of user, but the app does not depend on zeta.',
            ),
            equals(
              'lib/user/user.dart imports lib/nav/nav.dart in the template of '
              'user, but that file is of go, which user neither depends on '
              'nor knows through a role.',
            ),
          ],
        );
        // The app with its problems, and what its roles got.
        expect(result.app, isNotNull);
        expect(result.hook!.presentRoles, result.resolution!.presentRoles);
      });

      test(
          'reports an import of a file of a role that its user only feeds, '
          'which gives it no symbol of the role', () async {
        final bridges = TestRole<String>(
          'bridges',
          template: TestTemplate<String>(
            contributions: [
              dart('lib/core/bridges.dart', 'class Bridges {}\n'),
            ],
          ),
        );
        String importer(String id) =>
            "import '../core/bridges.dart';\n\nfinal $id = Bridges();\n";
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule(
              'home',
              feeds: {bridges},
              contributions: [
                bridges.data('from home'),
                dart('lib/home/home.dart', importer('home')),
              ],
            ),
            TestModule(
              'user',
              uses: {bridges},
              contributions: [dart('lib/user/user.dart', importer('user'))],
            ),
            TestModule('riverpod', providers: [RoleProvider.plain(bridges)]),
          ]),
        );

        final result = await harness.check(harness.casesOfAll().single);

        expect(
          [for (final issue in result.errors) issue.message],
          [
            equals(
              'lib/home/home.dart imports lib/core/bridges.dart in the '
              'template of home, but that file is of role:bridges, which home '
              'neither depends on nor knows through a role.',
            ),
          ],
        );
      });

      test(
          'reports each library that a configuration of a conditional import '
          'or export names, as it reports a plain one', () async {
        // A build for Android or iOS takes the library of dart.library.io.
        String conditional(String directive, String uri) =>
            "$directive 'dart:async' if (dart.library.io) '$uri';\n";
        final harness = ContractHarness(
          ModuleRegistry([
            ...modules,
            TestModule(
              'chooser',
              uses: {nav},
              contributions: [
                dart(
                  'lib/chooser/chooser.dart',
                  '${conditional('import', 'package:contract_app/a/a.dart')}'
                      '${conditional(
                    'import',
                    'package:contract_app/nowhere.dart',
                  )}'
                      '${conditional('import', 'package:zeta/zeta.dart')}'
                      '${conditional('export', '../nav/nav.dart')}',
                ),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase(
            'chooser',
            requested: [
              ModuleId('chooser'),
              ModuleId('lib_a'),
              ModuleId('go'),
            ],
          ),
        );

        expect(
          [for (final issue in result.errors) issue.message],
          [
            equals(
              'lib/chooser/chooser.dart imports lib/a/a.dart in the template of '
              'chooser, but that file is of lib_a, which chooser neither '
              'depends on nor knows through a role.',
            ),
            equals(
              'lib/chooser/chooser.dart imports '
              'package:contract_app/nowhere.dart in the template of '
              'chooser, but the app has no lib/nowhere.dart.',
            ),
            equals(
              'lib/chooser/chooser.dart imports package:zeta/zeta.dart in the '
              'template of chooser, but the app does not depend on zeta.',
            ),
            equals(
              'lib/chooser/chooser.dart exports lib/nav/nav.dart in the '
              'template of chooser, but that file is of go, which chooser '
              'neither depends on nor knows through a role.',
            ),
          ],
        );
      });

      test(
          'reports an import that the app cannot resolve on the module whose '
          'fragment needs it', () async {
        final harness = ContractHarness(
          ModuleRegistry([
            ...modules,
            TestModule(
              'teller',
              contributions: const [
                SocketContribution.code(
                  AppEntryRole.bootstrapLate,
                  Fragment(
                    'tell();',
                    imports: [
                      ImportRef.app('nowhere.dart'),
                      ImportRef('package:zeta/zeta.dart'),
                    ],
                  ),
                ),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase('teller', requested: [ModuleId('teller')]),
        );

        // The file is of scaffold, but the fragment of teller needs them.
        expect(
          [
            for (final issue in result.errors)
              '${issue.origin}: ${issue.message}',
          ],
          [
            equals(
              'teller: lib/bootstrap.dart imports '
              'package:contract_app/nowhere.dart for a fragment of teller, '
              'but the app has no lib/nowhere.dart.',
            ),
            equals(
              'teller: lib/bootstrap.dart imports package:zeta/zeta.dart for '
              'a fragment of teller, but the app does not depend on zeta.',
            ),
          ],
        );
      });

      test(
          'imports of a fragment variable belong to the owner of its render '
          'hook', () async {
        final shelf = TestRole<String>('shelf');
        final harness = ContractHarness(
          ModuleRegistry([
            ...modules,
            TestModule(
              'store',
              providers: [
                _VarsProvider(
                  shelf,
                  const {
                    'code': Fragment(
                      'final a = a0.A();\nfinal item = i0.Item();',
                      imports: [
                        ImportRef.app('a/a.dart', prefix: 'a0'),
                        ImportRef.app('item/item.dart', prefix: 'i0'),
                      ],
                    ),
                  },
                ),
              ],
              contributions: [dart('lib/store/store.dart', '{{{code}}}\n')],
            ),
            TestModule(
              'item',
              requires: {shelf},
              contributions: [
                shelf.data('item'),
                dart('lib/item/item.dart', 'class Item {}\n'),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase(
            'store',
            requested: [ModuleId('store'), ModuleId('lib_a'), ModuleId('item')],
          ),
        );

        // The provider renders the data of the role, so it may import the
        // files of the module that contributes it, but no other.
        expect(
          result.errors.single.message,
          'lib/store/store.dart imports lib/a/a.dart for a fragment of store, '
          'but that file is of lib_a, which store neither depends on nor '
          'knows through a role.',
        );
        expect(
          [
            for (final added
                in result.app!.files['lib/store/store.dart']!.addedImports)
              '${added.import.uri} ${added.contributor}',
          ],
          [
            'package:contract_app/a/a.dart store',
            'package:contract_app/item/item.dart store',
          ],
        );
      });

      test(
          'what a render hook of the template or of a provider of a role '
          'gives may import the files of the modules that give data to the '
          'role, also of those that only feed it, or to a role that it '
          'requires or uses, and the template of a brick may not', () async {
        // As the layout role shows the destinations of the router role,
        // with the icons that the features give them.
        final shelf = TestRole<String>('shelf');
        final label = TestRole<String>('label');
        // A role that the role of the test neither requires nor uses.
        final stock = TestRole<String>('stock');
        const code = {
          'code': Fragment(
            'final a = a0.A();\n'
            'final item = i0.Item();\n'
            'final tag = t0.Tag();\n'
            'final pin = p0.Pin();\n'
            'final crate = c0.Crate();',
            imports: [
              ImportRef.app('a/a.dart', prefix: 'a0'),
              ImportRef.app('item/item.dart', prefix: 'i0'),
              ImportRef.app('tag/tag.dart', prefix: 't0'),
              ImportRef.app('pin/pin.dart', prefix: 'p0'),
              ImportRef.app('crate/crate.dart', prefix: 'c0'),
            ],
          ),
        };
        // A file of a render hook, and the template of a brick, each with
        // the same imports by hand.
        const byHand = "import '../a/a.dart';\n"
            "import '../item/item.dart';\n"
            "import '../tag/tag.dart';\n"
            "import '../pin/pin.dart';\n"
            "import '../crate/crate.dart';\n";
        final display = TestRole<String>(
          'display',
          requires: {shelf},
          uses: {label},
          template: _VarsTemplate(
            code,
            [
              dart('lib/display/display.dart', '{{{code}}}\n'),
              dart('lib/display/written.dart', byHand),
            ],
            files: const {'lib/display/hooked.dart': byHand},
          ),
        );
        final harness = ContractHarness(
          ModuleRegistry([
            ...modules,
            TestModule('store', providers: [RoleProvider.plain(shelf)]),
            TestModule('labels', providers: [RoleProvider.plain(label)]),
            TestModule('depot', providers: [RoleProvider.plain(stock)]),
            TestModule(
              'screen',
              providers: [
                _VarsProvider(
                  display,
                  code,
                  files: const {'lib/screen/hooked.dart': byHand},
                ),
              ],
              contributions: [
                dart('lib/screen/screen.dart', '{{{code}}}\n'),
                dart('lib/screen/written.dart', byHand),
              ],
            ),
            TestModule(
              'item',
              requires: {shelf},
              contributions: [
                shelf.data('item'),
                dart('lib/item/item.dart', 'class Item {}\n'),
              ],
            ),
            TestModule(
              'tag',
              uses: {label},
              contributions: [
                label.data('tag'),
                dart('lib/tag/tag.dart', 'class Tag {}\n'),
              ],
            ),
            // A module that gives the role data alone.
            TestModule(
              'pin',
              feeds: {shelf},
              contributions: [
                shelf.data('pin'),
                dart('lib/pin/pin.dart', 'class Pin {}\n'),
              ],
            ),
            TestModule(
              'crate',
              requires: {stock},
              contributions: [
                stock.data('crate'),
                dart('lib/crate/crate.dart', 'class Crate {}\n'),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase(
            'screen',
            requested: [
              ModuleId('screen'),
              ModuleId('store'),
              ModuleId('labels'),
              ModuleId('depot'),
              ModuleId('lib_a'),
              ModuleId('item'),
              ModuleId('tag'),
              ModuleId('pin'),
              ModuleId('crate'),
            ],
          ),
        );

        // What each of the two may not import: for a fragment and in a
        // file of its render hook, the file of a module that gives none of
        // these roles data, and the file of one that gives data to another
        // role; in the template of a brick, the file of every module.
        String refused(
          String file,
          String target,
          String how,
          String who, {
          bool hint = false,
        }) =>
            '$file imports lib/$target/$target.dart $how $who, but that file '
            'is of $target, which $who neither depends on nor knows through '
            'a role.${hint ? ' (with a hint)' : ''}';
        const ofA = 'lib_a';
        expect(
          [
            for (final issue in result.errors)
              '${issue.message}${issue.hint == null ? '' : ' (with a hint)'}'
                  // The file of lib_a is not named after its module.
                  .replaceAll('lib/a/a.dart', 'lib/$ofA/$ofA.dart'),
          ],
          unorderedEquals([
            for (final (who, directory) in [
              ('role:display', 'display'),
              ('screen', 'screen'),
            ]) ...[
              for (final target in [ofA, 'crate']) ...[
                refused(
                  'lib/$directory/$directory.dart',
                  target,
                  'for a fragment of',
                  who,
                ),
                refused(
                  'lib/$directory/hooked.dart',
                  target,
                  'in a file of the render hook of',
                  who,
                ),
                refused(
                  'lib/$directory/written.dart',
                  target,
                  'in the template of',
                  who,
                ),
              ],
              for (final target in ['item', 'tag', 'pin'])
                refused(
                  'lib/$directory/written.dart',
                  target,
                  'in the template of',
                  who,
                  hint: true,
                ),
            ],
          ]),
        );
        const hint = 'The owner of that file gives data to a role that '
            'screen renders. Code may use the file only where a render hook '
            'of screen gives the import with the code that needs it: as an '
            'import of a fragment of the hook, for a variable or for a '
            'socket, or in a file that the hook generates. Of any other '
            'import, the harness cannot tell that it follows the data.';
        expect(
          {
            for (final issue in result.errors)
              if (issue.origin == const ModuleOrigin(ModuleId('screen')))
                if (issue.hint case final hint?) hint,
          },
          {hint},
        );
      });

      test(
          'a fragment of a contribution opens no file through the data of a '
          'role, as a fragment of a render hook does: neither the code of a '
          'variable that depends on a role, nor a fragment for a socket; and '
          'an export follows the same rule as an import', () async {
        final shelf = TestRole<String>('shelf');
        // The same imports with the code of a contribution, which is the
        // same whatever the modules give the role, and with the code of a
        // render hook, which the hook wrote from what they gave.
        const item = ImportRef.app('item/item.dart', prefix: 'i0');
        const tag = ImportRef.app('tag/tag.dart', prefix: 't0');
        List<Contribution> contributed(String owner, Role role) => [
              BrickContribution(
                bundle(
                  '${owner}_bricks',
                  files: {
                    'lib/$owner/contributed.dart': 'final item = {{{item}}};\n',
                    'lib/$owner/hooked.dart': 'final tag = {{{tag}}};\n',
                    'lib/$owner/exported.dart': "export '../tag/tag.dart';\n",
                  },
                ),
                vars: {
                  'item': RoleVar(
                    role,
                    present: const Fragment('i0.Item()', imports: [item]),
                    absent: 'null',
                  ),
                },
              ),
              const SocketContribution.code(
                AppEntryRole.bootstrapLate,
                Fragment('i0.Item();', imports: [item]),
              ),
            ];
        const hookVars = {
          'tag': Fragment('t0.Tag()', imports: [tag]),
        };
        // A fragment of a hook needs the import of the contributions too:
        // the import is still one that a contribution needs.
        const hookFragments = [
          SocketContribution.code(
            AppEntryRole.bootstrapLate,
            Fragment('t0.Tag(); i0.Item();', imports: [tag, item]),
          ),
        ];
        // A file of a render hook that exports a file of a module.
        const relay = "export '../tag/tag.dart';\n";
        late final TestRole<String> display;
        display = TestRole<String>(
          'display',
          requires: {shelf},
          template: _VarsTemplate(
            hookVars,
            // The role of the variable is that of the template, which
            // every app of the template has.
            [],
            files: const {'lib/display/relay.dart': relay},
            fragments: hookFragments,
            contributionsOf: () => contributed('display', display),
          ),
        );
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule('store', providers: [RoleProvider.plain(shelf)]),
            TestModule(
              'screen',
              providers: [
                _VarsProvider(
                  display,
                  hookVars,
                  files: const {'lib/screen/relay.dart': relay},
                  fragments: hookFragments,
                ),
              ],
              contributions: contributed('screen', display),
            ),
            // Both give data to the role that the role of the two requires.
            for (final (module, type) in [('item', 'Item'), ('tag', 'Tag')])
              TestModule(
                module,
                requires: {shelf},
                contributions: [
                  shelf.data(module),
                  dart('lib/$module/$module.dart', 'class $type {}\n'),
                ],
              ),
          ]),
        );

        final result = await harness.check(
          const ContractCase(
            'screen',
            requested: [
              ModuleId('screen'),
              ModuleId('store'),
              ModuleId('item'),
              ModuleId('tag'),
            ],
          ),
        );

        String refused(String use, String who, String owner) =>
            '$use $who, but that file is of $owner, which $who neither '
            'depends on nor knows through a role.';
        expect(
          [for (final issue in result.errors) issue.message],
          unorderedEquals([
            for (final (who, directory) in [
              ('role:display', 'display'),
              ('screen', 'screen'),
            ]) ...[
              refused(
                'lib/$directory/contributed.dart imports lib/item/item.dart '
                    'for a fragment of',
                who,
                'item',
              ),
              refused(
                'lib/bootstrap.dart imports lib/item/item.dart for a '
                    'fragment of',
                who,
                'item',
              ),
              refused(
                'lib/$directory/exported.dart exports lib/tag/tag.dart in '
                    'the template of',
                who,
                'tag',
              ),
            ],
          ]),
        );
        String hintFor(String who) =>
            'The owner of that file gives data to a role that $who renders. '
            'Code may use the file only where a render hook of $who gives '
            'the import with the code that needs it: as an import of a '
            'fragment of the hook, for a variable or for a socket, or in a '
            'file that the hook generates. Of any other import, the harness '
            'cannot tell that it follows the data.';
        expect(
          {for (final issue in result.errors) issue.hint},
          {hintFor('role:display'), hintFor('screen')},
        );
        // The pipeline tells the harness which fragments a render hook
        // gave.
        String shown(AddedImport added) =>
            '${added.import.uri.split('/').last} of ${added.contributor}'
            '${added.fromHook ? ', of its render hook' : ''}';
        String added(String path) =>
            result.app!.files[path]!.addedImports.map(shown).join('; ');
        expect(added('lib/screen/contributed.dart'), 'item.dart of screen');
        expect(
          added('lib/screen/hooked.dart'),
          'tag.dart of screen, of its render hook',
        );
        expect(
          added('lib/display/contributed.dart'),
          'item.dart of role:display',
        );
        expect(
          added('lib/display/hooked.dart'),
          'tag.dart of role:display, of its render hook',
        );
        expect(
          added('lib/bootstrap.dart').split('; '),
          unorderedEquals([
            for (final who in ['screen', 'role:display']) ...[
              'item.dart of $who',
              'item.dart of $who, of its render hook',
              'tag.dart of $who, of its render hook',
            ],
          ]),
        );
      });

      test(
          'imports of a variable that depends on a role belong to the module '
          'of its brick', () async {
        final harness = ContractHarness(
          ModuleRegistry([
            ...modules,
            TestModule(
              'reader',
              uses: {nav},
              contributions: [
                BrickContribution(
                  bundle(
                    'reader',
                    files: {'lib/reader/reader.dart': 'final a = {{{a}}};\n'},
                  ),
                  vars: {
                    'a': RoleVar(
                      nav,
                      present: const Fragment(
                        'A()',
                        imports: [ImportRef.app('a/a.dart')],
                      ),
                      absent: 'null',
                    ),
                  },
                ),
              ],
            ),
          ]),
        );

        // With the role, the app has the code of the fragment, whose import
        // reaches a file that the module may not use.
        final withRole = await harness.check(
          const ContractCase(
            'reader with nav',
            requested: [ModuleId('reader'), ModuleId('go'), ModuleId('lib_a')],
          ),
        );
        expect(
          [
            for (final issue in withRole.errors)
              '${issue.origin}: ${issue.message}',
          ],
          [
            equals(
              'reader: lib/reader/reader.dart imports lib/a/a.dart for a '
              'fragment of reader, but that file is of lib_a, which reader '
              'neither depends on nor knows through a role.',
            ),
          ],
        );

        final without = await harness.check(
          const ContractCase(
            'reader',
            requested: [ModuleId('reader'), ModuleId('lib_a')],
          ),
        );
        expect(without.errors, isEmpty);
        expect(
          without.app!.texts['lib/reader/reader.dart'],
          'final a = null;\n',
        );
      });

      test('structural rules read every rendered file', () async {
        final notes = TestRole<NoDsl>(
          'notes',
          structuralRules: const [
            StructuralRule(
              id: 'notes.names_the_app',
              description: 'The notes name the app.',
              check: _checkNotes,
            ),
          ],
        );
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule(
              'writer',
              providers: [RoleProvider.plain(notes)],
              contributions: [
                BrickContribution(
                  bundle('notes', files: {'NOTES.md': '# Another app\n'}),
                ),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase('writer', requested: [ModuleId('writer')]),
        );

        expect(result.errors.map((issue) => issue.message), [
          'NOTES.md does not name contract_app.',
        ]);
        expect(
          result.errors.single.origin,
          const ModuleOrigin(ModuleId('writer')),
        );
      });

      test(
          'a warning of a structural rule is an error, since smf create runs '
          'no structural rule', () async {
        final notes = TestRole<NoDsl>(
          'notes',
          structuralRules: const [
            StructuralRule(
              id: 'notes.warns',
              description: 'Warns of the notes.',
              check: _warnOfNotes,
            ),
          ],
        );
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule(
              'writer',
              providers: [RoleProvider.plain(notes)],
              contributions: [
                BrickContribution(
                  bundle('notes', files: {'NOTES.md': '# Notes\n'}),
                ),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase('writer', requested: [ModuleId('writer')]),
        );

        String errorOf(String kind) =>
            'error [writer] NOTES.md: A structural rule of the notes role '
            'reported $kind, which nobody who generates the app sees: smf '
            'create runs no structural rule. The notes are short. (Report it '
            'as an error, or as a warning of a validate hook or a module '
            'rule.)';
        expect(result.warnings, isEmpty);
        expect(
          [for (final issue in result.errors) '$issue'],
          [errorOf('a warning'), errorOf('a warning about the machine')],
        );
      });

      /// A provider of the preferences role, which the localization role
      /// requires, for the apps of the tests of its rules.
      TestModule preferences() => TestModule(
            'prefs',
            providers: [const RoleProvider.plain(preferencesRole)],
            contributions: [
              preferencesRole.data(
                const RoleImplementation(
                  type: TypeRef(
                    'Prefs',
                    import: ImportRef.app('prefs/prefs.dart'),
                  ),
                  create: FactoryRef(
                    'createPrefs',
                    import: ImportRef.app('prefs/prefs.dart'),
                  ),
                ),
              ),
              dart(
                'lib/prefs/prefs.dart',
                "import '../core/preferences/app_preferences.dart';\n"
                    '\n'
                    'abstract class Prefs implements AppPreferences {}\n'
                    '\n'
                    'Prefs createPrefs() => throw UnimplementedError();\n',
              ),
            ],
          );

      test(
          'the rule of the localization role finds what a module reads from '
          'the texts of the app in its code as the indexer indexes it',
          () async {
        const title = TextsData([LocalizedText('title', en: 'Title')]);
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            preferences(),
            TestModule(
              'texts',
              providers: [const RoleProvider.plain(localizationRole)],
              contributions: [
                dart(
                  LocalizationRole.textsFile,
                  "import 'package:flutter/widgets.dart';\n"
                  '\n'
                  'extension AppTexts on BuildContext {\n'
                  '  Texts get l10n => const Texts();\n'
                  '}\n'
                  '\n'
                  'class Texts {\n'
                  '  const Texts();\n'
                  '\n'
                  "  String get homeTitle => 'Title';\n"
                  "  String get feedTitle => 'Title';\n"
                  '}\n',
                ),
              ],
            ),
            TestModule(
              'home',
              requires: {localizationRole},
              contributions: [
                localizationRole.data(title),
                dart(
                  'lib/home/home.dart',
                  "import 'package:flutter/widgets.dart';\n"
                      '\n'
                      "import '../core/l10n/l10n.dart';\n"
                      '\n'
                      'String own(BuildContext context) =>\n'
                      '    context.l10n.homeTitle;\n'
                      '\n'
                      'String other(BuildContext context) =>\n'
                      '    context.l10n.feedTitle;\n'
                      '\n'
                      'String missing(BuildContext context) {\n'
                      '  final l10n = context.l10n;\n'
                      '  return l10n.homeTitel;\n'
                      '}\n'
                      '\n'
                      'String called(BuildContext context) =>\n'
                      '    context.l10n.toString();\n',
                ),
              ],
            ),
            TestModule(
              'feed',
              requires: {localizationRole},
              contributions: [localizationRole.data(title)],
            ),
            // A module without the role, whose l10n is something of its own.
            TestModule(
              'labels',
              contributions: [
                dart(
                  'lib/labels/labels.dart',
                  'class Labels {\n'
                      '  const Labels();\n'
                      '\n'
                      "  String get name => 'Name';\n"
                      '}\n'
                      '\n'
                      'const l10n = Labels();\n'
                      '\n'
                      'String name() => l10n.name;\n',
                ),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase(
            'texts',
            requested: [
              ModuleId('home'),
              ModuleId('feed'),
              ModuleId('texts'),
              ModuleId('labels'),
            ],
          ),
        );

        expect(
          [
            for (final issue in result.errors)
              '${issue.origin}: ${issue.message}',
          ],
          [
            equals(
              'home: lib/home/home.dart reads context.l10n.feedTitle, the '
              'text title of the module feed, but the module home may only '
              'read its own texts and those of the modules it depends on.',
            ),
            equals(
              'home: lib/home/home.dart reads l10n.homeTitel, but no text of '
              'the app has the getter homeTitel.',
            ),
            equals(
              'home: lib/home/home.dart calls context.l10n.toString(), but '
              'the texts of the app are getters, each named by the role.',
            ),
          ],
        );
      });

      test(
          'the rule of the localization role finds the texts of the app '
          'that no file of the provider names', () async {
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            preferences(),
            // The extension of the role, and a getter for one text only.
            TestModule(
              'texts',
              providers: [const RoleProvider.plain(localizationRole)],
              contributions: [
                dart(
                  LocalizationRole.textsFile,
                  "import 'package:flutter/widgets.dart';\n"
                  '\n'
                  'extension AppTexts on BuildContext {\n'
                  '  Texts get l10n => const Texts();\n'
                  '}\n'
                  '\n'
                  'class Texts {\n'
                  '  const Texts();\n'
                  '\n'
                  "  String get homeTitle => 'Title';\n"
                  '}\n',
                ),
              ],
            ),
            TestModule(
              'home',
              requires: {localizationRole},
              contributions: [
                localizationRole.data(
                  const TextsData([
                    LocalizedText('title', en: 'Title'),
                    LocalizedText('subtitle', en: 'Subtitle'),
                  ]),
                ),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase(
            'texts',
            requested: [ModuleId('home'), ModuleId('texts')],
          ),
        );

        expect(
          [
            for (final issue in result.errors)
              '${issue.origin}: ${issue.message}',
          ],
          [
            equals(
              'home: The provider of the localization role does not render '
              'the text subtitle of the module home: none of its files names '
              'the getter homeSubtitle.',
            ),
          ],
        );
      });

      test(
          'the rule of the localization role reports a variable of a brick '
          'whose text the module did not give the role, or gave with another '
          'English text, before anything is rendered', () async {
        const given = TextsData([LocalizedText('title', en: 'Home')]);
        const read = TextsData([
          LocalizedText('title', en: 'Start'),
          LocalizedText('subtitle', en: 'Subtitle'),
        ]);
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            preferences(),
            TestModule(
              'texts',
              providers: [const RoleProvider.plain(localizationRole)],
              contributions: [
                dart(
                  LocalizationRole.textsFile,
                  "import 'package:flutter/widgets.dart';\n"
                  '\n'
                  'extension AppTexts on BuildContext {\n'
                  '  Texts get l10n => const Texts();\n'
                  '}\n'
                  '\n'
                  'class Texts {\n'
                  '  const Texts();\n'
                  '\n'
                  "  String get homeTitle => 'Home';\n"
                  '}\n',
                ),
              ],
            ),
            TestModule(
              'home',
              uses: {localizationRole},
              contributions: [
                localizationRole.data(given),
                BrickContribution(
                  bundle(
                    'home',
                    files: {
                      'lib/home/home.dart':
                          "import 'package:flutter/widgets.dart';\n"
                              '\n'
                              'List<String> texts(BuildContext context) =>\n'
                              '    [{{{text_title}}}, {{{text_subtitle}}}];\n',
                    },
                  ),
                  vars: localizationRole.varsOf(const ModuleId('home'), read),
                ),
              ],
            ),
          ]),
        );

        final withRole = await harness.check(
          const ContractCase(
            'texts',
            requested: [ModuleId('home'), ModuleId('texts')],
          ),
        );

        expect(
          [
            for (final issue in withRole.errors)
              '${issue.origin}: ${issue.message}',
          ],
          [
            equals(
              "home: The variable text_title of the brick home is 'Start' in "
              'an app without the localization role, but the text title of '
              "the module home is 'Home' in English.",
            ),
            equals(
              'home: The variable text_subtitle of the brick home reads '
              'context.l10n.homeSubtitle, but no text of the app has the '
              'getter homeSubtitle.',
            ),
          ],
        );
        // Validation stops the app, as it does in smf create.
        expect(withRole.app, isNull);
      });

      group('the env role', () {
        const shopApple = EnvKey(
          'SHOP_APPLE_KEY',
          description: 'The public key of the shop on iOS',
        );
        const shopGoogle = EnvKey(
          'SHOP_GOOGLE_KEY',
          description: 'The public key of the shop on Android',
        );
        const feedUrl = EnvKey(
          'FEED_URL',
          description: 'The address of the feed',
        );

        /// A harness with the app entry, the stand-in provider of the role,
        /// a module that requires the role and reads its own keys, once
        /// through the variables of the role and once with a prefix, and a
        /// module that uses the role, reads its key through a variable and
        /// the key of the other module with a prefix.
        ContractHarness harness() => ContractHarness(
              ModuleRegistry([
                scaffold(),
                TestModule(
                  'dotenv_reader',
                  providers: [const _EnvProvider()],
                  contributions: [
                    envRole.data(const EnvToolArguments(['--values=.env'])),
                  ],
                ),
                TestModule(
                  'shop',
                  requires: {envRole},
                  contributions: [
                    envRole.data(shopApple),
                    envRole.data(shopGoogle),
                    BrickContribution(
                      bundle(
                        'shop',
                        files: {
                          'lib/shop/shop.dart': '''
import '../core/env/app_env.dart' as env;

final apple = {{{env_shop_apple_key}}};

final google = env.AppEnv.shopGoogleKey;
''',
                        },
                      ),
                      vars: envRole.varsOf(const ModuleId('shop'), const [
                        shopApple,
                      ]),
                    ),
                  ],
                ),
                TestModule(
                  'feed',
                  uses: {envRole},
                  contributions: [
                    envRole.data(feedUrl),
                    BrickContribution(
                      bundle(
                        'feed',
                        files: {
                          'lib/feed/feed.dart': '''
final url = {{{env_feed_url}}};
''',
                        },
                      ),
                      vars: envRole.varsOf(const ModuleId('feed'), const [
                        feedUrl,
                      ]),
                    ),
                    BrickContribution(
                      bundle(
                        'feed_shop',
                        files: {
                          'lib/feed/shop_key.dart': '''
import '../core/env/app_env.dart' as env;

final apple = env.AppEnv.shopAppleKey;
''',
                        },
                      ),
                      when: const {envRole},
                    ),
                  ],
                ),
              ]),
            );

        test(
            'renders the files of its template, and its rules find what the '
            'code of a module reads from AppEnv as the indexer indexes it',
            () async {
          final result = await harness().check(
            const ContractCase(
              'env',
              requested: [
                ModuleId('shop'),
                ModuleId('feed'),
                ModuleId('dotenv_reader'),
              ],
            ),
          );

          // The provider keeps the interface of the role and renders every
          // key, so only the read of the key of another module is wrong.
          expect(
            [
              for (final issue in result.errors)
                '${issue.origin}: ${issue.message}',
            ],
            [
              equals(
                'feed: lib/feed/shop_key.dart reads env.AppEnv.shopAppleKey, '
                'the key SHOP_APPLE_KEY of the module shop, but the module '
                'feed may only read its own keys and those of the modules it '
                'depends on.',
              ),
            ],
          );
          final files = result.app!.files;
          const keys = '\n'
              '# The public key of the shop on iOS\n'
              'SHOP_APPLE_KEY=\n'
              '\n'
              '# The public key of the shop on Android\n'
              'SHOP_GOOGLE_KEY=\n'
              '\n'
              '# The address of the feed\n'
              'FEED_URL=\n';
          const forms = '#\n'
              '# Write a value as it is, or in double quotes if it has a '
              'space, a # or a quote.\n';
          expect(
            files[EnvRole.dotEnvFile]!.text,
            endsWith('missing.\n$forms$keys'),
          );
          expect(
            files[EnvRole.exampleFile]!.text,
            endsWith('counts as missing.\n$forms$keys'),
          );
          expect(
            files['lib/shop/shop.dart']!.text,
            contains('final apple = AppEnv.shopAppleKey;'),
          );
          expect(
            files['lib/shop/shop.dart']!.text,
            // The pipeline adds the import of the code of the variable.
            startsWith("import 'package:contract_app/core/env/app_env.dart';"),
          );
          expect(
            files[AppEntryRole.gitignoreFile]!.text,
            '/build/\n'
            '\n'
            '# The values of the app, which each developer fills in from '
            '.env.example\n'
            '.env\n',
          );
          expect(
            files['README.md']!.text,
            contains(
              '## ${EnvRole.readmeHeading}\n\n`.env` at the root of the app',
            ),
          );
          expect(
            envRole.toolArgumentsIn(envRole.hookInput(result.hook!)),
            ['--values=.env'],
          );
          expect(
            [
              for (final key in envRole.keysIn(envRole.hookInput(result.hook!)))
                key.getter,
            ],
            ['shopAppleKey', 'shopGoogleKey', 'feedUrl'],
          );
        });

        test(
            'keeps only .env out of git, and .env.example and every other '
            'file of the app in it', () async {
          final result = await harness().check(
            const ContractCase(
              'env',
              requested: [
                ModuleId('shop'),
                ModuleId('feed'),
                ModuleId('dotenv_reader'),
              ],
            ),
          );
          final files = result.app!.files;
          final root = Directory.systemTemp.createTempSync('smf_env_');
          addTearDown(() => root.deleteSync(recursive: true));
          // Neither the excludes of the user nor those of the system count.
          final excludes = File('${root.path}/excludes')..writeAsStringSync('');
          Future<ProcessResult> git(List<String> arguments) => Process.run(
                'git',
                ['-c', 'core.excludesFile=${excludes.path}', ...arguments],
                workingDirectory: root.path,
              );
          expect((await git(['init', '-q'])).exitCode, 0);
          File('${root.path}/${AppEntryRole.gitignoreFile}')
              .writeAsStringSync(files[AppEntryRole.gitignoreFile]!.text);

          final ignored = await git([
            'check-ignore',
            '--no-index',
            '--',
            ...files.keys,
          ]);

          expect(files.keys, containsAll([EnvRole.exampleFile, 'README.md']));
          expect(ignored.exitCode, 0, reason: '${ignored.stderr}');
          expect(
            const LineSplitter().convert('${ignored.stdout}'),
            [EnvRole.dotEnvFile],
          );
        });

        test(
            'leaves the line of the keys out of the files of an app without '
            'keys', () async {
          final result = await harness().check(
            const ContractCase(
              'env alone',
              requested: [ModuleId('dotenv_reader')],
            ),
          );

          expect(result.errors, isEmpty);
          final files = result.app!.files;
          expect(
            files[EnvRole.dotEnvFile]!.text,
            '# The values that the app reads, each under a comment that says '
            'what goes\n'
            '# there. This file stays out of git; .env.example has the same '
            'keys without\n'
            '# values. Every value ends up in the app, where anyone can read '
            'it, so never\n'
            '# put a secret here. An empty value counts as missing.\n'
            '#\n'
            '# Write a value as it is, or in double quotes if it has a space, '
            'a # or a quote.\n',
          );
          expect(
            files[EnvRole.exampleFile]!.text,
            endsWith(
              '# counts as missing.\n#\n# Write a value as it is, or in '
              'double quotes if it has a space, a # or a quote.\n',
            ),
          );
          expect(
            files['README.md']!.text,
            contains('No module of the app reads a value yet.'),
          );
        });

        test(
            'takes a key of the template of a role, whose files read it, after '
            'the keys of the modules, whatever the order of the modules',
            () async {
          const boardToken = EnvKey(
            'BOARD_TOKEN',
            description: 'The public token of the board',
          );
          final board = TestRole<String>(
            'board',
            requires: {envRole},
            template: _VarsTemplate(const {}, [
              envRole.data(boardToken),
              BrickContribution(
                bundle(
                  'board_role',
                  files: {
                    'lib/core/board/board.dart': '''
import '../env/app_env.dart';

final token = AppEnv.boardToken;
''',
                  },
                ),
              ),
            ]),
          );
          final result = await ContractHarness(
            ModuleRegistry([
              scaffold(),
              TestModule(
                'dotenv_reader',
                providers: [const _EnvProvider()],
                contributions: [
                  envRole.data(const EnvToolArguments(['--values=.env'])),
                ],
              ),
              TestModule('boards', providers: [RoleProvider.plain(board)]),
              TestModule(
                'shop',
                requires: {envRole},
                contributions: [envRole.data(shopApple)],
              ),
            ]),
          ).check(
            const ContractCase(
              'board',
              requested: [
                ModuleId('boards'),
                ModuleId('shop'),
                ModuleId('dotenv_reader'),
              ],
            ),
          );

          expect(result.errors, isEmpty);
          expect(
            [
              for (final key in envRole.keysIn(envRole.hookInput(result.hook!)))
                (key.name, key.owner),
            ],
            [
              ('SHOP_APPLE_KEY', const ModuleOrigin(ModuleId('shop'))),
              ('BOARD_TOKEN', RoleTemplateOrigin(board)),
            ],
          );
          final files = result.app!.files;
          for (final file in [EnvRole.dotEnvFile, EnvRole.exampleFile]) {
            expect(
              files[file]!.text,
              endsWith(
                '# The public key of the shop on iOS\n'
                'SHOP_APPLE_KEY=\n'
                '\n'
                '# The public token of the board\n'
                'BOARD_TOKEN=\n',
              ),
              reason: file,
            );
          }
          expect(
            files[EnvRole.readerFile]!.text,
            contains('static String? get boardToken => null;'),
          );
          expect(
            files['README.md']!.text,
            contains(
              '- `BOARD_TOKEN`, read as `AppEnv.boardToken`, from the board '
              'role: The public token of the board\n',
            ),
          );
        });

        test(
            'has a note in the guide for coding agents that names no provider '
            'and no package', () async {
          final results = [
            await harness().check(
              const ContractCase(
                'env',
                requested: [
                  ModuleId('shop'),
                  ModuleId('feed'),
                  ModuleId('dotenv_reader'),
                ],
              ),
            ),
          ];

          expect(
            [
              for (final (origin, heading, _)
                  in results.single.app!.entriesOf(AppEntryRole.agentSections))
                if (origin == const RoleTemplateOrigin(envRole)) heading,
            ],
            [envRole.description],
          );
          expect(
            roleNoteProblems(
              results,
              AppEntryRole.agentSections,
              textOf: (note) => note.text,
            ),
            isEmpty,
          );
        });
      });

      test('the files of render hooks are checked like the files of bricks',
          () async {
        final notes = TestRole<NoDsl>(
          'notes',
          structuralRules: const [
            StructuralRule(
              id: 'notes.names_the_app',
              description: 'The notes name the app.',
              check: _checkNotes,
            ),
          ],
        );
        final harness = ContractHarness(
          ModuleRegistry([
            ...modules,
            TestModule(
              'writer',
              providers: [
                _FilesProvider(notes, const {
                  'NOTES.md': '# Another app\n',
                  'lib/notes/broken.dart': 'final a = ;\n',
                  'lib/notes/notes.dart': "import '../a/a.dart';\n"
                      "import 'missing.dart';\n"
                      "import 'package:zeta/zeta.dart';\n"
                      '\n'
                      'final a = A();\n',
                }),
              ],
              contributions: [
                // A file of a brick finds the file of the hook.
                dart(
                  'lib/notes/reader.dart',
                  "import 'notes.dart';\n\nfinal b = a;\n",
                ),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase(
            'writer',
            requested: [ModuleId('writer'), ModuleId('lib_a')],
          ),
        );

        expect(
          [
            for (final issue in result.errors)
              '${issue.origin}: ${issue.message}',
          ],
          [
            startsWith('writer: lib/notes/broken.dart does not parse: '),
            equals('writer: NOTES.md does not name contract_app.'),
            equals(
              'writer: lib/notes/notes.dart imports lib/a/a.dart in a file of '
              'the render hook of writer, but that file is of lib_a, which '
              'writer neither depends on nor knows through a role.',
            ),
            equals(
              'writer: lib/notes/notes.dart imports missing.dart in a file of '
              'the render hook of writer, but the app has no '
              'lib/notes/missing.dart.',
            ),
            equals(
              'writer: lib/notes/notes.dart imports package:zeta/zeta.dart in '
              'a file of the render hook of writer, but the app does not '
              'depend on zeta.',
            ),
          ],
        );
      });

      test('braces that mason copies are reported in the template', () async {
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule(
              'texts',
              contributions: [
                dart('lib/copied.dart', "const braces = '{{a,b}}';\n"),
                dart(
                  'lib/escaped.dart',
                  "const braces = '$_brace${_brace}a';\n",
                ),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase('texts', requested: [ModuleId('texts')]),
        );

        expect(
          [for (final issue in result.errors) issue.message],
          [
            equals(
              'The template lib/copied.dart of texts has "{{" but no tag that '
              'mason renders, one without ",", ";" or "=", so mason copies '
              'it with the braces as they are.',
            ),
          ],
        );
      });

      test(
          'roles open the files of others to the template of a brick, and '
          'the data of roles does not', () async {
        final shelf = TestRole<String>(
          'shelf',
          template: TestTemplate(
            contributions: [dart('lib/shelf/shelf.dart', 'class Shelf {}\n')],
          ),
        );
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule(
              'store',
              providers: [RoleProvider.plain(shelf)],
              contributions: [
                dart(
                  'lib/store/store.dart',
                  "import '../book/book.dart';\n"
                      "import '../other/other.dart';\n"
                      "import '../shelf/shelf.dart';\n",
                ),
              ],
            ),
            TestModule(
              'book',
              requires: {shelf},
              contributions: [
                shelf.data('a book'),
                dart(
                  'lib/book/book.dart',
                  "import '../shelf/shelf.dart';\n\nclass Book {}\n",
                ),
              ],
            ),
            TestModule(
              'other',
              contributions: [dart('lib/other/other.dart', 'class Other {}\n')],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase(
            'store',
            requested: [ModuleId('store'), ModuleId('book'), ModuleId('other')],
          ),
        );

        // The provider renders the data of the role, but the template of
        // its brick is the same in an app without the module of that data.
        expect(
          [for (final issue in result.errors) issue.message],
          [
            equals(
              'lib/store/store.dart imports lib/book/book.dart in the template '
              'of store, but that file is of book, which store neither '
              'depends on nor knows through a role.',
            ),
            equals(
              'lib/store/store.dart imports lib/other/other.dart in the template '
              'of store, but that file is of other, which store neither '
              'depends on nor knows through a role.',
            ),
          ],
        );
        expect(
          [for (final issue in result.errors) issue.hint],
          [startsWith('The owner of that file gives data to a role '), null],
        );
      });

      test(
          'reports a module that imports the package of a provider without '
          'contributing it', () async {
        final state = TestRole<NoDsl>('state');
        const pinned = PubspecContribution.hosted('flutter_bloc', '^9.1.1');
        const taken = PubspecContribution.hosted('flutter_bloc', 'any');
        const import = "import 'package:flutter_bloc/flutter_bloc.dart';\n";
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule(
              'bloc',
              providers: [RoleProvider.plain(state)],
              contributions: const [pinned],
            ),
            TestModule(
              'riverpod',
              providers: [RoleProvider.plain(state)],
              contributions: const [
                PubspecContribution.hosted('flutter_riverpod', '^3.0.0'),
              ],
            ),
            TestModule(
              'banner',
              uses: {state},
              contributions: [
                dart(
                  'lib/banner/banner.dart',
                  '{{#has_state}}\n$import{{/has_state}}\n'
                      'class Banner {}\n',
                ),
                SocketContribution.code(
                  AppEntryRole.bootstrapLate,
                  const Fragment(
                    'Bloc.observer;',
                    imports: [
                      ImportRef('package:flutter_bloc/flutter_bloc.dart'),
                    ],
                  ),
                  when: {state},
                ),
              ],
            ),
            // Taking the package, as the pipeline allows, lets a module
            // import it.
            TestModule(
              'helper',
              dependsOn: {'bloc'},
              contributions: [
                taken,
                dart('lib/helper/helper.dart', '$import\nclass Helper {}\n'),
              ],
            ),
            TestModule(
              'feature',
              variants: Variants(
                role: state,
                byProvider: {
                  const ModuleId('bloc'): (_) => [
                        taken,
                        dart(
                          'lib/feature/feature.dart',
                          '$import\nclass Feature {}\n',
                        ),
                      ],
                  const ModuleId('riverpod'): (_) => const [],
                },
              ),
            ),
            // Depending on the provider is not enough: a module contributes
            // what its code imports.
            TestModule(
              'lazy',
              dependsOn: {'bloc'},
              contributions: [
                dart('lib/lazy/lazy.dart', '$import\nclass Lazy {}\n'),
              ],
            ),
          ]),
        );
        Future<List<String>> errorsOf(String name, List<String> modules) async {
          final result = await harness.check(
            ContractCase(
              name,
              requested: [for (final id in modules) ModuleId(id)],
            ),
          );
          return [
            for (final issue in result.errors)
              '${issue.origin}: ${issue.message}',
          ];
        }

        const uri = 'package:flutter_bloc/flutter_bloc.dart';
        const ofBloc = 'a package of bloc, which provides the state role';
        String bannerTakes(String path, String how) =>
            'banner: $path imports $uri $how of banner, but banner does not '
            'contribute flutter_bloc, $ofBloc.';
        expect(await errorsOf('banner with bloc', ['banner', 'bloc']), [
          bannerTakes('lib/banner/banner.dart', 'in the template'),
          bannerTakes('lib/bootstrap.dart', 'for a fragment'),
        ]);
        // Without bloc, the package is of no provider, and not in the app.
        const notInApp = 'but the app does not depend on flutter_bloc.';
        expect(
          await errorsOf('banner with riverpod', ['banner', 'riverpod']),
          [
            equals(
              'banner: lib/banner/banner.dart imports $uri in the template of '
              'banner, $notInApp',
            ),
            equals(
              'banner: lib/bootstrap.dart imports $uri for a fragment of '
              'banner, $notInApp',
            ),
          ],
        );
        expect(await errorsOf('helper', ['helper']), isEmpty);
        expect(await errorsOf('feature', ['feature', 'bloc']), isEmpty);
        const lazyImports =
            'lazy: lib/lazy/lazy.dart imports $uri in the template of lazy, '
            'but lazy does not contribute flutter_bloc, $ofBloc.';
        expect(await errorsOf('lazy', ['lazy']), [lazyImports]);
        final lazy = await harness.check(
          const ContractCase('lazy', requested: [ModuleId('lazy')]),
        );
        expect(
          lazy.errors.single.hint,
          'A module contributes the packages that its code uses, and the '
          'package of a provider of a role with the constraint any: in its '
          'variant for the provider, or for a provider that depends on it, or '
          'in itself when it depends on the provider.',
        );
      });

      test(
          'a provider of a role may use the package of a module whose data it '
          'renders', () async {
        final state = TestRole<NoDsl>('state');
        final shelf = TestRole<String>('shelf');
        const uri = 'package:flutter_bloc/flutter_bloc.dart';
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule(
              'bloc',
              providers: [RoleProvider.plain(state)],
              contributions: const [
                PubspecContribution.hosted('flutter_bloc', '^9.1.1'),
              ],
            ),
            TestModule(
              'store',
              providers: [
                _VarsProvider(
                  shelf,
                  const {
                    'code': Fragment(
                      'final observer = Bloc.observer;',
                      imports: [ImportRef(uri)],
                    ),
                  },
                ),
              ],
              contributions: [
                dart('lib/store/store.dart', '{{{code}}}\n'),
                dart('lib/store/own.dart', "import '$uri';\n"),
              ],
            ),
            // The data of the shelf that needs the package.
            TestModule(
              'item',
              requires: {shelf},
              dependsOn: {'bloc'},
              contributions: [
                shelf.data('item'),
                const PubspecContribution.hosted('flutter_bloc', 'any'),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase(
            'store',
            requested: [ModuleId('store'), ModuleId('item')],
          ),
        );

        // Its own template does not render the data of the shelf.
        expect(
          [
            for (final issue in result.errors)
              '${issue.origin}: ${issue.message}',
          ],
          [
            equals(
              'store: lib/store/own.dart imports $uri in the template of '
              'store, but store does not contribute flutter_bloc, a package of '
              'bloc, which provides the state role.',
            ),
          ],
        );
      });

      test(
          'a file that the render hook of a provider generates may use the '
          'package of a module whose data the provider renders', () async {
        final state = TestRole<NoDsl>('state');
        final shelf = TestRole<String>('shelf');
        const uri = 'package:flutter_bloc/flutter_bloc.dart';
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule(
              'bloc',
              providers: [RoleProvider.plain(state)],
              contributions: const [
                PubspecContribution.hosted('flutter_bloc', '^9.1.1'),
              ],
            ),
            // The hook renders the data of the shelf into a file, as it
            // renders it into a fragment.
            TestModule(
              'store',
              providers: [
                _VarsProvider(
                  shelf,
                  const {},
                  files: const {
                    'lib/store/items/item_1.dart': "import '$uri';\n"
                        '\n'
                        'final observer = Bloc.observer;\n',
                  },
                ),
              ],
            ),
            // The data of the shelf that needs the package.
            TestModule(
              'item',
              requires: {shelf},
              dependsOn: {'bloc'},
              contributions: [
                shelf.data('item'),
                const PubspecContribution.hosted('flutter_bloc', 'any'),
              ],
            ),
          ]),
        );
        Future<List<String>> errorsOf(List<String> modules) async {
          final result = await harness.check(
            ContractCase(
              'store',
              requested: [for (final id in modules) ModuleId(id)],
            ),
          );
          return [
            for (final issue in result.errors)
              '${issue.origin}: ${issue.message}',
          ];
        }

        expect(await errorsOf(['store', 'item']), isEmpty);
        // Without a module whose data needs the package, the provider takes
        // it without contributing it.
        expect(await errorsOf(['store', 'bloc']), [
          equals(
            'store: lib/store/items/item_1.dart imports $uri in a file of the '
            'render hook of store, but store does not contribute '
            'flutter_bloc, a package of bloc, which provides the state role.',
          ),
        ]);
      });

      test(
          'the package check reads exports and every contribution of a '
          'module', () async {
        final state = TestRole<NoDsl>('state');
        final nav = TestRole<NoDsl>('nav');
        const bloc = 'package:flutter_bloc/flutter_bloc.dart';
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule(
              'bloc',
              providers: [RoleProvider.plain(state)],
              contributions: const [
                PubspecContribution.hosted('flutter_bloc', '^9.1.1'),
              ],
            ),
            TestModule('go', providers: [RoleProvider.plain(nav)]),
            TestModule(
              'exporter',
              contributions: [
                dart('lib/exporter/exporter.dart', "export '$bloc';\n"),
              ],
            ),
            // A dev dependency, or one that the app leaves out, is a
            // contribution of the module all the same.
            TestModule(
              'tester',
              dependsOn: {'bloc'},
              contributions: [
                const PubspecContribution.hosted(
                  'flutter_bloc',
                  'any',
                  dev: true,
                ),
                dart('test/tester_test.dart', "import '$bloc';\n"),
              ],
            ),
            TestModule(
              'navigator',
              uses: {nav},
              dependsOn: {'bloc'},
              contributions: [
                PubspecContribution.hosted('flutter_bloc', 'any', when: {nav}),
                dart('lib/navigator/navigator.dart', "import '$bloc';\n"),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase(
            'package check',
            requested: [
              ModuleId('exporter'),
              ModuleId('tester'),
              ModuleId('navigator'),
            ],
          ),
        );

        expect(result.resolution!.module(const ModuleId('go')), isNull);
        expect(
          [
            for (final issue in result.errors)
              '${issue.origin}: ${issue.message}',
          ],
          [
            equals(
              'exporter: lib/exporter/exporter.dart exports $bloc in the '
              'template of exporter, but exporter does not contribute '
              'flutter_bloc, a package of bloc, which provides the state '
              'role.',
            ),
          ],
        );
      });

      test('exports and dev dependencies follow the same rules', () async {
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule(
              'lib_a',
              contributions: [dart('lib/a/a.dart', 'class A {}\n')],
            ),
            TestModule(
              'user',
              contributions: [
                const PubspecContribution.hosted('mocks', '^1.0.0', dev: true),
                dart(
                  'lib/user/user.dart',
                  "export '../a/a.dart';\n"
                      "export '../none.dart';\n"
                      "import 'package:mocks/mocks.dart';\n",
                ),
                dart('test/user_test.dart', "import 'package:mocks/m.dart';\n"),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase(
            'user',
            requested: [ModuleId('user'), ModuleId('lib_a')],
          ),
        );

        expect(
          [for (final issue in result.errors) issue.message],
          [
            equals(
              'lib/user/user.dart imports package:mocks/mocks.dart in the '
              'template of user, but mocks is only a dev dependency of the '
              'app.',
            ),
            equals(
              'lib/user/user.dart exports lib/a/a.dart in the template of '
              'user, but that file is of lib_a, which user neither depends '
              'on nor knows through a role.',
            ),
            equals(
              'lib/user/user.dart exports ../none.dart in the template of '
              'user, but the app has no lib/none.dart.',
            ),
          ],
        );
      });

      test('the files that code generation or localizations generate count',
          () async {
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule(
              'l10n',
              contributions: [
                const PubspecContribution.sdk('flutter_localizations'),
                const PubspecContribution.flutter(generate: true),
                const CodegenRequest(outputs: ['lib/generated/config.dart']),
                BrickContribution(
                  bundle(
                    'l10n',
                    files: {
                      'l10n.yaml': 'arb-dir: lib/translations\n'
                          'output-dir: ./lib/generated/\n'
                          'output-localization-file: strings.dart\n',
                      'lib/l10n_user.dart': "import 'generated/strings.dart';\n"
                          "import 'generated/config.dart';\n"
                          "import 'generated/other.dart';\n",
                    },
                  ),
                ),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase('l10n', requested: [ModuleId('l10n')]),
        );

        expect(
          [for (final issue in result.errors) issue.message],
          [
            equals(
              'lib/l10n_user.dart imports generated/other.dart in the '
              'template of l10n, but the app has no lib/generated/other.dart.',
            ),
          ],
        );
      });

      test(
          'a file of the app where code generation or the localizations '
          'write theirs is a problem', () async {
        final notes = TestRole<NoDsl>('notes');
        final harness = ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule(
              'l10n',
              providers: [
                _FilesProvider(notes, const {
                  'lib/l10n/app_localizations.dart': '// Of the hook.\n',
                }),
              ],
              contributions: [
                const PubspecContribution.sdk('flutter_localizations'),
                const PubspecContribution.flutter(generate: true),
                const CodegenRequest(
                  outputs: ['lib/generated/config.dart', 'lib/other.g.dart'],
                ),
                BrickContribution(
                  bundle(
                    'l10n',
                    files: {
                      'l10n.yaml': '',
                      // One file with the output where case does not
                      // matter.
                      'lib/Generated/Config.dart': '// Of the brick.\n',
                    },
                  ),
                ),
              ],
            ),
          ]),
        );

        final result = await harness.check(
          const ContractCase('l10n', requested: [ModuleId('l10n')]),
        );

        expect(
          [for (final issue in result.errors) '$issue'],
          [
            equals(
              'error [l10n] lib/Generated/Config.dart: A brick of l10n '
              'generates lib/Generated/Config.dart, but the code generation '
              'that l10n asks for writes lib/generated/config.dart, the same '
              'file where case does not matter, once the app is rendered.',
            ),
            equals(
              'error [l10n] lib/l10n/app_localizations.dart: A render hook of '
              'l10n generates lib/l10n/app_localizations.dart, but flutter '
              'pub get, which generates the localizations of l10n.yaml, '
              'writes that file once the app is rendered.',
            ),
          ],
        );
      });

      test('an l10n.yaml that flutter pub get fails on is a problem', () async {
        /// The errors of the app of a module with [l10n] as its
        /// `l10n.yaml`, whose code imports the default localizations.
        Future<List<String>> errorsWith(String l10n) async {
          final result = await ContractHarness(
            ModuleRegistry([
              scaffold(),
              TestModule(
                'l10n',
                contributions: [
                  const PubspecContribution.sdk('flutter_localizations'),
                  const PubspecContribution.flutter(generate: true),
                  BrickContribution(
                    bundle(
                      'l10n',
                      files: {
                        'l10n.yaml': l10n,
                        'lib/l10n_user.dart':
                            "import 'l10n/app_localizations.dart';\n",
                      },
                    ),
                  ),
                ],
              ),
            ]),
          ).check(const ContractCase('l10n', requested: [ModuleId('l10n')]));
          return [for (final issue in result.errors) '$issue'];
        }

        // Flutter takes the defaults for an empty file and an option
        // without a value, and the values below, and it ignores an option
        // it does not know.
        expect(await errorsWith(''), isEmpty);
        expect(await errorsWith('output-dir:\n'), isEmpty);
        expect(
          await errorsWith(
            'synthetic-package: false\n'
            'nullable-getter: false\n'
            'preferred-supported-locales: [en]\n'
            'unknown-option: 5\n',
          ),
          isEmpty,
        );
        expect(await errorsWith('preferred-supported-locales: en\n'), isEmpty);

        /// The error of the module for [problem] of its `l10n.yaml`.
        String error(String problem) => 'error [l10n] l10n.yaml: $problem, '
            'so flutter pub get fails to generate the localizations.';

        expect(await errorsWith('arb-dir: [lib/l10n\n'), [
          startsWith(
            'error [l10n] l10n.yaml: l10n.yaml is not valid YAML, so flutter '
            'pub get fails to generate the localizations: ',
          ),
        ]);
        expect(await errorsWith('# No options yet.\n'), [
          error('l10n.yaml is not a map of options'),
        ]);
        expect(await errorsWith('- lib/l10n\n'), [
          error('l10n.yaml is not a map of options'),
        ]);

        // Every option that Flutter 3.44 reads as text or as true or false,
        // with a value of another type: a list, or yes, which is text in
        // YAML 1.2.
        const textOptions = [
          'arb-dir',
          'output-dir',
          'template-arb-file',
          'output-localization-file',
          'untranslated-messages-file',
          'output-class',
          'header',
          'header-file',
        ];
        const flagOptions = [
          'synthetic-package',
          'use-deferred-loading',
          'required-resource-attributes',
          'nullable-getter',
          'format',
          'use-escaping',
          'suppress-warnings',
          'relax-syntax',
          'use-named-parameters',
        ];
        expect(
          await errorsWith(
            [
              for (final option in textOptions) '$option: [a]',
              for (final option in flagOptions) '$option: yes',
              'preferred-supported-locales: 5',
            ].join('\n'),
          ),
          [
            for (final option in textOptions)
              error('The option $option in l10n.yaml is not text'),
            for (final option in flagOptions)
              error('The option $option in l10n.yaml is not true or false'),
            error(
              'The option preferred-supported-locales in l10n.yaml is neither '
              'text nor a list',
            ),
          ],
        );
        expect(await errorsWith('synthetic-package: true\n'), [
          error('l10n.yaml turns on synthetic-package, which Flutter removed'),
        ]);
      });
    });
  });

  group('conditions on what roles chose', () {
    /// The harness of the hours of `lock`, which contributes
    /// [contributions], and of [more] modules.
    ContractHarness harnessWith(
      List<Contribution> contributions, {
      List<SmfModule> more = const [],
    }) =>
        ContractHarness(
          ModuleRegistry([
            scaffold(),
            TestModule(
              'lock',
              providers: [const RoleProvider.plain(_hoursRole)],
              contributions: contributions,
            ),
            ...more,
          ]),
        );

    BrickContribution dial({Set<ChoiceCondition> whenChosen = const {}}) =>
        BrickContribution(
          bundle('dial', files: {'lib/dial.dart': 'class Dial {}\n'}),
          whenChosen: whenChosen,
        );

    /// The result of the case of the hours by `lock` whose clock shows
    /// [hours].
    Future<ContractResult> checkHours(ContractHarness harness, String hours) {
      final cases = harness.casesOfRole(_hoursRole);
      expect(cases.map((c) => '$c'), [
        'hours by lock',
        'hours by lock --hours=12',
      ]);
      return harness.check(cases[hours == '24' ? 0 : 1]);
    }

    test(
        'a provider passes that gives a symbol which depends on a choice '
        'only to the apps where the condition holds', () async {
      final harness = harnessWith([
        dial(whenChosen: {_HoursRole.twelve}),
      ]);

      final twelve = await checkHours(harness, '12');
      expect(twelve.errors, isEmpty);
      expect(twelve.app!.files['lib/dial.dart']!.text, 'class Dial {}\n');

      final twentyFour = await checkHours(harness, '24');
      expect(twentyFour.errors, isEmpty);
      expect(twentyFour.app!.files.containsKey('lib/dial.dart'), isFalse);
    });

    test(
        'reports the file of such a symbol in an app where its condition '
        'does not hold, and its lack where it holds', () async {
      final always = harnessWith([dial()]);
      expect((await checkHours(always, '12')).errors, isEmpty);
      final extra = (await checkHours(always, '24')).errors.single;
      expect(
        extra.message,
        'The app has lib/dial.dart, the file of class Dial, which only an '
        'app where the clock shows 12 hours needs.',
      );
      expect(extra.path, 'lib/dial.dart');

      final never = harnessWith(const []);
      expect((await checkHours(never, '24')).errors, isEmpty);
      expect(
        (await checkHours(never, '12')).errors.single.message,
        'lib/dial.dart is missing, so it cannot declare class Dial.',
      );
    });

    test(
        'checks no structure of an app that it did not render when a symbol '
        'depends on a choice, which it cannot tell', () async {
      final modules = [
        scaffold(),
        TestModule(
          'lock',
          providers: [const RoleProvider.plain(_hoursRole)],
          contributions: [
            dial(whenChosen: {_HoursRole.twelve}),
          ],
        ),
      ];
      final harness = ContractHarness(ModuleRegistry(modules), render: false);

      final unrendered = await harness.check(
        const ContractCase('lock', requested: [ModuleId('lock')]),
      );
      expect(unrendered.choices, isNull);
      expect(
        () => harness.checkStructure(
          unrendered,
          files: const {},
          owners: const {},
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'The app of the case lock was not rendered, so the roles made no '
                'choice, and the hours role has symbols that depend on what '
                'roles chose.',
          ),
        ),
      );
      // Without such a symbol, or with one whose conditions are of roles
      // that the app lacks, the structure of an app that the harness did
      // not render is checked as before. The fallback start screen depends
      // on what the router chose, and an app without a router has it.
      final scaffolding = await harness.check(
        const ContractCase('scaffold', requested: [ModuleId('scaffold')]),
      );
      expect(scaffolding.choices, isNull);
      expect(
        [
          for (final issue in harness.checkStructure(
            scaffolding,
            files: const {},
            owners: const {},
          ))
            issue.message,
        ],
        contains(
          'lib/core/app/fallback_start_screen.dart is missing, so it cannot '
          'declare class FallbackStartScreen.',
        ),
      );
      final routed = ContractHarness(
        ModuleRegistry([
          ...modules,
          TestModule(
            'go',
            kind: ModuleKinds.infrastructure,
            providers: [const RoleProvider.plain(routerRole)],
          ),
        ]),
        render: false,
      );
      final withRouter = await routed.check(
        const ContractCase('go', requested: [ModuleId('go')]),
      );
      expect(
        () => routed.checkStructure(
          withRouter,
          files: const {},
          owners: const {},
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'The app of the case go was not rendered, so the roles made no '
                'choice, and the app entry role has symbols that depend on '
                'what roles chose.',
          ),
        ),
      );
    });

    test(
        'reports the fallback start screen of a provider of the app entry '
        'that gives it to every app, in an app that a route starts', () async {
      // A feature whose route starts the app, and a router.
      final start = TestModule(
        'home',
        kind: ModuleKinds.feature,
        contributions: [
          BrickContribution(
            bundle(
              'home',
              files: {
                'lib/features/home/home_screen.dart':
                    '{{{smf_router__screen_annotations__home__home_screen}}}\n'
                        'class HomeScreen {\n  const HomeScreen();\n}\n',
              },
            ),
          ),
          routerRole.data(
            const RoutesData([
              Route(
                '/',
                name: 'home',
                screen: ScreenRef(
                  'HomeScreen',
                  import: ImportRef.app('features/home/home_screen.dart'),
                ),
                startCandidate: true,
              ),
            ]),
          ),
        ],
      );
      final router = TestModule(
        'go',
        kind: ModuleKinds.infrastructure,
        providers: [const RoleProvider.plain(routerRole)],
        contributions: [
          BrickContribution(
            bundle(
              'go',
              files: {
                RouterRole.appRouterFactoryFile: '''
import 'app_router.dart';

final observers = [
{{{${RouterRole.observers.tag}}}}
];

final listeners = [
{{{${RouterRole.screenListeners.tag}}}}
];

AppRouter createAppRouter() => throw UnimplementedError();
''',
              },
            ),
          ),
        ],
      );
      Future<List<SmfIssue>> fallbackIssues(TestModule entry) async {
        final harness = ContractHarness(ModuleRegistry([entry, start, router]));
        final result = await harness.check(
          const ContractCase('home', requested: [ModuleId('home')]),
        );
        expect(
          routerRole.startIn(routerRole.hookInput(result.hook!))?.fullPath,
          '/home',
        );
        return [
          for (final issue in result.errors)
            if (issue.path == AppEntryRole.fallbackStartScreenFile) issue,
        ];
      }

      expect(await fallbackIssues(scaffold()), isEmpty);
      final always = scaffold(
        bricks: false,
        contributions: [
          entryBrick(),
          BrickContribution(bundle('fallback', files: fallbackFiles)),
        ],
      );
      expect(
        [for (final issue in await fallbackIssues(always)) issue.message],
        [
          equals(
            'The app has lib/core/app/fallback_start_screen.dart, the file of '
            'class FallbackStartScreen, which only an app where no route '
            'starts the app needs.',
          ),
        ],
      );
    });

    test(
        'the result has the contributions and the hook of the app as the '
        'choices decided them', () async {
      final labels = TestRole<String>('labels', template: TestTemplate());
      final harness = harnessWith(
        [
          dial(whenChosen: {_HoursRole.twelve}),
        ],
        more: [
          TestModule(
            'face',
            uses: {_hoursRole, labels},
            contributions: [
              labels.data('always'),
              labels.data('noon', whenChosen: {_HoursRole.twelve}),
            ],
          ),
          TestModule('tags', providers: [RoleProvider.plain(labels)]),
        ],
      );
      Future<ContractResult> checkFace(String hours) => harness.check(
            ContractCase(
              'face',
              requested: const [
                ModuleId('face'),
                ModuleId('tags'),
                ModuleId('lock'),
              ],
              roleOptions: {'hours': hours},
            ),
          );

      final twelve = await checkFace('12');
      expect(twelve.errors, isEmpty);
      expect(
        labels.hookInput(twelve.hook!).data.map((data) => data.value),
        ['always', 'noon'],
      );
      expect(
        twelve.collection!.roleData.map((data) => data.value),
        ['always', 'noon'],
      );

      final twentyFour = await checkFace('24');
      expect(twentyFour.errors, isEmpty);
      expect(
        labels.hookInput(twentyFour.hook!).data.map((data) => data.value),
        ['always'],
      );
      expect(
        twentyFour.collection!.roleData.map((data) => data.value),
        ['always'],
      );
      // Every contribution stays, as it is or left out.
      expect(
        twentyFour.collection!.ofModule(const ModuleId('face')).map(
              (collected) => collected.applies,
            ),
        [true, false],
      );
    });

    test(
        'names the role that cannot choose without a terminal by the order '
        'in which the roles choose', () async {
      // The labels come first among the roles of the app, but their data
      // waits for the choice of the colors, which needs --color without a
      // terminal.
      final colors = TestRole<String>(
        'colors',
        options: const [RoleOption(name: 'color', help: 'The color.')],
        template: _TerminalOnlyTemplate(),
      );
      final green = ChoiceCondition(
        colors,
        'the colors are green',
        holdsFor: (choice) => choice == 'green',
        withoutRole: false,
      );
      final labels = TestRole<String>('labels', template: TestTemplate());
      final harness = harnessWith(
        const [],
        more: [
          TestModule(
            'face',
            uses: {colors},
            providers: [RoleProvider.plain(labels)],
            contributions: [
              labels.data('green', whenChosen: {green}),
            ],
          ),
          TestModule('painter', providers: [RoleProvider.plain(colors)]),
        ],
      );

      final result = await harness.check(
        const ContractCase(
          'all',
          requested: [ModuleId('face'), ModuleId('painter'), ModuleId('lock')],
        ),
      );

      expect(result.resolution!.presentRoles.take(2), [labels, colors]);
      expect(
        result.errors.single.message,
        'The colors role cannot choose in a run without a terminal: Give '
        '--color.',
      );
      expect(
        result.errors.single.origin,
        isA<RoleTemplateOrigin>()
            .having((origin) => origin.role, 'role', same(colors)),
      );
    });
  });
}

/// The role of a clock that shows 24 hours or 12, as `--hours` says, with a
/// class of the dial of 12 hours that only the apps of 12 hours need.
const _hoursRole = _HoursRole();

final class _HoursRole extends Role<String> {
  const _HoursRole();

  /// That the clock shows 12 hours.
  static const twelve = ChoiceCondition(
    _hoursRole,
    'the clock shows 12 hours',
    holdsFor: _showsTwelve,
    withoutRole: false,
  );

  @override
  String get id => 'hours';

  @override
  String get description => 'Hours';

  @override
  RoleCardinality get cardinality => RoleCardinality.atMostOne;

  @override
  List<RoleOption> get options => const [
        RoleOption.mode(name: 'hours', help: 'Hours', values: ['24', '12']),
      ];

  @override
  RoleInterface get interface => const RoleInterface(
        symbols: [
          RequiredClass('Dial', path: 'lib/dial.dart', whenChosen: {twelve}),
        ],
      );

  @override
  RoleTemplate<String> get template => const _HoursTemplate();
}

bool _showsTwelve(Object? choice) => choice == '12';

/// Chooses the value of `--hours`, or its first value.
final class _HoursTemplate extends RoleTemplate<String> {
  const _HoursTemplate();

  @override
  Future<Object?> choose(RoleChoiceContext<String> context) async =>
      context.option('hours') ?? '24';

  @override
  Map<String, String> optionsOf(Object? choice) => {'hours': '$choice'};
}

/// A template that picks what the option `--pick` says, and renders it
/// into a brick.
final class _PickTemplate extends RoleTemplate<String> {
  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(
          bundle('pick', files: {'lib/pick.dart': '// {{picked}}\n'}),
        ),
      ];

  @override
  Future<Object?> choose(RoleChoiceContext<String> context) async =>
      context.option('pick') ?? (throw const SmfUsageException('Give --pick.'));

  @override
  RoleOutput render(RoleHookInput<String> input) =>
      RoleOutput(vars: {'picked': input.choice});
}

/// A template that asks which color, green or red, unless the option
/// `--color` gives one, and gives [optionsFor] of its answer. If
/// [needsTerminal] is set, it fails without a terminal even with the
/// option. It does [alsoDoes] before it chooses, with or without the
/// option.
final class _AskTemplate extends RoleTemplate<String> {
  _AskTemplate({
    this.optionsFor = _colorOf,
    this.needsTerminal = false,
    this.alsoDoes,
  });

  static Map<String, String> _colorOf(Object? choice) => {'color': '$choice'};

  /// The options of an answer.
  final Map<String, String> Function(Object? choice) optionsFor;

  /// Whether the template cannot choose without a terminal.
  final bool needsTerminal;

  /// What the template does with the machine and the user before it
  /// chooses.
  final Future<void> Function(SmfEnvironment environment)? alsoDoes;

  @override
  Future<Object?> choose(RoleChoiceContext<String> context) async {
    if (!context.environment.interactive && needsTerminal) {
      throw SmfUsageException('The ${context.role.id} needs a terminal.');
    }
    await alsoDoes?.call(context.environment);
    return context.option('color') ??
        await context.environment.prompter.select(
          'Which color?',
          const ['green', 'red'],
        );
  }

  @override
  Map<String, String> optionsOf(Object? choice) => optionsFor(choice);
}

/// A template that asks nothing, chooses `null` and warns: of `Loud.`
/// through the logger in a terminal if [logsInTerminal] and without one if
/// [logsWithoutTerminal], and of `Late.` with the code `<role id>.late` in
/// a terminal if [warnsInTerminal] and without one if
/// [warnsWithoutTerminal].
final class _WarningTemplate extends RoleTemplate<String> {
  _WarningTemplate({
    this.logsInTerminal = false,
    this.logsWithoutTerminal = false,
    this.warnsInTerminal = false,
    this.warnsWithoutTerminal = false,
  });

  final bool logsInTerminal;
  final bool logsWithoutTerminal;
  final bool warnsInTerminal;
  final bool warnsWithoutTerminal;

  @override
  Future<Object?> choose(RoleChoiceContext<String> context) async {
    final terminal = context.environment.interactive;
    if (terminal ? logsInTerminal : logsWithoutTerminal) {
      context.environment.logger.warn('Loud.');
    }
    if (terminal ? warnsInTerminal : warnsWithoutTerminal) {
      context.warn(
        SmfIssue.warning('Late.', code: '${context.role.id}.late'),
      );
    }
    return null;
  }
}

/// The template of a role with the mode option `--<name>` of [values]:
/// `--access` of `members`, `guests` and `anyone` unless they are given.
///
/// Its choice is the value of the option, unless it does not read the
/// option ([readsOption]), or not in a run without a terminal
/// ([readsOptionWithoutTerminal]). Without the option:
/// - in a terminal, it is [enter], the first value by default, which its
///   question offers first, or which it chooses without a question if it
///   asks nothing ([asks]);
/// - in a run without a terminal, it is [withoutTerminal], the first value
///   by default, unless the template fails there ([needsOption]) or asks
///   there too ([asksWithoutTerminal]).
///
/// If it notes the run ([notesRun]), its choice is the value with
/// `/terminal` or `/script` after it. It gives [optionsFor] of its choice,
/// by default the option with the value, and renders the choice into a
/// brick.
final class _ModeTemplate extends RoleTemplate<String> {
  _ModeTemplate({
    this.name = 'access',
    this.values = const ['members', 'guests', 'anyone'],
    this.asks = true,
    this.enter,
    this.withoutTerminal,
    this.needsOption = false,
    this.asksWithoutTerminal = false,
    this.readsOption = true,
    this.readsOptionWithoutTerminal = true,
    this.notesRun = false,
    this.optionsFor,
  });

  /// The name of the option.
  final String name;

  /// The values of the option.
  final List<String> values;

  /// Whether the template asks in a terminal.
  final bool asks;

  /// The choice of a user who presses Enter, or `null` for the first value.
  final String? enter;

  /// The choice in a run without a terminal, or `null` for the first value.
  final String? withoutTerminal;

  /// Whether the template fails in a run without a terminal.
  final bool needsOption;

  /// Whether the template asks in a run without a terminal too.
  final bool asksWithoutTerminal;

  /// Whether the template reads the option.
  final bool readsOption;

  /// Whether the template reads the option in a run without a terminal.
  final bool readsOptionWithoutTerminal;

  /// Whether the choice tells which run made it.
  final bool notesRun;

  /// The options of a choice, or `null` for the option with its value.
  final Map<String, String> Function(Object? choice)? optionsFor;

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(
          bundle(
            name,
            files: {'lib/$name.dart': "const $name = '{{$name}}';\n"},
          ),
        ),
      ];

  @override
  Future<Object?> choose(RoleChoiceContext<String> context) async {
    final value = await _valueOf(context);
    if (!notesRun) return value;
    return '$value/${context.environment.interactive ? 'terminal' : 'script'}';
  }

  Future<String> _valueOf(RoleChoiceContext<String> context) async {
    final environment = context.environment;
    final interactive = environment.interactive;
    final reads = readsOption && (interactive || readsOptionWithoutTerminal);
    final given = reads ? context.option(name) : null;
    if (given != null) return given;
    if (!interactive && !asksWithoutTerminal) {
      if (needsOption) throw SmfUsageException('Give --$name.');
      return withoutTerminal ?? values.first;
    }
    if (interactive && !asks) return enter ?? values.first;
    return environment.prompter.select(
      'Which $name?',
      values,
      defaultValue: enter ?? values.first,
    );
  }

  @override
  Map<String, String> optionsOf(Object? choice) =>
      optionsFor?.call(choice) ?? {name: '$choice'.split('/').first};

  @override
  RoleOutput render(RoleHookInput<String> input) =>
      RoleOutput(vars: {name: input.choice});
}

/// A template that chooses green in a terminal without asking, and needs
/// the option `--color` in a run without one.
final class _TerminalOnlyTemplate extends RoleTemplate<String> {
  @override
  Future<Object?> choose(RoleChoiceContext<String> context) async =>
      context.option('color') ??
      (context.environment.interactive
          ? 'green'
          : throw const SmfUsageException('Give --color.'));
}

/// A template that asks a question of every kind and joins the answers,
/// unless the option `--answers` gives them.
final class _CuriousTemplate extends RoleTemplate<String> {
  @override
  Future<Object?> choose(RoleChoiceContext<String> context) async {
    if (context.option('answers') case final answers?) return answers;
    final prompter = context.environment.prompter;
    final confirmed = await prompter.confirm('Sure?', defaultValue: true);
    final typed = await prompter.input('Name?', defaultValue: 'typed');
    final picked = await prompter.multiSelect(
      'Which?',
      const ['a', 'b'],
      defaultValues: const ['b'],
    );
    final selected = await prompter.select('Which one?', const ['one', 'two']);
    return '$confirmed, $typed, ${picked.join()}, $selected';
  }

  @override
  Map<String, String> optionsOf(Object? choice) => {'answers': '$choice'};
}

/// A provider whose render hook returns [vars] and generates [files].
final class _VarsProvider extends RoleProvider<String> {
  _VarsProvider(
    this.role,
    this.vars, {
    this.files = const {},
    this.fragments = const [],
  });

  @override
  final Role<String> role;

  final Map<String, Object?> vars;

  final Map<String, String> files;

  final List<SocketContribution> fragments;

  @override
  RoleOutput render(RoleHookInput<String> input) =>
      RoleOutput(vars: vars, files: files, fragments: fragments);
}

/// The template of a role with [contributions] of its own, and those of
/// [contributionsOf], for contributions that name the role of the template.
/// Its render hook sets [vars], generates [files] and gives [fragments].
final class _VarsTemplate extends RoleTemplate<String> {
  _VarsTemplate(
    this.vars,
    this.contributions, {
    this.files = const {},
    this.fragments = const [],
    this.contributionsOf,
  });

  final Map<String, Object?> vars;

  final List<Contribution> contributions;

  final Map<String, String> files;

  final List<SocketContribution> fragments;

  final List<Contribution> Function()? contributionsOf;

  @override
  List<Contribution> contribute(ModuleContext context) =>
      [...contributions, ...?contributionsOf?.call()];

  @override
  RoleOutput render(RoleHookInput<String> input) =>
      RoleOutput(vars: vars, files: files, fragments: fragments);
}

/// A provider whose render hook generates [files].
final class _FilesProvider extends RoleProvider<NoDsl> {
  _FilesProvider(this.role, this.files);

  @override
  final Role<NoDsl> role;

  final Map<String, String> files;

  @override
  RoleOutput render(RoleHookInput<NoDsl> input) => RoleOutput(files: files);
}

/// A stand-in for a provider of the env role: its render hook generates
/// `AppEnv` that says that a build has the values, with a static getter for
/// each key of the app, which is `null` as for a value that is missing.
final class _EnvProvider extends RoleProvider<EnvData> {
  const _EnvProvider();

  @override
  Role<EnvData> get role => envRole;

  @override
  RoleOutput render(RoleHookInput<EnvData> input) => RoleOutput(
        files: {
          EnvRole.readerFile: [
            'abstract final class AppEnv {',
            '  static const bool supplied = true;',
            for (final key in envRole.keysIn(input)) ...[
              '  /// ${key.description}.',
              '  static String? get ${key.getter} => null;',
            ],
            '}',
            '',
          ].join('\n'),
        },
      );
}

/// A `{` in a mason template.
const _brace = '{{__LEFT_CURLY_BRACKET__}}';

List<SmfIssue> _checkNotes(StructuralRuleInput<NoDsl> input) => [
      if (input.texts['NOTES.md'] case final text?
          when !text.contains(input.roleInput.context.appName))
        SmfIssue(
          'NOTES.md does not name ${input.roleInput.context.appName}.',
          origin: input.owners['NOTES.md'],
          path: 'NOTES.md',
        ),
    ];

List<SmfIssue> _warnOfNotes(StructuralRuleInput<NoDsl> input) => [
      for (final warning in [
        SmfIssue.warning(
          'The notes are short.',
          code: 'notes.short',
          origin: input.owners['NOTES.md'],
          path: 'NOTES.md',
        ),
        SmfIssue.machineWarning(
          'The notes are short.',
          origin: input.owners['NOTES.md'],
          path: 'NOTES.md',
        ),
      ])
        warning,
    ];

/// A module whose contributions fail.
final class _FailingModule extends SmfModule {
  _FailingModule(String id)
      : descriptor = ModuleDescriptor(
          id: ModuleId(id),
          description: 'The module $id',
          kind: plainKind,
        );

  @override
  final ModuleDescriptor descriptor;

  @override
  List<Contribution> contribute(ModuleContext context) =>
      throw StateError('No contributions.');
}
