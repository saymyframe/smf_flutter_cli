@TestOn('vm')
library;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:smf_contracts/bundles/ads_role_bundle.dart';
import 'package:smf_contracts/bundles/ads_role_setting_bundle.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';

import 'dart_files.dart';
import 'role_support.dart';
import 'router_vm.dart';
import 'support.dart';

/// The file of the fake provider of the ads in the test app.
const _fakeFile = ImportRef.app('fakes/fake_ads.dart');

/// The file of `appAds`, as code imports it.
const _controllerImport = ImportRef.app('core/ads/app_ads.dart');

/// The template of the role as its owner, as the pipeline names it.
const _template = RoleTemplateOrigin(adsRole);

/// The implementation of the service of the test app.
const _implementation = AdsImplementation(
  type: TypeRef('FakeAds', import: _fakeFile),
  create: FactoryRef('createFakeAds', import: _fakeFile),
);

/// The file of the function of the source of ad-free of the test app.
const _shopFile = ImportRef.app('features/shop/shop_plan.dart');

/// A source of ad-free of a module of the test app.
const _paid = AdFree(
  listenable: FunctionRef('paidListenable', import: _shopFile),
  reason: 'the user paid for the app',
);

/// What the template of the role contributes, in every app and in some.
List<Contribution> _contributions() => adsRole.template.contribute(testContext);

/// The data that the template gives [role], as the pipeline hands it to
/// the hooks of that role: with the template as its origin.
List<RoleData<Object>> _dataFor(Role role) => [
      for (final contribution in _contributions())
        if (contribution case final RoleData<Object> data
            when data.role == role)
          data.withOrigin(_template),
    ];

/// A screen of the feature [feature] of the test app.
ScreenRef _screen(String name, String feature) => ScreenRef(
      name,
      import: ImportRef.app(
        'features/$feature/${SmfNames.snakeCaseOf(name)}.dart',
      ),
    );

/// The file of the function of the gate of the feature `intro`.
const _introFile = ImportRef.app('features/intro/intro_status.dart');

/// The routes of an app without guards: a feature whose route can start the
/// app.
final List<RoleData<Object>> _homeRoutes = [
  dataOf(
    routerRole,
    RoutesData([
      Route(
        '/',
        name: 'root',
        screen: _screen('HomeScreen', 'home'),
        startCandidate: true,
      ),
    ]),
  ),
];

/// The routes of an app with guards: those of [_homeRoutes], and a feature
/// with a gate, whose flow is its welcome screen.
final List<RoleData<Object>> _guardedRoutes = [
  ..._homeRoutes,
  dataOf(
    routerRole,
    RoutesData(
      [
        Route(
          '/',
          name: 'welcome',
          screen: _screen('WelcomeScreen', 'intro'),
        ),
      ],
      guards: const [
        RouteGuard(
          name: 'firstRun',
          allows: FunctionRef('introDone', import: _introFile),
          redirectTo: 'welcome',
          stage: GuardStage.welcome,
        ),
      ],
    ),
    module: 'intro',
  ),
];

/// The files of the role in an app with the role and the roles in
/// [present], with the [routes] of the router role and the sources of
/// ad-free in [adFree], and what the template puts into other sockets.
Future<RenderedTemplate> _rendered({
  Set<Role> present = const {},
  List<RoleData<Object>> routes = const [],
  List<RoleData<Object>> adFree = const [],
}) =>
    renderTemplate(
      adsRole,
      data: [
        dataOf(adsRole, _implementation, module: 'fake_ads'),
        ...adFree,
        ...routes,
      ],
      present: present,
    );

/// A stand-in for the part of Flutter's foundation library that the files
/// of the role and of the guards of the router use, with the signatures of
/// Flutter 3.44: the app runs in debug mode, and what it prints goes to
/// `debugPrinted`.
const _foundation = '''
$vmFoundation

const bool kDebugMode = true;

/// What the app printed with [debugPrint], in order.
final List<String> debugPrinted = [];

void debugPrint(String? message, {int? wrapWidth}) =>
    debugPrinted.add('\$message');
''';

/// A stand-in for the part of Flutter's widgets library that the files of
/// the role and of the router role use: what the router role needs, and
/// the types of the service of the provider.
const _widgets = '''
$vmWidgets

class Immutable {
  const Immutable();
}

const Immutable immutable = Immutable();

class Size {
  const Size(this.width, this.height);

  final double width;
  final double height;
}

abstract class Widget {
  const Widget();
}
''';

/// A provider of the ads for the test app, which keeps to the contract of
/// `AdsService` on a device of the European Economic Area.
///
/// What the consent framework kept, what it answers once asked and once
/// the user answered the form, whether an ad fills and whether an
/// interstitial ad shows are on variables that stand for the device. The
/// services note their calls, and a test holds a call until it lets it go,
/// or has it throw.
const _fakeAds = r'''
import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/ads/ads_service.dart';

const AdsConsent noAds = AdsConsent(
  canRequestAds: false,
  privacyOptionsRequired: false,
);

/// What the consent framework kept: on a first launch, no ads.
AdsConsent kept = noAds;

/// What the framework answers once it is asked: the user needs to consent.
AdsConsent asked = const AdsConsent(
  canRequestAds: false,
  privacyOptionsRequired: true,
);

/// What the framework answers once the user answered the form.
AdsConsent answered = const AdsConsent(
  canRequestAds: true,
  privacyOptionsRequired: true,
);

/// Whether an ad fills a load.
bool fills = true;

/// Whether an interstitial ad shows.
bool shows = true;

/// The calls that reached the services, in order.
final List<String> calls = [];

/// The [calls] since it last asked.
List<String> takeCalls() {
  final taken = [...calls];
  calls.clear();
  return taken;
}

/// The calls that wait until their completer completes, by their names.
final Map<String, Completer<void>> holds = {};

/// What the calls throw, by their names.
final Map<String, Object> failures = {};

AdsService createFakeAds() => FakeAds();

Future<void> _enter(String call) async {
  calls.add(call);
  final name = call.split(' ').first;
  await holds[name]?.future;
  if (failures[name] case final failure?) throw failure;
}

final class FakeAds implements AdsService {
  @override
  Future<AdsConsent> consent() async {
    await _enter('consent');
    return kept;
  }

  @override
  Future<AdsConsent> updateConsent() async {
    await _enter('updateConsent');
    if (!kept.canRequestAds) kept = asked;
    return kept;
  }

  @override
  Future<AdsConsent> showConsentFormIfRequired() async {
    await _enter('showConsentFormIfRequired');
    if (!kept.canRequestAds) kept = answered;
    return kept;
  }

  @override
  Future<AdsConsent> showPrivacyOptions() async {
    await _enter('showPrivacyOptions');
    return kept;
  }

  @override
  Future<void> start() => _enter('start');

  @override
  Future<double?> bannerHeight(int width) async {
    await _enter('bannerHeight $width');
    return 50;
  }

  @override
  Future<AdsBanner?> loadBanner(int width) async {
    await _enter('loadBanner $width');
    return fills ? FakeBanner(width) : null;
  }

  @override
  Future<AdsInterstitial?> loadInterstitial() async {
    await _enter('loadInterstitial');
    return fills ? FakeInterstitial() : null;
  }
}

final class FakeBanner implements AdsBanner {
  FakeBanner(this.width);

  final int width;

  @override
  Size get size => Size(width.toDouble(), 50);

  @override
  Widget build(Object context) => throw UnimplementedError();

  @override
  void dispose() => calls.add('dispose banner $width');
}

final class FakeInterstitial implements AdsInterstitial {
  @override
  Future<bool> show() async {
    await _enter('show');
    return shows;
  }

  @override
  void dispose() => calls.add('dispose interstitial');
}
''';

/// The function of the source of ad-free of the test app, over a notifier
/// that a script changes, and that of the gate of the feature `intro`.
const _sourceFiles = {
  'lib/features/shop/shop_plan.dart': '''
import 'package:flutter/foundation.dart';

/// Whether the user paid for the app.
final ValueNotifier<bool> paidNow = ValueNotifier(false);

ValueListenable<bool> paidListenable() => paidNow;
''',
  'lib/features/intro/intro_status.dart': '''
import 'package:flutter/foundation.dart';

/// Whether the user has finished the welcome of the app.
final ValueNotifier<bool> introDoneNow = ValueNotifier(true);

ValueListenable<bool> introDone() => introDoneNow;
''',
};

/// The file of the router role that the template of its provider renders,
/// which no script here calls.
const _routerFactory = '''
import 'app_router.dart';

AppRouter createAppRouter() => throw UnimplementedError();
''';

