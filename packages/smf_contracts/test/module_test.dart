import 'package:smf_contracts/core.dart';
import 'package:test/test.dart';

import 'support.dart';

List<Contribution> _blocVariant(ModuleContext context) =>
    const [PubspecContribution.hosted('flutter_bloc', 'any')];

/// A rule of a role for tests: a file for the modules of a kind.
final class _FileRule extends KindRule {
  const _FileRule(this.path);

  final String path;

  @override
  Role get role => const MinimalRole();
}

/// A rule of a role for tests without data.
final class _FlagRule extends KindRule {
  const _FlagRule();

  @override
  Role get role => const MinimalRole();
}

/// A module that adds nothing and keeps the defaults.
final class _Plain extends SmfModule {
  const _Plain();

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: ModuleId('plain'),
        description: 'Plain',
        kind: plainKind,
      );
}

void main() {
  final router = TestRole<String>('router');
  final layout = TestRole<NoDsl>('layout', requires: {router});
  final routerWithUses = TestRole<String>('router_uses', uses: {layout});
  final di = TestRole<String>('di');
  final stateManagement = TestRole<NoDsl>('state_management');
  final analytics = TestRole<String>('analytics', uses: {di});

  group('SmfModule', () {
    test('finds no problem in an app unless it says so', () {
      expect(const _Plain().validate(testContext), isEmpty);
    });
  });

  group('ModuleDescriptor', () {
    test('defaults to no relations', () {
      const descriptor = ModuleDescriptor(
        id: ModuleId('home'),
        description: 'Home',
        kind: plainKind,
      );

      expect(descriptor.dependsOn, isEmpty);
      expect(descriptor.requires, isEmpty);
      expect(descriptor.uses, isEmpty);
      expect(descriptor.feeds, isEmpty);
      expect(descriptor.providers, isEmpty);
      expect(descriptor.variants, isNull);
      expect(descriptor.sockets, isEmpty);
      expect(descriptor.socketFamilies, isEmpty);
      expect(descriptor.provides, isEmpty);
      expect(descriptor.roles, isEmpty);
    });

    test('derives the provided roles from its providers', () {
      final descriptor = ModuleDescriptor(
        id: const ModuleId('go_router'),
        description: 'go_router',
        kind: plainKind,
        providers: [RoleProvider<String>.plain(routerWithUses)],
      );

      expect(descriptor.provides, {routerWithUses});
    });

    test('a provider requires and uses what its role does', () {
      final descriptor = ModuleDescriptor(
        id: const ModuleId('bottom_tabs'),
        description: 'Bottom tabs',
        kind: plainKind,
        providers: [RoleProvider<NoDsl>.plain(layout)],
      );

      expect(descriptor.effectiveRequires, {router});
      expect(descriptor.roles, {layout, router});

      final routerModule = ModuleDescriptor(
        id: const ModuleId('go_router'),
        description: 'go_router',
        kind: plainKind,
        providers: [RoleProvider<String>.plain(routerWithUses)],
      );
      expect(routerModule.effectiveUses, {layout});
    });

    test('inherits the requirements of provided roles one level deep', () {
      final bottom = TestRole<NoDsl>('bottom');
      final middle = TestRole<NoDsl>('middle', requires: {bottom});
      final top = TestRole<NoDsl>('top', requires: {middle});
      final descriptor = ModuleDescriptor(
        id: const ModuleId('tabs'),
        description: 'Tabs',
        kind: plainKind,
        providers: [RoleProvider<NoDsl>.plain(top)],
      );

      expect(descriptor.effectiveRequires, {middle});
      expect(descriptor.roles, {top, middle});
    });

    test('adds the roles its kind implies and its variants need', () {
      final featureKind = ModuleKind(
        id: 'feature',
        label: 'Features',
        impliedRequires: {router},
      );
      final descriptor = ModuleDescriptor(
        id: const ModuleId('home'),
        description: 'Home',
        kind: featureKind,
        uses: {di, router},
        variants: Variants(
          role: stateManagement,
          byProvider: const {ModuleId('bloc'): _blocVariant},
        ),
      );

      expect(descriptor.effectiveRequires, {router, stateManagement});
      expect(descriptor.effectiveUses, {di}, reason: 'required wins over used');
      expect(descriptor.roles, {router, stateManagement, di});
    });

    test('a role it only feeds is none of its roles', () {
      final descriptor = ModuleDescriptor(
        id: const ModuleId('home'),
        description: 'Home',
        kind: plainKind,
        uses: {di},
        feeds: {stateManagement},
      );

      expect(descriptor.feeds, {stateManagement});
      expect(descriptor.roles, {di});
    });

    test('a role it provides is neither required nor used', () {
      final descriptor = ModuleDescriptor(
        id: const ModuleId('firebase_analytics'),
        description: 'Analytics',
        kind: plainKind,
        requires: {analytics},
        uses: {analytics},
        providers: [RoleProvider<String>.plain(analytics)],
      );

      expect(descriptor.provides, {analytics});
      expect(descriptor.effectiveRequires, isEmpty);
      expect(descriptor.effectiveUses, {di});
    });
  });

  test('Variants holds the contributions of each provider', () {
    final variants = Variants(
      role: stateManagement,
      byProvider: const {ModuleId('bloc'): _blocVariant},
    );

    expect(variants.role, same(stateManagement));
    expect(
      variants.byProvider[const ModuleId('bloc')]!(testContext).single,
      isA<PubspecDependency>(),
    );
  });

  test('SmfModule contributes nothing by default', () {
    const module = TestModule(
      ModuleDescriptor(id: ModuleId('a'), description: 'A', kind: plainKind),
    );

    expect(module.contribute(testContext), isEmpty);
    expect(module.descriptor.id, const ModuleId('a'));
  });

  group('ModuleKind', () {
    const feature = ModuleKind(
      id: 'feature',
      label: 'Features',
      fileRoots: ['lib/features/<id>/'],
    );
    const infrastructure = ModuleKind(
      id: 'infrastructure',
      label: 'Infrastructure',
      forbiddenFileRoots: ['lib/features'],
      allowsVariants: false,
    );
    const home = ModuleId('home');

    test('defaults to no rules', () {
      expect(plainKind.mustProvide, isEmpty);
      expect(plainKind.impliedRequires, isEmpty);
      expect(plainKind.requiredData, isEmpty);
      expect(plainKind.forbiddenData, isEmpty);
      expect(plainKind.allowsVariants, isTrue);
      expect(plainKind.roleRules, isEmpty);
      expect(plainKind.allowsFile(home, 'anything/at/all.dart'), isTrue);
      expect('$plainKind', 'module kind plain');
    });

    test('expands paths for a module', () {
      expect(feature.fileRootsOf(home), ['lib/features/home/']);
      expect(infrastructure.forbiddenFileRootsOf(home), ['lib/features']);
      expect(infrastructure.allowsVariants, isFalse);
    });

    test('checks where a module may put files', () {
      expect(feature.allowsFile(home, 'lib/features/home/home.dart'), isTrue);
      expect(feature.allowsFile(home, 'lib/features/other/a.dart'), isFalse);
      expect(feature.allowsFile(home, 'lib/main.dart'), isFalse);
      expect(feature.allowsFile(home, 'lib/features/homepage/a.dart'), isFalse);
      expect(infrastructure.allowsFile(home, 'lib/features_x/a.dart'), isTrue);
      expect(infrastructure.allowsFile(home, 'lib/core/a.dart'), isTrue);
      expect(
        infrastructure.allowsFile(home, 'lib/features/home/a.dart'),
        isFalse,
      );
    });

    group('ruleOf', () {
      const first = _FileRule('lib/widgets/<id>/first.dart');
      const flag = _FlagRule();
      const second = _FileRule('lib/widgets/<id>/second.dart');
      const widget = ModuleKind(
        id: 'widget',
        label: 'Widgets',
        roleRules: [first, flag, second],
      );

      test('returns the rule of its type', () {
        expect(widget.ruleOf<_FlagRule>(), same(flag));
      });

      test('returns null for a type the kind has no rule of', () {
        const flagged = ModuleKind(
          id: 'flagged',
          label: 'Flagged',
          roleRules: [flag],
        );

        expect(flagged.ruleOf<_FileRule>(), isNull);
        expect(plainKind.ruleOf<_FlagRule>(), isNull);
      });

      test('returns the first one when there are two', () {
        expect(widget.ruleOf<_FileRule>()?.path, first.path);
      });
    });
  });

  test('the ids of an app under com.example are an example', () {
    AppIdentity identityOf(String id) => AppIdentity(
          platforms: const ['android', 'ios'],
          androidApplicationId: id,
          iosBundleId: id,
          androidNamespace: id,
        );

    expect(AppIdentity.exampleOrg, 'com.example');
    expect(identityOf('com.example.my_app').isExample, isTrue);
    expect(identityOf('com.example.team.my_app').isExample, isTrue);
    expect(identityOf('com.examples.my_app').isExample, isFalse);
    expect(identityOf('org.example.my_app').isExample, isFalse);
  });

  test('ModuleContext describes the app', () {
    expect(testContext.appName, 'my_app');
    expect(testContext.orgName, 'com.example');
    expect(testContext.appIdentity.platforms, ['android', 'ios']);
    expect(testContext.appIdentity.androidApplicationId, 'com.example.my_app');
    expect(testContext.appIdentity.iosBundleId, 'com.example.my-app');
    expect(testContext.appIdentity.androidNamespace, 'com.example.my_app');
  });
}