/// What the scripts for the test app share: `settle` lets what is on its
/// way happen, `clock` is the time of the controllers of the tests,
/// `controller()` creates one, and `stateOf` is what a controller tells.
const _notes = '''
import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:my_app/core/ads/ads_service.dart';
import 'package:my_app/core/ads/app_ads.dart';
import 'package:my_app/fakes/fake_ads.dart';
import 'package:my_app/features/shop/shop_plan.dart';

final result = <String, Object?>{};

/// Lets what is on its way happen: a few turns of the event loop.
Future<void> settle() async {
  for (var turn = 0; turn < 10; turn++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// The time of the clock of the controllers of the tests, which a script
/// moves on.
var clock = DateTime.utc(2026, 1, 1, 12);

/// A controller of the tests, at the time of [clock].
AppAdsController controller() => AppAdsController(now: () => clock);

/// What [ads] tells.
Map<String, Object?> stateOf(AppAdsController ads) => {
      'can request ads': ads.canRequestAds.value,
      'privacy options required': ads.privacyOptionsRequired.value,
      'ad-free': ads.adFree.value,
      'shows ads': ads.showsAds.value,
    };

/// A controller of the tests that started on a later launch, after the
/// user consented, and showed its first frame.
Future<AppAdsController> consented() async {
  kept = answered;
  final ads = controller();
  await ads.start(FakeAds());
  ads.noteFirstFrame();
  await settle();
  takeCalls();
  return ads;
}

/// A controller of the tests as [consented] gives it, an hour after its
/// first frame, whose first call loaded an interstitial ad that is due at
/// its next call.
Future<AppAdsController> due() async {
  final ads = await consented();
  clock = clock.add(const Duration(hours: 1));
  await ads.showInterstitialIfDue();
  await settle();
  takeCalls();
  return ads;
}
''';

/// A first launch on which the user needs to consent: what the start
/// reads, what the consent framework answers, the form after the first
/// frame, and the start of the SDK once the user consented.
const _firstLaunch = r'''
Future<void> main(List<String> arguments, SendPort port) async {
  final ads = controller();
  await ads.start(FakeAds());
  result['the start'] = {'calls': takeCalls(), ...stateOf(ads)};
  await settle();
  result['the answer of the framework, before the first frame'] = {
    'calls': takeCalls(),
    ...stateOf(ads),
  };
  result['a banner before the consent'] = await ads.loadBanner(320) == null;
  result['the height of a banner before the consent'] =
      await ads.bannerHeight(320);
  result['an interstitial ad before the consent'] =
      await ads.showInterstitialIfDue();
  result['the calls before the consent'] = takeCalls();
  ads.noteFirstFrame();
  await settle();
  result['the first frame'] = {'calls': takeCalls(), ...stateOf(ads)};
  ads.noteFirstFrame();
  await settle();
  result['the first frame again'] = takeCalls();
  result['the height of a banner'] = await ads.bannerHeight(320);
  final banner = await ads.loadBanner(320);
  result['a banner'] = '${banner?.size.width} x ${banner?.size.height}';
  result['the calls of the banner'] = takeCalls();
  port.send(result);
}
''';

/// The ad-free state: no form, no banner and no interstitial ad while it
/// holds, the form once it ends, and the next interstitial ad dropped when
/// it holds again.
const _adFree = '''
Future<void> main(List<String> arguments, SendPort port) async {
  paidNow.value = true;
  final ads = controller();
  await ads.start(FakeAds(), adFree: [paidListenable()]);
  ads.noteFirstFrame();
  await settle();
  result['ad-free at the start'] = {'calls': takeCalls(), ...stateOf(ads)};
  result['a banner while ad-free'] = await ads.loadBanner(320) == null;
  clock = clock.add(const Duration(hours: 1));
  await ads.showInterstitialIfDue();
  result['interstitial ads while ad-free'] = [
    await ads.showInterstitialIfDue(),
    await ads.showInterstitialIfDue(),
  ];
  result['the calls while ad-free'] = takeCalls();

  paidNow.value = false;
  await settle();
  result['no longer ad-free'] = {'calls': takeCalls(), ...stateOf(ads)};
  await ads.showInterstitialIfDue();
  await settle();
  result['the first call loads an interstitial ad'] = takeCalls();

  paidNow.value = true;
  await settle();
  result['ad-free again'] = {'calls': takeCalls(), ...stateOf(ads)};
  result['an interstitial ad when ad-free again'] = [
    await ads.showInterstitialIfDue(),
    await ads.showInterstitialIfDue(),
  ];
  result['the calls when ad-free again'] = takeCalls();
  port.send(result);
}
''';

/// Interstitial ads at the calls of a later launch, as the policy says:
/// the first call loads one, none in the first minute after the first
/// frame, at most one call of two, none within three minutes of the last
/// one, and a time of the last one that is to come counts as recent.
const _interstitials = '''
Future<void> main(List<String> arguments, SendPort port) async {
  final ads = await consented();
  Future<void> call(String step) async {
    final shown = await ads.showInterstitialIfDue();
    await settle();
    result[step] = {'shown': shown, 'calls': takeCalls()};
  }

  await call('the first call');
  await call('a call within the first minute');
  clock = clock.add(const Duration(minutes: 1));
  await call('a call a minute after the first frame');
  await call('the next call');
  await call('a call within three minutes of the last ad');
  clock = clock.add(const Duration(minutes: 3));
  await call('a call three minutes after the last ad');
  await call('the call after it');
  clock = clock.subtract(const Duration(days: 1));
  await call('a call after the clock went back a day');
  port.send(result);
}
''';

/// Calls that do not show an ad: one while another is on its way, while the
/// consent form shows, an ad that does not fill, and an ad that could not
/// show.
const _notShown = '''
Future<void> main(List<String> arguments, SendPort port) async {
  var ads = await due();
  holds['show'] = Completer<void>();
  final first = ads.showInterstitialIfDue();
  await settle();
  result['a call while another is on its way'] =
      await ads.showInterstitialIfDue();
  holds.remove('show')!.complete();
  result['the call on its way'] = await first;
  await settle();
  result['the calls of the two'] = takeCalls();

  fills = false;
  ads = await due();
  result['an ad that does not fill'] = [
    await ads.showInterstitialIfDue(),
    await ads.showInterstitialIfDue(),
  ];
  await settle();
  result['the calls without fill'] = takeCalls();
  fills = true;

  shows = false;
  ads = await due();
  result['an ad that could not show'] = await ads.showInterstitialIfDue();
  await settle();
  result['the calls of the ad that could not show'] = takeCalls();
  shows = true;
  result['the next call after it'] = await ads.showInterstitialIfDue();
  await settle();
  takeCalls();

  holds['showConsentFormIfRequired'] = Completer<void>();
  kept = answered;
  ads = controller();
  await ads.start(FakeAds());
  ads.noteFirstFrame();
  await settle();
  takeCalls();
  clock = clock.add(const Duration(hours: 1));
  result['while the consent form shows'] = [
    await ads.showInterstitialIfDue(),
    await ads.showInterstitialIfDue(),
    await ads.showInterstitialIfDue(),
  ];
  await settle();
  result['the calls while the consent form shows'] = takeCalls();
  holds.remove('showConsentFormIfRequired')!.complete();
  await settle();
  result['once the user closed the form'] =
      await ads.showInterstitialIfDue();
  port.send(result);
}
''';

/// Calls of the service that fail: each counts as no ads or `false`, and
/// what failed is printed in debug mode.
const _failures = '''
Future<void> main(List<String> arguments, SendPort port) async {
  failures['consent'] = StateError('The framework broke.');
  failures['updateConsent'] = StateError('No network.');
  var ads = controller();
  await ads.start(FakeAds());
  ads.noteFirstFrame();
  await settle();
  result['a consent framework that fails'] = {
    'calls': takeCalls(),
    ...stateOf(ads),
  };
  failures.clear();

  kept = answered;
  failures['start'] = StateError('The SDK broke.');
  ads = controller();
  await ads.start(FakeAds());
  await settle();
  result['an SDK that does not start'] = {
    'calls': takeCalls(),
    ...stateOf(ads),
  };
  failures.clear();

  ads = await due();
  failures['showPrivacyOptions'] = StateError('No options.');
  result['privacy options that do not open'] =
      await ads.showPrivacyOptions();
  failures['loadBanner'] = StateError('No banner.');
  result['a banner that fails'] = await ads.loadBanner(320) == null;
  failures['bannerHeight'] = StateError('No height.');
  result['a height that fails'] = await ads.bannerHeight(320);
  failures['show'] = StateError('The ad broke.');
  result['an interstitial ad that fails to show'] =
      await ads.showInterstitialIfDue();
  failures['loadInterstitial'] = StateError('No ad.');
  result['an interstitial ad that fails to load'] =
      await ads.showInterstitialIfDue();
  failures.clear();
  await settle();
  result['the calls'] = takeCalls();
  result['printed'] = [...debugPrinted];
  port.send(result);
}
''';

/// The privacy options, which the user opens and closes, and a controller
/// that has not started.
const _privacy = '''
Future<void> main(List<String> arguments, SendPort port) async {
  result['before the start'] = await controller().showPrivacyOptions();
  final ads = await consented();
  result['opened'] = await ads.showPrivacyOptions();
  result['the calls'] = takeCalls();
  result['the state'] = stateOf(ads);
  port.send(result);
}
''';

/// The start of `appAds` in `bootstrap()`, and the next one: the next start
/// allows ads at once, from what the consent framework kept.
const _nextStart = '''
Future<void> main(List<String> arguments, SendPort port) async {
  await initAds();
  appAds.noteFirstFrame();
  await settle();
  result['the first start'] = {
    'the service': createAdsService() is FakeAds,
    ...stateOf(appAds),
  };
  takeCalls();
  await initAds();
  result['right after the next start'] = stateOf(appAds);
  result['the calls of the next start'] = takeCalls();
  port.send(result);
}
''';

/// The consent form and the interstitial ads while the user is in the flow
/// of a gate, and once out of it: the router tells `appAds` of each screen,
/// and `appAds` looks at the form again then.
const _flows = '''
Future<void> main(List<String> arguments, SendPort port) async {
  introDoneNow.value = false;
  noteScreenForAds('intro.welcome', '/intro');
  await appAds.start(FakeAds());
  appAds.noteFirstFrame();
  await settle();
  result['the form in the flow of a gate'] = takeCalls();
  introDoneNow.value = true;
  noteScreenForAds('home.root', '/');
  result['while the router tells of the screen'] = takeCalls();
  await settle();
  result['the form once out of the flow'] = takeCalls();

  final ads = await due();
  introDoneNow.value = false;
  result['an interstitial ad in the flow of a gate'] =
      await ads.showInterstitialIfDue();
  introDoneNow.value = true;
  noteScreenForAds('intro.welcome', '/intro');
  result['an interstitial ad on a screen of the flow of a gate'] =
      await ads.showInterstitialIfDue();
  noteScreenForAds('home.root', '/');
  await settle();
  result['the calls in the flows'] = takeCalls();

  final loading = await consented();
  clock = clock.add(const Duration(hours: 1));
  holds['loadInterstitial'] = Completer<void>();
  await loading.showInterstitialIfDue();
  final call = loading.showInterstitialIfDue();
  await settle();
  introDoneNow.value = false;
  holds.remove('loadInterstitial')!.complete();
  result['the user comes into a flow while the ad loads'] = await call;
  introDoneNow.value = true;
  result['out of every flow'] = await loading.showInterstitialIfDue();
  await settle();
  result['the calls'] = takeCalls();
  port.send(result);
}
''';

/// The libraries of the function of the gate of the test app, which
/// [_flows] changes what it allows through.
const _flowsImports = '''
import 'package:my_app/features/intro/intro_status.dart';
''';

/// The files of the test app: the files of the role that need no widgets,
/// as its template generates them in an app with the [routes] of the router
/// role and the sources of ad-free of a module, a stand-in for the
/// libraries of Flutter, the fake, the files of the sources, and in an app
/// with guards the files of the router role. The widgets of the role are
/// checked in the tests of running apps.
Future<DartFiles> _app({List<RoleData<Object>> routes = const []}) async {
  final ads = await _rendered(
    present: {if (routes.isNotEmpty) routerRole},
    routes: routes,
    adFree: [dataOf(adsRole, _paid, module: 'shop')],
  );
  final router =
      routes.isEmpty ? null : await renderTemplate(routerRole, data: routes);
  return DartFiles.write(
    {
      AdsRole.serviceFile: ads.files[AdsRole.serviceFile]!,
      AdsRole.controllerFile: ads.files[AdsRole.controllerFile]!,
      'lib/fakes/fake_ads.dart': _fakeAds,
      ..._sourceFiles,
      if (router != null) ...{
        RouterRole.appRouterFile: router.files[RouterRole.appRouterFile]!,
        RouterRole.navigationFile: router.files[RouterRole.navigationFile]!,
        RouterRole.appRouterFactoryFile: _routerFactory,
      },
    },
    flutter: const {'foundation.dart': _foundation, 'widgets.dart': _widgets},
  );
}

/// The top-level functions of [unit], by name.
Map<String, FunctionDeclaration> _functionsOf(CompilationUnit unit) => {
      for (final function in unit.declarations.whereType<FunctionDeclaration>())
        function.name.lexeme: function,
    };

/// The signature of [member], a method or a getter, as its code.
String _signatureOf(MethodDeclaration member) => [
      '${member.returnType} ',
      if (member.isGetter) 'get ',
      member.name.lexeme,
      '${member.parameters ?? ''}',
    ].join();

/// The members of the class [name] of [unit] that are methods or getters,
/// each as its signature, but those that are private.
List<String> _methodsOf(CompilationUnit unit, String name) => [
      for (final member in unit.declarations
          .whereType<ClassDeclaration>()
          .singleWhere((type) => type.namePart.typeName.lexeme == name)
          .body
          .members)
        if (member is MethodDeclaration && !member.name.lexeme.startsWith('_'))
          _signatureOf(member),
    ];

/// The provider of the role and a feature that uses the role.
const _provider = ModuleDescriptor(
  id: ModuleId('fake_ads'),
  description: 'Ads',
  kind: ModuleKinds.infrastructure,
  providers: [RoleProvider.plain(adsRole)],
);
const _feature = ModuleDescriptor(
  id: ModuleId('notes'),
  description: 'Notes',
  kind: ModuleKinds.feature,
  uses: {adsRole},
);

/// The template of a role whose code could put ads into an app, as the
/// template of a role of games would.
final _otherRole = TestRole<NoDsl>('games', uses: {adsRole});

/// The implementation of the provider of the apps of the rules: its class
/// in one file and its function in another.
const _providerImplementation = AdsImplementation(
  type: TypeRef(
    'FakeAdsService',
    import: ImportRef.app('core/ads/fake_ads_service.dart'),
  ),
  create: FactoryRef(
    'createFakeAdsService',
    import: ImportRef.app('core/ads/fake_ads.dart'),
  ),
);

/// The file of the function of [_providerImplementation], which imports
/// the file of `AdsService`, as the file of an implementation may.
const _factoryFile = DartFileIndex(
  path: 'lib/core/ads/fake_ads.dart',
  imports: [IndexedImport('ads_service.dart')],
  declarations: [
    IndexedDeclaration(
      name: 'createFakeAdsService',
      kind: DeclarationKind.function,
    ),
  ],
);

/// The issues of the structural rules of the role in an app of the
/// provider with [_providerImplementation], the sources of ad-free in
/// [adFree], and [files], each with its owner; a file without an owner has
/// `null`.
List<SmfIssue> _structureIssues(
  Map<DartFileIndex, ContributionOrigin?> files, {
  List<RoleData<Object>> adFree = const [],
}) =>
    adsRole.checkStructure(
      StructuralRuleRequest(
        hook: RoleHookRequest(
          data: [
            dataOf(adsRole, _providerImplementation, module: 'fake_ads'),
            ...adFree,
          ],
          presentRoles: {adsRole},
          context: testContext,
        ),
        files: {
          _factoryFile.path: _factoryFile,
          for (final file in files.keys) file.path: file,
        },
        owners: {
          _factoryFile.path: ModuleOrigin(_provider.id),
          for (final MapEntry(key: file, value: owner) in files.entries)
            if (owner != null) file.path: owner,
        },
        modules: const [_provider, _feature],
      ),
    );

/// The index of the file at [path] that imports the file of `appAds` and
/// calls [function] of it.
DartFileIndex _calling(String path, String function) => DartFileIndex(
      path: path,
      imports: const [IndexedImport('package:my_app/core/ads/app_ads.dart')],
      invocations: [IndexedInvocation(function)],
    );

/// The index of the file at [path] that imports the file of `appAds` and
/// calls [method] on `appAds`.
DartFileIndex _invoking(String path, String method) => DartFileIndex(
      path: path,
      imports: const [IndexedImport('package:my_app/core/ads/app_ads.dart')],
      invocations: [IndexedInvocation(method, target: 'appAds')],
    );

/// What a source of ad-free of a function outside the app is.
const _outsideTheApp =
    'The source of ad-free paid is of package:shop/shop.dart, which is '
    'no file of the app.';

/// What a source of ad-free whose reason is not one line is.
const _notOneLine =
    'The source of ad-free paid has a reason that is not one line of '
    'text without spaces around it.';

/// What a source of ad-free with a reason of 101 characters is.
const _longReason =
    'The source of ad-free paid has a reason of 101 characters; at most '
    '100 fit.';

/// The signature of `start` of the controller.
const _startSignature = 'Future<void> start(AdsService service, '
    '{List<ValueListenable<bool>> adFree = const []})';

/// The start of the controller with three sources of ad-free of two files.
const _startWithSources =
    'await appAds.start(_adsService, adFree: [free0.paidListenable(), '
    'free0.giftListenable(), free1.premiumListenable()]);';

/// What the controller prints when the consent that was kept cannot be read.
const _keptFailed =
    'The ads could not read the consent that was kept: Bad state: The '
    'framework broke.';

/// What the controller prints when the consent framework cannot be asked.
const _askFailed = 'The ads could not ask the consent framework: Bad state: No '
    'network.';

/// What the controller prints when the SDK of the provider does not start.
const _sdkFailed =
    'The SDK of the provider of the ads did not start: Bad state: The '
    'SDK broke.';

/// What the controller prints when the privacy options do not open.
const _privacyFailed =
    'The privacy options of the ads did not open: Bad state: No '
    'options.';

/// What the controller prints when the height of a banner is unknown.
const _heightFailed =
    'The ads could not tell the height of a banner: Bad state: No '
    'height.';

/// What a source of ad-free in a file that the module does not generate is.
const _notInBricks = 'The function paidListenable of a source of ad-free is in '
    'lib/features/shop/shop_plan.dart, which the bricks of the '
    'module do not generate.';

void main() {
  group('the ads role', () {
    test(
        'takes one provider, requires nothing, works with the router, a '
        'settings screen and the languages of the app, and feeds the layout',
        () {
      expect(adsRole.id, 'ads');
      expect(adsRole.description, 'Ads');
      expect(adsRole.presenceFlag, 'has_ads');
      expect('$adsRole', 'ads role');
      expect(adsRole.cardinality, RoleCardinality.atMostOne);
      expect(adsRole.requires, isEmpty);
      expect(adsRole.uses, {routerRole, settingsScreenRole, localizationRole});
      expect(adsRole.feeds, {layoutRole});
      // Its provider uses what the role uses, so the contract harness
      // builds the apps of a provider with each of those roles and without,
      // and never with a layout for the role, which it only feeds.
      expect(
        _provider.effectiveUses,
        {routerRole, settingsScreenRole, localizationRole},
      );
      expect(_provider.effectiveRequires, isEmpty);
      expect(adsRole.sockets, const [AdsRole.implementations]);
      expect(AdsRole.implementations.tag, 'smf_ads__implementations');
      expect(adsRole.options, isEmpty);
      expect(
        [for (final rule in adsRole.moduleRules) rule.id],
        ['services.implementations', 'ads.ad_free'],
      );
      expect(
        [for (final rule in adsRole.structuralRules) rule.id],
        [
          'ads.factory_calls',
          'ads.start_calls',
          'ads.implementation_factories',
          'ads.ad_free_functions',
          'ads.placements',
        ],
      );
    });

    test(
        'guarantees the files of the service, of the controller, of the '
        'banner and of the start, but not that of the entry of the settings '
        'screen', () {
      expect(adsRole.interface.files, [
        'lib/core/ads/ads_service.dart',
        'lib/core/ads/app_ads.dart',
        'lib/core/ads/app_banner_ad.dart',
        'lib/core/ads/ads_start.dart',
      ]);
      expect(adsRole.interface.files, [
        AdsRole.serviceFile,
        AdsRole.controllerFile,
        AdsRole.bannerFile,
        AdsRole.startFile,
      ]);
      expect(adsRole.interface.symbols, isEmpty);
      expect(AdsRole.privacySettingFile, 'lib/core/ads/privacy_setting.dart');
      expect(AdsRole.readmeHeading, 'Ads');
    });

    test('has two steps by hand, which every provider needs', () {
      expect(
        [
          for (final step in [
            AdsRole.storeDeclarationsStep,
            AdsRole.appAdsTxtStep,
          ])
            (step.id.wire, step.title),
        ],
        [
          (
            'ads.store_declarations',
            'Declare the ads of the app in Play Console and App Store Connect',
          ),
          (
            'ads.app_ads_txt',
            'Publish app-ads.txt on the website of the app',
          ),
        ],
      );
      for (final step in [
        AdsRole.storeDeclarationsStep,
        AdsRole.appAdsTxtStep,
      ]) {
        expect(step.id.role, same(adsRole));
        expect(step.id.module, isNull);
        expect(
          step.title.length,
          lessThanOrEqualTo(ManualStep.maxTitleLength),
        );
        expect(step.title, matches(RegExp(r'^[A-Z][^\n\\]*[^.\s]$')));
        expect(step.when, isEmpty);
      }
    });

    test('has the texts of the entry in English and in Ukrainian', () {
      const texts = [
        AdsRole.privacySettingTitle,
        AdsRole.privacySettingFailed,
      ];
      for (final text in texts) {
        expect(text.problems(), isEmpty, reason: text.name);
        expect(text.languages, ['en', 'uk'], reason: text.name);
      }
      expect(
        [for (final text in texts) (text.en, text.textIn('uk'))],
        [
          ('Privacy', 'Конфіденційність'),
          (
            "Couldn't open the privacy choices.",
            'Не вдалося відкрити налаштування конфіденційності.',
          ),
        ],
      );
    });

    test(
        'takes a source of ad-free with a function of a file of the app and '
        'a reason of one line', () {
      expect(_paid.problems(), isEmpty);
      expect('$_paid', 'source of ad-free paidListenable');
      expect('$_implementation', 'implementation FakeAds');
      expect(
        _implementation.implementation.factory,
        _implementation.create,
      );
      expect(_implementation.implementation.isAsync, isFalse);
      List<String> problemsOf(AdFree source) => source.problems();

      expect(
        problemsOf(
          const AdFree(
            listenable: FunctionRef(
              'paid',
              import: ImportRef('package:shop/shop.dart'),
            ),
            reason: 'the user paid',
          ),
        ),
        [
          _outsideTheApp,
        ],
      );
      expect(
        problemsOf(
          const AdFree(
            listenable: FunctionRef('paid', import: _shopFile),
            reason: ' ',
          ),
        ),
        ['The source of ad-free paid has no reason.'],
      );
      expect(
        const AdFree(
          listenable: FunctionRef('paid', import: _shopFile),
          reason: 'the user paid.',
        ).problems().single,
        'The source of ad-free paid has a reason that ends with a period, '
        'though the README of the app puts it inside a sentence.',
      );
      for (final reason in [' the user paid', 'the user\npaid']) {
        expect(
          problemsOf(
            AdFree(
              listenable: const FunctionRef('paid', import: _shopFile),
              reason: reason,
            ),
          ),
          [
            _notOneLine,
          ],
        );
      }
      expect(
        problemsOf(
          AdFree(
            listenable: const FunctionRef('paid', import: _shopFile),
            reason: 'a' * 101,
          ),
        ),
        [
          _longReason,
        ],
      );
      expect(
        problemsOf(
          const AdFree(
            listenable: FunctionRef('not a name', import: _shopFile),
            reason: 'the user paid',
          ),
        ),
        isNotEmpty,
      );
    });
  });

  group('the ads template', () {
    test(
        'generates the files of the role in every app, and the entry only in '
        'an app with a settings screen', () async {
      final bricks = _contributions().whereType<BrickContribution>().toList();
      expect(
        [for (final brick in bricks) brick.bundle.name],
        [adsRoleBundle.name, adsRoleSettingBundle.name],
      );
      expect(
        [for (final brick in bricks) brick.when],
        [
          isEmpty,
          {settingsScreenRole},
        ],
      );
      expect(
        templatesOf(adsRoleSettingBundle).keys,
        [AdsRole.privacySettingFile],
      );

      for (final settings in [false, true]) {
        final rendered = await _rendered(
          present: {if (settings) settingsScreenRole},
        );
        expect(
          rendered.files.keys.toSet(),
          {
            ...adsRole.interface.files,
            if (settings) AdsRole.privacySettingFile,
          },
          reason: 'settings: $settings',
        );
        for (final MapEntry(key: path, value: text) in rendered.files.entries) {
          expectParses(text, reason: path);
        }
      }
    });

    test(
        'registers nothing in a DI container, gives the layout the banner as '
        'a strip of the main navigation, tells appAds of the first frame '
        'around the content of the app, and lists its steps by hand', () {
      final contributions = _contributions();

      expect(_dataFor(diRole), isEmpty);
      final strip = _dataFor(layoutRole).single;
      expect(strip.value, AdsRole.bannerStrip);
      expect(strip.when, isEmpty, reason: 'It applies only with a layout.');
      expect(AdsRole.bannerStrip.widget.name, 'AppBannerAd');
      expect(AdsRole.bannerStrip.file, AdsRole.bannerFile);
      final input = inputOf(
        layoutRole,
        data: _dataFor(layoutRole),
        present: {routerRole},
      );
      expect(layoutRole.template.validate(input), isEmpty);
      expect(layoutRole.stripsIn(input), [AdsRole.bannerStrip]);
      expect(adsRole.feeds, contains(layoutRole));

      final start = contributions
          .whereType<SocketContribution>()
          .singleWhere((item) => item.socket == AppEntryRole.appBuilder);
      expect(start.fragment!.code, 'AdsStart(child: ');
      expect(start.fragment!.closing, ')');
      expect(
        start.fragment!.imports,
        [const ImportRef.app('core/ads/ads_start.dart')],
      );
      expect(start.when, isEmpty);
      expect(
        contributions.whereType<ManualStep>(),
        [AdsRole.storeDeclarationsStep, AdsRole.appAdsTxtStep],
      );
    });

    test(
        'generates the interface that a provider implements, with the types '
        'of its answers', () async {
      final rendered = await _rendered();
      final unit = parseString(
        content: rendered.files[AdsRole.serviceFile]!,
      ).unit;

      expect(_methodsOf(unit, 'AdsService'), [
        'Future<AdsConsent> consent()',
        'Future<AdsConsent> updateConsent()',
        'Future<AdsConsent> showConsentFormIfRequired()',
        'Future<AdsConsent> showPrivacyOptions()',
        'Future<void> start()',
        'Future<double?> bannerHeight(int width)',
        'Future<AdsBanner?> loadBanner(int width)',
        'Future<AdsInterstitial?> loadInterstitial()',
      ]);
      expect(_methodsOf(unit, 'AdsBanner'), [
        'Size get size',
        'Widget build(BuildContext context)',
        'void dispose()',
      ]);
      expect(_methodsOf(unit, 'AdsInterstitial'), [
        'Future<bool> show()',
        'void dispose()',
      ]);
      expect(
        [
          for (final directive in unit.directives.whereType<ImportDirective>())
            directive.uri.stringValue,
        ],
        ['package:flutter/widgets.dart'],
      );
      // The files of the role name no provider and no tool of one.
      for (final MapEntry(key: path, value: text)
          in (await _rendered(present: {settingsScreenRole})).files.entries) {
        for (final name in ['Google', 'UMP', 'AdMob', 'google_mobile_ads']) {
          expect(text, isNot(contains(name)), reason: '$path names $name');
        }
      }
    });

    test('generates the controller with the policy of the interstitial ads',
        () async {
      final rendered = await _rendered();
      final unit = parseString(
        content: rendered.files[AdsRole.controllerFile]!,
      ).unit;

      expect(_methodsOf(unit, 'AppAdsController'), [
        'ValueListenable<bool> get canRequestAds',
        'ValueListenable<bool> get privacyOptionsRequired',
        'ValueListenable<bool> get adFree',
        'ValueListenable<bool> get showsAds',
        'Future<bool> showInterstitialIfDue()',
        'Future<bool> showPrivacyOptions()',
        'Future<double?> bannerHeight(int width)',
        'Future<AdsBanner?> loadBanner(int width)',
        _startSignature,
        'void noteFirstFrame()',
      ]);
      final policy =
          unit.declarations.whereType<ClassDeclaration>().singleWhere(
                (type) => type.namePart.typeName.lexeme == 'AdsPolicy',
              );
      expect(
        [
          for (final member
              in policy.body.members.whereType<FieldDeclaration>())
            '${member.fields}',
        ],
        [
          'const Duration quietAfterStart = Duration(minutes: 1)',
          'const Duration between = Duration(minutes: 3)',
          'const int callsPerInterstitial = 2',
        ],
      );
    });

    test(
        'creates the implementation in initAds(), starts appAds with it and '
        'with the sources of ad-free of the app, each through a prefix of its '
        'file, and awaits that in the last phase of bootstrap()', () async {
      /// The statements of `initAds()`, and the imports of the controller,
      /// with the sources of ad-free in [adFree].
      Future<(List<String>, String)> initWith(
        List<RoleData<Object>> adFree,
      ) async {
        final rendered = await _rendered(adFree: adFree);
        final code = rendered.files[AdsRole.controllerFile]!;
        final init = _functionsOf(parseString(content: code).unit)['initAds']!;
        expect('${init.returnType}', 'Future<void>');
        expect(init.functionExpression.parameters!.parameters, isEmpty);
        return (
          [
            for (final statement
                in (init.functionExpression.body as BlockFunctionBody)
                    .block
                    .statements)
              '$statement',
          ],
          code,
        );
      }

      final (alone, code) = await initWith(const []);
      expect(alone, [
        '_adsService = impl0.createFakeAds();',
        'await appAds.start(_adsService);',
      ]);
      expect(
        code,
        contains("import 'package:my_app/fakes/fake_ads.dart' as impl0;"),
      );
      expect(code, contains('late AdsService _adsService;'));

      // Two sources of one file share its prefix, and the source of another
      // file has one of its own.
      final (withSources, withCode) = await initWith([
        dataOf(adsRole, _paid, module: 'shop'),
        dataOf(
          adsRole,
          const AdFree(
            listenable: FunctionRef('giftListenable', import: _shopFile),
            reason: 'the user has a gift',
          ),
          module: 'shop',
        ),
        const RoleData<AdsData>(adsRole, PurchasesRole.adFree)
            .withOrigin(const RoleTemplateOrigin(purchasesRole)),
      ]);
      expect(withSources, [
        '_adsService = impl0.createFakeAds();',
        _startWithSources,
      ]);
      expect(
        withCode,
        allOf(
          contains(
            "import 'package:my_app/features/shop/shop_plan.dart' as free0;",
          ),
          contains(
            "import 'package:my_app/core/purchases/app_purchases.dart' "
            'as free1;',
          ),
        ),
      );

      final rendered = await _rendered();
      final start = rendered.elsewhere.singleWhere(
        (entry) =>
            entry.socket == AppEntryRole.bootstrapLate ||
            entry.socket == AppEntryRole.bootstrapPlatform,
      );
      expect(start.socket, AppEntryRole.bootstrapLate);
      expect(start.fragment!.code, 'await initAds();');
      expect(start.fragment!.imports, [_controllerImport]);
      expect(start.when, isEmpty);
    });

    test(
        'tells whether the user is in the flow of a guard of the routes only '
        'in an app with guards, where it hears of the screens and has appAds '
        'look at the consent form again after the build', () async {
      /// The code of `_inAGuardFlow` and of the listener of the screen in
      /// the file of the controller, and the listeners of the screen that
      /// the template gives the router.
      Future<(String, String?, List<SocketContribution>)> shapeWith({
        required bool router,
        List<RoleData<Object>> routes = const [],
      }) async {
        final rendered = await _rendered(
          present: {if (router) routerRole},
          routes: routes,
        );
        final code = rendered.files[AdsRole.controllerFile]!;
        final functions = _functionsOf(parseString(content: code).unit);
        return (
          functions['_inAGuardFlow']!.toSource(),
          functions['noteScreenForAds']?.toSource(),
          [
            for (final entry in rendered.elsewhere)
              if (entry.socket == RouterRole.screenListeners) entry,
          ],
        );
      }

      for (final (name, router, routes) in [
        ('without a router', false, const <RoleData<Object>>[]),
        ('with a router and no guards', true, _homeRoutes),
      ]) {
        final (inAFlow, listener, listeners) = await shapeWith(
          router: router,
          routes: routes,
        );
        expect(inAFlow, 'bool _inAGuardFlow() => false;', reason: name);
        expect(listener, isNull, reason: name);
        expect(listeners, isEmpty, reason: name);
      }

      final (inAFlow, listener, listeners) = await shapeWith(
        router: true,
        routes: _guardedRoutes,
      );
      expect(
        inAFlow,
        'bool _inAGuardFlow() => routeGuards.any((guard) => (guard.routes == '
        'null && !guard.allows.value) || guard.flow.contains(_screen));',
      );
      expect(
        listener,
        'void noteScreenForAds(String? route, String location) {_screen = '
        'route; scheduleMicrotask(appAds._checkForm);}',
      );
      expect(listeners.single.fragment!.code, 'noteScreenForAds');
      expect(listeners.single.fragment!.imports, [_controllerImport]);
    });

    test(
        'reports the problems of the implementation and of the sources of '
        'ad-free of the templates of roles, but not of those of modules', () {
      const broken = AdFree(
        listenable: FunctionRef('free', import: _shopFile),
        reason: '',
      );
      final issues = adsRole.template.validate(
        inputOf(
          adsRole,
          data: [
            dataOf(
              adsRole,
              const AdsImplementation(
                type: TypeRef('_Private'),
                create: FactoryRef('create', import: _fakeFile),
              ),
              module: 'fake_ads',
            ),
            const RoleData<AdsData>(adsRole, broken)
                .withOrigin(const RoleTemplateOrigin(purchasesRole)),
            dataOf(adsRole, broken, module: 'shop'),
          ],
        ),
      );
      expect(
        [for (final issue in issues) issue.origin],
        [
          const ModuleOrigin(ModuleId('fake_ads')),
          const RoleTemplateOrigin(purchasesRole),
        ],
      );
      expect(issues.last.message, 'The source of ad-free free has no reason.');
    });
  });

  group('the generated controller', () {
    group('in an app without guards', () {
      late DartFiles app;

      setUpAll(() async => app = await _app());

      tearDownAll(() => app.delete());

      test('is code that type-checks', () async {
        expect(await app.analysisProblems(), isEmpty);
      });

      test(
          'requests no ad and starts no SDK before the consent framework '
          'allows ads, shows the consent form once after the first frame and '
          'the answer of the framework, and starts the SDK once', () async {
        const noAds = {
          'can request ads': false,
          'privacy options required': false,
          'ad-free': false,
          'shows ads': false,
        };
        expect(await app.run('$_notes$_firstLaunch'), {
          'the start': {
            'calls': ['consent', 'updateConsent'],
            ...noAds,
          },
          'the answer of the framework, before the first frame': {
            'calls': <Object?>[],
            ...noAds,
            'privacy options required': true,
          },
          'a banner before the consent': true,
          'the height of a banner before the consent': null,
          'an interstitial ad before the consent': false,
          'the calls before the consent': <Object?>[],
          'the first frame': {
            'calls': ['showConsentFormIfRequired', 'start'],
            'can request ads': true,
            'privacy options required': true,
            'ad-free': false,
            'shows ads': true,
          },
          'the first frame again': <Object?>[],
          'the height of a banner': 50.0,
          'a banner': '320.0 x 50.0',
          'the calls of the banner': ['bannerHeight 320', 'loadBanner 320'],
        });
      });

      test(
          'shows no ads and no consent form while the app is ad-free, shows '
          'the form once it is no longer, and drops the next interstitial ad '
          'when it is again', () async {
        const adFree = {
          'can request ads': false,
          'privacy options required': true,
          'ad-free': true,
          'shows ads': false,
        };
        expect(await app.run('$_notes$_adFree'), {
          'ad-free at the start': {
            'calls': ['consent', 'updateConsent'],
            ...adFree,
          },
          'a banner while ad-free': true,
          'interstitial ads while ad-free': [false, false],
          'the calls while ad-free': <Object?>[],
          'no longer ad-free': {
            'calls': ['showConsentFormIfRequired', 'start'],
            'can request ads': true,
            'privacy options required': true,
            'ad-free': false,
            'shows ads': true,
          },
          'the first call loads an interstitial ad': ['loadInterstitial'],
          'ad-free again': {
            'calls': ['dispose interstitial'],
            'can request ads': true,
            'privacy options required': true,
            'ad-free': true,
            'shows ads': false,
          },
          'an interstitial ad when ad-free again': [false, false],
          'the calls when ad-free again': <Object?>[],
        });
      });

      test(
          'shows an interstitial ad as the policy says: the first call loads '
          'one, none in the first minute, at most at one call of two, none '
          'within three minutes of the last, and a time to come is recent',
          () async {
        expect(await app.run('$_notes$_interstitials'), {
          'the first call': {
            'shown': false,
            'calls': ['loadInterstitial'],
          },
          'a call within the first minute': {
            'shown': false,
            'calls': <Object?>[],
          },
          'a call a minute after the first frame': {
            'shown': true,
            'calls': ['show', 'dispose interstitial', 'loadInterstitial'],
          },
          'the next call': {'shown': false, 'calls': <Object?>[]},
          'a call within three minutes of the last ad': {
            'shown': false,
            'calls': <Object?>[],
          },
          'a call three minutes after the last ad': {
            'shown': true,
            'calls': ['show', 'dispose interstitial', 'loadInterstitial'],
          },
          'the call after it': {'shown': false, 'calls': <Object?>[]},
          'a call after the clock went back a day': {
            'shown': false,
            'calls': <Object?>[],
          },
        });
      });

      test(
          'shows no interstitial ad for a call while another is on its way, '
          'while the consent form shows, without fill, or when the ad could '
          'not show', () async {
        const shown = ['show', 'dispose interstitial', 'loadInterstitial'];
        expect(await app.run('$_notes$_notShown'), {
          'a call while another is on its way': false,
          'the call on its way': true,
          'the calls of the two': shown,
          // A load without fill shows nothing, and the next call loads
          // again.
          'an ad that does not fill': [false, false],
          'the calls without fill': ['loadInterstitial'],
          'an ad that could not show': false,
          'the calls of the ad that could not show': shown,
          // An ad that did not show is no ad shown, so the next ad is due.
          'the next call after it': true,
          'while the consent form shows': [false, false, false],
          'the calls while the consent form shows': ['loadInterstitial'],
          'once the user closed the form': true,
        });
      });

      test(
          'counts each failure of the service as no ads, or as false, and '
          'prints it in debug mode', () async {
        expect(await app.run('$_notes$_failures'), {
          // The form shows once the framework answered, though it failed,
          // and the user consented there.
          'a consent framework that fails': {
            'calls': [
              'consent',
              'updateConsent',
              'showConsentFormIfRequired',
              'start',
            ],
            'can request ads': true,
            'privacy options required': true,
            'ad-free': false,
            'shows ads': true,
          },
          'an SDK that does not start': {
            'calls': ['consent', 'start', 'updateConsent'],
            'can request ads': true,
            'privacy options required': true,
            'ad-free': false,
            'shows ads': false,
          },
          'privacy options that do not open': false,
          'a banner that fails': true,
          'a height that fails': null,
          'an interstitial ad that fails to show': false,
          'an interstitial ad that fails to load': false,
          'the calls': [
            'showPrivacyOptions',
            'loadBanner 320',
            'bannerHeight 320',
            'show',
            'dispose interstitial',
            'loadInterstitial',
          ],
          'printed': [
            _keptFailed,
            _askFailed,
            _sdkFailed,
            _privacyFailed,
            'The ads could not load a banner: Bad state: No banner.',
            _heightFailed,
            'The interstitial ad did not show: Bad state: The ad broke.',
            'The ads could not load an interstitial ad: Bad state: No ad.',
          ],
        });
      });

      test(
          'opens the privacy options once it started, and takes what the '
          'consent framework answers then', () async {
        expect(await app.run('$_notes$_privacy'), {
          'before the start': false,
          'opened': true,
          'the calls': ['showPrivacyOptions'],
          'the state': {
            'can request ads': true,
            'privacy options required': true,
            'ad-free': false,
            'shows ads': true,
          },
        });
      });
    });

    group('in an app with guards of the routes', () {
      late DartFiles app;

      setUpAll(() async => app = await _app(routes: _guardedRoutes));

      tearDownAll(() => app.delete());

      test('is code that type-checks with the files of the router role',
          () async {
        expect(await app.analysisProblems(), isEmpty);
      });

      test(
          'starts appAds in initAds(), and the next start allows ads at once '
          'from what the consent framework kept', () async {
        expect(await app.run('$_notes$_nextStart'), {
          'the first start': {
            'the service': true,
            'can request ads': true,
            'privacy options required': true,
            'ad-free': false,
            'shows ads': true,
          },
          'right after the next start': {
            'can request ads': true,
            'privacy options required': true,
            'ad-free': false,
            'shows ads': false,
          },
          'the calls of the next start': ['consent', 'start', 'updateConsent'],
        });
      });

      test(
          'shows no consent form and no interstitial ad while the user is in '
          'the flow of a guard, also one that the user comes into while the '
          'ad loads, and shows the form once the router tells of a screen '
          'out of every flow, after the build', () async {
        expect(await app.run('$_flowsImports$_notes$_flows'), {
          'the form in the flow of a gate': ['consent', 'updateConsent'],
          'while the router tells of the screen': <Object?>[],
          'the form once out of the flow': [
            'showConsentFormIfRequired',
            'start',
          ],
          'an interstitial ad in the flow of a gate': false,
          'an interstitial ad on a screen of the flow of a gate': false,
          'the calls in the flows': <Object?>[],
          'the user comes into a flow while the ad loads': false,
          'out of every flow': true,
          'the calls': [
            'loadInterstitial',
            'show',
            'dispose interstitial',
            'loadInterstitial',
          ],
        });
      });
    });
  });

  group('the entry of the settings screen', () {
    late String code;

    setUpAll(() async {
      final rendered = await renderTemplate(
        adsRole,
        data: [
          dataOf(adsRole, _implementation, module: 'fake_ads'),
          ..._dataFor(localizationRole),
        ],
        present: {settingsScreenRole, localizationRole},
      );
      code = rendered.files[AdsRole.privacySettingFile]!;
    });

    test(
        'is given to the settings screen role, which shows it while the '
        'privacy options are required, and has a constant constructor that '
        'requires no arguments', () {
      final data = _dataFor(settingsScreenRole);
      final input = inputOf(
        settingsScreenRole,
        data: data,
        present: {routerRole},
      );

      expect(settingsScreenRole.template.validate(input), isEmpty);
      final entry = settingsScreenRole.entriesIn(input).single;
      expect(entry.widget.name, 'PrivacySetting');
      expect(entry.file, AdsRole.privacySettingFile);
      expect(entry.showIf!.name, 'adsPrivacySettingShows');
      expect('lib/${entry.showIf!.import.uri}', AdsRole.privacySettingFile);
      expect(data.single.when, isEmpty);
      final unit = parseString(content: code).unit;
      final shows = _functionsOf(unit)['adsPrivacySettingShows']!;
      expect(
        '${shows.returnType} ${shows.functionExpression.parameters}',
        'bool ()',
      );
      expect(
        '${shows.functionExpression.body}',
        '=> appAds.privacyOptionsRequired.value;',
      );
      final constructor = unit.declarations
          .whereType<ClassDeclaration>()
          .singleWhere(
            (type) => type.namePart.typeName.lexeme == 'PrivacySetting',
          )
          .body
          .members
          .whereType<ConstructorDeclaration>()
          .single;
      expect(constructor.constKeyword, isNotNull);
      expect('${constructor.parameters}', '({super.key})');
    });

    test(
        'gives the localization role its texts only in an app with a '
        'settings screen, and reads them from the texts of the app', () {
      final texts = _dataFor(localizationRole);
      expect(texts.single.when, {settingsScreenRole});
      final input = inputOf(
        localizationRole,
        data: texts,
        present: {settingsScreenRole},
      );
      expect(localizationRole.template.validate(input), isEmpty);
      expect(
        [for (final text in localizationRole.textsIn(input)) text.getter],
        ['adsPrivacySettingTitle', 'adsPrivacySettingFailed'],
      );
      expect(
        code,
        allOf(
          contains('title: _WholeWords(context.l10n.adsPrivacySettingTitle),'),
          contains('final failed = context.l10n.adsPrivacySettingFailed;'),
          contains('if (await appAds.showPrivacyOptions()) return;'),
          contains('SnackBar(content: Text(failed))'),
          contains('const Icon(Icons.privacy_tip_outlined)'),
        ),
      );
    });

    test('writes its texts in English in an app without the localization role',
        () async {
      final rendered = await _rendered(present: {settingsScreenRole});
      final english = rendered.files[AdsRole.privacySettingFile]!;

      expect(english, contains("title: _WholeWords('Privacy'),"));
      expect(
        english,
        contains(r"final failed = 'Couldn\'t open the privacy choices.';"),
      );
      expectParses(english);
    });

    test(
        'keeps the words of its title whole, with a copy of WholeWords of its '
        'own, the same as the copies of the other entries of the templates '
        'of roles', () {
      expectWholeWordsCopy(code);
    });
  });

  group('the notes of the ads role for coding agents', () {
    test(
        'name what the files of the role declare, in every app and in the '
        'apps with a settings screen', () async {
      final rendered = await _rendered(present: {settingsScreenRole});

      expectNamesOfCode(
        agentNoteOf(adsRole),
        {
          AdsRole.controllerFile: [
            'appAds',
            'AppAdsController.canRequestAds',
            'AppAdsController.adFree',
            'AppAdsController.showsAds',
            'AppAdsController.showInterstitialIfDue',
            'AppAdsController.privacyOptionsRequired',
            'AppAdsController.showPrivacyOptions',
            'AppAdsController.start',
            'AdsPolicy',
            'initAds',
            'createAdsService',
          ],
          AdsRole.serviceFile: ['AdsService'],
          AdsRole.bannerFile: ['AppBannerAd'],
        },
        files: rendered.files,
      );
      expectNamesOfCode(
        agentNoteOf(adsRole, when: {settingsScreenRole}),
        {
          AdsRole.privacySettingFile: ['PrivacySetting'],
        },
        files: rendered.files,
      );
      final note = agentNoteOf(adsRole).text;
      expect(note, contains('`${LayoutRole.appShellStrip.name}`'));
      // An app without a layout has no file of the strip, so the note names
      // the class and not its path.
      expect(note, isNot(contains(LayoutRole.stripFile)));
      expect(
        agentNoteOf(adsRole, when: {settingsScreenRole}).text,
        contains('`${AdsRole.privacySettingFile}`'),
      );
    });
  });

  group('the section of the ads role in the README of the app', () {
    /// The section in an app with the roles in [present], the [routes] of
    /// the router role and the sources of ad-free in [adFree].
    Future<String> sectionWith(
      Set<Role> present, {
      List<RoleData<Object>> routes = const [],
      List<RoleData<Object>> adFree = const [],
    }) async {
      final rendered = await _rendered(
        present: present,
        routes: routes,
        adFree: adFree,
      );
      final section = rendered.elsewhere.singleWhere(
        (entry) => entry.socket == AppEntryRole.readmeSections,
      );
      expect(section.entryKey, AdsRole.readmeHeading);
      return section.entryValue! as String;
    }

    test(
        'tells of the consent, the banner, the interstitial ads with an '
        'example, and the privacy options, with the names of the code',
        () async {
      final rendered = await _rendered(present: {settingsScreenRole});
      final section = await sectionWith({settingsScreenRole});

      expectNamesOfCodeIn(
        section,
        {
          AdsRole.controllerFile: [
            'appAds',
            'AppAdsController.canRequestAds',
            'AppAdsController.showsAds',
            'AppAdsController.showInterstitialIfDue',
            'AppAdsController.privacyOptionsRequired',
            'AppAdsController.showPrivacyOptions',
            'AdsPolicy',
            'AdsPolicy.quietAfterStart',
            'AdsPolicy.between',
            'AdsPolicy.callsPerInterstitial',
          ],
          AdsRole.bannerFile: ['AppBannerAd'],
          AdsRole.privacySettingFile: ['PrivacySetting'],
        },
        files: rendered.files,
      );
      expect(
        section,
        contains(
          '```dart\n'
          'await saveLevel(level);\n'
          'await appAds.showInterstitialIfDue();\n'
          '```',
        ),
      );
      expect(
        section,
        contains(
          'before it does, the app requests no ad and does not initialize '
          'the SDK of the provider',
        ),
      );
      for (final name in ['Google', 'UMP', 'AdMob']) {
        expect(section, isNot(contains(name)));
      }
    });

    test(
        'tells of the guards of the routes only in an app with guards, of the '
        'entry only in an app with a settings screen, and of a control of '
        'the app in one without', () async {
      const flows = 'outside the flows of the guards of the routes';
      const entry = 'the entry `PrivacySetting` of the settings screen';
      const control = 'this app has no settings screen, so show a control of '
          'your own';

      expect(await sectionWith(const {}), isNot(contains(flows)));
      expect(
        await sectionWith({routerRole}, routes: _homeRoutes),
        isNot(contains(flows)),
      );
      expect(
        await sectionWith({routerRole}, routes: _guardedRoutes),
        contains(flows),
      );
      expect(
        await sectionWith(const {}),
        allOf(isNot(contains(entry)), contains(control)),
      );
      expect(
        await sectionWith({settingsScreenRole}),
        allOf(contains(entry), isNot(contains(control))),
      );
    });

    test('lists what makes the app ad-free, with the reason of each source',
        () async {
      expect(
        await sectionWith(const {}),
        contains(
          'Nothing in this app makes a user ad-free, so every user sees ads.',
        ),
      );
      expect(
        await sectionWith(
          const {},
          adFree: [
            dataOf(adsRole, _paid, module: 'shop'),
            const RoleData<AdsData>(adsRole, PurchasesRole.adFree)
                .withOrigin(const RoleTemplateOrigin(purchasesRole)),
          ],
        ),
        contains(
          'No banner, no interstitial ad and no consent form show while the '
          'user paid for the app, or while the user has premium access: '
          '`appAds.adFree` holds then.',
        ),
      );
    });
  });

  group('the rules of the ads role', () {
    const service = 'package:my_app/core/ads/ads_service.dart';
    const providerFile = 'lib/core/ads/fake_ads_service.dart';
    const screen = 'lib/features/notes/notes_screen.dart';
    const ofProvider = ModuleOrigin(ModuleId('fake_ads'));
    const ofFeature = ModuleOrigin(ModuleId('notes'));
    const placementHint = 'The code of the app decides where ads show; the '
        'main navigation shows the banner of its strip.';

    test(
        'let each provider contribute one implementation, and no module put '
        'code into the socket of the implementation', () {
      List<SmfIssue> issuesOf(
        ModuleDescriptor module, {
        List<AdsImplementation> implementations = const [],
        List<Contribution> contributions = const [],
      }) =>
          adsRole.checkModule(
            ModuleRuleRequest(
              hook: RoleHookRequest(
                data: [
                  for (final implementation in implementations)
                    adsRole
                        .data(implementation)
                        .withOrigin(ModuleOrigin(module.id)),
                ],
                presentRoles: {adsRole},
                context: testContext,
              ),
              module: module,
              contributions: contributions,
            ),
          );

      expect(issuesOf(_provider, implementations: [_implementation]), isEmpty);
      expect(issuesOf(_feature), isEmpty);
      final issue = issuesOf(
        _provider,
        implementations: [_implementation],
        contributions: const [
          SocketContribution.code(
            AdsRole.implementations,
            Fragment('late AdsService _adsService;'),
          ),
        ],
      ).single;
      expect(issue.message, contains('socket ads.implementations'));
      expect(
        issue.hint,
        'Contribute the implementation as data of the role, '
        'AdsImplementation, instead.',
      );
    });

    test(
        'ads.ad_free: a source of a module whose function the bricks of the '
        'module generate passes, and one with problems or in another file is '
        'reported', () {
      List<SmfIssue> issuesOf(
        List<AdFree> sources, {
        List<Contribution> contributions = const [],
      }) =>
          adsRole.checkModule(
            ModuleRuleRequest(
              hook: RoleHookRequest(
                data: [
                  for (final source in sources)
                    adsRole
                        .data(source)
                        .withOrigin(const ModuleOrigin(ModuleId('shop'))),
                ],
                presentRoles: {adsRole},
                context: testContext,
              ),
              module: const ModuleDescriptor(
                id: ModuleId('shop'),
                description: 'Shop',
                kind: ModuleKinds.feature,
                feeds: {adsRole},
              ),
              contributions: contributions,
            ),
          );

      // A brick of the module with the file of the function.
      final brick = BrickContribution(adsRoleSettingBundle);
      const inBrick = AdFree(
        listenable: FunctionRef(
          'free',
          import: ImportRef.app('core/ads/privacy_setting.dart'),
        ),
        reason: 'the user paid',
      );
      expect(issuesOf([inBrick], contributions: [brick]), isEmpty);
      final outside = issuesOf([_paid]);
      expect([for (final issue in outside) issue.message], [_notInBricks]);
      expect(
        issuesOf([
          const AdFree(
            listenable: FunctionRef('paid', import: _shopFile),
            reason: '',
          ),
        ]).single.message,
        'The source of ad-free paid has no reason.',
      );
    });

    test(
        'ads.factory_calls: a file of a module, or of the template of another '
        'role, that calls createAdsService() or imports the file of '
        'AdsService is reported, but for the files of the implementation', () {
      const hint = 'Show ads through appAds of lib/core/ads/app_ads.dart and '
          'AppBannerAd of lib/core/ads/app_banner_ad.dart.';
      const ofClass = DartFileIndex(
        path: providerFile,
        imports: [IndexedImport('ads_service.dart')],
      );
      const prefixed = DartFileIndex(
        path: screen,
        imports: [IndexedImport(service, prefix: 'ads')],
      );

      final issues = _structureIssues({
        _calling('lib/features/notes/notes.dart', 'createAdsService'):
            ofFeature,
        _calling('lib/core/games/games.dart', 'createAdsService'):
            RoleTemplateOrigin(_otherRole),
        _calling('lib/core/ads/more.dart', 'createAdsService'): _template,
        prefixed: ofFeature,
        ofClass: ofProvider,
      });

      expect(
        [for (final issue in issues) (issue.path, issue.origin, issue.hint)],
        [
          ('lib/features/notes/notes.dart', ofFeature, hint),
          (
            'lib/core/games/games.dart',
            RoleTemplateOrigin(_otherRole),
            hint,
          ),
          (screen, ofFeature, hint),
        ],
      );
    });

    test(
        'ads.start_calls: only bootstrap() calls initAds(), and no module '
        'calls appAds.start()', () {
      const startHint = 'The role starts the ads in bootstrap(), which reads '
          'the consent that the consent framework kept.';
      final issues = _structureIssues({
        _calling(AppEntryRole.bootstrapFile, 'initAds'): null,
        _calling(providerFile, 'initAds'): ofProvider,
        _invoking(screen, 'start'): ofFeature,
      });

      expect(
        [for (final issue in issues) (issue.message, issue.hint)],
        [
          (
            '$providerFile calls initAds(), which only bootstrap() calls.',
            startHint
          ),
          (
            '$screen calls appAds.start(), which only initAds() calls.',
            startHint
          ),
        ],
      );
    });

    test(
        'ads.placements: a file of a module, its provider too, or of the '
        'template of another role, that calls or tears off '
        'appAds.showInterstitialIfDue() or creates AppBannerAd is reported, '
        'and the strip of the main navigation and the code of the app are '
        'not', () {
      DartFileIndex creatingBanner(String path, {String? prefix}) =>
          DartFileIndex(
            path: path,
            imports: [
              IndexedImport(
                'package:my_app/core/ads/app_banner_ad.dart',
                prefix: prefix,
              ),
            ],
            invocations: [
              IndexedInvocation('AppBannerAd', target: prefix),
            ],
          );
      final issues = _structureIssues({
        _invoking(screen, 'showInterstitialIfDue'): ofFeature,
        _invoking(providerFile, 'showInterstitialIfDue'): ofProvider,
        const DartFileIndex(
          path: 'lib/features/notes/notes_done.dart',
          imports: [IndexedImport('package:my_app/core/ads/app_ads.dart')],
          memberAccesses: [
            IndexedMemberAccess('appAds', 'showInterstitialIfDue'),
          ],
        ): ofFeature,
        creatingBanner('lib/features/notes/notes_list.dart'): ofFeature,
        creatingBanner('lib/core/games/games.dart', prefix: 'ads'):
            RoleTemplateOrigin(_otherRole),
        // The strip of the main navigation, which the template of the
        // layout role renders from the data of that role, the template of
        // the role itself, and the code of the app.
        creatingBanner(LayoutRole.stripFile, prefix: 'strip0'):
            const RoleTemplateOrigin(layoutRole),
        _invoking('lib/core/ads/more.dart', 'showInterstitialIfDue'): _template,
        _invoking('lib/mine.dart', 'showInterstitialIfDue'): null,
        creatingBanner('lib/home.dart'): null,
      });

      expect(
        [for (final issue in issues) (issue.message, issue.origin)],
        [
          (
            '$screen calls appAds.showInterstitialIfDue(), which no module '
                'does.',
            ofFeature,
          ),
          (
            '$providerFile calls appAds.showInterstitialIfDue(), which no '
                'module does.',
            ofProvider,
          ),
          (
            'lib/features/notes/notes_done.dart tears off '
                'appAds.showInterstitialIfDue, which no module does.',
            ofFeature,
          ),
          (
            'lib/features/notes/notes_list.dart creates AppBannerAd, which no '
                'module does.',
            ofFeature,
          ),
          (
            'lib/core/games/games.dart creates AppBannerAd, which no module '
                'does.',
            RoleTemplateOrigin(_otherRole),
          ),
        ],
      );
      for (final issue in issues) {
        expect(issue.hint, placementHint);
      }
    });

    test(
        'ads.implementation_factories and ads.ad_free_functions: the '
        'function of the implementation and of each source of ad-free is in '
        'its file, takes no arguments, and a source returns a '
        'ValueListenable<bool>', () {
      final source = dataOf(adsRole, _paid, module: 'shop');
      const outside = AdFree(
        listenable: FunctionRef(
          'paid',
          import: ImportRef('package:shop/shop.dart'),
        ),
        reason: 'the user paid',
      );
      DartFileIndex shopFile(String type, {bool parameter = false}) =>
          DartFileIndex(
            path: 'lib/features/shop/shop_plan.dart',
            declarations: [
              IndexedDeclaration(
                name: 'paidListenable',
                kind: DeclarationKind.function,
                type: type,
                parameters: [
                  if (parameter)
                    const IndexedParameter(
                      'user',
                      kind: ParameterKind.requiredPositional,
                    ),
                ],
              ),
            ],
          );

      expect(
        _structureIssues(
          {
            shopFile('ValueListenable<bool>'):
                const ModuleOrigin(ModuleId('shop')),
          },
          adFree: [source, dataOf(adsRole, outside, module: 'shop')],
        ),
        isEmpty,
      );
      final issues = _structureIssues(
        {
          shopFile('ValueListenable<int>', parameter: true):
              const ModuleOrigin(ModuleId('shop')),
        },
        adFree: [source],
      );
      expect(
        [for (final issue in issues) issue.origin],
        [
          const ModuleOrigin(ModuleId('shop')),
          const ModuleOrigin(ModuleId('shop')),
        ],
      );
      expect(
        issues.first.message,
        startsWith('The function of the source of ad-free paidListenable: '),
      );

      final missing = adsRole.checkStructure(
        StructuralRuleRequest(
          hook: RoleHookRequest(
            data: [dataOf(adsRole, _implementation, module: 'fake_ads')],
            presentRoles: {adsRole},
            context: testContext,
          ),
          files: const {
            'lib/fakes/fake_ads.dart':
                DartFileIndex(path: 'lib/fakes/fake_ads.dart'),
          },
        ),
      );
      expect(
        missing.single.message,
        contains('does not declare function createFakeAds()'),
      );
    });
  });
}
