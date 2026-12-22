// The tests that the matrix of CI adds to the apps of the modules of
// `smf create` (smfAppTests, which tool/matrix.dart runs). CI runs them
// only in its job with Flutter, which checks that they apply to some app
// and that they check the contract of their roles with every provider
// only at its end; these tests check the same without Flutter.
import 'dart:convert';
import 'dart:io';

import 'package:mason/mason.dart';
import 'package:path/path.dart' as p;
import 'package:smf_admob/smf_admob.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_dart_define/smf_dart_define.dart';
import 'package:smf_email_feedback/smf_email_feedback.dart';
import 'package:smf_flutter_cli/matrix.dart';
import 'package:smf_flutter_cli/matrix_app_tests.dart';
import 'package:smf_flutter_cli/matrix_env.dart';
import 'package:smf_flutter_cli/smf_flutter_cli.dart';
import 'package:smf_flutter_core/smf_flutter_core.dart';
import 'package:smf_launcher_icons/smf_launcher_icons.dart';
import 'package:smf_material_theme/smf_material_theme.dart';
import 'package:smf_onboarding/smf_onboarding.dart';
import 'package:smf_paywall/smf_paywall.dart';
import 'package:smf_pipeline/smf_pipeline.dart' show GeneratedApp;
import 'package:smf_pipeline/testing.dart';
import 'package:smf_revenuecat/smf_revenuecat.dart';
import 'package:smf_sign_in/smf_sign_in.dart';
import 'package:test/test.dart';

/// How a widget follows a bridge of a provider of the state management role
/// of the tests, which reads it with a function of its own.
final class _BridgesOfTest extends StateBridges {
  const _BridgesOfTest();

  @override
  Fragment watch(SharedState entry, String child) => Fragment(
        '($child)(bridges.read(bridges.${entry.name}Bridge))',
        imports: const [
          ImportRef.app('core/state/bridges_of_test.dart', prefix: 'bridges'),
          ImportRef('package:flutter/widgets.dart', show: ['Widget']),
        ],
      );
}

/// A provider of the auth role for the test of the app test of the role,
/// which applies to the apps with the role whichever module provides it: a
/// service that has nobody signed in and takes no call.
final class _SignInOfTest extends SmfModule {
  const _SignInOfTest();

  /// The id of the module.
  static const id = ModuleId('sign_in_of_test');

  static const _path = 'core/sign_in_of_test/sign_in_of_test.dart';

  static const _file = ImportRef.app(_path);

  static const _source = '''
import '../auth/auth_service.dart';

AuthService createSignInOfTest() => const SignInOfTest();

final class SignInOfTest implements AuthService {
  const SignInOfTest();

  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> get userChanges => const Stream.empty();

  @override
  Future<String?> userToken({bool forceRefresh = false}) async => null;

  @override
  Future<void> signIn({required String email, required String password}) =>
      _refuse();

  @override
  Future<void> signUp({required String email, required String password}) =>
      _refuse();

  @override
  Future<void> linkPassword({
    required String email,
    required String password,
  }) =>
      _refuse();

  @override
  Future<void> signInWith(SignInCredential credential) => _refuse();

  @override
  Future<void> linkWith(SignInCredential credential) => _refuse();

  @override
  Future<void> signInAnonymously() => _refuse();

  @override
  Future<void> sendPasswordReset(String email) => _refuse();

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount({SignInCredential? fresh}) => _refuse();

  Future<void> _refuse() async =>
      throw const AuthFailure(AuthFailureReason.notConfigured);
}
''';

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Sign-in that takes no call',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(authRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(
          MasonBundle(
            name: id.value,
            description: 'The service of the provider',
            version: '0.1.0',
            files: [
              MasonBundledFile(
                'lib/$_path',
                base64.encode(utf8.encode(_source)),
                'text',
              ),
            ],
          ),
        ),
        authRole.data(
          const AuthImplementation(
            type: TypeRef('SignInOfTest', import: _file),
            create: FactoryRef('createSignInOfTest', import: _file),
          ),
        ),
      ];
}

/// A provider of the REST role for the test of the app tests of the role,
/// which apply to the apps with the role whichever module provides it: a
/// transport that reaches no server.
final class _RestOfTest extends SmfModule {
  const _RestOfTest();

  /// The id of the module.
  static const id = ModuleId('rest_of_test');

  static const _path = 'core/rest_of_test/rest_of_test.dart';

  static const _file = ImportRef.app(_path);

  static const _source = '''
import '../rest/rest_transport.dart';

RestTransport createRestOfTest() => const RestOfTest();

final class RestOfTest implements RestTransport {
  const RestOfTest();

  @override
  Future<RestReply> send(RestExchange exchange) async =>
      throw const RestConnectionFailed('No server of the test.');
}
''';

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'REST that reaches no server',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(restRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(
          MasonBundle(
            name: id.value,
            description: 'The transport of the provider',
            version: '0.1.0',
            files: [
              MasonBundledFile(
                'lib/$_path',
                base64.encode(utf8.encode(_source)),
                'text',
              ),
            ],
          ),
        ),
        restRole.data(
          const RoleImplementation(
            type: TypeRef('RestOfTest', import: _file),
            create: FactoryRef('createRestOfTest', import: _file),
          ),
        ),
      ];
}

/// A module for the test of the app test of the ways to sign in of the auth
/// role, which applies to the apps whose modules give the role one: a way
/// to sign in with an identity provider of the test.
final class _WayOfTest extends SmfModule {
  const _WayOfTest();

  /// The id of the module.
  static const id = ModuleId('way_of_test');

  static const _path = 'core/way_of_test/way_of_test.dart';

  static const _file = ImportRef.app(_path);

  static const _source = '''
import 'package:flutter/widgets.dart';

import '../auth/app_session.dart';

Future<SignInCredential?> wayOfTestCredential() async => null;

class WayOfTestIcon extends StatelessWidget {
  const WayOfTestIcon({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox();
}
''';

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'A way to sign in of the test',
        kind: ModuleKinds.infrastructure,
        requires: {authRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(
          MasonBundle(
            name: id.value,
            description: 'The function and the icon of the way to sign in',
            version: '0.1.0',
            files: [
              MasonBundledFile(
                'lib/$_path',
                base64.encode(utf8.encode(_source)),
                'text',
              ),
            ],
          ),
        ),
        authRole.data(
          const SignInMethod(
            label: LocalizedText('label', en: 'Continue with the test'),
            icon: TypeRef('WayOfTestIcon', import: _file),
            platforms: {AppPlatform.android, AppPlatform.ios},
            credential: FunctionRef('wayOfTestCredential', import: _file),
            issuer: 'https://accounts.example.com',
            appStore: AppStoreLogin.privacyFocused,
          ),
        ),
      ];
}

/// The apps with every module of the matrix of the CLI: one for each state
/// manager, and each once more for each other combination of the mode of
/// the auth role, which Firebase Authentication provides there, and of the
/// collection of the analytics role.
const _everyModule = [
  'every module (bloc)',
  'every module (riverpod)',
  'every module (bloc) --analytics-collection=off',
  'every module (bloc) --auth-mode=guest',
  'every module (bloc) --auth-mode=guest --analytics-collection=off',
  'every module (bloc) --auth-mode=anonymous',
  'every module (bloc) --auth-mode=anonymous --analytics-collection=off',
  'every module (riverpod) --analytics-collection=off',
  'every module (riverpod) --auth-mode=guest',
  'every module (riverpod) --auth-mode=guest --analytics-collection=off',
  'every module (riverpod) --auth-mode=anonymous',
  'every module (riverpod) --auth-mode=anonymous --analytics-collection=off',
];

/// The app of Firebase Analytics that collects nothing before its code
/// chose, the other value of the mode option of the analytics role, with the
/// DI container and the router, since the role uses both.
const _analyticsOff = 'analytics by firebase_analytics with di, router '
    '--analytics-collection=off';

/// The app of PostHog that collects nothing before its code chose, with the
/// DI container and the router, since the role uses both.
const _postHogOff = 'analytics by posthog with di, router '
    '--analytics-collection=off';

/// The apps of Firebase Authentication in the other modes of the auth role,
/// with the router and the localization, since the role uses both.
const _authModes = [
  'auth by firebase_auth with router, localization --auth-mode=guest',
  'auth by firebase_auth with router, localization --auth-mode=anonymous',
];

/// The apps of Google sign-in of the matrix of the CLI, with the
/// localization and without. Each gets Firebase Authentication, the
/// provider of the auth role, which the module requires.
const _googleSignIn = [
  'google_sign_in with localization',
  'google_sign_in',
];

/// The apps of Sign in with Apple of the matrix of the CLI, with the
/// localization and without. Each gets Firebase Authentication, the
/// provider of the auth role, which the module requires.
const _appleSignIn = [
  'apple_sign_in with localization',
  'apple_sign_in',
];

/// The apps of the sign-in of the matrix of the CLI: one for each state
/// manager, with the localization and without. Each has a settings screen,
/// which the module requires for the entry of the account.
const List<String> _signIn = [
  ..._localizedSignIn,
  'sign_in (bloc)',
  'sign_in (riverpod)',
];

/// The apps of local_notifications, with and without each role that the
/// notifications role uses: the settings screen, the onboarding screen and
/// the localization.
const List<String> _localNotifications = [
  _lnAll,
  _lnSettingsOnboarding,
  _lnSettingsL10n,
  _lnOnboardingL10n,
  _lnSettings,
  _lnOnboarding,
  _lnL10n,
  _ln,
];

/// The apps of firebase_messaging, with Firebase Authentication, a provider
/// of the auth role that the push role uses, and without it.
const List<String> _firebaseMessaging = [
  'firebase_messaging with auth',
  'firebase_messaging',
];

/// The app of local_notifications alone, and its apps with the roles that
/// its role uses: the settings screen, the onboarding screen and the
/// localization.
const _ln = 'local_notifications';
const _lnAll = '$_ln with settings_screen, onboarding_screen, localization';
const _lnSettingsOnboarding = '$_ln with settings_screen, onboarding_screen';
const _lnSettingsL10n = '$_ln with settings_screen, localization';
const _lnOnboardingL10n = '$_ln with onboarding_screen, localization';
const _lnSettings = '$_ln with settings_screen';
const _lnOnboarding = '$_ln with onboarding_screen';
const _lnL10n = '$_ln with localization';

/// The app of revenuecat alone, and its apps with the roles that the
/// purchases role uses: the auth, the settings screen and the localization.
const _rc = 'revenuecat';
const _rcAll = '$_rc with auth, settings_screen, localization';
const _rcAuthSettings = '$_rc with auth, settings_screen';
const _rcAuthL10n = '$_rc with auth, localization';
const _rcSettingsL10n = '$_rc with settings_screen, localization';
const _rcAuth = '$_rc with auth';
const _rcSettings = '$_rc with settings_screen';
const _rcL10n = '$_rc with localization';

/// The apps of in_app_review, with and without each role that the review
/// role uses: the router, the settings screen, which requires the router,
/// and the localization. The role requires the preferences and the env role,
/// so each has them.
const List<String> _inAppReview = [
  _iarAll,
  _iarSettings,
  _iarRouterL10n,
  _iarRouter,
  _iarL10n,
  _iar,
];

/// The app of admob alone, and its apps with the roles that the ads role
/// uses: the router, the settings screen, which requires the router, and the
/// localization. The module requires the env role, so each has it.
const _ad = 'admob';
const _adAll = '$_ad with router, settings_screen, localization';
const _adSettings = '$_ad with router, settings_screen';
const _adRouterL10n = '$_ad with router, localization';
const _adRouter = '$_ad with router';
const _adL10n = '$_ad with localization';

/// The apps of admob, in the order of the matrix.
const List<String> _admob = [
  _adAll,
  _adSettings,
  _adRouterL10n,
  _adRouter,
  _adL10n,
  _ad,
];

/// The app of in_app_review alone, and its apps with the roles that its role
/// uses.
const _iar = 'in_app_review';
const _iarAll = '$_iar with router, settings_screen, localization';
const _iarSettings = '$_iar with router, settings_screen';
const _iarRouterL10n = '$_iar with router, localization';
const _iarRouter = '$_iar with router';
const _iarL10n = '$_iar with localization';

/// The apps of the paywall: one for each state manager, with and without
/// each role that the module uses, the localization, the settings screen,
/// the onboarding screen and remote config, in the order of the matrix.
const List<String> _paywall = [
  _paywallBlocAll,
  _paywallRiverpodAll,
  'paywall (bloc) with localization, settings_screen, onboarding_screen',
  'paywall (riverpod) with localization, settings_screen, onboarding_screen',
  'paywall (bloc) with localization, settings_screen, remote_config',
  'paywall (riverpod) with localization, settings_screen, remote_config',
  'paywall (bloc) with localization, onboarding_screen, remote_config',
  'paywall (riverpod) with localization, onboarding_screen, remote_config',
  'paywall (bloc) with settings_screen, onboarding_screen, remote_config',
  'paywall (riverpod) with settings_screen, onboarding_screen, remote_config',
  'paywall (bloc) with localization, settings_screen',
  'paywall (riverpod) with localization, settings_screen',
  'paywall (bloc) with localization, onboarding_screen',
  'paywall (riverpod) with localization, onboarding_screen',
  'paywall (bloc) with settings_screen, onboarding_screen',
  'paywall (riverpod) with settings_screen, onboarding_screen',
  'paywall (bloc) with localization, remote_config',
  'paywall (riverpod) with localization, remote_config',
  'paywall (bloc) with settings_screen, remote_config',
  'paywall (riverpod) with settings_screen, remote_config',
  'paywall (bloc) with onboarding_screen, remote_config',
  'paywall (riverpod) with onboarding_screen, remote_config',
  'paywall (bloc) with localization',
  'paywall (riverpod) with localization',
  'paywall (bloc) with settings_screen',
  'paywall (riverpod) with settings_screen',
  'paywall (bloc) with onboarding_screen',
  'paywall (riverpod) with onboarding_screen',
  'paywall (bloc) with remote_config',
  'paywall (riverpod) with remote_config',
  'paywall (bloc)',
  'paywall (riverpod)',
];

/// The apps of the paywall with every role that the module uses.
const _paywallBlocAll = 'paywall (bloc) with localization, settings_screen, '
    'onboarding_screen, remote_config';
const _paywallRiverpodAll = 'paywall (riverpod) with localization, '
    'settings_screen, onboarding_screen, remote_config';

/// The apps of [_paywall] with each of [roles] and none of [without], each
/// named as the names of the apps name it, such as `localization`, in the
/// order of the matrix.
List<String> _paywallWith(
  Set<String> roles, {
  Set<String> without = const {},
}) =>
    [
      for (final app in _paywall)
        if (roles.every(app.contains) && !without.any(app.contains)) app,
    ];

/// The apps of email_feedback, with and without each role that the feedback
/// role uses: the settings screen, which brings the router that it requires,
/// and the localization. The module requires the env role, so each has it.
const List<String> _emailFeedback = [_efAll, _efSettings, _efL10n, _ef];

/// The apps of update_required, with the localization, which the module
/// uses, and without it. Each has the router, remote config and the reviews,
/// which the module requires, and so the preferences and the values of .env,
/// which the review role requires.
const _urL10n = 'update_required with localization';
const _ur = 'update_required';

/// The app of email_feedback alone, and its apps with the roles that its
/// role uses.
const _ef = 'email_feedback';
const _efAll = '$_ef with settings_screen, localization';
const _efSettings = '$_ef with settings_screen';
const _efL10n = '$_ef with localization';

const _localizedSignIn = [
  'sign_in (bloc) with localization',
  'sign_in (riverpod) with localization',
];

/// The codes of the languages of the file of the texts of a module that
/// the matrix writes for an app, [file], in the order of the file.
List<String> _languagesOf(String file) => [
      for (final language
          in RegExp(r"^  '(\w+)': \{$", multiLine: true).allMatches(file))
        language[1]!,
    ];

/// The matrix of the CLI with the one language that its apps are given,
/// which several tests read: built once, when a test reads it first, since
/// the contract harness renders each of its apps. The tests only read it.
final Future<({List<MatrixApp> apps, List<ContractResult> failed})>
    _englishMatrix = matrixOf(
  smfModules,
  roleOptions: const {'locales': 'en'},
);

/// The full names of the routes of the locations that the walk of the
/// routes goes to, in its order, from the file that the matrix writes for
/// it, [file].
List<String> _walkedRoutesOf(String file) {
  const start = 'const List<WalkedLocation> walkedLocations = [';
  final list = file.substring(file.indexOf(start) + start.length);
  return [
    for (final route in RegExp(r"^    route: '([\w.]+)',$", multiLine: true)
        .allMatches(list.substring(0, list.indexOf('\n];'))))
      route[1]!,
  ];
}

void main() {
  late MatrixAppTests appTests;
  late List<MatrixApp> apps;

  setUpAll(() async {
    appTests = await smfAppTests();
    final (apps: matrix, :failed) = await matrixOf(smfModules);
    expect(failed, isEmpty);
    apps = matrix;
  });

  /// The app test whose files are in the directory [name].
  MatrixAppTest named(String name) =>
      appTests.tests.singleWhere((test) => p.basename(test.directory) == name);

  test('each app test applies to an app of the matrix', () {
    expect(appTests.tests, isNotEmpty);
    for (final test in appTests.tests) {
      expect(apps.where(test.appliesTo), isNotEmpty, reason: test.directory);
    }
  });

  test(
      'the files that the tests generate for the apps of the matrix ignore '
      'what Flutter 3.50 deprecates of its material and cupertino libraries, '
      'as the files of app_tests/ do', () {
    final problems = [
      for (final test in appTests.tests)
        if (test.generatedFiles case final generate?)
          for (final app in apps.where(test.appliesTo))
            for (final problem in flutterDeprecationProblems(
              RenderedApp([
                for (final MapEntry(key: path, value: text)
                    in generate(app, 'my_app').entries)
                  RenderedFile(
                    path: path,
                    bytes: utf8.encode(text),
                    owner: ModuleOrigin(ModuleId(p.basename(test.directory))),
                  ),
              ]),
            ))
              '${app.name}: $problem',
    ];

    expect(
      problems,
      isEmpty,
      reason: 'The matrix analyzes each app with its tests, and fails on any '
          'issue, an info too, as flutter analyze of a user does. Give the '
          'import that a generated file needs of package:flutter/material.dart '
          "or package:flutter/cupertino.dart ignore: ['deprecated_member_use'].",
    );
  });

  test(
      'the apps of the matrices get their values from the file of the env '
      'role, and flutter test gets the tool arguments that the provider of '
      'the role in an app gives the role, none in an app without the role', () {
    MatrixApp app(String name) => apps.singleWhere((app) => app.name == name);

    expect(matrixEnv.file, EnvRole.dotEnvFile);
    expect(matrixEnv.toolArguments(app('dart_define')), [
      '--dart-define-from-file=${EnvRole.dotEnvFile}',
    ]);
    expect(matrixEnv.toolArguments(app('flutter_core')), isEmpty);
    // Every app with the role has the arguments of its provider, and no
    // other app has any.
    for (final app in apps) {
      expect(
        matrixEnv.toolArguments(app),
        app.hook!.presentRoles.contains(envRole)
            ? envRole.toolArgumentsIn(envRole.hookInput(app.hook!))
            : isEmpty,
        reason: app.name,
      );
    }
    // An app that the contract harness did not build has no data of the
    // role.
    expect(
      matrixEnv.toolArguments(const MatrixApp('outside', [])),
      isEmpty,
    );
    expect(matrixEnv.keys(const MatrixApp('outside', [])), isEmpty);
    // The keys of an app are those of the role, each with the module that
    // gives it, such as the keys of revenuecat, or the role whose template
    // gives it.
    const MatrixEnvKeyOwner ofRevenueCat = (
      module: RevenueCatModule.id,
      role: null,
    );
    expect(matrixEnv.keys(app(_rc)), {
      'REVENUECAT_APPLE_KEY': ofRevenueCat,
      'REVENUECAT_GOOGLE_KEY': ofRevenueCat,
      'REVENUECAT_TEST_KEY': ofRevenueCat,
    });
    for (final app in apps) {
      expect(
        matrixEnv.keys(app),
        app.hook!.presentRoles.contains(envRole)
            ? {
                for (final key in envRole.keysIn(envRole.hookInput(app.hook!)))
                  key.name: switch (key.owner) {
                    ModuleOrigin(:final module) => (module: module, role: null),
                    final owner => (
                        module: null,
                        role: (owner as RoleTemplateOrigin).role.id,
                      ),
                  },
              }
            : isEmpty,
        reason: app.name,
      );
    }
  });

  test(
      'the app tests check the contract of the router role, of the DI role, '
      'of the events role, of the preferences role, of the env role, of the '
      'auth role, of the notifications role, of the push role, of the '
      'purchases role, of the review role, of the settings screen role, of '
      'the theme role, of the localization role, of the app entry role and '
      'of the state management role with every provider of each, which they '
      'tell apart by the roles of the app only', () {
    expect(
      appTests.testedRoles,
      containsAll([
        routerRole,
        diRole,
        eventsRole,
        preferencesRole,
        envRole,
        authRole,
        notificationsRole,
        pushRole,
        purchasesRole,
        reviewRole,
        settingsScreenRole,
        themeRole,
        appEntryRole,
        localizationRole,
        splashRole,
        stateManagementRole,
      ]),
    );
    expect(named('screen_views').roles, contains(routerRole));
    expect(named('onboarding').roles, {routerRole});
    // The router shows the screen of update_required and leaves it.
    expect(named('update_required').roles, {routerRole});
    expect(named('sign_in').roles, {routerRole});
    // The onboarding shows the step of the paywall and goes on once the
    // paywall that it shows closes, and the router leaves that paywall over
    // its pages while the guard of premium access notifies.
    expect(named('paywall_step').roles, {routerRole, onboardingScreenRole});
    expect(named('di_role').roles, {diRole});
    expect(named('events_role').roles, {eventsRole});
    expect(named('splash_role').roles, {splashRole});
    expect(named('native_splash').roles, isEmpty);
    expect(named('preferences_role').roles, {preferencesRole});
    expect(named('env_role').roles, {envRole});
    expect(named('auth_role').roles, {authRole});
    // The test of the provider of the role checks what only it does.
    expect(named('firebase_auth').roles, isEmpty);
    expect(named('notifications_role').roles, {notificationsRole});
    // So are the tests of the entry of the settings screen and of the step
    // of the onboarding that the template of the role contributes, the same
    // with every provider.
    expect(named('notifications_setting').roles, {notificationsRole});
    expect(named('notifications_step').roles, {notificationsRole});
    // So does the test of the provider of the notifications role.
    expect(named('local_notifications').roles, isEmpty);
    expect(named('push_role').roles, {pushRole});
    // So is the test of the address that follows the session, which the
    // template of the role makes follow it, the same with every provider.
    expect(named('push_session').roles, {pushRole});
    // And the test of the provider of the push role.
    expect(named('firebase_messaging').roles, isEmpty);
    expect(named('purchases_role').roles, {purchasesRole});
    expect(named('purchases_session').roles, {purchasesRole});
    expect(named('purchases_device').roles, {purchasesRole});
    // So is the test of the entry of the settings screen that the template
    // of the role contributes, the same with every provider.
    expect(named('purchases_setting').roles, {purchasesRole});
    // And the test of the provider of the purchases role.
    expect(named('revenuecat').roles, isEmpty);
    expect(named('remote_config_role').roles, {remoteConfigRole});
    // And the test of the provider of the remote config role.
    expect(named('firebase_remote_config').roles, isEmpty);
    expect(named('router_walk').roles, {routerRole});
    expect(named('settings_screen_role').roles, {settingsScreenRole});
    // The test of the theme role checks that the root of the app, which the
    // provider of the app entry builds, follows the theme mode.
    expect(named('theme_role').roles, {themeRole, appEntryRole});
    expect(named('theme_setting').roles, {themeRole});
    // And the test of the provider of the theme role.
    expect(named('material_theme').roles, isEmpty);
    expect(named('flavors').roles, {appEntryRole});
    expect(named('reduced_motion').roles, {appEntryRole});
    expect(named('localization_role').roles, {localizationRole});
    expect(named('language_setting').roles, {localizationRole});
    expect(named('app_icon_role').roles, {appIconRole});
    // And the test of the provider of the app icon role.
    expect(named('launcher_icons').roles, isEmpty);
    // The test of the bridges changes the values of the entries of the
    // theme role, of the localization role and of the auth role through
    // their controllers.
    expect(
      named('state_management_role').roles,
      {stateManagementRole, themeRole, localizationRole, authRole},
    );

    expect(appTests.roleProblems(smfModules, apps), isEmpty);
  });

  test(
      'no app test reads the name or the options of an app of the matrix: '
      'each takes what a role chose for the app, such as the value of a '
      'mode option, from the roles of the app', () {
    expect(appTests.modeProblems(apps), isEmpty);
  });

  test('the test of material_theme applies to the apps with the module', () {
    final test = named('material_theme');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      allOf(isNotEmpty, [
        for (final app in apps)
          if (app.modules.contains(MaterialThemeModule.id)) app.name,
      ]),
    );
    expect(test.mocks, isNull);
    expect(test.startProbe, isNull);
  });

  test(
      'the walk of the routes applies to the apps with the router role, or '
      'to those of them that it is given, and goes to the locations of the '
      'app that need no values', () async {
    final walk = named('router_walk');

    expect(
      [
        for (final app in apps)
          if (walk.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.hook!.presentRoles.contains(routerRole)) app.name,
      ],
    );
    expect(
      [
        for (final app in apps)
          if (walk.appliesTo(app)) app.name,
      ],
      containsAll(['home', 'every module (bloc)', 'every module (riverpod)']),
    );
    final everyModule = await routerWalkAppTest(
      among: (app) => app.everyModuleWith != null,
    );
    expect(
      [
        for (final app in apps)
          if (everyModule.appliesTo(app)) app.name,
      ],
      _everyModule,
    );

    // The locations of an app with home, whose route starts the app.
    final home = apps.singleWhere((app) => app.name == 'home');
    final files = walk.generatedFiles!(home, 'my_app');
    expect(files.keys, [routerWalkFile]);
    final (:index, :errors) = DartFileIndexer.parse(
      routerWalkFile,
      files[routerWalkFile]!,
    );
    expect(errors, isEmpty);
    expect(
      [for (final import in index.imports) '${import.uri} ${import.prefix}'],
      [
        'package:my_app/core/router/navigation.dart null',
        'package:my_app/features/home/home_screen.dart screen0',
      ],
    );
    expect(
      index.declarations.map((declaration) => declaration.name),
      [
        'WalkedLocation',
        'ShownScreen',
        'walkedLocations',
        'shownFor',
        'closedGuards',
      ],
    );
    expect(
      files[routerWalkFile],
      contains(
        '  (\n'
        "    route: 'home.home',\n"
        '    location: HomeHomeLocation(),\n'
        '    screen: screen0.HomeScreen,\n'
        '  ),\n',
      ),
    );
    // No module of the app has a guard of the routes: the walk expects the
    // page and the screen of each location itself, and the file names
    // nothing of what the role generates for guards, which the app does not
    // have, nor the screen that the app starts on, which only a flow that
    // is over shows in place of a location.
    expect(
      files[routerWalkFile],
      contains(
        'ShownScreen shownFor(WalkedLocation walked) =>\n'
        '    (route: walked.route, screen: walked.screen);\n',
      ),
    );
    expect(
      files[routerWalkFile],
      contains('List<String> closedGuards() => const [];\n'),
    );
    for (final name in [
      RouterRole.redirectOf,
      RouterRole.flowIsOver,
      RouterRole.routeGuards,
      'startOfApp',
    ]) {
      expect(files[routerWalkFile], isNot(contains(name)));
    }
  });

  test(
      'in an app with guards of the routes, the file of the walk has the '
      'target of each guard once, also one beyond the locations that the '
      'walk goes to, the screen that the app starts on, what the router '
      'shows for a location, and the guards that do not allow', () {
    const screens = ImportRef.app('features/gate/gate_screens.dart');
    const status = ImportRef.app('features/gate/gate_status.dart');
    Route route(
      String path,
      String screen, {
      List<Route> children = const [],
    }) =>
        Route(
          path,
          name: path.replaceFirst('/', ''),
          screen: ScreenRef(screen, import: screens),
          children: children,
        );
    RouteGuard guard(
      String name,
      String target, {
      GuardStage stage = GuardStage.welcome,
    }) =>
        RouteGuard(
          name: name,
          allows: FunctionRef(name, import: status),
          redirectTo: target,
          stage: stage,
        );
    // An app that starts on the route at [start], or on the fallback start
    // screen of the app entry if no route starts it.
    String fileOf({String? start}) => named('router_walk').generatedFiles!(
          MatrixApp(
            'gate',
            const [ModuleId('gate')],
            hook: RoleHookRequest(
              data: [
                routerRole
                    .data(
                      RoutesData(
                        [
                          route(
                            '/intro',
                            'IntroScreen',
                            children: [route('terms', 'TermsScreen')],
                          ),
                          // As many routes as fill the walk with the two
                          // above.
                          for (var index = 2; index < routerWalkLimit; index++)
                            route('/r$index', 'Screen$index'),
                          route('/login', 'LoginScreen'),
                        ],
                        // The module declares its guard of the later
                        // stage first: the app asks it last.
                        guards: [
                          guard(
                            'signedIn',
                            'login',
                            stage: GuardStage.identity,
                          ),
                          guard('firstRun', 'intro'),
                          guard('consent', 'intro'),
                        ],
                      ),
                    )
                    .withOrigin(const ModuleOrigin(ModuleId('gate'))),
              ],
              presentRoles: {routerRole},
              context: ContractHarness.defaultContext,
              choices: {routerRole: RouterChoice(startPath: start)},
            ),
          ),
          'my_app',
        )[routerWalkFile]!;

    final text = fileOf(start: '/gate/r2');

    final (:index, :errors) = DartFileIndexer.parse(routerWalkFile, text);
    expect(errors, isEmpty);
    // The file of the role with the guards, next to its navigation.
    expect(
      [for (final import in index.imports) '${import.uri} ${import.prefix}'],
      [
        'package:my_app/core/router/app_router.dart null',
        'package:my_app/core/router/navigation.dart null',
        'package:my_app/features/gate/gate_screens.dart screen0',
      ],
    );
    expect(
      index.declarations.map((declaration) => declaration.name),
      [
        'WalkedLocation',
        'ShownScreen',
        'walkedLocations',
        'guardTargets',
        'startOfApp',
        'shownFor',
        'closedGuards',
      ],
    );
    List<String?> routesIn(String code) => [
          for (final match in RegExp(r"route: '([\w.]+)'").allMatches(code))
            match[1],
        ];
    final targetsAt = text.indexOf('guardTargets = [');
    final walked = text.substring(0, targetsAt);
    final targets = text.substring(
      targetsAt,
      text.indexOf('const ShownScreen startOfApp'),
    );
    // The walk does not go to the target of the last guard, which is past
    // its limit; the file has it all the same, for the walk to expect it.
    // The targets are in the order the app asks the guards, by their
    // stages, and not as the module declares them.
    expect(routesIn(walked), hasLength(routerWalkLimit));
    expect(routesIn(walked), isNot(contains('gate.login')));
    expect(routesIn(targets), ['gate.intro', 'gate.login']);
    expect(
      targets,
      contains(
        '  (\n'
        "    route: 'gate.login',\n"
        '    location: GateLoginLocation(),\n'
        '    screen: screen0.LoginScreen,\n'
        '  ),\n',
      ),
    );
    // The screen that the app starts on: that of the route that the router
    // role chose, with the name of that route.
    expect(
      text,
      contains(
        'const ShownScreen startOfApp = (\n'
        "  route: 'gate.r2',\n"
        '  screen: screen0.Screen2,\n'
        ');\n',
      ),
    );
    // What the router shows for a location is what the role says of its
    // route: the target of the guard that keeps the user from it, as
    // redirectOf() says, which decides first; else the screen that the app
    // starts on if flowIsOver() says that its flow is over; else the
    // location itself. And the guards that do not allow are those of
    // routeGuards of the role.
    expect(
      [
        for (final call in index.invocations)
          if (call.target == null) call.name,
      ],
      containsAllInOrder([RouterRole.redirectOf, RouterRole.flowIsOver]),
    );
    expect(
      text,
      contains(
        '  final target = redirectOf(walked.route);\n'
        '  if (target != null) {\n'
        '    final shown = guardTargets.firstWhere(\n'
        '      (shown) => shown.route == target.routeName,\n'
        '    );\n'
        '    return (route: shown.route, screen: shown.screen);\n'
        '  }\n'
        '  if (flowIsOver(walked.route)) return startOfApp;\n'
        '  return (route: walked.route, screen: walked.screen);\n',
      ),
    );
    expect(
      text,
      contains(
        '  for (final guard in routeGuards)\n'
        '    if (!guard.allows.value) guard.name,\n',
      ),
    );

    // In an app that no route can start, the screen that it starts on is
    // the fallback start screen of the app entry role, which is no route:
    // the file imports it like the screens of the routes.
    final withoutStart = fileOf();
    final parsed = DartFileIndexer.parse(routerWalkFile, withoutStart);
    expect(parsed.errors, isEmpty);
    expect(
      [
        for (final import in parsed.index.imports)
          '${import.uri} ${import.prefix}',
      ],
      contains('package:my_app/core/app/fallback_start_screen.dart screen1'),
    );
    expect(
      withoutStart,
      contains(
        'const ShownScreen startOfApp = (\n'
        '  route: null,\n'
        '  screen: screen1.FallbackStartScreen,\n'
        ');\n',
      ),
    );
  });

  test(
      'in an app with a guard that stands for a condition, the file of the '
      'walk has the routes that ask for the condition among its locations '
      'like any other, and the targets of the gates before those of such '
      'guards, a target that a gate and such a guard share once', () {
    const screens = ImportRef.app('features/club/club_screens.dart');
    const status = ImportRef.app('features/club/club_status.dart');
    // Conditions of a role of the app, as a role with an account
    // publishes them.
    const member = RouteCondition(preferencesRole, 'member');
    const paid = RouteCondition(preferencesRole, 'paid');
    Route route(
      String path,
      String screen, {
      List<RouteCondition> conditions = const [],
      List<Route> children = const [],
    }) =>
        Route(
          path,
          name: path.replaceFirst('/', ''),
          screen: ScreenRef(screen, import: screens),
          conditions: conditions,
          children: children,
        );
    RouteGuard guard(String name, String target, [RouteCondition? condition]) =>
        RouteGuard(
          name: name,
          allows: FunctionRef(name, import: status),
          redirectTo: target,
          stage: condition == null ? GuardStage.identity : GuardStage.welcome,
          condition: condition,
        );
    final text = named('router_walk').generatedFiles!(
      MatrixApp(
        'club',
        const [ModuleId('club')],
        hook: RoleHookRequest(
          data: [
            routerRole
                .data(
                  RoutesData(
                    [
                      route('/lobby', 'LobbyScreen'),
                      route(
                        '/members',
                        'MembersScreen',
                        conditions: const [member],
                        children: [route('card', 'CardScreen')],
                      ),
                      route(
                        '/lounge',
                        'LoungeScreen',
                        conditions: const [paid],
                      ),
                      route('/plans', 'PlansScreen'),
                      route('/login', 'LoginScreen'),
                    ],
                    // The module declares its guards of conditions first,
                    // with the earlier stage: the app asks them after its
                    // gate all the same. One of them shows the target of
                    // the gate.
                    guards: [
                      guard('hasPaid', 'plans', paid),
                      guard('isMember', 'login', member),
                      guard('signedIn', 'login'),
                    ],
                  ),
                )
                .withOrigin(const ModuleOrigin(ModuleId('club'))),
          ],
          presentRoles: {routerRole, preferencesRole},
          context: ContractHarness.defaultContext,
          choices: const {routerRole: RouterChoice(startPath: '/club/lobby')},
        ),
      ),
      'my_app',
    )[routerWalkFile]!;

    expect(DartFileIndexer.parse(routerWalkFile, text).errors, isEmpty);
    // The walk goes to a route that asks for a condition, and to the route
    // below it, as to any other: what the router shows for it is up to
    // redirectOf() of the app, which knows the routes of each guard.
    expect(_walkedRoutesOf(text), [
      'club.lobby',
      'club.members',
      'club.card',
      'club.lounge',
      'club.plans',
      'club.login',
    ]);
    final targetsAt = text.indexOf('guardTargets = [');
    expect(
      [
        for (final match in RegExp(r"route: '([\w.]+)'").allMatches(
          text.substring(
            targetsAt,
            text.indexOf('const ShownScreen startOfApp'),
          ),
        ))
          match[1],
      ],
      ['club.login', 'club.plans'],
    );
    expect(text, contains('  final target = redirectOf(walked.route);\n'));
    expect(
      text,
      contains(
        '  for (final guard in routeGuards)\n'
        '    if (!guard.allows.value) guard.name,\n',
      ),
    );
  });

  test(
      'the walk of the routes goes to the locations in the flows of the '
      'guards like any other, in the order of the routes of the app, and '
      'leaves out the last ones in an app with more locations than it goes '
      'to', () {
    const gate = ImportRef.app('features/gate/gate_screens.dart');
    const feed = ImportRef.app('features/feed/feed_screens.dart');
    const status = ImportRef.app('features/gate/gate_status.dart');
    Route route(
      String path,
      String screen,
      ImportRef file, {
      List<Route> children = const [],
    }) =>
        Route(
          path,
          name: path.replaceFirst('/', ''),
          screen: ScreenRef(screen, import: file),
          children: children,
        );
    RouteGuard guard(String name, String target) => RouteGuard(
          name: name,
          allows: FunctionRef(name, import: status),
          redirectTo: target,
          stage: GuardStage.welcome,
        );
    // A module with two guards, listed before a module with [routes] routes
    // of its own. The flow of its first guard is the target and the route
    // below it, and its last route is in no flow.
    MatrixApp appWith({required int routes}) => MatrixApp(
          'gate, feed',
          const [ModuleId('gate'), ModuleId('feed')],
          hook: RoleHookRequest(
            data: [
              routerRole
                  .data(
                    RoutesData(
                      [
                        route(
                          '/intro',
                          'IntroScreen',
                          gate,
                          children: [route('terms', 'TermsScreen', gate)],
                        ),
                        route('/login', 'LoginScreen', gate),
                        route('/help', 'HelpScreen', gate),
                      ],
                      guards: [
                        guard('firstRun', 'intro'),
                        guard('signedIn', 'login'),
                      ],
                    ),
                  )
                  .withOrigin(const ModuleOrigin(ModuleId('gate'))),
              routerRole
                  .data(
                    RoutesData([
                      for (var index = 0; index < routes; index++)
                        route('/r$index', 'Screen$index', feed),
                    ]),
                  )
                  .withOrigin(const ModuleOrigin(ModuleId('feed'))),
            ],
            presentRoles: {routerRole},
            context: ContractHarness.defaultContext,
          ),
        );
    String fileOf(MatrixApp app) =>
        named('router_walk').generatedFiles!(app, 'my_app')[routerWalkFile]!;

    // No screen of a flow changes what the walk sees after it: while its
    // guard does not allow, the router shows the target for every location
    // outside the flow anyway, and once the flow is over, its screens are
    // not shown.
    final text = fileOf(appWith(routes: 2));
    expect(DartFileIndexer.parse(routerWalkFile, text).errors, isEmpty);
    expect(_walkedRoutesOf(text), [
      'gate.intro',
      'gate.terms',
      'gate.login',
      'gate.help',
      'feed.r0',
      'feed.r1',
    ]);

    // The locations of the flows count among those that the walk goes to,
    // and are left out no sooner than any other.
    final beyond = fileOf(appWith(routes: routerWalkLimit));
    expect(_walkedRoutesOf(beyond), [
      'gate.intro',
      'gate.terms',
      'gate.login',
      'gate.help',
      for (var index = 0; index < routerWalkLimit - 4; index++) 'feed.r$index',
    ]);
  });

  test(
      'the walk of the routes goes to the first $routerWalkLimit locations '
      'that need no values, children and optional values included, with '
      'the screen of each', () {
    const file = ImportRef.app('features/many/many_screens.dart');
    const other = ImportRef.app('features/many/other_screen.dart');
    Route route(int index, {List<Route> children = const []}) => Route(
          '/r$index',
          name: 'r$index',
          screen: ScreenRef('Screen$index', import: file),
          children: children,
        );
    final app = MatrixApp(
      'many',
      const [ModuleId('many')],
      hook: RoleHookRequest(
        data: [
          routerRole
              .data(
                RoutesData([
                  // A route that needs a value, and one whose value may be
                  // left out, with a child that needs none.
                  const Route(
                    '/item/:id',
                    name: 'item',
                    screen: ScreenRef('ItemScreen', import: other),
                    params: [RouteParam.path('id', type: int)],
                  ),
                  const Route(
                    '/search',
                    name: 'search',
                    screen: ScreenRef('SearchScreen', import: other),
                    params: [
                      RouteParam.query('q', type: String, optional: true),
                    ],
                    children: [
                      Route(
                        'filters',
                        name: 'filters',
                        screen: ScreenRef('FiltersScreen', import: other),
                      ),
                    ],
                  ),
                  for (var index = 0; index < routerWalkLimit; index++)
                    route(index),
                ]),
              )
              .withOrigin(const ModuleOrigin(ModuleId('many'))),
        ],
        presentRoles: {routerRole},
        context: ContractHarness.defaultContext,
      ),
    );

    final text =
        named('router_walk').generatedFiles!(app, 'my_app')[routerWalkFile]!;

    expect(DartFileIndexer.parse(routerWalkFile, text).errors, isEmpty);
    expect(
      [
        for (final match in RegExp(r"route: '([\w.]+)'").allMatches(text))
          match[1],
      ],
      [
        'many.search',
        'many.filters',
        for (var index = 0; index < routerWalkLimit - 2; index++)
          'many.r$index',
      ],
    );
    expect(text, contains('location: ManySearchLocation(),'));
    expect(text, contains('screen: screen0.FiltersScreen,'));
    expect(text, contains('screen: screen1.Screen0,'));
    expect(
      text,
      contains(
        "import 'package:my_app/features/many/other_screen.dart' as "
        'screen0;',
      ),
    );
  });

  test(
      'the test of the splash role applies to the apps with the role, with '
      'the paths of the roles, and the test of the module to those of the '
      'module, with its colours', () async {
    for (final name in const ['splash_role', 'native_splash']) {
      expect(
        [
          for (final app in apps)
            if (named(name).appliesTo(app)) app.name,
        ],
        ['native_splash', ..._everyModule],
        reason: name,
      );
      expect(named(name).devDependencies, ['xml'], reason: name);
    }
    final app = apps.firstWhere(named('splash_role').appliesTo);
    expect(named('splash_role').values!(app), {
      'light_image': SplashRole.lightImageFile,
      'dark_image': SplashRole.darkImageFile,
      'android_manifest': AppEntryRole.androidManifestFile,
      'info_plist': AppEntryRole.infoPlistFile,
    });
    expect(named('native_splash').values!(app), {
      'light_background': '#F1F1E8',
      'dark_background': '#0F3326',
      'info_plist': AppEntryRole.infoPlistFile,
      'android_manifest': AppEntryRole.androidManifestFile,
    });
  });

  test(
      'the test of firebase_analytics applies to the apps with the module, '
      'whatever else they have, reads the native projects with package:xml, '
      'and gets whether the app collects from its first start from the '
      'choice of the analytics role', () {
    final analytics = named('firebase_analytics');

    expect(
      {
        for (final app in apps)
          if (analytics.appliesTo(app)) app.name: analytics.values!(app),
      },
      {
        for (final name in const [
          'firebase_analytics with di, router',
          'firebase_analytics with di',
          'firebase_analytics with router',
          'firebase_analytics',
          _analyticsOff,
          ..._everyModule,
        ])
          name: {
            'collected_from_first_start':
                '${!name.contains('--analytics-collection=off')}',
            'android_manifest': AppEntryRole.androidManifestFile,
            'info_plist': AppEntryRole.infoPlistFile,
          },
      },
    );
    expect(analytics.devDependencies, ['xml']);
    // It reads the choice of the role, not the name or the options of an
    // app.
    expect(MatrixAppTests([analytics]).modeProblems(apps), isEmpty);
  });

  test(
      'the test of the events role applies to the apps with the role, or to '
      'those of them that it is given', () async {
    bool hasEvents(MatrixApp app) =>
        app.hook!.presentRoles.contains(eventsRole);

    expect(
      [
        for (final app in apps)
          if (named('events_role').appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (hasEvents(app)) app.name,
      ],
    );
    expect(
      [
        for (final app in apps)
          if (named('events_role').appliesTo(app)) app.name,
      ],
      [
        'event_bus with di',
        'event_bus',
        ..._everyModule,
      ],
    );

    // As the fixtures take it, only in the apps with every module.
    final everyModule = await eventsRoleAppTest(
      among: (app) => app.everyModuleWith != null,
    );
    expect(
      [
        for (final app in apps)
          if (everyModule.appliesTo(app)) app.name,
      ],
      _everyModule,
    );
  });

  test(
      'the test of the preferences role applies to the apps with the role, '
      'whichever module provides it, or to those of them that it is given',
      () async {
    bool hasPreferences(MatrixApp app) =>
        app.hook!.presentRoles.contains(preferencesRole);

    expect(
      [
        for (final app in apps)
          if (named('preferences_role').appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (hasPreferences(app)) app.name,
      ],
    );
    expect(
      [
        for (final app in apps)
          if (named('preferences_role').appliesTo(app)) app.name,
      ],
      [
        // The localization role and the theme role require the
        // preferences.
        'flutter_core with router, localization',
        'flutter_core with localization',
        'go_router with layout, localization',
        'home with localization',
        'settings with localization',
        // The onboarding requires the preferences.
        'onboarding with localization',
        'onboarding',
        'material_theme with settings_screen, localization',
        'material_theme with settings_screen',
        'material_theme with localization',
        'material_theme',
        // So does the notifications role.
        ..._localNotifications,
        'shared_preferences with di',
        'shared_preferences',
        // And the push role requires them, and the notifications.
        ..._firebaseMessaging,
        // Firebase Authentication with the localization, which requires
        // the preferences, and Google sign-in, Sign in with Apple and the
        // sign-in with it.
        'firebase_auth with localization, router',
        'firebase_auth with localization',
        'google_sign_in with localization',
        'apple_sign_in with localization',
        'sign_in (bloc) with localization',
        'sign_in (riverpod) with localization',
        // The apps of revenuecat with the localization.
        _rcAll,
        _rcAuthL10n,
        _rcSettingsL10n,
        _rcL10n,
        // And the apps of the paywall with it or with the onboarding.
        for (final app in _paywall)
          if (app.contains('localization') || app.contains('onboarding_screen'))
            app,
        // The apps of admob with the localization.
        _adAll,
        _adRouterL10n,
        _adL10n,
        // The review role requires the preferences.
        ..._inAppReview,
        // The apps of email_feedback with the localization.
        _efAll,
        _efL10n,
        // The apps of update_required, whose review role requires the
        // preferences.
        _urL10n,
        _ur,
        ..._authModes,
        ..._everyModule,
      ],
    );

    // As the fixtures take it, only in the apps with every module.
    final everyModule = await preferencesRoleAppTest(
      among: (app) => app.everyModuleWith != null,
    );
    expect(
      [
        for (final app in apps)
          if (everyModule.appliesTo(app)) app.name,
      ],
      _everyModule,
    );
  });

  test(
      'the test of shared_preferences applies to the apps with the module, '
      'whose start-up opens the preferences, and declares the mocks of the '
      'platform side of the package for the tests of every module of those '
      'apps', () {
    final test = named('shared_preferences');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.modules.contains(const ModuleId('shared_preferences')))
            app.name,
      ],
    );
    expect(test.roles, isEmpty);
    expect(test.devDependencies, ['shared_preferences_platform_interface']);
    expect(test.mocks!.path, 'test/shared_preferences_mocks.dart');
    expect(test.mocks!.function, 'mockSharedPreferences');
    final (:index, :errors) = DartFileIndexer.parse(
      test.mocks!.path,
      File(p.joinAll([test.directory, ...test.mocks!.path.split('/')]))
          .readAsStringSync(),
    );
    expect(errors, isEmpty);
    final function = index.declarations
        .singleWhere((declaration) => declaration.name == test.mocks!.function);
    expect(function.kind, DeclarationKind.function);
    expect(function.parameters, isEmpty);
  });

  test(
      'the test of the localization role applies to the apps with the role, '
      'whichever module provides it, or to those of them that it is given, '
      'and has a probe for the start check', () async {
    MatrixApp appWith(Role role, {List<ModuleId>? everyModuleWith}) =>
        MatrixApp(
          'texts',
          const [ModuleId('texts')],
          everyModuleWith: everyModuleWith,
          hook: RoleHookRequest(
            data: const [],
            presentRoles: {role},
            context: ContractHarness.defaultContext,
          ),
        );
    final test = await localizationRoleAppTest();

    expect(p.basename(test.directory), 'localization_role');
    expect(test.roles, {localizationRole});
    expect(test.appliesTo(appWith(localizationRole)), isTrue);
    expect(test.appliesTo(appWith(preferencesRole)), isFalse);
    // The matrix of the CLI runs it in every app with the role: the apps
    // of flutter_core with the localization, with a router and without,
    // those of material_theme with the localization, with a settings
    // screen and without, the app of the onboarding with the role, and the
    // apps with every module.
    final registered = named('localization_role');
    expect(registered.roles, test.roles);
    expect(registered.startProbe!.path, test.startProbe!.path);
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.hook!.presentRoles.contains(localizationRole)) app.name,
      ],
    );
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [
        // The apps of the modules with texts, and of the layout, which
        // shows the labels of the destinations in the language of the app.
        'flutter_core with router, localization',
        'flutter_core with localization',
        'go_router with layout, localization',
        'home with localization',
        'settings with localization',
        'onboarding with localization',
        'material_theme with settings_screen, localization',
        'material_theme with localization',
        // The notifications role, whose entry of the settings screen has
        // texts.
        _lnAll,
        _lnSettingsL10n,
        _lnOnboardingL10n,
        _lnL10n,
        // Firebase Authentication, which asks for its messages in the
        // language of the app, Google sign-in and Sign in with Apple, whose
        // buttons have a label, and the sign-in, whose screens have texts.
        'firebase_auth with localization, router',
        'firebase_auth with localization',
        'google_sign_in with localization',
        'apple_sign_in with localization',
        'sign_in (bloc) with localization',
        'sign_in (riverpod) with localization',
        // The apps of revenuecat with the localization: the purchases role
        // gives the texts of its entry of the settings screen, and an app
        // without a router has the texts of the fallback start screen.
        _rcAll,
        _rcAuthL10n,
        _rcSettingsL10n,
        _rcL10n,
        // The paywall, whose screens have texts.
        ..._paywallWith({'localization'}),
        // The apps of admob with the localization: the ads role gives the
        // texts of its entry of the settings screen, admob the purpose of App
        // Tracking Transparency, and an app without a route has the texts of
        // the fallback start screen.
        _adAll,
        _adRouterL10n,
        _adL10n,
        // The apps of in_app_review with the localization: the review role
        // gives the texts of its entry of the settings screen, and an app
        // without a route has the texts of the fallback start screen.
        _iarAll,
        _iarRouterL10n,
        _iarL10n,
        // The apps of email_feedback with the localization, whose mail and
        // sheet have texts.
        _efAll,
        _efL10n,
        // The app of update_required with the localization, whose screen has
        // texts.
        _urL10n,
        ..._authModes,
        ..._everyModule,
      ],
    );
    // What the test has to check there. An app that no route starts has
    // the two texts of the fallback start screen of its app entry, in
    // English and in Ukrainian. An app with a settings screen also has the
    // texts of the setting of the language, which the role gives it in
    // both languages. An app with the start screen or with the settings
    // module has the label of its destination in both, and an app with the
    // onboarding the texts of its pages, and an app with Google sign-in or
    // Sign in with Apple the label of its button. So the test reads texts
    // in two languages in each app, with the provider of the CLI.
    List<String> languagesOf(MatrixApp app) =>
        localizationRole.localesIn(localizationRole.hookInput(app.hook!));
    expect(
      {
        for (final app in apps)
          if (registered.appliesTo(app)) app.name: languagesOf(app),
      },
      {
        'flutter_core with router, localization': ['en', 'uk'],
        'flutter_core with localization': ['en', 'uk'],
        'home with localization': ['en', 'uk'],
        'settings with localization': ['en', 'uk'],
        'go_router with layout, localization': ['en', 'uk'],
        'material_theme with settings_screen, localization': ['en', 'uk'],
        'material_theme with localization': ['en', 'uk'],
        for (final app in [_rcAll, _rcAuthL10n, _rcSettingsL10n, _rcL10n])
          app: ['en', 'uk'],
        'onboarding with localization': ['en', 'uk'],
        for (final app in [_lnAll, _lnSettingsL10n, _lnOnboardingL10n, _lnL10n])
          app: ['en', 'uk'],
        'firebase_auth with localization, router': ['en', 'uk'],
        'firebase_auth with localization': ['en', 'uk'],
        'google_sign_in with localization': ['en', 'uk'],
        'apple_sign_in with localization': ['en', 'uk'],
        'sign_in (bloc) with localization': ['en', 'uk'],
        'sign_in (riverpod) with localization': ['en', 'uk'],
        for (final app in _paywallWith({'localization'})) app: ['en', 'uk'],
        for (final app in [_adAll, _adRouterL10n, _adL10n]) app: ['en', 'uk'],
        for (final app in [_iarAll, _iarRouterL10n, _iarL10n])
          app: ['en', 'uk'],
        for (final app in [_efAll, _efL10n]) app: ['en', 'uk'],
        _urL10n: ['en', 'uk'],
        for (final app in _authModes) app: ['en', 'uk'],
        for (final app in _everyModule) app: ['en', 'uk'],
      },
    );
    for (final app in apps) {
      if (!registered.appliesTo(app) || languagesOf(app).length < 2) continue;
      expect(
        localizationRole.textsIn(localizationRole.hookInput(app.hook!)),
        isNotEmpty,
        reason: app.name,
      );
    }

    // As the fixtures take it, only in the apps with every module.
    final everyModule = await localizationRoleAppTest(
      among: (app) => app.everyModuleWith != null,
    );
    expect(everyModule.appliesTo(appWith(localizationRole)), isFalse);
    expect(
      everyModule.appliesTo(
        appWith(localizationRole, everyModuleWith: const []),
      ),
      isTrue,
    );
    expect(
      everyModule.appliesTo(
        appWith(preferencesRole, everyModuleWith: const []),
      ),
      isFalse,
    );

    // Its probe is a function of a file of the test that takes the one that
    // waits until the screen settles, as the start check calls it.
    final probe = test.startProbe!;
    expect(probe.path, 'integration_test/localization_role/probe.dart');
    final file = File(p.joinAll([test.directory, ...probe.path.split('/')]));
    final (:index, :errors) =
        DartFileIndexer.parse(probe.path, file.readAsStringSync());
    expect(errors, isEmpty);
    final function = index.declarations
        .singleWhere((declaration) => declaration.name == probe.function);
    expect(function.name, 'probeLanguages');
    expect(function.kind, DeclarationKind.function);
    expect(function.type, 'Future<List<String>>');
    expect(
      [
        for (final parameter in function.parameters)
          '${parameter.kind.name} ${parameter.type}',
      ],
      ['requiredPositional Future<void> Function()'],
    );
    // The probe reads what the matrix writes next to it.
    expect(
      p.posix.dirname(languagesAndTextsFile),
      p.posix.dirname(probe.path),
    );
    expect(
      [for (final import in index.imports) import.uri],
      contains(p.posix.basename(languagesAndTextsFile)),
    );
  });

  test(
      'the test of the localization role gets the languages of the app, the '
      'key of the role and each text of the app, with what it reads in each '
      'language, from the data of the role', () async {
    MatrixApp appOf(
      List<RoleData<Object>> texts, {
      List<String>? languages,
    }) =>
        MatrixApp(
          'texts',
          const [ModuleId('cart')],
          hook: RoleHookRequest(
            data: texts,
            presentRoles: {localizationRole},
            context: ContractHarness.defaultContext,
            choices: {
              if (languages != null)
                localizationRole: LocalizationChoice(languages),
            },
          ),
        );
    final test = await localizationRoleAppTest();
    final app = appOf(
      [
        localizationRole
            .data(
              const TextsData([
                LocalizedText(
                  'title',
                  en: 'Your cart',
                  translations: {'uk': 'Ваш кошик', 'de': 'Ihr Warenkorb'},
                ),
                // A text without a translation, with what code escapes.
                LocalizedText('empty', en: r"It's empty: $0"),
              ]),
            )
            .withOrigin(const ModuleOrigin(ModuleId('cart'))),
        localizationRole
            .data(
              const TextsData([
                LocalizedText(
                  'language',
                  en: 'Language',
                  translations: {'uk': 'Мова'},
                ),
              ]),
            )
            .withOrigin(const RoleTemplateOrigin(localizationRole)),
      ],
      languages: ['uk', 'en'],
    );

    final files = test.generatedFiles!(app, 'my_app');

    expect(files.keys, [languagesAndTextsFile]);
    final text = files[languagesAndTextsFile]!;
    final (:index, :errors) =
        DartFileIndexer.parse(languagesAndTextsFile, text);
    expect(errors, isEmpty);
    expect(
      [for (final import in index.imports) import.uri],
      ['package:flutter/widgets.dart', 'package:my_app/core/l10n/l10n.dart'],
    );
    expect(
      index.declarations.map((declaration) => declaration.name),
      [
        'appLanguages',
        'probedLanguages',
        'savedLanguageKey',
        'AppTextCheck',
        'appTextChecks',
      ],
    );
    // The languages that the role chose, in their order, and its key.
    expect(text, contains("const List<String> appLanguages = ['uk', 'en'];"));
    // The probe goes through each language of an app with a few of them.
    expect(
      text,
      contains("const List<String> probedLanguages = ['uk', 'en'];"),
    );
    expect(
      text,
      contains(
        "const String savedLanguageKey = '${LocalizationRole.localeKey}';",
      ),
    );
    // Each text by the getter of the role, in each language of the app and
    // in no other: its translation, or its English text.
    expect(
      text,
      contains(
        '  (\n'
        "    name: 'text title of the module cart',\n"
        '    read: (context) => context.l10n.cartTitle,\n'
        '    expected: {\n'
        "      'uk': 'Ваш кошик',\n"
        "      'en': 'Your cart',\n"
        '    },\n'
        '  ),\n'
        '  (\n'
        "    name: 'text empty of the module cart',\n"
        '    read: (context) => context.l10n.cartEmpty,\n'
        '    expected: {\n'
        r"      'uk': 'It\'s empty: \$0',"
        '\n'
        r"      'en': 'It\'s empty: \$0',"
        '\n'
        '    },\n'
        '  ),\n',
      ),
    );
    final texts =
        localizationRole.textsIn(localizationRole.hookInput(app.hook!));
    expect(
      [
        for (final match in RegExp(r'context\.l10n\.(\w+),').allMatches(text))
          match[1],
      ],
      [for (final text in texts) text.getter],
    );
    expect(texts.last.getter, 'localizationLanguage');
    expect(text, isNot(contains('Ihr Warenkorb')));

    // Before a choice, the languages are those of the texts.
    final unchosen = test.generatedFiles!(
      appOf([app.hook!.data.first]),
      'my_app',
    )[languagesAndTextsFile]!;
    expect(
      unchosen,
      contains("const List<String> appLanguages = ['en', 'uk', 'de'];"),
    );

    // An app without texts reads none, so its file does not import them.
    final empty =
        test.generatedFiles!(appOf(const []), 'my_app')[languagesAndTextsFile]!;
    final parsed = DartFileIndexer.parse(languagesAndTextsFile, empty);
    expect(parsed.errors, isEmpty);
    expect(
      [for (final import in parsed.index.imports) import.uri],
      ['package:flutter/widgets.dart'],
    );
    expect(empty, contains("const List<String> appLanguages = ['en'];"));
    expect(empty, contains('const List<AppTextCheck> appTextChecks = [];'));
  });

  test(
      'the probe of the localization role goes through the first '
      '$languagesProbeLimit languages of an app, which has all of them',
      () async {
    final languages = [
      ...LocalizationRole.supportedLanguages.take(languagesProbeLimit + 2),
    ];
    final test = await localizationRoleAppTest();
    final app = MatrixApp(
      'texts',
      const [ModuleId('texts')],
      hook: RoleHookRequest(
        data: const [],
        presentRoles: {localizationRole},
        context: ContractHarness.defaultContext,
        choices: {localizationRole: LocalizationChoice(languages)},
      ),
    );

    final text = test.generatedFiles!(app, 'my_app')[languagesAndTextsFile]!;

    String listOf(Iterable<String> codes) =>
        [for (final code in codes) "'$code'"].join(', ');
    expect(DartFileIndexer.parse(languagesAndTextsFile, text).errors, isEmpty);
    expect(languagesProbeLimit, 10);
    expect(languages, hasLength(12));
    expect(
      text,
      contains('const List<String> appLanguages = [${listOf(languages)}];'),
    );
    expect(
      text,
      contains(
        'const List<String> probedLanguages = '
        '[${listOf(languages.take(10))}];',
      ),
    );
  });

  test(
      'the test of the setting of the language applies to the apps with the '
      'localization role and the settings screen role, whichever modules '
      'provide them, and gets the widget of the entry, the label of each '
      'language and the texts of the setting from the data of the roles',
      () async {
    const settingFile = ImportRef.app('core/l10n/language_setting.dart');
    MatrixApp appWith(
      Set<Role> roles, {
      List<String>? languages,
      bool setting = true,
    }) =>
        MatrixApp(
          'texts',
          const [ModuleId('texts'), ModuleId('screen')],
          hook: RoleHookRequest(
            data: [
              // An entry of a module, and the entry of the template of the
              // localization role after it.
              settingsScreenRole
                  .data(
                    const SettingsEntry(
                      widget: TypeRef(
                        'ThemeSetting',
                        import: ImportRef.app('core/theme/theme_setting.dart'),
                      ),
                    ),
                  )
                  .withOrigin(const ModuleOrigin(ModuleId('theme'))),
              if (setting)
                settingsScreenRole
                    .data(
                      const SettingsEntry(
                        widget: TypeRef('LanguageSetting', import: settingFile),
                      ),
                    )
                    .withOrigin(const RoleTemplateOrigin(localizationRole)),
            ],
            presentRoles: roles,
            context: ContractHarness.defaultContext,
            choices: {
              if (languages != null)
                localizationRole: LocalizationChoice(languages),
            },
          ),
        );
    final test = await languageSettingAppTest();

    expect(p.basename(test.directory), 'language_setting');
    // A provider of the localization role breaks it, so it is a test of
    // that role.
    expect(test.roles, {localizationRole});
    expect(test.startProbe, isNull);
    expect(
      test.appliesTo(appWith({localizationRole, settingsScreenRole})),
      isTrue,
    );
    expect(test.appliesTo(appWith({localizationRole})), isFalse);
    expect(test.appliesTo(appWith({settingsScreenRole})), isFalse);
    // The apps of the matrix of the CLI with both roles: the app of
    // gen_l10n with a settings screen, and the apps with every module.
    final registered = named('language_setting');
    expect(registered.roles, test.roles);
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.hook!.presentRoles
              .containsAll({localizationRole, settingsScreenRole}))
            app.name,
      ],
    );
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [
        'settings with localization',
        'material_theme with settings_screen, localization',
        _lnAll,
        _lnSettingsL10n,
        ..._localizedSignIn,
        _rcAll,
        _rcSettingsL10n,
        ..._paywallWith({'localization', 'settings_screen'}),
        _adAll,
        _iarAll,
        _efAll,
        ..._everyModule,
      ],
    );

    final files = test.generatedFiles!(
      appWith(
        {localizationRole, settingsScreenRole},
        languages: ['uk', 'en', 'de'],
      ),
      'my_app',
    );
    expect(files.keys, [languageSettingFile]);
    final text = files[languageSettingFile]!;
    final (:index, :errors) = DartFileIndexer.parse(languageSettingFile, text);
    expect(errors, isEmpty);
    expect(
      [for (final import in index.imports) '${import.uri} as ${import.prefix}'],
      ['package:my_app/core/l10n/language_setting.dart as entry'],
    );
    expect(
      'lib/${settingFile.uri}',
      LocalizationRole.languageSettingFile,
    );
    expect(
      index.declarations.map((declaration) => declaration.name),
      [
        'languageSetting',
        'savedLanguageKey',
        'languageLabels',
        'settingTitles',
        'deviceOptions',
      ],
    );
    expect(
      text,
      contains('const Type languageSetting = entry.LanguageSetting;'),
    );
    expect(
      text,
      contains(
        "const String savedLanguageKey = '${LocalizationRole.localeKey}';",
      ),
    );
    // Each language of the app in its order: a name of the role, or the
    // code of the language; and the texts of the setting, in English where
    // they have no translation.
    expect(
      text,
      contains(
        'const Map<String, String> languageLabels = {\n'
        "  'uk': 'Українська',\n"
        "  'en': 'English',\n"
        "  'de': 'de',\n"
        '};\n',
      ),
    );
    expect(
      text,
      contains(
        'const Map<String, String> settingTitles = {\n'
        "  'uk': 'Мова',\n"
        "  'en': 'Language',\n"
        "  'de': 'Language',\n"
        '};\n',
      ),
    );
    expect(
      text,
      contains(
        'const Map<String, String> deviceOptions = {\n'
        "  'uk': 'Як у системі',\n"
        "  'en': 'System',\n"
        "  'de': 'System',\n"
        '};\n',
      ),
    );

    // An app whose settings screen lacks the entry has nothing to test.
    expect(
      () => test.generatedFiles!(
        appWith({localizationRole, settingsScreenRole}, setting: false),
        'my_app',
      ),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'The settings screen of texts has 0 entries in '
              '${LocalizationRole.languageSettingFile}, the file of the '
              'setting of the language, rather than one.',
        ),
      ),
    );
  });

  test(
      'the test of the DI role applies to the apps with the role whose '
      'modules register services, and gets the services of each from the '
      'data of the role', () {
    final diRoleTest = named('di_role');
    bool hasDi(MatrixApp app) => app.hook!.presentRoles.contains(diRole);

    expect(
      [
        for (final app in apps)
          if (diRoleTest.appliesTo(app)) app.name,
      ],
      [
        'event_bus with di',
        'shared_preferences with di',
        'firebase_crashlytics with di',
        'sentry with di',
        'firebase_analytics with di, router',
        'firebase_analytics with di',
        'posthog with di, router',
        'posthog with di',
        _analyticsOff,
        _postHogOff,
        ..._everyModule,
      ],
    );
    // The app of the container alone, whose modules register nothing.
    expect(
      [
        for (final app in apps)
          if (hasDi(app) && !diRoleTest.appliesTo(app)) app.name,
      ],
      ['get_it'],
    );

    for (final app in apps.where(diRoleTest.appliesTo)) {
      final files = diRoleTest.generatedFiles!(app, 'my_app');
      expect(files.keys, [registeredServicesFile]);
      final (:index, :errors) = DartFileIndexer.parse(
        registeredServicesFile,
        files[registeredServicesFile]!,
      );
      expect(errors, isEmpty, reason: app.name);
      // The service locator, and the file of each type once, each with a
      // prefix of its own.
      final prefixes = {
        for (final import in index.imports) import.uri: import.prefix!,
      };
      expect(
        prefixes,
        containsPair('package:my_app/core/di/service_locator.dart', 'locator'),
      );
      expect({...prefixes.values}, hasLength(prefixes.length));
      expect(
        index.declarations.map((declaration) => declaration.name),
        ['RegisteredService', 'registeredServices'],
      );
      // Each service, in the order of its registration, resolved through
      // the service locator by its type and name.
      final registrations = diRole.graphOf(diRole.hookInput(app.hook!)).ordered;
      expect(registrations, isNotEmpty);
      String typeOf(TypeRef type) =>
          '${prefixes[type.import!.resolveUri('my_app')]}.${type.name}';
      String call(
        String target,
        String name,
        List<String> types, {
        required bool named,
      }) =>
          '$target.$name<${types.join(', ')}>(${named ? 'instanceName' : ''})';
      expect(
        [
          for (final invocation in index.invocations)
            call(
              '${invocation.target}',
              invocation.name,
              invocation.typeArguments,
              named: invocation.namedArguments.contains('instanceName'),
            ),
        ],
        [
          for (final registration in registrations)
            call(
              'locator',
              'resolve',
              [typeOf(registration.type)],
              named: registration.instanceName != null,
            ),
        ],
        reason: app.name,
      );
      for (final registration in registrations) {
        expect(
          files[registeredServicesFile],
          contains(
            "    name: '${registration.key}',\n"
            "    lifetime: '${registration.lifetime.name}',\n",
          ),
          reason: app.name,
        );
      }
    }
  });

  test(
      'the services of the test of the DI role name a type of dart:core '
      'without a prefix, the file of a package with one, and a service by '
      'its name, and the test takes the apps with the lifetimes it is given',
      () async {
    const file = ImportRef.app('core/values/values.dart');
    MatrixApp appOf(List<DiRegistration> registrations) => MatrixApp(
          'values',
          const [ModuleId('values')],
          hook: RoleHookRequest(
            data: [
              for (final registration in registrations)
                diRole
                    .data(registration)
                    .withOrigin(const ModuleOrigin(ModuleId('values'))),
            ],
            presentRoles: {diRole},
            context: ContractHarness.defaultContext,
          ),
        );
    const registrations = [
      DiRegistration(
        type: TypeRef('Uri'),
        create: FactoryRef('createApiUri', import: file),
        lifetime: DiLifetime.singleton,
        instanceName: 'api',
      ),
      DiRegistration(
        type: TypeRef('Random', import: ImportRef('dart:math')),
        create: FactoryRef('createRandom', import: file),
      ),
      DiRegistration(
        type: TypeRef('Values', import: file),
        create: FactoryRef('createValues', import: file),
        lifetime: DiLifetime.factory,
      ),
    ];
    final app = appOf(registrations);

    final text = named('di_role').generatedFiles!(app, 'my_app').values.single;

    final (:index, :errors) = DartFileIndexer.parse(
      registeredServicesFile,
      text,
    );
    expect(errors, isEmpty);
    expect(
      [for (final import in index.imports) '${import.uri} as ${import.prefix}'],
      [
        'dart:math as di0',
        'package:my_app/core/di/service_locator.dart as locator',
        'package:my_app/core/values/values.dart as di1',
      ],
    );
    String written(IndexedInvocation call) =>
        '${call.target}.${call.name}<${call.typeArguments.join()}>'
        '(${call.namedArguments.join()})';
    expect(
      index.invocations.map(written),
      [
        'locator.resolve<Uri>(instanceName)',
        'locator.resolve<di0.Random>()',
        'locator.resolve<di1.Values>()',
      ],
    );
    expect(
      text,
      contains(
        "    name: 'Uri \"api\"',\n"
        "    lifetime: 'singleton',\n"
        "    resolve: () => locator.resolve<Uri>(instanceName: 'api'),\n",
      ),
    );

    // The fixtures take only the apps whose services have every lifetime,
    // which no app of the modules of the CLI has.
    final everyLifetime = await diRoleAppTest(
      lifetimes: DiLifetime.values.toSet(),
    );
    expect(everyLifetime.appliesTo(app), isTrue);
    expect(everyLifetime.appliesTo(appOf(registrations.sublist(1))), isFalse);
    expect(apps.where(everyLifetime.appliesTo), isEmpty);
  });

  test(
      'the probe of Firebase Cloud Messaging asks the script of CI that '
      'starts the app for the answer firebase_messaging, a push message, '
      'that of RevenueCat for the answer revenuecat, premium access, and that '
      'of Sentry for the answer sentry, the look-up of its event, of PostHog '
      'for the answer posthog, the query for its event, and of Firebase '
      'Remote Config for the answer firebase_remote_config, a value '
      'published in Remote Config, by the names with which the jobs give '
      'the answers, and no other probe asks for one; the app gives the '
      'verdict on all but those of Sentry and PostHog, since what each '
      'sends reaches the app, and the exit code of the answer on those of '
      'Sentry and PostHog, since only they see what reached them', () {
    expect(
      {
        for (final test in appTests.tests)
          if (test.startProbe
              case MatrixStartProbe(:final answer?, :final verdict))
            p.basename(test.directory): (answer, verdict),
      },
      {
        'posthog': ('posthog', MatrixAnswerVerdict.exitCode),
        'firebase_messaging': ('firebase_messaging', MatrixAnswerVerdict.app),
        'revenuecat': ('revenuecat', MatrixAnswerVerdict.app),
        'sentry': ('sentry', MatrixAnswerVerdict.exitCode),
        'firebase_remote_config': (
          'firebase_remote_config',
          MatrixAnswerVerdict.app,
        ),
      },
    );
  });

  test(
      'the test of what the start check makes of the first screen of an app '
      'applies to the apps whose only role is the app entry, whichever '
      'module provides it, and takes the file of the check from the test of '
      'the start check, which every app has', () async {
    MatrixApp appWith(Set<Role> roles) => MatrixApp(
          'roles',
          const [ModuleId('roles')],
          hook: RoleHookRequest(
            data: const [],
            presentRoles: roles,
            context: ContractHarness.defaultContext,
          ),
        );
    final test = await startScreenAppTest();

    expect(p.basename(test.directory), 'start_screen');
    expect(named('start_screen').directory, test.directory);
    expect(test.roles, isEmpty);
    expect(test.appliesTo(appWith({appEntryRole})), isTrue);
    expect(test.appliesTo(appWith({appEntryRole, themeRole})), isFalse);
    expect(test.values, isNull);
    expect(test.generatedFiles, isNull);
    expect(test.mocks, isNull);
    expect(test.startProbe, isNull);
    // The matrix of the CLI runs it in the app of the app entry alone, and
    // in that of firebase_core, which provides no role.
    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      ['flutter_core', 'firebase_core'],
    );
    // Its widget test imports the file of the start check that the test of
    // the check puts into every app it applies to.
    final check = named('start').directory;
    expect(
      File(p.join(check, 'integration_test', 'start_screen.dart')).existsSync(),
      isTrue,
    );
    for (final app in apps.where(test.appliesTo)) {
      expect(named('start').appliesTo(app), isTrue, reason: app.name);
    }
  });

  test(
      'the start check runs the probes of the tests that go into an app '
      'with it, the flavor of the app, the walk of the routes, the services '
      'of the DI role, the '
      'preferences of the role, those of shared_preferences once they are '
      'opened again, the user of Firebase Authentication, the setup of '
      'Google sign-in on iOS, the onboarding '
      'of a first launch, the languages of the localization role, the '
      'permission of the notifications role and the channel of '
      'local_notifications, the push messages of the role and the address '
      'of Firebase Cloud Messaging, the purchases of the role and those of '
      'RevenueCat, Sentry, PostHog, the consent of the ads of the role and a '
      'banner of AdMob, a fetch of Firebase Remote Config, and the version '
      'that update_required reads, each a function of a file of '
      'its tests that takes the one that waits until the screen '
      'settles', () async {
    expect(named('start').readsStartProbes, isTrue);
    expect(
      {
        for (final test in appTests.tests)
          if (test.startProbe case final probe?)
            p.basename(test.directory): '${probe.path} ${probe.function}',
      },
      {
        'flavors': 'integration_test/flavors/probe.dart probeFlavor',
        'rest_role': 'integration_test/rest_role/probe.dart probeRest',
        'review_role': 'integration_test/review_role/probe.dart probeReview',
        'ads_role': 'integration_test/ads_role/probe.dart probeAds',
        'admob': 'integration_test/admob/probe.dart probeAdMob',
        'firebase_auth':
            'integration_test/firebase_auth/probe.dart probeFirebaseAuth',
        'google_sign_in':
            'integration_test/google_sign_in/probe.dart probeGoogleSignIn',
        'firebase_messaging': 'integration_test/firebase_messaging/probe.dart '
            'probeFirebaseMessaging',
        'revenuecat': 'integration_test/revenuecat/probe.dart probeRevenueCat',
        'sentry': 'integration_test/sentry/probe.dart probeSentry',
        'posthog': 'integration_test/posthog/probe.dart probePostHog',
        'onboarding': 'integration_test/onboarding/probe.dart probeOnboarding',
        'shared_preferences': 'integration_test/shared_preferences/probe.dart '
            'probeSharedPreferences',
        'local_notifications':
            'integration_test/local_notifications/probe.dart '
                'probeLocalNotifications',
        'email_feedback':
            'integration_test/email_feedback/probe.dart probeEmailFeedback',
        'di_role': 'integration_test/di_role/probe.dart probeServices',
        'preferences_role':
            'integration_test/preferences_role/probe.dart probePreferences',
        'notifications_role':
            'integration_test/notifications_role/probe.dart probeNotifications',
        'push_role': 'integration_test/push_role/probe.dart probePush',
        'purchases_role':
            'integration_test/purchases_role/probe.dart probePurchases',
        'router_walk': 'integration_test/router_walk/walk.dart probeRoutes',
        'localization_role':
            'integration_test/localization_role/probe.dart probeLanguages',
        'firebase_remote_config':
            'integration_test/firebase_remote_config/probe.dart '
                'probeFirebaseRemoteConfig',
        'update_required':
            'integration_test/update_required/probe.dart probeUpdateRequired',
      },
    );
    for (final test in appTests.tests) {
      final probe = test.startProbe;
      if (probe == null) continue;
      final file = File(p.joinAll([test.directory, ...probe.path.split('/')]));
      final (:index, :errors) =
          DartFileIndexer.parse(probe.path, file.readAsStringSync());
      expect(errors, isEmpty, reason: probe.path);
      final function = index.declarations
          .singleWhere((declaration) => declaration.name == probe.function);
      expect(function.kind, DeclarationKind.function);
      expect(function.type, 'Future<List<String>>');
      expect(
        [
          for (final parameter in function.parameters)
            '${parameter.kind.name} ${parameter.type}',
        ],
        ['requiredPositional Future<void> Function()'],
      );
    }

    // With the start check, an app with every module gets the probes of
    // all of them, which the list of the probes names. That of the
    // onboarding comes before the walk of the routes: it finishes the
    // onboarding that a first launch shows, and the walk then goes through
    // the routes of the app past it. Those of Sentry, which sends an event
    // of its own, of PostHog, which records an event of its own, of Firebase
    // Authentication, of Google sign-in, of Firebase Cloud Messaging, of
    // RevenueCat, of the notifications role, of local_notifications, of
    // email_feedback, of the push role, of the purchases role and of the
    // review role only read, so they hold wherever they come, and that of
    // Firebase Remote Config activates nothing. So does that of
    // update_required, which reads the version of the app and whether it may
    // run. That of the ads role only reads too, and that of AdMob loads a
    // test banner once the user may see ads. Those of the review role, of the
    // ads role, of AdMob, of Firebase Remote Config and of update_required
    // come before that of the REST role, whose worst case is the longest.
    final app = apps.singleWhere((app) => app.name == 'every module (bloc)');
    final tests = appTestsFor(app, [named('start')], appTests.tests);
    expect(
      [for (final test in tests) p.basename(test.directory)],
      [
        'start',
        'sentry',
        'posthog',
        'firebase_auth',
        'google_sign_in',
        'firebase_messaging',
        'revenuecat',
        'onboarding',
        'shared_preferences',
        'local_notifications',
        'email_feedback',
        'di_role',
        'preferences_role',
        'notifications_role',
        'push_role',
        'purchases_role',
        'router_walk',
        'localization_role',
        'flavors',
        'review_role',
        'ads_role',
        'admob',
        'firebase_remote_config',
        'update_required',
        'rest_role',
      ],
    );
    final directory = Directory.systemTemp.createTempSync('smf_probes_');
    addTearDown(() => directory.deleteSync(recursive: true));
    final added = addAppTests(
      (
        generated: GeneratedApp(
          name: 'my_app',
          path: directory.path,
        ),
        app: app,
      ),
      tests,
    );
    // The paths in the app, as the file system of the machine writes them.
    expect(
      added,
      containsAll([
        for (final file in [
          startProbesFile,
          registeredServicesFile,
          routerWalkFile,
          languagesAndTextsFile,
        ])
          p.joinAll(file.split('/')),
      ]),
    );
    final list = File(
      p.joinAll([directory.path, ...startProbesFile.split('/')]),
    ).readAsStringSync();
    final (:index, :errors) = DartFileIndexer.parse(startProbesFile, list);
    expect(errors, isEmpty);
    expect(
      [for (final import in index.imports) '${import.prefix}: ${import.uri}'],
      [
        'probe0: sentry/probe.dart',
        'probe1: posthog/probe.dart',
        'probe2: firebase_auth/probe.dart',
        'probe3: google_sign_in/probe.dart',
        'probe4: firebase_messaging/probe.dart',
        'probe5: revenuecat/probe.dart',
        'probe6: onboarding/probe.dart',
        'probe7: shared_preferences/probe.dart',
        'probe8: local_notifications/probe.dart',
        'probe9: email_feedback/probe.dart',
        'probe10: di_role/probe.dart',
        'probe11: preferences_role/probe.dart',
        'probe12: notifications_role/probe.dart',
        'probe13: push_role/probe.dart',
        'probe14: purchases_role/probe.dart',
        'probe15: router_walk/walk.dart',
        'probe16: localization_role/probe.dart',
        'probe17: flavors/probe.dart',
        'probe18: review_role/probe.dart',
        'probe19: ads_role/probe.dart',
        'probe20: admob/probe.dart',
        'probe21: firebase_remote_config/probe.dart',
        'probe22: update_required/probe.dart',
        'probe23: rest_role/probe.dart',
      ],
    );
    for (final (name, probe) in [
      ('sentry', 'probe0.probeSentry'),
      ('posthog', 'probe1.probePostHog'),
      ('firebase_auth', 'probe2.probeFirebaseAuth'),
      ('google_sign_in', 'probe3.probeGoogleSignIn'),
      ('firebase_messaging', 'probe4.probeFirebaseMessaging'),
      ('revenuecat', 'probe5.probeRevenueCat'),
      ('onboarding', 'probe6.probeOnboarding'),
      ('shared_preferences', 'probe7.probeSharedPreferences'),
      ('local_notifications', 'probe8.probeLocalNotifications'),
      ('email_feedback', 'probe9.probeEmailFeedback'),
      ('di_role', 'probe10.probeServices'),
      ('preferences_role', 'probe11.probePreferences'),
      ('notifications_role', 'probe12.probeNotifications'),
      ('push_role', 'probe13.probePush'),
      ('purchases_role', 'probe14.probePurchases'),
      ('router_walk', 'probe15.probeRoutes'),
      ('localization_role', 'probe16.probeLanguages'),
      ('flavors', 'probe17.probeFlavor'),
      ('review_role', 'probe18.probeReview'),
      ('ads_role', 'probe19.probeAds'),
      ('admob', 'probe20.probeAdMob'),
      ('firebase_remote_config', 'probe21.probeFirebaseRemoteConfig'),
      ('update_required', 'probe22.probeUpdateRequired'),
      ('rest_role', 'probe23.probeRest'),
    ]) {
      expect(list, contains("('$name', $probe),"));
    }
  });

  test(
      'the test of the onboarding applies to the apps with the module, '
      'whatever else they have, declares the mocks that finish the '
      'onboarding for the tests of every module of those apps, and expects '
      'the screen that the router role chose for the app to start on, or '
      'the fallback screen of the app entry, and the texts of the module in '
      'each language of the app', () {
    final test = named('onboarding');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.modules.contains(const ModuleId('onboarding'))) app.name,
      ],
    );
    expect(test.devDependencies, isEmpty);
    expect(test.values, isNull);
    expect(test.mocks!.path, 'test/onboarding_mocks.dart');
    expect(test.mocks!.function, 'finishOnboarding');
    final mocks = DartFileIndexer.parse(
      test.mocks!.path,
      File(p.joinAll([test.directory, ...test.mocks!.path.split('/')]))
          .readAsStringSync(),
    );
    expect(mocks.errors, isEmpty);
    final function = mocks.index.declarations
        .singleWhere((declaration) => declaration.name == test.mocks!.function);
    expect(function.kind, DeclarationKind.function);
    expect(function.parameters, isEmpty);

    final screens = <String, String>{};
    final languages = <String, List<String>>{};
    for (final app in apps.where(test.appliesTo)) {
      final files = test.generatedFiles!(app, 'my_app');
      expect(
        files.keys,
        [onboardingStartScreenFile, onboardingTextsFile],
        reason: app.name,
      );
      languages[app.name] = _languagesOf(files[onboardingTextsFile]!);
      final text = files[onboardingStartScreenFile]!;
      final (:index, :errors) =
          DartFileIndexer.parse(onboardingStartScreenFile, text);
      expect(errors, isEmpty, reason: app.name);
      expect(
        index.declarations.map((declaration) => declaration.name),
        ['startScreen'],
        reason: app.name,
      );
      final import = index.imports.single;
      expect(import.prefix, 'screen', reason: app.name);
      screens[app.name] = '${import.uri}: '
          '${RegExp(r'const Type startScreen = (\S+);').firstMatch(text)![1]}';
    }
    // The apps of the notifications and of the paywall with the onboarding
    // screen, which the onboarding provides.
    final withOnboarding = [
      _lnAll,
      _lnSettingsOnboarding,
      _lnOnboardingL10n,
      _lnOnboarding,
      ..._paywallWith({'onboarding_screen'}),
    ];
    expect(screens, {
      // No route can start the app, since the onboarding cannot, and
      // neither can the settings screen or the paywall.
      for (final name in [
        'onboarding with localization',
        'onboarding',
        ...withOnboarding,
      ])
        name: 'package:my_app/core/app/fallback_start_screen.dart: '
            'screen.FallbackStartScreen',
      // The start screen of home.
      for (final name in _everyModule)
        name: 'package:my_app/features/home/home_screen.dart: '
            'screen.HomeScreen',
    });
    // The languages of the localization role of the app, which are those
    // of the texts of its modules, and English alone without the role.
    expect(languages, {
      'onboarding with localization': ['en', 'uk'],
      'onboarding': ['en'],
      for (final app in withOnboarding)
        app: app.contains('localization') ? ['en', 'uk'] : ['en'],
      for (final app in _everyModule) app: ['en', 'uk'],
    });
    for (final app in apps.where(test.appliesTo)) {
      expect(
        languages[app.name],
        app.hook!.presentRoles.contains(localizationRole)
            ? localizationRole.localesIn(
                localizationRole.hookInput(app.hook!),
              )
            : ['en'],
        reason: app.name,
      );
    }
  });

  test(
      'the test of update_required applies to the apps with the module, '
      'whatever else they have, declares the mocks that give the version of '
      'the app for the tests of every module of those apps, has a probe for '
      'the start check, and gets the screen that the app starts on, the '
      'texts of the module in each language of the app, the parameter of '
      'remote config and the key of the App Store ID', () {
    final test = named('update_required');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [
        'update_required with localization',
        'update_required',
        ..._everyModule,
      ],
    );
    expect(test.devDependencies, isEmpty);
    expect(test.values, isNull);
    expect(test.envValues, isNull);
    expect(test.mocks!.path, 'test/update_required_mocks.dart');
    expect(test.mocks!.function, 'mockUpdateRequired');
    expect(
      test.startProbe!.path,
      'integration_test/update_required/probe.dart',
    );
    expect(test.startProbe!.function, 'probeUpdateRequired');
    expect(test.startProbe!.answer, isNull);
    final mocks = DartFileIndexer.parse(
      test.mocks!.path,
      File(p.joinAll([test.directory, ...test.mocks!.path.split('/')]))
          .readAsStringSync(),
    );
    expect(mocks.errors, isEmpty);
    final function = mocks.index.declarations
        .singleWhere((declaration) => declaration.name == test.mocks!.function);
    expect(function.kind, DeclarationKind.function);
    expect(
      [
        for (final parameter in function.parameters)
          if (parameter.kind.name.startsWith('required')) parameter.name,
      ],
      isEmpty,
    );
    // The tests give the remote config role and the review role services of
    // their own, which run in every app that this test runs in.
    for (final app in apps.where(test.appliesTo)) {
      expect(
        app.hook!.presentRoles,
        containsAll([remoteConfigRole, reviewRole, routerRole]),
        reason: app.name,
      );
    }

    final screens = <String, String>{};
    final languages = <String, List<String>>{};
    for (final app in apps.where(test.appliesTo)) {
      final files = test.generatedFiles!(app, 'my_app');
      expect(files.keys, [updateRequiredOfAppFile], reason: app.name);
      final text = files[updateRequiredOfAppFile]!;
      final (:index, :errors) =
          DartFileIndexer.parse(updateRequiredOfAppFile, text);
      expect(errors, isEmpty, reason: app.name);
      expect(
        index.declarations.map((declaration) => declaration.name),
        [
          'startScreen',
          'updateRequiredTexts',
          'minimumParameter',
          'appStoreIdKey',
        ],
        reason: app.name,
      );
      expect(
        text,
        contains(
          "const String minimumParameter = 'update_required_minimum_version';",
        ),
      );
      expect(
        text,
        contains("const String appStoreIdKey = 'REVIEW_APP_STORE_ID';"),
      );
      final import = index.imports.single;
      expect(import.prefix, 'screen', reason: app.name);
      screens[app.name] = '${import.uri}: '
          '${RegExp(r'const Type startScreen = (\S+);').firstMatch(text)![1]}';
      languages[app.name] = RegExp(r"^  '([a-z]+)': \{$", multiLine: true)
          .allMatches(text)
          .map((match) => match[1]!)
          .toList();
    }
    expect(screens, {
      // No route of the module can start the app.
      for (final name in [
        'update_required with localization',
        'update_required',
      ])
        name: 'package:my_app/core/app/fallback_start_screen.dart: '
            'screen.FallbackStartScreen',
      // The start screen of home.
      for (final name in _everyModule)
        name: 'package:my_app/features/home/home_screen.dart: '
            'screen.HomeScreen',
    });
    expect(languages, {
      'update_required with localization': ['en', 'uk'],
      'update_required': ['en'],
      for (final app in _everyModule) app: ['en', 'uk'],
    });
    final english = test.generatedFiles!(
      apps.singleWhere((app) => app.name == 'update_required'),
      'my_app',
    )[updateRequiredOfAppFile]!;
    expect(
      english,
      contains(
        "  'en': {\n"
        "    'title': 'Update required',\n"
        "    'body': 'This version of the app is no longer supported. Update "
        "the app to keep using it.',\n"
        "    'update': 'Update',\n"
        "    'later': 'Not now',\n"
        "    'storeFailed': 'Couldn\\'t open the store.',\n"
        '  },\n',
      ),
    );
  });

  test(
      'the test of the onboarding gets each text of the module by its name, '
      'in each language of the app in the order of the localization role, '
      'in English where the module has no translation, and in English alone '
      'in an app without the role', () {
    final test = named('onboarding');
    String textsOf({List<String>? languages}) => test.generatedFiles!(
          MatrixApp(
            'texts',
            const [ModuleId('onboarding')],
            hook: RoleHookRequest(
              data: const [],
              presentRoles: {
                routerRole,
                if (languages != null) localizationRole,
              },
              context: ContractHarness.defaultContext,
              choices: {
                if (languages != null)
                  localizationRole: LocalizationChoice(languages),
              },
            ),
          ),
          'my_app',
        )[onboardingTextsFile]!;
    const english = "    'welcome': 'Welcome! We are glad you are here.',\n"
        "    'heardFrom': 'How did you hear about us?',\n"
        "    'heardFromStore': 'In the store',\n"
        "    'heardFromFriend': 'From a friend',\n"
        "    'heardFromSocial': 'On social media',\n"
        "    'heardFromSearch': 'In a search',\n"
        "    'heardFromOther': 'Somewhere else',\n"
        "    'readyTitle': 'You are all set',\n"
        "    'ready': 'Enjoy the app.',\n"
        "    'place': 'Page #page of #count',\n"
        "    'skip': 'Skip',\n"
        "    'next': 'Next',\n"
        "    'done': 'Get started',\n";

    // The names are those that the tests of the module in an app look each
    // text up by: a new text of the module needs a look there.
    final localized = textsOf(languages: ['uk', 'en', 'de']);
    final (:index, :errors) =
        DartFileIndexer.parse(onboardingTextsFile, localized);
    expect(errors, isEmpty);
    expect(index.imports, isEmpty);
    expect(
      index.declarations.map((declaration) => declaration.name),
      ['onboardingTexts'],
    );
    expect(
      localized,
      endsWith(
        'const Map<String, Map<String, String>> onboardingTexts = {\n'
        "  'uk': {\n"
        "    'welcome': 'Вітаємо! Раді, що ви з нами.',\n"
        "    'heardFrom': 'Звідки ви про нас дізналися?',\n"
        "    'heardFromStore': 'У магазині застосунків',\n"
        "    'heardFromFriend': 'Від друзів',\n"
        "    'heardFromSocial': 'У соцмережах',\n"
        "    'heardFromSearch': 'Через пошук',\n"
        "    'heardFromOther': 'Деінде',\n"
        "    'readyTitle': 'Усе готово',\n"
        "    'ready': 'Приємного користування!',\n"
        "    'place': 'Сторінка #page з #count',\n"
        "    'skip': 'Пропустити',\n"
        "    'next': 'Далі',\n"
        "    'done': 'Почати',\n"
        '  },\n'
        "  'en': {\n"
        '$english'
        '  },\n'
        // The module has no German texts.
        "  'de': {\n"
        '$english'
        '  },\n'
        '};\n',
      ),
    );
    expect(_languagesOf(localized), ['uk', 'en', 'de']);

    expect(
      textsOf(),
      endsWith(
        'const Map<String, Map<String, String>> onboardingTexts = {\n'
        "  'en': {\n"
        '$english'
        '  },\n'
        '};\n',
      ),
    );
  });

  test(
      'the test of the sign-in applies to the apps with the module, '
      'whatever else they have, in every mode of the auth role, declares '
      'the mocks that sign a test account up through the session of the '
      'app for the tests of every module of those apps, has no probe, and '
      'expects the screen that the router role chose for the app to start '
      'on, or the fallback screen of the app entry, and the texts of the '
      'module in each language of the app', () {
    final test = named('sign_in');
    final applies = apps.where(test.appliesTo).toList();

    expect(
      [for (final app in applies) app.name],
      [
        for (final app in apps)
          if (app.modules.contains(const ModuleId('sign_in'))) app.name,
      ],
    );
    expect(
      [for (final app in applies) app.name],
      [..._signIn, ..._everyModule],
    );
    // The files of the test are the same in every mode, which the app has
    // as a constant, and the matrix has an app with the module in each:
    // the mode is the choice of the auth role for the app.
    expect(
      {
        for (final app in applies)
          authRole.modeIn(authRole.hookInput(app.hook!)).name,
      },
      {'required', 'guest', 'anonymous'},
    );
    expect(test.devDependencies, isEmpty);
    expect(test.values, isNull);
    // Nobody can sign in on a device, and the walk of the routes shows the
    // screens there.
    expect(test.startProbe, isNull);
    expect(test.mocks!.path, 'test/sign_in_mocks.dart');
    expect(test.mocks!.function, 'signUpTestAccount');
    final mocks = DartFileIndexer.index(
      test.mocks!.path,
      File(p.joinAll([test.directory, ...test.mocks!.path.split('/')]))
          .readAsStringSync(),
    );
    final function = mocks.declarations
        .singleWhere((declaration) => declaration.name == test.mocks!.function);
    expect(function.kind, DeclarationKind.function);
    expect(function.parameters, isEmpty);
    // The account goes through the session of the app, so the mocks know
    // no provider of the auth role: they call signUp() of the session, and
    // import no other file of the app than that of the role.
    expect(
      [
        for (final call in mocks.invocations)
          if (call.enclosingDeclaration == test.mocks!.function) call.name,
      ],
      containsAll(['signUp', 'unawaited']),
    );
    final sessionFile = AuthRole.sessionFile.substring('lib/'.length);
    expect(
      [
        for (final import in mocks.imports)
          if (import.uri.startsWith('package:')) import.uri,
      ],
      ['package:{{app_name}}/$sessionFile'],
    );

    final screens = <String, String>{};
    final others = <String, String>{};
    final settings = <String>{};
    final destinations = <String, String>{};
    final languages = <String, List<String>>{};
    for (final app in applies) {
      final files = test.generatedFiles!(app, 'my_app');
      expect(files.keys, [signInOfAppFile], reason: app.name);
      final text = files[signInOfAppFile]!;
      languages[app.name] = _languagesOf(text);
      final (:index, :errors) = DartFileIndexer.parse(signInOfAppFile, text);
      expect(errors, isEmpty, reason: app.name);
      expect(
        index.declarations.map((declaration) => declaration.name),
        [
          'startScreen',
          'otherPages',
          'settingsLocation',
          'settingsScreen',
          'settingsInMainNavigation',
          'accountEntry',
          'signInTexts',
        ],
        reason: app.name,
      );
      // The settings screen, as the settings screen role finds it in the
      // app, and the entry that the module gave the role, each from its
      // file with a prefix of its own.
      final input = settingsScreenRole.hookInput(app.hook!);
      final screen = settingsScreenRole.screenIn(input)!;
      final entry = settingsScreenRole
          .entriesIn(input)
          .singleWhere((entry) => entry.widget.name == 'AccountSetting')
          .widget;
      expect(
        {
          for (final import in index.imports)
            if (import.prefix case 'settings' || 'entry')
              import.prefix: import.uri,
        },
        {
          'entry': entry.import!.resolveUri('my_app'),
          'settings': screen.route.screen.import.resolveUri('my_app'),
        },
        reason: app.name,
      );
      destinations[app.name] = RegExp(
        r'^const bool settingsInMainNavigation = (\w+);$',
        multiLine: true,
      ).firstMatch(text)![1]!;
      settings.add(
        [
          for (final name in [
            'AppLocation settingsLocation',
            'Type settingsScreen',
            'Type accountEntry',
          ])
            RegExp('^const $name = (.+);\$', multiLine: true)
                .firstMatch(text)![1],
        ].join(', '),
      );
      final import =
          index.imports.singleWhere((import) => import.prefix == 'screen');
      screens[app.name] = '${import.uri}: '
          '${RegExp(r'const Type startScreen = (\S+);').firstMatch(text)![1]}';
      others[app.name] =
          RegExp(r'\(location: (\w+)\(\), screen: other\.(\w+)\)')
              .allMatches(text)
              .map((match) => '${match[1]} ${match[2]}')
              .join(', ');
    }
    // Another page of the app for a user to be on: the settings screen,
    // which every app with the module has. The other routes are the screen
    // that an app with every module starts on, those in the flows of the
    // guards, and the screen of the account, which asks for an account.
    expect(others, {
      for (final name in [..._signIn, ..._everyModule])
        name: 'SettingsSettingsLocation SettingsScreen',
    });
    // The settings screen and the entry of the account are the same in
    // every app of the matrix, whose settings screen is that of one module.
    const everywhere = 'SettingsSettingsLocation(), settings.SettingsScreen, '
        'entry.AccountSetting';
    expect(settings, {everywhere});
    // The settings screen is a destination of the main navigation in the
    // apps with every module, which have a layout, and in no app of the
    // module alone: there the tests open it over another page.
    expect(destinations, {
      for (final name in _signIn) name: 'false',
      for (final name in _everyModule) name: 'true',
    });
    expect(screens, {
      // No route can start the app, since those of the sign-in cannot.
      for (final name in _signIn)
        name: 'package:my_app/core/app/fallback_start_screen.dart: '
            'screen.FallbackStartScreen',
      // The start screen of home.
      for (final name in _everyModule)
        name: 'package:my_app/features/home/home_screen.dart: '
            'screen.HomeScreen',
    });
    expect(languages, {
      for (final name in _signIn)
        name: name.endsWith('with localization') ? ['en', 'uk'] : ['en'],
      for (final app in _everyModule) app: ['en', 'uk'],
    });
  });

  test(
      'the test of the sign-in gets each text of the module by its name, '
      'in each language of the app in the order of the localization role, '
      'in English where the module has no translation, and in English alone '
      'in an app without the role; its files look up only texts of the '
      'module, and have a text for every reason of a failure', () {
    final test = named('sign_in');
    // The settings screen of a module of the test, and the entry that the
    // sign-in module gives it.
    const options = ModuleOrigin(ModuleId('options'));
    final entry = settingsScreenRole
        .data(
          const SettingsEntry(
            widget: TypeRef(
              'AccountSetting',
              import: ImportRef.app('features/sign_in/account_setting.dart'),
            ),
          ),
        )
        .withOrigin(const ModuleOrigin(ModuleId('sign_in')));
    final screen = [
      routerRole
          .data(
            const RoutesData([
              Route(
                '/options',
                name: 'options',
                screen: ScreenRef(
                  'OptionsScreen',
                  import: ImportRef.app('features/options/options_screen.dart'),
                ),
              ),
            ]),
          )
          .withOrigin(options),
      settingsScreenRole
          .data(const SettingsScreenRoute('options'))
          .withOrigin(options),
    ];
    String textsOf({
      List<String>? languages,
      List<RoleData<Object>>? entries,
    }) =>
        test.generatedFiles!(
          MatrixApp(
            'texts',
            const [ModuleId('sign_in')],
            hook: RoleHookRequest(
              data: [
                ...screen,
                ...entries ?? [entry],
              ],
              presentRoles: {
                routerRole,
                settingsScreenRole,
                if (languages != null) localizationRole,
              },
              context: ContractHarness.defaultContext,
              choices: {
                if (languages != null)
                  localizationRole: LocalizationChoice(languages),
              },
            ),
          ),
          'my_app',
        )[signInOfAppFile]!;
    // The texts of a language in the file, each by its name.
    Map<String, String> textsIn(String file, String language) {
      final start = file.indexOf("  '$language': {\n");
      expect(start, isNonNegative, reason: language);
      final entries = file.substring(start, file.indexOf('  },\n', start));
      return {
        for (final entry in RegExp(r"^    '(\w+)': (.+),$", multiLine: true)
            .allMatches(entries))
          entry[1]!: entry[2]!,
      };
    }

    final names = [for (final text in SignInModule.texts.texts) text.name];
    final localized = textsOf(languages: ['uk', 'en', 'de']);
    expect(_languagesOf(localized), ['uk', 'en', 'de']);
    expect(
      localized,
      contains('const Map<String, Map<String, String>> signInTexts = {\n'),
    );
    final english = textsIn(localized, 'en');
    expect(english.keys, names);
    expect(textsIn(localized, 'uk').keys, names);
    expect(english['title'], "'Sign in'");
    expect(textsIn(localized, 'uk')['title'], "'Вхід'");
    expect(
      english['failureCredentials'],
      "'The email or the password is wrong.'",
    );
    // The module has no German texts.
    expect(textsIn(localized, 'de'), english);
    final plain = textsOf();
    expect(_languagesOf(plain), ['en']);
    expect(textsIn(plain, 'en'), english);
    // The settings screen of the module of the test, and the entry of the
    // account among those of other modules: the one that the sign-in module
    // gave the role.
    final other = settingsScreenRole
        .data(
          const SettingsEntry(
            widget: TypeRef(
              'FeedSetting',
              import: ImportRef.app('features/options/feed_setting.dart'),
            ),
          ),
        )
        .withOrigin(options);
    expect(
      textsOf(entries: [other, entry, other]),
      allOf(
        contains(
          "import 'package:my_app/features/sign_in/account_setting.dart' "
          'as entry;\n',
        ),
        contains(
          "import 'package:my_app/features/options/options_screen.dart' "
          'as settings;\n',
        ),
        contains(
          'const AppLocation settingsLocation = OptionsOptionsLocation();\n',
        ),
        contains('const Type settingsScreen = settings.OptionsScreen;\n'),
        contains('const Type accountEntry = entry.AccountSetting;\n'),
      ),
    );
    // The test needs that one entry.
    for (final (entries, count) in [
      (<RoleData<Object>>[other], 0),
      ([entry, other, entry], 2),
    ]) {
      expect(
        () => textsOf(entries: entries),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'The module sign_in gives the settings screen of texts $count '
                'entries, rather than the entry of the account alone.',
          ),
        ),
      );
    }

    // The files of the test look each text up by its name, texts['name']
    // or text('name'), and failureTextOf() of app.dart names the text of
    // each reason of a failure: a name that the module does not have would
    // fail only in a running app.
    final looked = <String>{};
    final failures = <String>{};
    for (final file in Directory(test.directory)
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))) {
      final source = file.readAsStringSync();
      looked.addAll([
        for (final use
            in RegExp(r"\btexts?[\[(]'(\w+)'[\])]").allMatches(source))
          use[1]!,
      ]);
      failures.addAll([
        for (final use
            in RegExp(r"AuthFailureReason\.\w+ => '(\w+)',").allMatches(source))
          use[1]!,
      ]);
    }
    expect(looked, isNotEmpty);
    expect(names, containsAll(looked));
    expect(failures, {
      for (final name in names)
        if (name.startsWith('failure')) name,
      // An address that is none has one text, in the form and from the
      // provider.
      'emailInvalid',
    });
  });

  test(
      'the tests of the settings screen role apply to the apps with the '
      'role, and get the location and the type of the screen, and the types '
      'of the entries, from the data of the role', () {
    final settings = named('settings_screen_role');

    expect(
      [
        for (final app in apps)
          if (settings.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.hook!.presentRoles.contains(settingsScreenRole)) app.name,
      ],
    );
    expect(
      [
        for (final app in apps)
          if (settings.appliesTo(app)) app.name,
      ],
      [
        'settings with localization',
        'settings',
        'material_theme with settings_screen, localization',
        'material_theme with settings_screen',
        _lnAll,
        _lnSettingsOnboarding,
        _lnSettingsL10n,
        _lnSettings,
        ..._signIn,
        _rcAll,
        _rcAuthSettings,
        _rcSettingsL10n,
        _rcSettings,
        ..._paywallWith({'settings_screen'}),
        _adAll,
        _adSettings,
        _iarAll,
        _iarSettings,
        _efAll,
        _efSettings,
        ..._everyModule,
      ],
    );
    // They run in a test of the app only, so they have no probe for a
    // check on a device, where the walk of the routes goes to the screen.
    expect(settings.startProbe, isNull);
    // The entries of each app, as the role gives them: none in the app of
    // the settings module alone, whose modules have no setting; the entry
    // of the account and the entry of the subscription, which the sign-in
    // module and the paywall module give the role, in the apps with those
    // modules, before the entries of the templates of the roles;
    // the entry of the theme mode, which the template of the theme role
    // contributes, in the apps with the theme; the setting of the
    // language, which the template of the localization role contributes, in
    // the apps with the localization, after that of the theme, as the
    // modules that provide the two roles are in the list of the CLI; and
    // the entry of the notifications, which the template of the
    // notifications role contributes, in the apps with the notifications;
    // and the entry that restores purchases, which the template of the
    // purchases role contributes, in the apps with the purchases, in the
    // order of the templates of the roles of each app.
    List<SettingsEntry> entriesOf(MatrixApp app) =>
        settingsScreenRole.entriesIn(settingsScreenRole.hookInput(app.hook!));
    expect(
      {
        for (final app in apps.where(settings.appliesTo))
          app.name: [for (final entry in entriesOf(app)) entry.widget.name],
      },
      {
        'settings with localization': ['LanguageSetting'],
        'settings': isEmpty,
        'material_theme with settings_screen, localization': [
          'ThemeModeSetting',
          'LanguageSetting',
        ],
        'material_theme with settings_screen': ['ThemeModeSetting'],
        for (final app in [_rcAll, _rcSettingsL10n])
          app: ['RestorePurchasesSetting', 'LanguageSetting'],
        for (final app in [_rcAuthSettings, _rcSettings])
          app: ['RestorePurchasesSetting'],
        for (final app in [_lnAll, _lnSettingsL10n])
          app: ['NotificationsSetting', 'LanguageSetting'],
        for (final app in [_lnSettingsOnboarding, _lnSettings])
          app: ['NotificationsSetting'],
        for (final app in _localizedSignIn)
          app: ['AccountSetting', 'LanguageSetting'],
        'sign_in (bloc)': ['AccountSetting'],
        'sign_in (riverpod)': ['AccountSetting'],
        // The entry of the subscription, which the paywall module gives
        // the role, before the entries of the templates of the roles.
        for (final app in _paywallWith({'localization', 'settings_screen'}))
          app: [
            'SubscriptionSetting',
            'LanguageSetting',
            'RestorePurchasesSetting',
          ],
        for (final app in _paywallWith(
          {'settings_screen'},
          without: {'localization'},
        ))
          app: ['SubscriptionSetting', 'RestorePurchasesSetting'],
        _adAll: ['PrivacySetting', 'LanguageSetting'],
        _adSettings: ['PrivacySetting'],
        _iarAll: ['ReviewSetting', 'LanguageSetting'],
        _iarSettings: ['ReviewSetting'],
        _efAll: ['FeedbackSetting', 'LanguageSetting'],
        _efSettings: ['FeedbackSetting'],
        for (final app in _everyModule)
          app: [
            'AccountSetting',
            'SubscriptionSetting',
            'ThemeModeSetting',
            'LanguageSetting',
            'NotificationsSetting',
            'RestorePurchasesSetting',
            'PrivacySetting',
            'ReviewSetting',
            'FeedbackSetting',
          ],
      },
    );

    for (final app in apps.where(settings.appliesTo)) {
      final files = settings.generatedFiles!(app, 'my_app');
      expect(files.keys, [settingsScreenFile]);
      final text = files[settingsScreenFile]!;
      final (:index, :errors) = DartFileIndexer.parse(settingsScreenFile, text);
      expect(errors, isEmpty, reason: app.name);
      // The screen of the provider, as the role finds it.
      final screen =
          settingsScreenRole.screenIn(settingsScreenRole.hookInput(app.hook!))!;
      // The file of each entry, with a prefix of its own, in the order of
      // the entries; the imports are sorted.
      final entries = entriesOf(app);
      expect(
        [for (final import in index.imports) '${import.uri} ${import.prefix}'],
        [
          'package:my_app/core/router/navigation.dart null',
          for (final (index, entry) in entries.indexed)
            '${entry.widget.import!.resolveUri('my_app')} entry$index',
          '${screen.route.screen.import.resolveUri('my_app')} screen',
        ]..sort(),
        reason: app.name,
      );
      expect(
        index.declarations.map((declaration) => declaration.name),
        [
          'settingsLocation',
          'settingsScreen',
          'settingsEntries',
          'hiddenSettingsEntries',
        ],
        reason: app.name,
      );
      // An entry that shows only at times, as the entry that opens the page
      // of the app in its store or the entry "Write to us", is among the
      // entries while its function returns true, and among the hidden ones
      // while it returns false. Its function is in the file of its widget,
      // with the same prefix.
      for (final entry in entries) {
        if (entry.showIf case final showIf?) {
          expect(showIf.import, entry.widget.import, reason: app.name);
        }
      }
      final hidden = <String>[];
      for (final (index, entry) in entries.indexed) {
        if (entry.showIf case final showIf?) {
          hidden.add(
            '  if (!entry$index.${showIf.name}()) '
            'entry$index.${entry.widget.name},\n',
          );
        }
      }
      expect(
        text,
        allOf(
          contains(
            'const AppLocation settingsLocation = ${screen.locationClass}();',
          ),
          contains(
            'const Type settingsScreen = '
            'screen.${screen.route.screen.className};',
          ),
          contains(
            'List<Type> get settingsEntries => [\n'
            '${[
              for (final (index, entry) in entries.indexed)
                switch (entry.showIf) {
                  final showIf? => '  if (entry$index.${showIf.name}()) '
                      'entry$index.${entry.widget.name},\n',
                  null => '  entry$index.${entry.widget.name},\n',
                },
            ].join()}'
            '];',
          ),
          contains(
            hidden.isEmpty
                ? 'List<Type> get hiddenSettingsEntries => [];'
                : 'List<Type> get hiddenSettingsEntries => [\n'
                    '${hidden.join()}'
                    '];',
          ),
        ),
        reason: app.name,
      );
    }
  });

  test(
      'the file of the tests of the settings screen role names the widget '
      'of each entry in the order of the role, through an import of its '
      'file with a prefix of its own, and needs the route of the screen', () {
    const routes = RoutesData([
      Route(
        '/',
        name: 'options',
        screen: ScreenRef(
          'OptionsScreen',
          import: ImportRef.app('features/options/options_screen.dart'),
        ),
        children: [
          Route(
            'all',
            name: 'all',
            screen: ScreenRef(
              'AllOptionsScreen',
              import: ImportRef.app('features/options/all_screen.dart'),
            ),
          ),
        ],
      ),
    ]);
    SettingsEntry entry(String widget, String file, {FunctionRef? showIf}) =>
        SettingsEntry(
          widget: TypeRef(widget, import: ImportRef.app(file)),
          showIf: showIf,
        );
    const options = ModuleOrigin(ModuleId('options'));
    const look = ModuleOrigin(ModuleId('look'));
    MatrixApp appOf(List<RoleData<Object>> data) => MatrixApp(
          'options',
          const [ModuleId('options'), ModuleId('look')],
          hook: RoleHookRequest(
            data: data,
            presentRoles: {routerRole, settingsScreenRole},
            context: ContractHarness.defaultContext,
          ),
        );
    // Two entries that show only at times: one whose function is in the
    // file of its widget, and one whose function is in a file of its own.
    const fontShows = FunctionRef(
      'fontSettingShows',
      import: ImportRef.app('core/look/look_shown.dart'),
    );
    const servicesShow = FunctionRef(
      'servicesSettingShows',
      import: ImportRef.app('core/di/services_setting.dart'),
    );
    final entries = [
      for (final (origin, widget, file, showIf) in [
        (look, 'ThemeSetting', 'core/look/look_settings.dart', null),
        (look, 'FontSetting', 'core/look/look_settings.dart', fontShows),
        // A row of the provider itself, in the file of the screen.
        (options, 'ResetOptions', 'features/options/all_screen.dart', null),
        (
          const RoleTemplateOrigin(diRole),
          'ServicesSetting',
          'core/di/services_setting.dart',
          servicesShow,
        ),
      ])
        settingsScreenRole
            .data(entry(widget, file, showIf: showIf))
            .withOrigin(origin),
    ];
    final settings = named('settings_screen_role');

    final text = settings.generatedFiles!(
      appOf([
        routerRole.data(routes).withOrigin(options),
        settingsScreenRole
            .data(const SettingsScreenRoute('all'))
            .withOrigin(options),
        ...entries,
      ]),
      'my_app',
    )[settingsScreenFile]!;

    final (:index, :errors) = DartFileIndexer.parse(settingsScreenFile, text);
    expect(errors, isEmpty);
    // The file of a function has a prefix of its own too, after the file
    // of the widget of its entry.
    expect(
      [for (final import in index.imports) '${import.uri} as ${import.prefix}'],
      [
        'package:my_app/core/di/services_setting.dart as entry2',
        'package:my_app/core/look/look_settings.dart as entry0',
        'package:my_app/core/look/look_shown.dart as entry1',
        'package:my_app/core/router/navigation.dart as null',
        'package:my_app/features/options/all_screen.dart as screen',
      ],
    );
    // The entries that the screen shows and those that it does not are
    // getters, which ask the functions when a test reads them.
    expect(
      text,
      allOf(
        contains('const AppLocation settingsLocation = OptionsAllLocation();'),
        contains('const Type settingsScreen = screen.AllOptionsScreen;'),
        contains(
          'List<Type> get settingsEntries => [\n'
          '  entry0.ThemeSetting,\n'
          '  if (entry1.fontSettingShows()) entry0.FontSetting,\n'
          '  screen.ResetOptions,\n'
          '  if (entry2.servicesSettingShows()) entry2.ServicesSetting,\n'
          '];\n',
        ),
        contains(
          'List<Type> get hiddenSettingsEntries => [\n'
          '  if (!entry1.fontSettingShows()) entry0.FontSetting,\n'
          '  if (!entry2.servicesSettingShows()) entry2.ServicesSetting,\n'
          '];\n',
        ),
      ),
    );

    // An app whose provider names no route of its own is no app of the
    // matrix: the rules of the role report it first.
    expect(
      () => settings.generatedFiles!(
        appOf([routerRole.data(routes).withOrigin(options), ...entries]),
        'my_app',
      ),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'No module of options names a route of its own as the settings '
              'screen.',
        ),
      ),
    );
  });

  test(
      'the test of the theme role applies to the apps with the role, '
      'whichever module provides it, or to those of them that it is given, '
      'and gets the key of the theme mode that the role publishes', () async {
    final theme = named('theme_role');

    expect(
      [
        for (final app in apps)
          if (theme.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.hook!.presentRoles.contains(themeRole)) app.name,
      ],
    );
    expect(
      [
        for (final app in apps)
          if (theme.appliesTo(app)) app.name,
      ],
      [
        'material_theme with settings_screen, localization',
        'material_theme with settings_screen',
        'material_theme with localization',
        'material_theme',
        ..._everyModule,
      ],
    );
    for (final app in apps.where(theme.appliesTo)) {
      expect(
        theme.values!(app),
        {'mode_key': ThemeRole.modeKey},
        reason: app.name,
      );
    }
    expect(theme.generatedFiles, isNull);
    // On a device the mode is the same Dart state as in a test, so the test
    // has no probe for the start check.
    expect(theme.startProbe, isNull);

    // As the fixtures take it, only in the apps with every module.
    final everyModule = await themeRoleAppTest(
      among: (app) => app.everyModuleWith != null,
    );
    expect(
      [
        for (final app in apps)
          if (everyModule.appliesTo(app)) app.name,
      ],
      _everyModule,
    );
  });

  test(
      'the test of the flavor of a running app applies to the apps with every '
      'module, whichever module provides the app entry, or to those of them '
      'that it is given, and gets the flavor of a command without --flavor '
      'from the role, and a probe that a release start of CI tells the flavor '
      'it asked for', () async {
    final flavors = named('flavors');
    bool everyModule(MatrixApp app) => app.everyModuleWith != null;

    expect(
      [
        for (final app in apps)
          if (flavors.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (everyModule(app)) app.name,
      ],
    );
    for (final app in apps.where(flavors.appliesTo)) {
      expect(
        flavors.values!(app),
        {
          'default_flavor': AppEntryRole.defaultFlavor.name,
          'flavor_define': startFlavorDefine,
        },
        reason: app.name,
      );
    }
    expect(
      flavors.startProbe?.path,
      'integration_test/flavors/probe.dart',
    );
    expect(flavors.startProbe?.function, 'probeFlavor');
    expect(flavors.startProbe?.answer, isNull);
    expect(flavors.mocks, isNull);
    expect(flavors.generatedFiles, isNull);

    // The release start of CI builds the flavor that the role names for a
    // release, and tells the probe so.
    final flavor = AppEntryRole.releaseFlavor.name;
    expect(startReleaseBuildArguments, [
      '--flavor',
      flavor,
      '--dart-define=$startFlavorDefine=$flavor',
    ]);

    final none = await flavorsAppTest(among: (app) => false);
    expect(apps.where(none.appliesTo), isEmpty);
    final all = await flavorsAppTest();
    expect(apps.where(all.appliesTo), hasLength(apps.length));
  });

  test(
      'the test of less motion applies to the apps with every module, '
      'whichever module provides the app entry, or to those that it is given, '
      'and needs nothing of the matrix', () async {
    final motion = named('reduced_motion');

    expect(
      [
        for (final app in apps)
          if (motion.appliesTo(app)) app.name,
      ],
      _everyModule,
    );
    expect(motion.values, isNull);
    expect(motion.mocks, isNull);
    expect(motion.generatedFiles, isNull);
    // No code of an app can change the setting of a device.
    expect(motion.startProbe, isNull);

    final none = await reducedMotionAppTest(among: (app) => false);
    expect(apps.where(none.appliesTo), isEmpty);
    final all = await reducedMotionAppTest();
    expect(apps.where(all.appliesTo), hasLength(apps.length));
  });

  test(
      'the test of the entry of the theme mode applies to the apps with the '
      'theme role and the settings screen role, and gets the location of '
      'the settings screen and the type of the entry from the data of the '
      'settings screen role, and the key of the mode', () {
    final setting = named('theme_setting');

    expect(
      [
        for (final app in apps)
          if (setting.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.hook!.presentRoles
              .containsAll([themeRole, settingsScreenRole]))
            app.name,
      ],
    );
    expect(
      [
        for (final app in apps)
          if (setting.appliesTo(app)) app.name,
      ],
      [
        'material_theme with settings_screen, localization',
        'material_theme with settings_screen',
        ..._everyModule,
      ],
    );
    // It opens the settings screen with the location that the matrix writes
    // for it, so it needs no file of the tests of the settings screen role.
    expect(setting.startProbe, isNull);

    for (final app in apps.where(setting.appliesTo)) {
      expect(
        setting.values!(app),
        {'mode_key': ThemeRole.modeKey},
        reason: app.name,
      );
      final files = setting.generatedFiles!(app, 'my_app');
      expect(files.keys, [themeSettingFile]);
      final text = files[themeSettingFile]!;
      final (:index, :errors) = DartFileIndexer.parse(themeSettingFile, text);
      expect(errors, isEmpty, reason: app.name);
      expect(
        [for (final import in index.imports) '${import.uri} ${import.prefix}'],
        [
          'package:my_app/core/router/navigation.dart null',
          'package:my_app/core/theme/theme_mode_setting.dart entry',
        ],
        reason: app.name,
      );
      expect(
        index.declarations.map((declaration) => declaration.name),
        ['settingsLocation', 'themeModeEntry'],
        reason: app.name,
      );
      // The screen of the provider, as the settings screen role finds it.
      final screen =
          settingsScreenRole.screenIn(settingsScreenRole.hookInput(app.hook!))!;
      expect(
        text,
        allOf(
          contains(
            'const AppLocation settingsLocation = ${screen.locationClass}();',
          ),
          contains('const Type themeModeEntry = entry.ThemeModeSetting;'),
        ),
        reason: app.name,
      );
    }
  });

  test(
      'the file of the test of the entry of the theme mode names the entry '
      'that the template of the theme role contributes, among those of the '
      'modules and of other roles, and needs that one entry and the route of '
      'the screen', () {
    const routes = RoutesData([
      Route(
        '/options',
        name: 'options',
        screen: ScreenRef(
          'OptionsScreen',
          import: ImportRef.app('features/options/options_screen.dart'),
        ),
      ),
    ]);
    const options = ModuleOrigin(ModuleId('options'));
    RoleData<Object> entry(
      String widget,
      String file,
      ContributionOrigin origin,
    ) =>
        settingsScreenRole
            .data(
              SettingsEntry(
                widget: TypeRef(widget, import: ImportRef.app(file)),
              ),
            )
            .withOrigin(origin);
    MatrixApp appOf(List<RoleData<Object>> data) => MatrixApp(
          'options',
          const [ModuleId('options')],
          hook: RoleHookRequest(
            data: data,
            presentRoles: {routerRole, settingsScreenRole, themeRole},
            context: ContractHarness.defaultContext,
          ),
        );
    final screen = [
      routerRole.data(routes).withOrigin(options),
      settingsScreenRole
          .data(const SettingsScreenRoute('options'))
          .withOrigin(options),
    ];
    // A setting of a module, of the provider of the theme, such as a colour,
    // and of the template of another role, before and after the entry of
    // the theme mode.
    final others = [
      entry('FeedSetting', 'features/options/feed_setting.dart', options),
      entry(
        'ColourSetting',
        'core/theme/colour_setting.dart',
        const ModuleOrigin(ModuleId('look')),
      ),
    ];
    final ofTheme = entry(
      'ModeSetting',
      'core/theme/mode_setting.dart',
      const RoleTemplateOrigin(themeRole),
    );
    final ofLanguage = entry(
      'LanguageSetting',
      'core/l10n/language_setting.dart',
      const RoleTemplateOrigin(localizationRole),
    );
    final setting = named('theme_setting');
    String fileOf(List<RoleData<Object>> entries) => setting.generatedFiles!(
          appOf([...screen, ...entries]),
          'my_app',
        )[themeSettingFile]!;

    final text = fileOf([...others, ofTheme, ofLanguage]);

    final (:index, :errors) = DartFileIndexer.parse(themeSettingFile, text);
    expect(errors, isEmpty);
    expect(
      [for (final import in index.imports) '${import.uri} as ${import.prefix}'],
      [
        'package:my_app/core/router/navigation.dart as null',
        'package:my_app/core/theme/mode_setting.dart as entry',
      ],
    );
    expect(
      text,
      allOf(
        contains(
          'const AppLocation settingsLocation = OptionsOptionsLocation();',
        ),
        contains('const Type themeModeEntry = entry.ModeSetting;'),
      ),
    );

    // The test taps the modes of one entry: an app in which the template of
    // the theme role gives the settings screen none, or two, is no app of
    // the matrix.
    for (final (entries, count) in [
      ([...others, ofLanguage], 0),
      (
        [
          ofTheme,
          entry(
            'ContrastSetting',
            'core/theme/contrast_setting.dart',
            const RoleTemplateOrigin(themeRole),
          ),
        ],
        2,
      ),
    ]) {
      expect(
        () => fileOf(entries),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'The template of the theme role gives the settings screen of '
                'options $count entries, rather than the entry of the theme '
                'mode alone.',
          ),
        ),
        reason: '$count',
      );
    }
    // Nor is an app whose provider of the settings screen names no route of
    // its own: the rules of the role report it first.
    expect(
      () => setting.generatedFiles!(
        appOf([routerRole.data(routes).withOrigin(options), ofTheme]),
        'my_app',
      ),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'No module of options names a route of its own as the settings '
              'screen.',
        ),
      ),
    );
  });

  test(
      'the test of the settings module applies to the apps with the module, '
      'whatever else they have', () {
    expect(
      [
        for (final app in apps)
          if (named('settings').appliesTo(app)) app.name,
      ],
      [
        'settings with localization',
        'settings',
        'material_theme with settings_screen, localization',
        'material_theme with settings_screen',
        _lnAll,
        _lnSettingsOnboarding,
        _lnSettingsL10n,
        _lnSettings,
        ..._signIn,
        _rcAll,
        _rcAuthSettings,
        _rcSettingsL10n,
        _rcSettings,
        ..._paywallWith({'settings_screen'}),
        _adAll,
        _adSettings,
        _iarAll,
        _iarSettings,
        _efAll,
        _efSettings,
        ..._everyModule,
      ],
    );
  });

  test(
      'the tests of the settings module get the languages of the app, which '
      'is in English alone without the localization role', () {
    final settings = named('settings');
    final withoutRole = [
      for (final app in apps.where(settings.appliesTo))
        if (!app.hook!.presentRoles.contains(localizationRole)) app,
    ];

    expect(
      withoutRole.map((app) => app.name),
      [
        'settings',
        'material_theme with settings_screen',
        _lnSettingsOnboarding,
        _lnSettings,
        'sign_in (bloc)',
        'sign_in (riverpod)',
        _rcAuthSettings,
        _rcSettings,
        ..._paywallWith({'settings_screen'}, without: {'localization'}),
        _adSettings,
        _iarSettings,
        _efSettings,
      ],
    );
    for (final app in withoutRole) {
      final files = settings.generatedFiles!(app, 'my_app');
      expect(files.keys, [settingsLanguagesFile, settingsOfAppFile]);
      final text = files[settingsLanguagesFile]!;
      final (:index, :errors) =
          DartFileIndexer.parse(settingsLanguagesFile, text);
      expect(errors, isEmpty, reason: app.name);
      expect(index.imports, isEmpty, reason: app.name);
      expect(
        index.declarations.map((declaration) => declaration.name),
        ['appLanguages', 'chooseLanguage'],
        reason: app.name,
      );
      expect(
        text,
        allOf(
          contains("const List<String> appLanguages = ['en'];"),
          // Nothing to choose.
          contains('Future<void> chooseLanguage(String language) async {}'),
        ),
        reason: app.name,
      );
    }
  });

  test(
      'the file of the languages of an app with the localization role has '
      'the languages of the role, also when the app is given its languages, '
      'and chooses one through the language that the role keeps for the '
      'app', () async {
    final settings = named('settings');
    // The apps as they are, and with the one language that they are given.
    final (apps: english, :failed) = await _englishMatrix;
    expect(failed, isEmpty);

    for (final (matrix, languages) in [
      // The languages that the title of the module is in.
      (apps, "['en', 'uk']"),
      (english, "['en']"),
    ]) {
      final withRole = [
        for (final app in matrix.where(settings.appliesTo))
          if (app.hook!.presentRoles.contains(localizationRole)) app,
      ];

      expect(
        withRole.map((app) => app.name),
        [
          'settings with localization',
          'material_theme with settings_screen, localization',
          _lnAll,
          _lnSettingsL10n,
          ..._localizedSignIn,
          _rcAll,
          _rcSettingsL10n,
          ..._paywallWith({'localization', 'settings_screen'}),
          _adAll,
          _iarAll,
          _efAll,
          ..._everyModule,
        ],
        reason: languages,
      );
      for (final app in withRole) {
        final reason = '${app.name} in $languages';
        final files = settings.generatedFiles!(app, 'my_app');
        expect(
          files.keys,
          [settingsLanguagesFile, settingsOfAppFile],
          reason: reason,
        );
        final text = files[settingsLanguagesFile]!;
        final (:index, :errors) =
            DartFileIndexer.parse(settingsLanguagesFile, text);
        expect(errors, isEmpty, reason: reason);
        expect(
          [for (final import in index.imports) import.uri],
          ['dart:ui', 'package:my_app/core/l10n/app_locale.dart'],
          reason: reason,
        );
        expect(
          index.declarations.map((declaration) => declaration.name),
          ['appLanguages', 'chooseLanguage'],
          reason: reason,
        );
        expect(
          text,
          allOf(
            contains('const List<String> appLanguages = $languages;'),
            // The future of the role, which completes once the choice is
            // saved.
            contains(
              'Future<void> chooseLanguage(String language) =>\n'
              '    appLocale.choose(Locale(language));',
            ),
          ),
          reason: reason,
        );
      }
    }
  });

  test(
      'the test of the home module applies to the apps with the module, '
      'whatever else they have, with neither mocks nor a probe, and gets '
      'the texts of the screen of the module in each language of the app', () {
    final test = named('home');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.modules.contains(const ModuleId('home'))) app.name,
      ],
    );
    // It tests the module, not a role, and its screen reaches no platform
    // side that another test would have to mock. The walk of the routes
    // goes to its screen on a device.
    expect(test.roles, isEmpty);
    expect(test.devDependencies, isEmpty);
    expect(test.values, isNull);
    expect(test.mocks, isNull);
    expect(test.startProbe, isNull);

    final languages = <String, List<String>>{};
    for (final app in apps.where(test.appliesTo)) {
      final files = test.generatedFiles!(app, 'my_app');
      expect(files.keys, [homeTextsFile], reason: app.name);
      languages[app.name] = _languagesOf(files[homeTextsFile]!);
    }
    // The languages of the localization role of the app, which are those
    // of the texts of its modules, and English alone without the role.
    expect(languages, {
      'home with localization': ['en', 'uk'],
      'home': ['en'],
      for (final app in _everyModule) app: ['en', 'uk'],
    });
    for (final app in apps.where(test.appliesTo)) {
      expect(
        languages[app.name],
        app.hook!.presentRoles.contains(localizationRole)
            ? localizationRole.localesIn(
                localizationRole.hookInput(app.hook!),
              )
            : ['en'],
        reason: app.name,
      );
    }
  });

  test(
      'the tests of the settings module get how many entries the screen '
      'has, from the settings screen role of the app, and whether it is a '
      'destination of the main navigation, where code cannot push it, from '
      'the layout role', () {
    final settings = named('settings');

    /// What the file of [app] says: the number of the entries, how many of
    /// them show only while their function returns true, and whether the
    /// screen is a destination.
    (int, int, bool) ofApp(MatrixApp app) {
      final text = settings.generatedFiles!(app, 'my_app')[settingsOfAppFile]!;
      final (:index, :errors) = DartFileIndexer.parse(settingsOfAppFile, text);
      expect(errors, isEmpty, reason: app.name);
      expect(
        index.declarations.map((declaration) => declaration.name),
        ['settingsEntryCount', 'settingsInMainNavigation'],
        reason: app.name,
      );
      final destination = RegExp(
        r'^const bool settingsInMainNavigation = (true|false);$',
        multiLine: true,
      ).firstMatch(text);
      expect(destination, isNotNull, reason: app.name);
      final shows = destination![1] == 'true';
      // Without an entry that shows only at times, the count is a number.
      final count = RegExp(
        r'^int get settingsEntryCount => (\d+);$',
        multiLine: true,
      ).firstMatch(text);
      if (count != null) {
        expect(index.imports, isEmpty, reason: app.name);
        return (int.parse(count[1]!), 0, shows);
      }
      // With one, it is a list of the entries, of which such an entry is
      // there only while its function returns true, through an import of
      // the file of the function with a prefix of its own.
      final listed = RegExp(
        r'^int get settingsEntryCount => \[\n((?:  .*\n)+)\]\.length;$',
        multiLine: true,
      ).firstMatch(text);
      expect(listed, isNotNull, reason: app.name);
      final items = listed![1]!.trimRight().split('\n');
      final conditional = [
        for (final item in items)
          if (item.trimLeft().startsWith('if (')) item,
      ];
      expect(
        index.imports.map((import) => import.prefix).toSet(),
        {
          for (final item in conditional)
            RegExp(r'if \((entry\d+)\.').firstMatch(item)![1],
        },
        reason: app.name,
      );
      return (items.length, conditional.length, shows);
    }

    // The app of the module alone has no entry, so its screen has the note
    // of an app without settings, which the test checks there. The apps
    // with every module have a layout, whose destinations the screen is
    // one of; the other apps of the module have none.
    expect(
      {
        for (final app in apps.where(settings.appliesTo)) app.name: ofApp(app),
      },
      {
        'settings with localization': (1, 0, false),
        'settings': (0, 0, false),
        'material_theme with settings_screen, localization': (2, 0, false),
        'material_theme with settings_screen': (1, 0, false),
        // The entry that restores purchases, and the setting of the
        // language.
        for (final app in [_rcAll, _rcSettingsL10n]) app: (2, 0, false),
        for (final app in [_rcAuthSettings, _rcSettings]) app: (1, 0, false),
        for (final app in [_lnAll, _lnSettingsL10n]) app: (2, 0, false),
        for (final app in [_lnSettingsOnboarding, _lnSettings])
          app: (1, 0, false),
        // The entry of the account, and the setting of the language.
        for (final app in _localizedSignIn) app: (2, 0, false),
        'sign_in (bloc)': (1, 0, false),
        'sign_in (riverpod)': (1, 0, false),
        // The entry of the subscription, the entry that restores purchases,
        // and the setting of the language.
        for (final app in _paywallWith({'localization', 'settings_screen'}))
          app: (3, 0, false),
        for (final app in _paywallWith(
          {'settings_screen'},
          without: {'localization'},
        ))
          app: (2, 0, false),
        // The entry "Privacy", which shows only while the consent framework
        // of the provider of the ads requires the privacy options, and the
        // setting of the language.
        _adAll: (2, 1, false),
        _adSettings: (1, 1, false),
        // The entry that opens the page of the app in its store, which shows
        // only where the app has one, and the setting of the language.
        _iarAll: (2, 1, false),
        _iarSettings: (1, 1, false),
        // The entry "Write to us", which shows only while the provider of
        // the feedback role has what it needs, and the setting of the
        // language.
        _efAll: (2, 1, false),
        _efSettings: (1, 1, false),
        // Nine entries, of which those of the ads role, of the review role
        // and of the feedback role show only at times, on a destination of
        // the layout.
        for (final app in _everyModule) app: (9, 3, true),
      },
    );
    for (final app in apps.where(settings.appliesTo)) {
      final hook = app.hook!;
      final input = settingsScreenRole.hookInput(hook);
      final screen = settingsScreenRole.screenIn(input)!;
      final entries = settingsScreenRole.entriesIn(input);
      expect(
        ofApp(app),
        (
          entries.length,
          entries.where((entry) => entry.showIf != null).length,
          hook.presentRoles.contains(layoutRole) &&
              layoutRole
                  .destinationsIn(layoutRole.hookInput(hook))
                  .any((route) => route.fullName == screen.fullName),
        ),
        reason: app.name,
      );
    }
  });

  test(
      'the tests of the settings module count an entry that shows only at '
      'times while its function returns true, through an import of the file '
      'of the function with a prefix of its own', () {
    const look = ModuleOrigin(ModuleId('look'));
    const routes = RoutesData([
      Route(
        '/',
        name: 'options',
        screen: ScreenRef(
          'OptionsScreen',
          import: ImportRef.app('features/options/options_screen.dart'),
        ),
      ),
    ]);
    const settingsFile = ImportRef.app('core/look/look_settings.dart');
    final app = MatrixApp(
      'options',
      const [ModuleId('options'), ModuleId('look')],
      hook: RoleHookRequest(
        data: [
          routerRole
              .data(routes)
              .withOrigin(const ModuleOrigin(ModuleId('options'))),
          settingsScreenRole
              .data(const SettingsScreenRoute('options'))
              .withOrigin(const ModuleOrigin(ModuleId('options'))),
          for (final entry in const [
            SettingsEntry(
              widget: TypeRef('ThemeSetting', import: settingsFile),
            ),
            SettingsEntry(
              widget: TypeRef('FontSetting', import: settingsFile),
              showIf: FunctionRef(
                'fontSettingShows',
                import: ImportRef.app('core/look/look_shown.dart'),
              ),
            ),
            SettingsEntry(
              widget: TypeRef('SizeSetting', import: settingsFile),
              showIf: FunctionRef('sizeSettingShows', import: settingsFile),
            ),
          ])
            settingsScreenRole.data(entry).withOrigin(look),
        ],
        presentRoles: {routerRole, settingsScreenRole},
        context: ContractHarness.defaultContext,
      ),
    );

    final text =
        named('settings').generatedFiles!(app, 'my_app')[settingsOfAppFile]!;

    final (:index, :errors) = DartFileIndexer.parse(settingsOfAppFile, text);
    expect(errors, isEmpty);
    expect(
      [for (final import in index.imports) '${import.uri} as ${import.prefix}'],
      [
        'package:my_app/core/look/look_settings.dart as entry1',
        'package:my_app/core/look/look_shown.dart as entry0',
      ],
    );
    expect(
      text,
      contains(
        'int get settingsEntryCount => [\n'
        "  'ThemeSetting',\n"
        "  if (entry0.fontSettingShows()) 'FontSetting',\n"
        "  if (entry1.sizeSettingShows()) 'SizeSetting',\n"
        '].length;\n',
      ),
    );
    expect(text, contains('const bool settingsInMainNavigation = false;'));
  });

  test(
      'the test of the home module gets each text of the screen by its name, '
      'in each language of the app in the order of the localization role, '
      'in English where the module has no translation, and in English alone '
      'in an app without the role', () {
    final test = named('home');
    String textsOf({List<String>? languages}) => test.generatedFiles!(
          MatrixApp(
            'texts',
            const [ModuleId('home')],
            hook: RoleHookRequest(
              data: const [],
              presentRoles: {
                routerRole,
                if (languages != null) localizationRole,
              },
              context: ContractHarness.defaultContext,
              choices: {
                if (languages != null)
                  localizationRole: LocalizationChoice(languages),
              },
            ),
          ),
          'my_app',
        )[homeTextsFile]!;
    const english = "    'greetingMorning': 'Good morning',\n"
        "    'greetingAfternoon': 'Good afternoon',\n"
        "    'greetingEvening': 'Good evening',\n"
        "    'readyTitle': 'Your app is ready',\n"
        "    'readyText': 'Generated with Say My Frame. Everything you see is "
        "yours to change.',\n"
        "    'nextTitle': 'Next steps',\n"
        "    'stepScreenTitle': 'Make this screen yours',\n"
        "    'stepScreenText': 'Replace this welcome with the first screen of "
        "your app.',\n"
        "    'stepFeatureTitle': 'Add a feature',\n"
        "    'stepFeatureText': 'A feature keeps its screens and routes in a "
        "folder of its own.',\n"
        "    'stepDocsTitle': 'Read the docs',\n"
        "    'stepDocsText': 'Guides for every module, and for writing your "
        "own.',\n"
        "    'copied': 'Copied',\n"
        "    'footer': 'Built with Say My Frame',\n";

    // The names are those that the files of the app test look each text up
    // by, which the tests of the module check.
    final localized = textsOf(languages: ['uk', 'en', 'de']);
    final (:index, :errors) = DartFileIndexer.parse(homeTextsFile, localized);
    expect(errors, isEmpty);
    expect(index.imports, isEmpty);
    expect(
      index.declarations.map((declaration) => declaration.name),
      ['homeTexts'],
    );
    expect(
      localized,
      endsWith(
        'const Map<String, Map<String, String>> homeTexts = {\n'
        "  'uk': {\n"
        "    'greetingMorning': 'Доброго ранку',\n"
        "    'greetingAfternoon': 'Добрий день',\n"
        "    'greetingEvening': 'Добрий вечір',\n"
        "    'readyTitle': 'Ваш застосунок готовий',\n"
        "    'readyText': 'Згенеровано з Say My Frame. Усе, що ви бачите, "
        "можна змінити.',\n"
        "    'nextTitle': 'Що далі',\n"
        "    'stepScreenTitle': 'Зробіть цей екран своїм',\n"
        "    'stepScreenText': 'Замініть це привітання першим екраном вашого "
        "застосунку.',\n"
        "    'stepFeatureTitle': 'Додайте фічу',\n"
        "    'stepFeatureText': 'Фіча тримає свої екрани й маршрути у власній "
        "теці.',\n"
        "    'stepDocsTitle': 'Почитайте документацію',\n"
        "    'stepDocsText': 'Настанови до кожного модуля і до написання "
        "власного.',\n"
        "    'copied': 'Скопійовано',\n"
        "    'footer': 'Зроблено з Say My Frame',\n"
        '  },\n'
        "  'en': {\n"
        '$english'
        '  },\n'
        // The module has no German texts.
        "  'de': {\n"
        '$english'
        '  },\n'
        '};\n',
      ),
    );
    expect(_languagesOf(localized), ['uk', 'en', 'de']);

    expect(
      textsOf(),
      endsWith(
        'const Map<String, Map<String, String>> homeTexts = {\n'
        "  'en': {\n"
        '$english'
        '  },\n'
        '};\n',
      ),
    );
  });

  test(
      'the test of the screen views expects the screen that the router role '
      'chose for the app to start on', () {
    final screenViews = named('screen_views');

    expect(
      {
        for (final app in apps)
          if (screenViews.appliesTo(app))
            app.name: screenViews.values!(app)['start_screen'],
      },
      {
        // The fallback screen of the app entry, without a route that can
        // start the app.
        'firebase_analytics with di, router': '/',
        'firebase_analytics with router': '/',
        _analyticsOff: '/',
        // The start screen of home.
        for (final app in _everyModule) app: 'home.home',
      },
    );
  });

  test(
      'the tests of the REST role apply to the apps with the role, whichever '
      'module provides it, and that of the session to those with sign-in too, '
      'and the first gives the key of the role a value', () async {
    final roleTest = await restRoleAppTest();
    final sessionTest = await restSessionAppTest();
    // A provider of the test, with the provider of the env role, which the role
    // requires, since the tests select their apps by the role and not by the
    // module of the CLI that provides it.
    const modules = <SmfModule>[
      FlutterCoreModule(),
      DartDefineModule(),
      _SignInOfTest(),
      _RestOfTest(),
    ];
    final (apps: ofRole, :failed) = await matrixOf(modules);
    expect(
      [
        for (final result in failed)
          '${result.contractCase}: ${result.errors.join('; ')}',
      ],
      isEmpty,
    );
    final key = RestRole.baseAddressKey.name;
    final withRole = [
      for (final app in ofRole)
        if (app.modules.contains(_RestOfTest.id)) app,
    ];

    expect(p.basename(roleTest.directory), 'rest_role');
    expect(Directory(roleTest.directory).existsSync(), isTrue);
    expect(p.basename(sessionTest.directory), 'rest_session');
    expect(Directory(sessionTest.directory).existsSync(), isTrue);
    expect(roleTest.roles, {restRole});
    expect(sessionTest.roles, {restRole});
    expect(roleTest.mocks, isNull);
    expect(roleTest.startProbe!.function, 'probeRest');
    expect(sessionTest.startProbe, isNull);
    expect(withRole, isNotEmpty);
    expect(
      [
        for (final app in ofRole)
          (
            app.name,
            roleTest.appliesTo(app),
            sessionTest.appliesTo(app),
          ),
      ],
      [
        for (final app in ofRole)
          (
            app.name,
            app.modules.contains(_RestOfTest.id),
            app.modules.contains(_RestOfTest.id) &&
                app.modules.contains(_SignInOfTest.id),
          ),
      ],
    );
    expect(
      withRole.where(sessionTest.appliesTo),
      isNotEmpty,
      reason: 'The role uses the auth role, so a provider has an app with it.',
    );
    for (final app in withRole) {
      expect(
        roleTest.envValues!(app),
        {key: roleTest.values!(app)['base_address']},
      );
      expect(roleTest.values!(app)['base_key'], key);
    }

    // A matrix chooses among them.
    final none = await restRoleAppTest(among: (_) => false);
    expect(withRole.where(none.appliesTo), isEmpty);
    final noSession = await restSessionAppTest(among: (_) => false);
    expect(withRole.where(noSession.appliesTo), isEmpty);
  });

  test(
      'the tests of the REST role run in the apps of dio and in the apps with '
      'every module, that of the session only with sign-in, and the test of '
      'the module in the apps with the module, with neither mocks nor a probe',
      () {
    final roleTest = named('rest_role');
    final sessionTest = named('rest_session');
    final moduleTest = named('dio');
    List<String> appsOf(MatrixAppTest test) => [
          for (final app in apps)
            if (test.appliesTo(app)) app.name,
        ];

    expect(appsOf(roleTest), ['dio with auth', 'dio', ..._everyModule]);
    expect(appsOf(sessionTest), ['dio with auth', ..._everyModule]);
    expect(appsOf(moduleTest), ['dio with auth', 'dio', ..._everyModule]);
    expect(
      {
        for (final app in apps.where(sessionTest.appliesTo))
          authRole.modeIn(authRole.hookInput(app.hook!)),
      },
      AuthMode.values.toSet(),
    );
    expect(roleTest.startProbe!.function, 'probeRest');
    expect(sessionTest.startProbe, isNull);
    expect(moduleTest.roles, isEmpty, reason: 'It tests one provider.');
    expect(moduleTest.mocks, isNull, reason: 'dio has no platform side.');
    expect(moduleTest.startProbe, isNull);
  });

  test(
      'the test of sentry runs in the apps with the module, with the mocks '
      'that keep the events of Sentry, the default flavor, which is the '
      'environment of the events under flutter test, a DSN that reaches no '
      'server in the apps with a DI container and none in the others, and the '
      'probe whose answer has its exit code for the verdict', () {
    final test = named('sentry');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      ['sentry with di', 'sentry', ..._everyModule],
    );
    expect(test.roles, isEmpty, reason: 'It tests one provider.');
    expect(
      (test.mocks?.path, test.mocks?.function),
      ('test/sentry_mocks.dart', 'mockSentry'),
    );
    expect(
      (
        test.startProbe?.path,
        test.startProbe?.function,
        test.startProbe?.answer,
        test.startProbe?.verdict,
      ),
      (
        'integration_test/sentry/probe.dart',
        'probeSentry',
        'sentry',
        MatrixAnswerVerdict.exitCode,
      ),
    );
    final byName = {
      for (final app in apps.where(test.appliesTo)) app.name: app,
    };
    expect(test.values!(byName['sentry']!), {
      'default_flavor': AppEntryRole.defaultFlavor.name,
    });
    const dsn = 'https://0123456789abcdef0123456789abcdef@o1.ingest.sentry'
        '.invalid/1';
    for (final withDsn in ['sentry with di', 'every module (bloc)']) {
      expect(
        test.envValues!(byName[withDsn]!),
        {'SENTRY_DSN': dsn},
        reason: withDsn,
      );
    }
    expect(test.envValues!(byName['sentry']!), {'SENTRY_DSN': ''});
  });

  test(
      'the test of posthog runs in the apps with the module, with the mocks '
      'of its platform side, the default flavor, which every event of '
      'PostHog has under flutter test, a project token of the tests in the '
      'apps with a DI container and none in the others, the host of the US '
      'Cloud, and the probe whose answer has its exit code for the verdict; '
      'the test of its screens runs in those of them with a router', () {
    final test = named('posthog');
    final screens = named('posthog_screens');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [
        'posthog with di, router',
        'posthog with di',
        'posthog with router',
        'posthog',
        _postHogOff,
        ..._everyModule,
      ],
    );
    expect(
      [
        for (final app in apps)
          if (screens.appliesTo(app)) app.name,
      ],
      [
        'posthog with di, router',
        'posthog with router',
        _postHogOff,
        ..._everyModule,
      ],
    );
    expect(test.roles, isEmpty, reason: 'It tests one provider.');
    expect(
      screens.roles,
      {routerRole},
      reason: 'The router calls the listener of the module.',
    );
    expect(
      (test.mocks?.path, test.mocks?.function),
      ('test/posthog_mocks.dart', 'mockPostHog'),
    );
    expect(screens.mocks, isNull);
    expect(
      (
        test.startProbe?.path,
        test.startProbe?.function,
        test.startProbe?.answer,
        test.startProbe?.verdict,
      ),
      (
        'integration_test/posthog/probe.dart',
        'probePostHog',
        'posthog',
        MatrixAnswerVerdict.exitCode,
      ),
    );
    expect(screens.startProbe, isNull);
    final byName = {
      for (final app in apps.where(test.appliesTo)) app.name: app,
    };
    expect(test.values!(byName['posthog']!), {
      'default_flavor': AppEntryRole.defaultFlavor.name,
    });
    expect(screens.values!(byName['posthog with router']!), {
      'start_screen': '/',
    });
    for (final withToken in [
      'posthog with di, router',
      'posthog with di',
      _postHogOff,
      'every module (bloc)',
    ]) {
      expect(
        test.envValues!(byName[withToken]!),
        {'POSTHOG_PROJECT_TOKEN': 'phc_tests', 'POSTHOG_HOST': ''},
        reason: withToken,
      );
    }
    for (final withoutToken in ['posthog with router', 'posthog']) {
      expect(
        test.envValues!(byName[withoutToken]!),
        {'POSTHOG_PROJECT_TOKEN': '', 'POSTHOG_HOST': ''},
        reason: withoutToken,
      );
    }
  });

  test(
      'the test of the auth role applies to the apps with the role, '
      'whichever module provides it, in each mode of the role, and gets the '
      'mode that the role chose for each: the first one in an app that got '
      'no value of the option of the role', () async {
    final authTest = await authRoleAppTest();
    // No module of the CLI provides the role in the apps of its matrix, so
    // the registry has a provider of the test.
    const modules = <SmfModule>[FlutterCoreModule(), _SignInOfTest()];
    final (apps: ofRole, :failed) = await matrixOf(modules);
    expect(
      [
        for (final result in failed)
          '${result.contractCase}: ${result.errors.join('; ')}',
      ],
      isEmpty,
    );

    expect(p.basename(authTest.directory), 'auth_role');
    expect(Directory(authTest.directory).existsSync(), isTrue);
    expect(authTest.roles, {authRole});
    // The matrix writes no file for it, and it has neither mocks nor a
    // probe for the start check.
    expect(authTest.generatedFiles, isNull);
    expect(authTest.mocks, isNull);
    expect(authTest.startProbe, isNull);
    expect(
      {
        for (final app in ofRole)
          app.name: authTest.appliesTo(app) ? authTest.values!(app) : null,
      },
      {
        // The app entry alone has no sign-in.
        'flutter_core': null,
        // The app of the provider is the app with every module of the
        // registry too. It got no value of the option, so it is in the
        // first mode.
        'sign_in_of_test': {'auth_mode': 'required'},
        'auth by sign_in_of_test --auth-mode=guest': {'auth_mode': 'guest'},
        'auth by sign_in_of_test --auth-mode=anonymous': {
          'auth_mode': 'anonymous',
        },
      },
    );
    for (final app in ofRole) {
      expect(
        app.createArguments('app_1', '/apps').where(
              (argument) => argument.startsWith('--auth-mode'),
            ),
        [
          if (app.modes['auth-mode'] case final mode?) '--auth-mode=$mode',
        ],
        reason: app.name,
      );
    }
    // It selects its apps by the role, and reads the mode from the choice
    // of the role, not from the name or the options of an app.
    final tests = MatrixAppTests([authTest], testedRoles: {authRole});
    expect(tests.roleProblems(modules, ofRole), isEmpty);
    expect(tests.modeProblems(ofRole), isEmpty);
    // In the matrix of the CLI, Firebase Authentication provides the role:
    // the test applies to each of its apps, in the mode of the app.
    expect(
      {
        for (final app in apps)
          if (authTest.appliesTo(app))
            app.name: authTest.values!(app)['auth_mode'],
      },
      {
        for (final name in const [
          // The apps of revenuecat with the auth role, which the purchases
          // role uses.
          _rcAll,
          _rcAuthSettings,
          _rcAuthL10n,
          _rcAuth,
          'firebase_auth with localization, router',
          'firebase_auth with localization',
          'firebase_auth with router',
          'firebase_auth',
          // Google sign-in, Sign in with Apple and the sign-in require the
          // role.
          ..._googleSignIn,
          ..._appleSignIn,
          ..._signIn,
          // The REST role uses the role, and so does the push role.
          'dio with auth',
          'firebase_messaging with auth',
        ])
          name: 'required',
        for (final name in _authModes) name: name.split('--auth-mode=').last,
        for (final name in _everyModule)
          name:
              RegExp('--auth-mode=([a-z]+)').firstMatch(name)?[1] ?? 'required',
      },
    );
    expect(
      [
        for (final app in apps)
          if (authTest.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.hook!.presentRoles.contains(authRole)) app.name,
      ],
    );
  });

  test(
      'the test of the ways to sign in of the auth role applies to the apps '
      'whose modules give the role a way to sign in, whichever modules '
      'provide the role and the ways to sign in, in each mode of the role, '
      'and in the matrix of the CLI to the apps of Google sign-in, of Sign in '
      'with Apple and those with every module', () async {
    final methodsTest = await authMethodsAppTest();
    // A registry with a provider of the test and a way to sign in of the
    // test, so that the test applies to an app whatever the modules of the
    // CLI give the role.
    const modules = <SmfModule>[
      FlutterCoreModule(),
      _SignInOfTest(),
      _WayOfTest(),
    ];
    final (apps: ofRole, :failed) = await matrixOf(modules);
    expect(
      [
        for (final result in failed)
          '${result.contractCase}: ${result.errors.join('; ')}',
      ],
      isEmpty,
    );

    expect(p.basename(methodsTest.directory), 'auth_methods');
    expect(Directory(methodsTest.directory).existsSync(), isTrue);
    expect(methodsTest.roles, {authRole});
    // It reads the ways to sign in from the app, so the matrix writes no
    // file for it, and it has no values, no mocks and no probe for the
    // start check.
    expect(methodsTest.generatedFiles, isNull);
    expect(methodsTest.values, isNull);
    expect(methodsTest.mocks, isNull);
    expect(methodsTest.startProbe, isNull);
    expect(
      {for (final app in ofRole) app.name: methodsTest.appliesTo(app)},
      {
        // The app entry alone has no sign-in.
        'flutter_core': false,
        // The provider alone has the role and no way to sign in.
        'sign_in_of_test': false,
        // The way to sign in requires the role, so its app has the
        // provider, and is the app with every module of the registry too.
        'way_of_test': true,
        'auth by sign_in_of_test --auth-mode=guest': false,
        'auth by sign_in_of_test --auth-mode=anonymous': false,
        'every module --auth-mode=guest': true,
        'every module --auth-mode=anonymous': true,
      },
    );
    // It selects its apps by the role and its data, and reads nothing of
    // the name, the options or the modes of an app.
    final tests = MatrixAppTests([methodsTest], testedRoles: {authRole});
    expect(tests.roleProblems(modules, ofRole), isEmpty);
    expect(tests.modeProblems(ofRole), isEmpty);
    // The CLI registers it too, and its matrix runs it in the apps of the
    // ways to sign in with Google and with Apple, on Firebase
    // Authentication, and in those with every module, which have both, in
    // each mode.
    final registered = named('auth_methods');
    expect(registered.directory, methodsTest.directory);
    expect(registered.roles, methodsTest.roles);
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [..._googleSignIn, ..._appleSignIn, ..._everyModule],
    );
  });

  test(
      'the test of Google sign-in applies to the apps with the module, '
      'whatever else they have, in every mode of the auth role, and declares '
      'the mocks of its platform side for the tests of every module of those '
      'apps, and a probe for the start check that signs nobody in', () {
    final test = named('google_sign_in');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [..._googleSignIn, ..._everyModule],
    );
    // It tests what only this module does, so it names no role: the test
    // of the ways to sign in of the auth role checks what a provider does
    // with the credential.
    expect(test.roles, isEmpty);
    expect(test.values, isNull);
    expect(test.generatedFiles, isNull);
    // The mocks replace the platform implementation of the package, whose
    // class is in its platform interface, which the app has only through
    // the package.
    expect(test.devDependencies, ['google_sign_in_platform_interface']);
    expect(test.mocks!.path, 'test/google_sign_in_mocks.dart');
    expect(test.mocks!.function, 'mockGoogleSignIn');
    expect(
      File(
        p.joinAll([test.directory, ...test.mocks!.path.split('/')]),
      ).existsSync(),
      isTrue,
    );
    // Nobody can sign in on a device, so the probe only reads the setup of
    // the iOS app, and needs no answer of CI.
    expect(
      (
        test.startProbe!.path,
        test.startProbe!.function,
        test.startProbe!.answer,
      ),
      (
        'integration_test/google_sign_in/probe.dart',
        'probeGoogleSignIn',
        null,
      ),
    );
  });

  test(
      'the test of Sign in with Apple applies to the apps with the module, '
      'whatever else they have, in every mode of the auth role, and declares '
      'the mocks of its platform side for the tests of every module of those '
      'apps, with no probe for the start check', () {
    final test = named('apple_sign_in');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [..._appleSignIn, ..._everyModule],
    );
    // It tests what only this module does, so it names no role: the test
    // of the ways to sign in of the auth role checks what a provider does
    // with the credential.
    expect(test.roles, isEmpty);
    expect(test.values, isNull);
    expect(test.generatedFiles, isNull);
    // The mocks answer the method channel of the package, which needs no
    // package of the platform interface.
    expect(test.devDependencies, isEmpty);
    expect(test.mocks!.path, 'test/apple_sign_in_mocks.dart');
    expect(test.mocks!.function, 'mockSignInWithApple');
    expect(
      File(
        p.joinAll([test.directory, ...test.mocks!.path.split('/')]),
      ).existsSync(),
      isTrue,
    );
    // Nobody can sign in on a device.
    expect(test.startProbe, isNull);
  });

  test(
      'the test of the review role applies to the apps with the role, '
      'whichever module provides it, or to those of them that it is given, '
      'and gets the keys of the role and what the ids of the flavors add to '
      'the id of the app', () async {
    MatrixApp appWith(Role role, {List<ModuleId>? everyModuleWith}) =>
        MatrixApp(
          'review',
          const [ModuleId('review')],
          everyModuleWith: everyModuleWith,
          hook: RoleHookRequest(
            data: const [],
            presentRoles: {role, preferencesRole, envRole},
            context: ContractHarness.defaultContext,
          ),
        );
    final test = await reviewRoleAppTest();

    expect(p.basename(test.directory), 'review_role');
    expect(Directory(test.directory).existsSync(), isTrue);
    expect(test.roles, {reviewRole});
    expect(test.appliesTo(appWith(reviewRole)), isTrue);
    expect(test.appliesTo(appWith(notificationsRole)), isFalse);
    // The keys of the role and the suffixes of the flavors that have one, as
    // the roles publish them, the same in every app; the matrix writes no
    // file for the test, which has no mocks either.
    expect(test.values!(appWith(reviewRole)), {
      'launches_key': ReviewRole.launchesKey,
      'first_launch_key': ReviewRole.firstLaunchKey,
      'asked_at_key': ReviewRole.askedAtKey,
      'asked_version_key': ReviewRole.askedVersionKey,
      'flavor_suffixes': '.dev,.staging',
    });
    expect(
      test.values!(appWith(reviewRole))['flavor_suffixes']!.split(','),
      [
        for (final flavor in AppEntryRole.flavors)
          if (flavor != AppEntryRole.releaseFlavor) flavor.idSuffix,
      ],
    );
    expect(test.generatedFiles, isNull);
    expect(test.mocks, isNull);
    // The probe that the start check runs on a device, a file of the test,
    // which asks the script of CI for nothing.
    expect(test.startProbe!.path, 'integration_test/review_role/probe.dart');
    expect(test.startProbe!.function, 'probeReview');
    expect(test.startProbe!.answer, isNull);
    expect(
      File(p.join(test.directory, test.startProbe!.path)).existsSync(),
      isTrue,
    );
    // Every value that its files read is filled in.
    final read = <String>{};
    for (final file in Directory(test.directory)
        .listSync(recursive: true)
        .whereType<File>()) {
      read.addAll([
        for (final use
            in RegExp(r'\{\{(\w+)\}\}').allMatches(file.readAsStringSync()))
          use[1]!,
      ]);
    }
    expect(read, {'app_name', ...test.values!(appWith(reviewRole)).keys});
    // The matrix of the CLI runs it in every app with the role, which
    // in_app_review provides there: the apps of the module, the apps of
    // update_required, which requires the role, and the apps with every
    // module.
    final registered = named('review_role');
    expect(registered.roles, test.roles);
    expect(registered.startProbe!.path, test.startProbe!.path);
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [..._inAppReview, _urL10n, _ur, ..._everyModule],
    );

    // As the fixtures take it, only in the apps with every module.
    final everyModule = await reviewRoleAppTest(
      among: (app) => app.everyModuleWith != null,
    );
    expect(everyModule.appliesTo(appWith(reviewRole)), isFalse);
    expect(
      everyModule.appliesTo(appWith(reviewRole, everyModuleWith: const [])),
      isTrue,
    );
    expect(
      everyModule.appliesTo(
        appWith(notificationsRole, everyModuleWith: const []),
      ),
      isFalse,
    );
  });

  test(
      'the test of the entry that opens the page of the app in its store '
      'applies to the apps with the review role and the settings screen '
      'role, whichever modules provide them, and gets the widget of the entry '
      'and its texts in each language of the app from the data of the roles',
      () async {
    const settingFile = ImportRef.app('core/review/review_setting.dart');
    RoleData<Object> entry(TypeRef widget, ContributionOrigin origin) =>
        settingsScreenRole
            .data(SettingsEntry(widget: widget))
            .withOrigin(origin);
    final ofRole = entry(
      const TypeRef('ReviewSetting', import: settingFile),
      const RoleTemplateOrigin(reviewRole),
    );
    // An entry of a module, whose widget has the same name, and one of the
    // template of another role.
    final others = [
      entry(
        const TypeRef(
          'ReviewSetting',
          import: ImportRef.app('features/shop/review_setting.dart'),
        ),
        const ModuleOrigin(ModuleId('shop')),
      ),
      entry(
        const TypeRef(
          'ThemeModeSetting',
          import: ImportRef.app('core/theme/theme_mode_setting.dart'),
        ),
        const RoleTemplateOrigin(themeRole),
      ),
    ];
    MatrixApp withEntries(
      Set<Role> roles, {
      List<RoleData<Object>>? entries,
      List<String>? languages,
    }) =>
        MatrixApp(
          'review',
          const [ModuleId('review'), ModuleId('screen')],
          hook: RoleHookRequest(
            data: entries ?? [others.first, ofRole, others.last],
            presentRoles: roles,
            context: ContractHarness.defaultContext,
            choices: {
              if (languages != null)
                localizationRole: LocalizationChoice(languages),
            },
          ),
        );
    final test = await reviewSettingAppTest();

    expect(p.basename(test.directory), 'review_setting');
    expect(Directory(test.directory).existsSync(), isTrue);
    // A test of the review role, whose template gives the entry.
    expect(test.roles, {reviewRole});
    // A tap would open the store on a device.
    expect(test.startProbe, isNull);
    expect(test.mocks, isNull);
    expect(test.values, isNull);
    expect(
      test.appliesTo(withEntries({reviewRole, settingsScreenRole})),
      isTrue,
    );
    expect(test.appliesTo(withEntries({reviewRole})), isFalse);
    expect(test.appliesTo(withEntries({settingsScreenRole})), isFalse);
    // The apps of the matrix of the CLI with both roles: the apps of
    // in_app_review with a settings screen, and the apps with every module.
    final registered = named('review_setting');
    expect(registered.roles, test.roles);
    final applies = [
      for (final app in apps)
        if (registered.appliesTo(app)) app.name,
    ];
    expect(applies, [
      for (final app in apps)
        if (app.hook!.presentRoles
            .containsAll({reviewRole, settingsScreenRole}))
          app.name,
    ]);
    expect(applies, [_iarAll, _iarSettings, ..._everyModule]);
    for (final app in apps.where(registered.appliesTo)) {
      // It opens the settings screen with the helper of the tests of the
      // settings screen role, and takes the service of the test from the
      // files of the test of the review role, which apply to each of its
      // apps.
      for (final helper in ['settings_screen_role', 'review_role']) {
        expect(
          named(helper).appliesTo(app),
          isTrue,
          reason: '$helper in ${app.name}',
        );
      }
      final text =
          registered.generatedFiles!(app, 'my_app')[reviewSettingFile]!;
      final (:index, :errors) = DartFileIndexer.parse(reviewSettingFile, text);
      expect(errors, isEmpty, reason: app.name);
      expect(
        [
          for (final import in index.imports)
            '${import.uri} as ${import.prefix}',
        ],
        ['package:my_app/core/review/review_setting.dart as entry'],
        reason: app.name,
      );
    }
    expect('lib/${settingFile.uri}', ReviewRole.settingFile);

    final files = test.generatedFiles!(
      withEntries(
        {reviewRole, settingsScreenRole, localizationRole},
        languages: ['uk', 'en', 'de'],
      ),
      'my_app',
    );
    expect(files.keys, [reviewSettingFile]);
    final text = files[reviewSettingFile]!;
    final (:index, :errors) = DartFileIndexer.parse(reviewSettingFile, text);
    expect(errors, isEmpty);
    // The entry of the template of the role, not that of the module, whose
    // widget has the same name.
    expect(
      [for (final import in index.imports) '${import.uri} as ${import.prefix}'],
      ['package:my_app/core/review/review_setting.dart as entry'],
    );
    expect(
      index.declarations.map((declaration) => declaration.name),
      ['reviewSetting', 'ReviewTexts', 'reviewTexts'],
    );
    expect(text, contains('const Type reviewSetting = entry.ReviewSetting;'));
    // Each language of the app in its order, in English where the texts
    // have no translation.
    const english = r'''
    title: 'Rate the app',
    failed: 'Couldn\'t open the store.',
''';
    expect(
      text,
      contains(
        'const Map<String, ReviewTexts> reviewTexts = {\n'
        "  'uk': (\n"
        "    title: '${ReviewRole.settingTitle.textIn('uk')}',\n"
        "    failed: '${ReviewRole.settingFailed.textIn('uk')}',\n"
        '  ),\n'
        "  'en': (\n"
        '$english'
        '  ),\n'
        "  'de': (\n"
        '$english'
        '  ),\n'
        '};\n',
      ),
    );
    // An app without the localization role is in English alone.
    expect(
      test.generatedFiles!(
        withEntries({reviewRole, settingsScreenRole}),
        'my_app',
      )[reviewSettingFile],
      contains(
        'const Map<String, ReviewTexts> reviewTexts = {\n'
        "  'en': (\n"
        '$english'
        '  ),\n'
        '};\n',
      ),
    );

    // The test taps one entry: an app in which the template of the role
    // gives the settings screen none, or two, is no app of the matrix.
    for (final (entries, count) in [
      (others, 0),
      ([ofRole, ofRole], 2),
    ]) {
      expect(
        () => test.generatedFiles!(
          withEntries({reviewRole, settingsScreenRole}, entries: entries),
          'my_app',
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'The template of the $reviewRole gives the settings screen of '
                'review $count entries, rather than the entry that opens the '
                'page of the app in its store alone.',
          ),
        ),
        reason: '$count',
      );
    }
  });

  test(
      'the test of the notifications role applies to the apps with the role, '
      'whichever module provides it, or to those of them that it is given, '
      'gets the key of the role, and has a probe for the start check',
      () async {
    MatrixApp appWith(Role role, {List<ModuleId>? everyModuleWith}) =>
        MatrixApp(
          'notifications',
          const [ModuleId('notifications')],
          everyModuleWith: everyModuleWith,
          hook: RoleHookRequest(
            data: const [],
            presentRoles: {role, preferencesRole},
            context: ContractHarness.defaultContext,
          ),
        );
    final test = await notificationsRoleAppTest();

    expect(p.basename(test.directory), 'notifications_role');
    expect(Directory(test.directory).existsSync(), isTrue);
    expect(test.roles, {notificationsRole});
    expect(test.appliesTo(appWith(notificationsRole)), isTrue);
    expect(test.appliesTo(appWith(authRole)), isFalse);
    // The key under which the app remembers that it asked, as the role
    // publishes it, the same in every app; the matrix writes no file for
    // the test, which has no mocks either.
    expect(test.values!(appWith(notificationsRole)), {
      'asked_key': NotificationsRole.askedKey,
    });
    expect(test.generatedFiles, isNull);
    expect(test.mocks, isNull);
    // The matrix of the CLI runs it in every app with the role, which
    // local_notifications provides there: the apps of the module with the
    // settings screen, the onboarding screen and the localization, which
    // its role uses, and without each, the apps of Firebase Cloud
    // Messaging, whose push role requires the notifications, and the apps
    // with every module.
    final registered = named('notifications_role');
    expect(registered.roles, test.roles);
    expect(registered.values!(apps.first), test.values!(apps.first));
    expect(registered.startProbe!.path, test.startProbe!.path);
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [
        ..._localNotifications,
        ..._firebaseMessaging,
        ..._everyModule,
      ],
    );
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.hook!.presentRoles.contains(notificationsRole)) app.name,
      ],
    );

    // As the fixtures take it, only in the apps with every module.
    final everyModule = await notificationsRoleAppTest(
      among: (app) => app.everyModuleWith != null,
    );
    expect(everyModule.appliesTo(appWith(notificationsRole)), isFalse);
    expect(
      everyModule.appliesTo(
        appWith(notificationsRole, everyModuleWith: const []),
      ),
      isTrue,
    );
    expect(
      everyModule.appliesTo(appWith(authRole, everyModuleWith: const [])),
      isFalse,
    );

    // Its probe is a function of a file of the test that takes the one that
    // waits until the screen settles, as the start check calls it.
    final probe = test.startProbe!;
    expect(probe.path, 'integration_test/notifications_role/probe.dart');
    final file = File(p.joinAll([test.directory, ...probe.path.split('/')]));
    final (:index, :errors) =
        DartFileIndexer.parse(probe.path, file.readAsStringSync());
    expect(errors, isEmpty);
    final function = index.declarations
        .singleWhere((declaration) => declaration.name == probe.function);
    expect(function.name, 'probeNotifications');
    expect(function.kind, DeclarationKind.function);
    expect(function.type, 'Future<List<String>>');
    expect(
      [
        for (final parameter in function.parameters)
          '${parameter.kind.name} ${parameter.type}',
      ],
      ['requiredPositional Future<void> Function()'],
    );
  });

  test(
      'the test of the entry of the notifications applies to the apps with '
      'the notifications role and the settings screen role, whichever '
      'modules provide them, and gets the widget of the entry and its texts '
      'in each language of the app from the data of the roles', () async {
    const settingFile = ImportRef.app(
      'core/notifications/notifications_setting.dart',
    );
    RoleData<Object> entry(TypeRef widget, ContributionOrigin origin) =>
        settingsScreenRole
            .data(SettingsEntry(widget: widget))
            .withOrigin(origin);
    final ofRole = entry(
      const TypeRef('NotificationsSetting', import: settingFile),
      const RoleTemplateOrigin(notificationsRole),
    );
    // An entry of a module, and one of the template of another role.
    final others = [
      entry(
        const TypeRef(
          'NotificationsSetting',
          import: ImportRef.app('features/feed/notifications_setting.dart'),
        ),
        const ModuleOrigin(ModuleId('feed')),
      ),
      entry(
        const TypeRef(
          'ThemeModeSetting',
          import: ImportRef.app('core/theme/theme_mode_setting.dart'),
        ),
        const RoleTemplateOrigin(themeRole),
      ),
    ];
    MatrixApp appWith(
      Set<Role> roles, {
      List<RoleData<Object>>? entries,
      List<String>? languages,
    }) =>
        MatrixApp(
          'notifications',
          const [ModuleId('notifications'), ModuleId('screen')],
          hook: RoleHookRequest(
            data: entries ?? [others.first, ofRole, others.last],
            presentRoles: {...roles, preferencesRole},
            context: ContractHarness.defaultContext,
            choices: {
              if (languages != null)
                localizationRole: LocalizationChoice(languages),
            },
          ),
        );
    final test = await notificationsSettingAppTest();

    expect(p.basename(test.directory), 'notifications_setting');
    expect(Directory(test.directory).existsSync(), isTrue);
    expect(test.roles, {notificationsRole});
    // A tap would show the question of the system on a device.
    expect(test.startProbe, isNull);
    expect(test.mocks, isNull);
    expect(test.values, isNull);
    expect(
      test.appliesTo(appWith({notificationsRole, settingsScreenRole})),
      isTrue,
    );
    expect(test.appliesTo(appWith({notificationsRole})), isFalse);
    expect(test.appliesTo(appWith({settingsScreenRole})), isFalse);
    // The apps of the matrix of the CLI with both roles: the apps of
    // local_notifications with a settings screen, and the apps with every
    // module.
    final registered = named('notifications_setting');
    expect(registered.roles, test.roles);
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.hook!.presentRoles
              .containsAll({notificationsRole, settingsScreenRole}))
            app.name,
      ],
    );
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [
        _lnAll,
        _lnSettingsOnboarding,
        _lnSettingsL10n,
        _lnSettings,
        ..._everyModule,
      ],
    );
    for (final app in apps.where(registered.appliesTo)) {
      // It opens the settings screen with the helper of the tests of the
      // settings screen role, and takes the service of the test from the
      // files of the test of the notifications role, which apply to each of
      // its apps.
      for (final helper in ['settings_screen_role', 'notifications_role']) {
        expect(
          named(helper).appliesTo(app),
          isTrue,
          reason: '$helper in ${app.name}',
        );
      }
      final text =
          registered.generatedFiles!(app, 'my_app')[notificationsSettingFile]!;
      final (:index, :errors) =
          DartFileIndexer.parse(notificationsSettingFile, text);
      expect(errors, isEmpty, reason: app.name);
      expect(
        [
          for (final import in index.imports)
            '${import.uri} as ${import.prefix}',
        ],
        [
          'package:my_app/core/notifications/notifications_setting.dart as entry',
        ],
        reason: app.name,
      );
    }
    expect('lib/${settingFile.uri}', NotificationsRole.settingFile);

    final files = test.generatedFiles!(
      appWith(
        {notificationsRole, settingsScreenRole, localizationRole},
        languages: ['uk', 'en', 'de'],
      ),
      'my_app',
    );
    expect(files.keys, [notificationsSettingFile]);
    final text = files[notificationsSettingFile]!;
    final (:index, :errors) =
        DartFileIndexer.parse(notificationsSettingFile, text);
    expect(errors, isEmpty);
    // The entry of the template of the role, not that of the module, whose
    // widget has the same name.
    expect(
      [for (final import in index.imports) '${import.uri} as ${import.prefix}'],
      ['package:my_app/core/notifications/notifications_setting.dart as entry'],
    );
    expect(
      index.declarations.map((declaration) => declaration.name),
      ['notificationsSetting', 'SettingTexts', 'settingTexts'],
    );
    expect(
      text,
      contains('const Type notificationsSetting = entry.NotificationsSetting;'),
    );
    // Each language of the app in its order, in English where the texts
    // have no translation.
    expect(
      text,
      contains(
        'const Map<String, SettingTexts> settingTexts = {\n'
        "  'uk': (title: 'Сповіщення', on: 'Увімкнено', off: 'Вимкнено'),\n"
        "  'en': (title: 'Notifications', on: 'On', off: 'Off'),\n"
        "  'de': (title: 'Notifications', on: 'On', off: 'Off'),\n"
        '};\n',
      ),
    );
    // An app without the localization role is in English alone.
    expect(
      test.generatedFiles!(
        appWith({notificationsRole, settingsScreenRole}),
        'my_app',
      )[notificationsSettingFile],
      contains(
        'const Map<String, SettingTexts> settingTexts = {\n'
        "  'en': (title: 'Notifications', on: 'On', off: 'Off'),\n"
        '};\n',
      ),
    );

    // The test taps one entry: an app in which the template of the role
    // gives the settings screen none, or two, is no app of the matrix.
    for (final (entries, count) in [
      (others, 0),
      ([ofRole, ofRole], 2),
    ]) {
      expect(
        () => test.generatedFiles!(
          appWith({notificationsRole, settingsScreenRole}, entries: entries),
          'my_app',
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'The template of the notifications role gives the settings '
                'screen of notifications $count entries, rather than the '
                'entry of the notifications alone.',
          ),
        ),
        reason: '$count',
      );
    }
  });

  test(
      'the test of the step of the notifications applies to the apps with '
      'the notifications role and the onboarding screen role, whichever '
      'modules provide them, or to those of them that it is given, and gets '
      'the condition and the action of the step from the data of the '
      'onboarding screen role', () async {
    const stepFile =
        ImportRef.app('core/notifications/notifications_step.dart');
    RoleData<Object> stepOf(
      ContributionOrigin owner, {
      String name = NotificationsRole.stepName,
      ImportRef shows = stepFile,
      bool withCondition = true,
    }) =>
        onboardingScreenRole
            .data(
              OnboardingStep(
                name: name,
                stage: OnboardingStage.permission,
                icon: const Fragment('Icons.notifications'),
                title: NotificationsRole.stepTitle,
                text: NotificationsRole.stepText,
                action: NotificationsRole.stepAction,
                run: const FunctionRef('allowNotifications', import: stepFile),
                showIf: withCondition
                    ? FunctionRef('notificationsStepShows', import: shows)
                    : null,
              ),
            )
            .withOrigin(owner);
    const ofRole = RoleTemplateOrigin(notificationsRole);
    // A step of the same name of a module, and another step of the
    // template.
    final others = [
      stepOf(const ModuleOrigin(ModuleId('steps'))),
      stepOf(ofRole, name: 'other'),
    ];
    MatrixApp appWith(
      Set<Role> roles, {
      List<RoleData<Object>>? steps,
      List<ModuleId>? everyModuleWith,
    }) =>
        MatrixApp(
          'notifications',
          const [ModuleId('notifications'), ModuleId('onboarding')],
          everyModuleWith: everyModuleWith,
          hook: RoleHookRequest(
            data: steps ?? [others.first, stepOf(ofRole), others.last],
            presentRoles: {...roles, preferencesRole, routerRole},
            context: ContractHarness.defaultContext,
          ),
        );
    final test = await notificationsStepAppTest();

    expect(p.basename(test.directory), 'notifications_step');
    expect(Directory(test.directory).existsSync(), isTrue);
    expect(test.roles, {notificationsRole});
    // No probe calls the action of a step, whose question of the system
    // would stay over the app on a device.
    expect(test.startProbe, isNull);
    expect(test.mocks, isNull);
    expect(test.values, isNull);
    expect(
      test.appliesTo(appWith({notificationsRole, onboardingScreenRole})),
      isTrue,
    );
    expect(test.appliesTo(appWith({notificationsRole})), isFalse);
    expect(test.appliesTo(appWith({onboardingScreenRole})), isFalse);
    // The apps of the matrix of the CLI with both roles: the apps of
    // local_notifications with the onboarding screen, and the apps with
    // every module.
    final registered = named('notifications_step');
    expect(registered.roles, test.roles);
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.hook!.presentRoles
              .containsAll({notificationsRole, onboardingScreenRole}))
            app.name,
      ],
    );
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [
        _lnAll,
        _lnSettingsOnboarding,
        _lnOnboardingL10n,
        _lnOnboarding,
        ..._everyModule,
      ],
    );
    for (final app in apps.where(registered.appliesTo)) {
      // It takes the service of the test from the files of the test of the
      // notifications role, which applies to each of its apps.
      expect(
        named('notifications_role').appliesTo(app),
        isTrue,
        reason: app.name,
      );
      expect(
        registered.generatedFiles!(app, 'my_app')[notificationsStepFile],
        allOf(
          contains(
            "import 'package:my_app/core/notifications/notifications_step.dart' "
            'as step0;\n',
          ),
          contains(
            'const bool Function() stepShows = '
            'step0.notificationsStepShows;\n',
          ),
          contains(
            'const Future<void> Function(BuildContext context) stepAction = '
            'step0.allowNotifications;\n',
          ),
        ),
        reason: app.name,
      );
    }
    expect('lib/${stepFile.uri}', NotificationsRole.stepFile);

    // As the fixtures take it, only in the apps with every module.
    final everyModule = await notificationsStepAppTest(
      among: (app) => app.everyModuleWith != null,
    );
    expect(
      everyModule.appliesTo(appWith({notificationsRole, onboardingScreenRole})),
      isFalse,
    );
    expect(
      everyModule.appliesTo(
        appWith(
          {notificationsRole, onboardingScreenRole},
          everyModuleWith: const [],
        ),
      ),
      isTrue,
    );

    final files = test.generatedFiles!(
      appWith({notificationsRole, onboardingScreenRole}),
      'my_app',
    );
    expect(files.keys, [notificationsStepFile]);
    final (:index, :errors) =
        DartFileIndexer.parse(notificationsStepFile, files.values.single);
    expect(errors, isEmpty);
    expect(
      [for (final import in index.imports) '${import.uri} as ${import.prefix}'],
      [
        'package:flutter/widgets.dart as null',
        'package:my_app/core/notifications/notifications_step.dart as step0',
      ],
    );
    expect(
      index.declarations.map((declaration) => declaration.name),
      ['stepShows', 'stepAction'],
    );
    // The functions in two files, each imported once with a prefix of its
    // own.
    final twoFiles = test.generatedFiles!(
      appWith(
        {notificationsRole, onboardingScreenRole},
        steps: [
          stepOf(
            ofRole,
            shows: const ImportRef.app('core/notifications/condition.dart'),
          ),
        ],
      ),
      'my_app',
    )[notificationsStepFile]!;
    expect(
      DartFileIndexer.parse(notificationsStepFile, twoFiles).errors,
      isEmpty,
    );
    expect(
      twoFiles,
      allOf(
        contains(
          "import 'package:my_app/core/notifications/condition.dart' "
          'as step0;\n'
          "import 'package:my_app/core/notifications/notifications_step.dart' "
          'as step1;\n',
        ),
        contains(
          'const bool Function() stepShows = step0.notificationsStepShows;\n',
        ),
        contains(
          'const Future<void> Function(BuildContext context) stepAction = '
          'step1.allowNotifications;\n',
        ),
      ),
    );

    // The test needs the one step of the template, with its condition.
    for (final (steps, message) in [
      (
        others,
        'The template of the notifications role gives the onboarding of '
            'notifications 0 steps "permission", rather than one.',
      ),
      (
        [stepOf(ofRole), stepOf(ofRole)],
        'The template of the notifications role gives the onboarding of '
            'notifications 2 steps "permission", rather than one.',
      ),
      (
        [stepOf(ofRole, withCondition: false)],
        'The step "permission" that the template of the notifications role '
            'gives the onboarding of notifications has no condition.',
      ),
    ]) {
      expect(
        () => test.generatedFiles!(
          appWith({notificationsRole, onboardingScreenRole}, steps: steps),
          'my_app',
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            message,
          ),
        ),
        reason: message,
      );
    }
  });

  test(
      'the test of the push role applies to the apps with the role, '
      'whichever module provides it, or to those of them that it is given, '
      'gets the owner of the notifications that show messages, and has a '
      'probe for the start check', () async {
    MatrixApp appWith(Role role, {List<ModuleId>? everyModuleWith}) =>
        MatrixApp(
          'push',
          const [ModuleId('push')],
          everyModuleWith: everyModuleWith,
          hook: RoleHookRequest(
            data: const [],
            presentRoles: {role, notificationsRole, preferencesRole},
            context: ContractHarness.defaultContext,
          ),
        );
    final test = await pushRoleAppTest();

    expect(p.basename(test.directory), 'push_role');
    expect(Directory(test.directory).existsSync(), isTrue);
    expect(test.roles, {pushRole});
    expect(test.appliesTo(appWith(pushRole)), isTrue);
    // An app with the notifications role alone has no push messages.
    expect(test.appliesTo(appWith(authRole)), isFalse);
    // The owner of the notifications through which the app shows a
    // message, the id of the role, the same in every app; the matrix writes
    // no file for the test, which has no mocks either.
    expect(test.values!(appWith(pushRole)), {'push_owner': 'push'});
    expect(test.generatedFiles, isNull);
    expect(test.mocks, isNull);
    // The matrix of the CLI runs it in every app with the role, which
    // firebase_messaging provides there: the apps of the module, with the
    // auth role and without it, and the apps with every module.
    final registered = named('push_role');
    expect(registered.roles, test.roles);
    expect(registered.values!(apps.first), test.values!(apps.first));
    expect(registered.startProbe!.path, test.startProbe!.path);
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [..._firebaseMessaging, ..._everyModule],
    );
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.hook!.presentRoles.contains(pushRole)) app.name,
      ],
    );

    // As the fixtures take it, only in the apps with every module.
    final everyModule = await pushRoleAppTest(
      among: (app) => app.everyModuleWith != null,
    );
    expect(everyModule.appliesTo(appWith(pushRole)), isFalse);
    expect(
      everyModule.appliesTo(appWith(pushRole, everyModuleWith: const [])),
      isTrue,
    );
    expect(
      everyModule.appliesTo(appWith(authRole, everyModuleWith: const [])),
      isFalse,
    );

    // Its probe is a function of a file of the test that takes the one that
    // waits until the screen settles, as the start check calls it.
    final probe = test.startProbe!;
    expect(probe.path, 'integration_test/push_role/probe.dart');
    final file = File(p.joinAll([test.directory, ...probe.path.split('/')]));
    final (:index, :errors) =
        DartFileIndexer.parse(probe.path, file.readAsStringSync());
    expect(errors, isEmpty);
    final function = index.declarations
        .singleWhere((declaration) => declaration.name == probe.function);
    expect(function.name, 'probePush');
    expect(function.kind, DeclarationKind.function);
    expect(function.type, 'Future<List<String>>');
    expect(
      [
        for (final parameter in function.parameters)
          '${parameter.kind.name} ${parameter.type}',
      ],
      ['requiredPositional Future<void> Function()'],
    );
  });

  test(
      'the test of the address that follows the session applies to the apps '
      'with the push role and the auth role, whichever modules provide them, '
      'in each mode of the auth role, or to those of them that it is given, '
      'and has neither values, files, mocks nor a probe', () async {
    MatrixApp appWith(Set<Role> roles, {List<ModuleId>? everyModuleWith}) =>
        MatrixApp(
          'push',
          const [ModuleId('push')],
          everyModuleWith: everyModuleWith,
          hook: RoleHookRequest(
            data: const [],
            presentRoles: {...roles, notificationsRole, preferencesRole},
            context: ContractHarness.defaultContext,
          ),
        );
    final test = await pushSessionAppTest();

    expect(p.basename(test.directory), 'push_session');
    expect(Directory(test.directory).existsSync(), isTrue);
    // A test of the push role, whose template follows the session.
    expect(test.roles, {pushRole});
    expect(test.appliesTo(appWith({pushRole, authRole})), isTrue);
    // Without sign-in the address belongs to the device, and without push
    // messages there is no address.
    expect(test.appliesTo(appWith({pushRole})), isFalse);
    expect(test.appliesTo(appWith({authRole})), isFalse);
    // It reads the mode from authMode of the app, so it needs no value, and
    // it uses the helpers of the test of the push role.
    expect(test.values, isNull);
    expect(test.generatedFiles, isNull);
    expect(test.mocks, isNull);
    expect(test.startProbe, isNull);
    // The matrix of the CLI runs it in the app of Firebase Cloud Messaging
    // with the auth role and in the apps with every module, in each mode of
    // the auth role, and the test of the push role, whose helpers it uses,
    // runs in each of them.
    final registered = named('push_session');
    expect(registered.roles, test.roles);
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      ['firebase_messaging with auth', ..._everyModule],
    );
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.hook!.presentRoles.containsAll([pushRole, authRole]))
            app.name,
      ],
    );
    expect(
      apps.where(registered.appliesTo).every(named('push_role').appliesTo),
      isTrue,
    );
    // It comes right after the test of the push role among the tests of
    // the CLI.
    final names = [
      for (final test in appTests.tests) p.basename(test.directory),
    ];
    expect(names.indexOf('push_session'), names.indexOf('push_role') + 1);

    // As the fixtures take it, only in the apps with every module.
    final everyModule = await pushSessionAppTest(
      among: (app) => app.everyModuleWith != null,
    );
    expect(everyModule.appliesTo(appWith({pushRole, authRole})), isFalse);
    expect(
      everyModule.appliesTo(
        appWith({pushRole, authRole}, everyModuleWith: const []),
      ),
      isTrue,
    );
  });

  test(
      'the test of the paywall applies to the apps with the module, whatever '
      'else they have, gives the terms of use an address in .env and the '
      'privacy policy none, '
      'declares the mocks that buy a plan through the purchases of the app '
      'for the tests of every module of those apps, has no probe, and '
      'expects the screen that the app starts on, the settings screen with '
      'the entry of the module where the app has one, and the texts of the '
      'module in each language of the app', () {
    final test = named('paywall');
    final applies = apps.where(test.appliesTo).toList();

    expect(
      [for (final app in applies) app.name],
      [
        for (final app in apps)
          if (app.modules.contains(PaywallModule.id)) app.name,
      ],
    );
    expect(
      [for (final app in applies) app.name],
      [..._paywall, ..._everyModule],
    );
    // The router shows the paywall and closes it, whichever module
    // provides it.
    expect(test.roles, {routerRole});
    expect(test.devDependencies, ['url_launcher_platform_interface']);
    expect(test.values, isNull);
    // The walk of the routes shows the paywall on a device.
    expect(test.startProbe, isNull);
    for (final app in applies) {
      expect(
        test.envValues!(app),
        {
          'PAYWALL_TERMS_URL': 'https://example.com/terms',
          'PAYWALL_PRIVACY_URL': '',
        },
        reason: app.name,
      );
    }
    expect(test.mocks!.path, 'test/paywall_mocks.dart');
    expect(test.mocks!.function, 'grantPremium');
    final mocks = DartFileIndexer.index(
      test.mocks!.path,
      File(p.joinAll([test.directory, ...test.mocks!.path.split('/')]))
          .readAsStringSync(),
    );
    final function = mocks.declarations
        .singleWhere((declaration) => declaration.name == test.mocks!.function);
    expect(function.kind, DeclarationKind.function);
    expect(function.parameters, isEmpty);
    // The purchase goes through the purchases of the app, so the mocks know
    // no provider of the purchases role: they buy the first plan of
    // appPurchases, and import no other file of the app than that of the
    // role.
    expect(
      [
        for (final call in mocks.invocations)
          if (call.enclosingDeclaration == test.mocks!.function) call.name,
      ],
      containsAll(['plans', 'purchase', 'unawaited']),
    );
    final controllerFile =
        PurchasesRole.controllerFile.substring('lib/'.length);
    expect(
      [
        for (final import in mocks.imports)
          if (import.uri.startsWith('package:')) import.uri,
      ],
      ['package:{{app_name}}/$controllerFile'],
    );

    final settings = <String, String>{};
    final screens = <String, String>{};
    final languages = <String, List<String>>{};
    for (final app in applies) {
      final files = test.generatedFiles!(app, 'my_app');
      expect(files.keys, [paywallOfAppFile], reason: app.name);
      final text = files[paywallOfAppFile]!;
      languages[app.name] = _languagesOf(text);
      final (:index, :errors) = DartFileIndexer.parse(paywallOfAppFile, text);
      expect(errors, isEmpty, reason: app.name);
      expect(
        index.declarations.map((declaration) => declaration.name),
        [
          'startScreen',
          'settingsLocation',
          'settingsScreen',
          'settingsInMainNavigation',
          'subscriptionEntry',
          'paywallTexts',
        ],
        reason: app.name,
      );
      settings[app.name] = [
        for (final name in [
          r'AppLocation\? settingsLocation',
          r'Type\? settingsScreen',
          'bool settingsInMainNavigation',
          r'Type\? subscriptionEntry',
        ])
          RegExp('^const $name = (.+);\$', multiLine: true)
              .firstMatch(text)![1],
      ].join(', ');
      final import =
          index.imports.singleWhere((import) => import.prefix == 'screen');
      screens[app.name] = '${import.uri}: '
          '${RegExp(r'const Type startScreen = (\S+);').firstMatch(text)![1]}';
      // The texts of the entry only in an app with a settings screen, and
      // those of the step only in an app with an onboarding.
      expect(
        text.contains("'settingTitle': "),
        app.hook!.presentRoles.contains(settingsScreenRole),
        reason: app.name,
      );
      expect(
        text.contains("'stepTitle': "),
        app.hook!.presentRoles.contains(onboardingScreenRole),
        reason: app.name,
      );
    }
    // The settings screen of the settings module, with the entry of the
    // module, in the apps with a settings screen, a destination of the main
    // navigation of the apps with every module, and nothing in the others.
    const withSettings = 'SettingsSettingsLocation(), '
        'settings.SettingsScreen, %, entry.SubscriptionSetting';
    expect(settings, {
      for (final name in _paywallWith({'settings_screen'}))
        name: withSettings.replaceFirst('%', 'false'),
      for (final name in _paywallWith({}, without: {'settings_screen'}))
        name: 'null, null, false, null',
      for (final name in _everyModule)
        name: withSettings.replaceFirst('%', 'true'),
    });
    // The fallback start screen of the app entry in the apps of the module,
    // which no route starts, and home in the apps with every module.
    expect(screens, {
      for (final name in _paywall)
        name: 'package:my_app/core/app/fallback_start_screen.dart: '
            'screen.FallbackStartScreen',
      for (final name in _everyModule)
        name: 'package:my_app/features/home/home_screen.dart: '
            'screen.HomeScreen',
    });
    expect(languages, {
      for (final name in _paywallWith({'localization'})) name: ['en', 'uk'],
      for (final name in _paywallWith({}, without: {'localization'}))
        name: ['en'],
      for (final name in _everyModule) name: ['en', 'uk'],
    });
    // Each text of the module by its name, in the language of the app.
    final text = test.generatedFiles!(
      apps.singleWhere((app) => app.name == _paywall.first),
      'my_app',
    )[paywallOfAppFile]!;
    expect(
      text,
      allOf(
        contains("    'planYearly': 'Yearly',"),
        contains("    'planYearly': 'Щороку',"),
        contains("    'settingInactive': 'Не активна',"),
        contains("    'stepAction': 'Переглянути плани',"),
      ),
    );
    // An app whose settings screen gives the module no entry, or more than
    // one, has no file of the test.
    expect(
      () => test.generatedFiles!(
        apps.singleWhere((app) => app.name == 'settings'),
        'my_app',
      ),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'The module paywall gives the settings screen of settings 0 '
              'entries, rather than the entry of the subscription alone.',
        ),
      ),
    );
  });

  test(
      'the test of the answers of the onboarding applies to the apps with the '
      'module and the analytics role, whichever modules provide it, where the '
      'test of the onboarding runs too, which are only those with every '
      'module, and has the name of the screen that they start on', () {
    final test = named('onboarding_analytics');
    final applies = apps.where(test.appliesTo).toList();

    expect(
      [for (final app in applies) app.name],
      [
        for (final app in apps)
          if (app.modules.contains(OnboardingModule.id) &&
              app.hook!.presentRoles.contains(analyticsRole))
            app.name,
      ],
    );
    // The module only feeds the role, which adds no app to the matrix.
    expect([for (final app in applies) app.name], _everyModule);
    // It uses the helpers, the texts and the mocks of the test of the
    // onboarding.
    expect(applies.where(named('onboarding').appliesTo), applies);
    // The screen that the app shows once the onboarding is finished, by the
    // name of its route, under which the analytics record it.
    for (final app in applies) {
      expect(test.values!(app), {'start_screen': 'home.home'});
    }
    expect(test.roles, isEmpty);
    expect(test.mocks, isNull);
    expect(test.envValues, isNull);
    expect(test.generatedFiles, isNull);
    expect(test.devDependencies, isEmpty);
    expect(test.startProbe, isNull);
  });

  test(
      'the test of what the paywall tells the analytics applies to the apps '
      'with the module and the analytics role, whichever modules provide the '
      'role, none of which was made for it, and needs nothing of the matrix',
      () {
    final test = named('paywall_analytics');
    final applies = apps.where(test.appliesTo).toList();

    expect(
      [for (final app in applies) app.name],
      [
        for (final app in apps)
          if (app.modules.contains(PaywallModule.id) &&
              app.hook!.presentRoles.contains(analyticsRole))
            app.name,
      ],
    );
    // The module only feeds the role, which adds no app to the matrix.
    expect([for (final app in applies) app.name], _everyModule);
    // It uses the helpers, the texts and the mocks of the test of the
    // paywall.
    expect(applies.where(named('paywall').appliesTo), applies);
    expect(test.roles, isEmpty);
    expect(test.mocks, isNull);
    expect(test.envValues, isNull);
    expect(test.values, isNull);
    expect(test.generatedFiles, isNull);
    expect(test.devDependencies, isEmpty);
    expect(test.startProbe, isNull);
  });

  test(
      'the test of the step of the paywall in the onboarding applies to the '
      'apps with the module and the onboarding screen role, whichever module '
      'provides it, where the test of the paywall runs too, has neither '
      'mocks nor a probe, and gets the onboarding screen from the data of '
      'the role', () {
    final test = named('paywall_step');
    final applies = apps.where(test.appliesTo).toList();

    expect(
      [for (final app in applies) app.name],
      [
        for (final app in apps)
          if (app.modules.contains(PaywallModule.id) &&
              app.hook!.presentRoles.contains(onboardingScreenRole))
            app.name,
      ],
    );
    expect(
      [for (final app in applies) app.name],
      [
        ..._paywallWith({'onboarding_screen'}),
        ..._everyModule,
      ],
    );
    // It uses the helpers, the texts and the mocks of the test of the
    // paywall.
    expect(applies.where(named('paywall').appliesTo), applies);
    expect(test.mocks, isNull);
    expect(test.envValues, isNull);
    expect(test.values, isNull);
    expect(test.devDependencies, isEmpty);
    // Nothing is bought on a device.
    expect(test.startProbe, isNull);
    for (final app in applies) {
      final files = test.generatedFiles!(app, 'my_app');
      expect(files.keys, [paywallStepOnboardingFile], reason: app.name);
      final text = files[paywallStepOnboardingFile]!;
      final (:index, :errors) =
          DartFileIndexer.parse(paywallStepOnboardingFile, text);
      expect(errors, isEmpty, reason: app.name);
      expect(
        index.declarations.map((declaration) => declaration.name),
        ['onboardingScreen', 'newOnboardingScreen'],
        reason: app.name,
      );
      // The screen of the route that the onboarding module names, the
      // provider of the role in the CLI.
      expect(
        index.imports.singleWhere((import) => import.prefix == 'screen').uri,
        'package:my_app/features/onboarding/onboarding_screen.dart',
        reason: app.name,
      );
      expect(
        text,
        allOf(
          contains('const Type onboardingScreen = screen.OnboardingScreen;'),
          contains(
            'Widget newOnboardingScreen() => screen.OnboardingScreen();',
          ),
        ),
        reason: app.name,
      );
    }
    // An app whose modules name no onboarding screen has no file of the
    // test.
    expect(
      () => test.generatedFiles!(
        const MatrixApp(
          'nameless',
          [PaywallModule.id],
          hook: RoleHookRequest(
            data: [],
            presentRoles: {onboardingScreenRole, routerRole},
            context: ContractHarness.defaultContext,
          ),
        ),
        'my_app',
      ),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'No module of nameless names a route of its own as the onboarding '
              'screen.',
        ),
      ),
    );
  });

  test(
      'the test of the look of the paywall applies to the apps with the '
      'module and the remote config role, whichever module provides it, where '
      'the test of the paywall runs too, and gives and needs nothing else', () {
    final test = named('paywall_look');
    final applies = apps.where(test.appliesTo).toList();

    expect(
      [for (final app in applies) app.name],
      [
        for (final app in apps)
          if (app.modules.contains(PaywallModule.id) &&
              app.hook!.presentRoles.contains(remoteConfigRole))
            app.name,
      ],
    );
    expect(
      [for (final app in applies) app.name],
      [
        ..._paywallWith({'remote_config'}),
        ..._everyModule,
      ],
    );
    // The paywall has the look that remote config asks for, whichever module
    // provides it.
    expect(test.roles, {remoteConfigRole});
    // It uses the helpers, the texts and the mocks of the test of the
    // paywall.
    expect(applies.where(named('paywall').appliesTo), applies);
    expect(test.generatedFiles, isNull);
    expect(test.mocks, isNull);
    expect(test.envValues, isNull);
    expect(test.values, isNull);
    expect(test.devDependencies, isEmpty);
    expect(test.startProbe, isNull);
  });

  group('the tests of the purchases role', () {
    MatrixApp appWith(Set<Role> roles, {List<ModuleId>? everyModuleWith}) =>
        MatrixApp(
          'purchases',
          const [ModuleId('purchases')],
          everyModuleWith: everyModuleWith,
          hook: RoleHookRequest(
            data: const [],
            presentRoles: roles,
            context: ContractHarness.defaultContext,
          ),
        );

    test(
        'the test of the role applies to the apps with the role, whichever '
        'module provides it, or to those of them that it is given, and has '
        'a probe for the start check', () async {
      final test = await purchasesRoleAppTest();

      expect(p.basename(test.directory), 'purchases_role');
      expect(Directory(test.directory).existsSync(), isTrue);
      expect(test.roles, {purchasesRole});
      expect(test.appliesTo(appWith({purchasesRole})), isTrue);
      expect(test.appliesTo(appWith({authRole})), isFalse);
      // The matrix fills in nothing, writes no file for the test, and the
      // test has no mocks.
      expect(test.values, isNull);
      expect(test.generatedFiles, isNull);
      expect(test.mocks, isNull);
      // The matrix of the CLI runs it in every app with the role, which
      // revenuecat provides there: the apps of the module and the apps with
      // every module.
      final registered = named('purchases_role');
      expect(registered.roles, test.roles);
      expect(registered.startProbe!.path, test.startProbe!.path);
      expect(
        [
          for (final app in apps)
            if (registered.appliesTo(app)) app.name,
        ],
        [
          _rcAll,
          _rcAuthSettings,
          _rcAuthL10n,
          _rcSettingsL10n,
          _rcAuth,
          _rcSettings,
          _rcL10n,
          _rc,
          ..._paywall,
          ..._everyModule,
        ],
      );

      // As the fixtures take it, only in the apps with every module.
      final everyModule = await purchasesRoleAppTest(
        among: (app) => app.everyModuleWith != null,
      );
      expect(everyModule.appliesTo(appWith({purchasesRole})), isFalse);
      expect(
        everyModule.appliesTo(
          appWith({purchasesRole}, everyModuleWith: const []),
        ),
        isTrue,
      );
      expect(
        everyModule.appliesTo(appWith({authRole}, everyModuleWith: const [])),
        isFalse,
      );

      // Its probe is a function of a file of the test that takes the one
      // that waits until the screen settles, as the start check calls it.
      final probe = test.startProbe!;
      expect(probe.path, 'integration_test/purchases_role/probe.dart');
      final file = File(p.joinAll([test.directory, ...probe.path.split('/')]));
      final (:index, :errors) =
          DartFileIndexer.parse(probe.path, file.readAsStringSync());
      expect(errors, isEmpty);
      final function = index.declarations
          .singleWhere((declaration) => declaration.name == probe.function);
      expect(function.name, 'probePurchases');
      expect(function.kind, DeclarationKind.function);
      expect(function.type, 'Future<List<String>>');
      expect(
        [
          for (final parameter in function.parameters)
            '${parameter.kind.name} ${parameter.type}',
        ],
        ['requiredPositional Future<void> Function()'],
      );
    });

    test(
        'the test of the purchases of the users of the session applies to '
        'the apps with the purchases role and the auth role, whichever '
        'modules provide them, or to those of them that it is given, and '
        'uses the helpers of the test of the role, which applies to each of '
        'them', () async {
      final test = await purchasesSessionAppTest();
      final ofRole = await purchasesRoleAppTest();

      expect(p.basename(test.directory), 'purchases_session');
      expect(Directory(test.directory).existsSync(), isTrue);
      // A test of the purchases role, whose template follows the session.
      expect(test.roles, {purchasesRole});
      final withBoth = appWith({purchasesRole, authRole});
      expect(test.appliesTo(withBoth), isTrue);
      expect(ofRole.appliesTo(withBoth), isTrue);
      expect(test.appliesTo(appWith({purchasesRole})), isFalse);
      expect(test.appliesTo(appWith({authRole})), isFalse);
      // It reads the mode of the app from the app, has no mocks, and no
      // probe: nobody can sign in on a device.
      expect(test.values, isNull);
      expect(test.generatedFiles, isNull);
      expect(test.mocks, isNull);
      expect(test.startProbe, isNull);
      // The matrix of the CLI runs it in the apps of revenuecat with the
      // auth role and in the apps with every module, in each mode of the
      // auth role.
      expect(
        [
          for (final app in apps)
            if (named('purchases_session').appliesTo(app)) app.name,
        ],
        [_rcAll, _rcAuthSettings, _rcAuthL10n, _rcAuth, ..._everyModule],
      );

      final everyModule = await purchasesSessionAppTest(
        among: (app) => app.everyModuleWith != null,
      );
      expect(everyModule.appliesTo(withBoth), isFalse);
      expect(
        everyModule.appliesTo(
          appWith({purchasesRole, authRole}, everyModuleWith: const []),
        ),
        isTrue,
      );
      expect(
        everyModule.appliesTo(
          appWith({purchasesRole}, everyModuleWith: const []),
        ),
        isFalse,
      );
    });

    test(
        'the test of the purchases of the user of the device applies to the '
        'apps with the purchases role and without the auth role, whichever '
        'module provides the purchases, with helpers of its own', () async {
      final test = await purchasesDeviceAppTest();

      expect(p.basename(test.directory), 'purchases_device');
      expect(test.roles, {purchasesRole});
      expect(test.appliesTo(appWith({purchasesRole})), isTrue);
      expect(test.appliesTo(appWith({purchasesRole, authRole})), isFalse);
      expect(test.appliesTo(appWith({authRole})), isFalse);
      expect(test.values, isNull);
      expect(test.generatedFiles, isNull);
      expect(test.mocks, isNull);
      expect(test.startProbe, isNull);
      // The matrix of the CLI runs it in the apps of revenuecat without the
      // auth role.
      expect(
        [
          for (final app in apps)
            if (named('purchases_device').appliesTo(app)) app.name,
        ],
        [_rcSettingsL10n, _rcSettings, _rcL10n, _rc, ..._paywall],
      );
      // It imports no file of another test, which need not run in its apps.
      final files = Directory(test.directory)
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'));
      expect(files, isNotEmpty);
      for (final file in files) {
        expect(
          file.readAsStringSync(),
          isNot(contains("import '../")),
          reason: file.path,
        );
      }
    });

    test(
        'the test of the entry that restores purchases applies to the apps '
        'with the purchases role and the settings screen role, whichever '
        'modules provide them, and gets the widget of the entry and its '
        'texts in each language of the app from the data of the roles',
        () async {
      const settingFile = ImportRef.app(
        'core/purchases/restore_purchases_setting.dart',
      );
      RoleData<Object> entry(TypeRef widget, ContributionOrigin origin) =>
          settingsScreenRole
              .data(SettingsEntry(widget: widget))
              .withOrigin(origin);
      final ofRole = entry(
        const TypeRef('RestorePurchasesSetting', import: settingFile),
        const RoleTemplateOrigin(purchasesRole),
      );
      // An entry of a module, whose widget has the same name, and one of
      // the template of another role.
      final others = [
        entry(
          const TypeRef(
            'RestorePurchasesSetting',
            import:
                ImportRef.app('features/shop/restore_purchases_setting.dart'),
          ),
          const ModuleOrigin(ModuleId('shop')),
        ),
        entry(
          const TypeRef(
            'ThemeModeSetting',
            import: ImportRef.app('core/theme/theme_mode_setting.dart'),
          ),
          const RoleTemplateOrigin(themeRole),
        ),
      ];
      MatrixApp withEntries(
        Set<Role> roles, {
        List<RoleData<Object>>? entries,
        List<String>? languages,
      }) =>
          MatrixApp(
            'purchases',
            const [ModuleId('purchases'), ModuleId('screen')],
            hook: RoleHookRequest(
              data: entries ?? [others.first, ofRole, others.last],
              presentRoles: roles,
              context: ContractHarness.defaultContext,
              choices: {
                if (languages != null)
                  localizationRole: LocalizationChoice(languages),
              },
            ),
          );
      final test = await purchasesSettingAppTest();

      expect(p.basename(test.directory), 'purchases_setting');
      expect(Directory(test.directory).existsSync(), isTrue);
      // A test of the purchases role, whose template gives the entry.
      expect(test.roles, {purchasesRole});
      // A restore could ask for the store account on a device.
      expect(test.startProbe, isNull);
      expect(test.mocks, isNull);
      expect(test.values, isNull);
      expect(
        test.appliesTo(withEntries({purchasesRole, settingsScreenRole})),
        isTrue,
      );
      expect(test.appliesTo(withEntries({purchasesRole})), isFalse);
      expect(test.appliesTo(withEntries({settingsScreenRole})), isFalse);
      // The apps of the matrix of the CLI with both roles: the apps of
      // revenuecat and of the paywall with a settings screen, and the apps
      // with every module.
      final registered = named('purchases_setting');
      expect(registered.roles, test.roles);
      final applies = [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ];
      expect(applies, [
        for (final app in apps)
          if (app.hook!.presentRoles
              .containsAll({purchasesRole, settingsScreenRole}))
            app.name,
      ]);
      expect(applies, [
        _rcAll,
        _rcAuthSettings,
        _rcSettingsL10n,
        _rcSettings,
        ..._paywallWith({'settings_screen'}),
        ..._everyModule,
      ]);
      for (final app in apps.where(registered.appliesTo)) {
        // It opens the settings screen with the helper of the tests of the
        // settings screen role, and takes the service of the test from the
        // files of the test of the purchases role, which apply to each of
        // its apps.
        for (final helper in ['settings_screen_role', 'purchases_role']) {
          expect(
            named(helper).appliesTo(app),
            isTrue,
            reason: '$helper in ${app.name}',
          );
        }
        final text =
            registered.generatedFiles!(app, 'my_app')[purchasesSettingFile]!;
        final (:index, :errors) =
            DartFileIndexer.parse(purchasesSettingFile, text);
        expect(errors, isEmpty, reason: app.name);
        expect(
          [
            for (final import in index.imports)
              '${import.uri} as ${import.prefix}',
          ],
          [
            'package:my_app/core/purchases/restore_purchases_setting.dart as entry',
          ],
          reason: app.name,
        );
      }
      expect('lib/${settingFile.uri}', PurchasesRole.settingFile);

      final files = test.generatedFiles!(
        withEntries(
          {purchasesRole, settingsScreenRole, localizationRole},
          languages: ['uk', 'en', 'de'],
        ),
        'my_app',
      );
      expect(files.keys, [purchasesSettingFile]);
      final text = files[purchasesSettingFile]!;
      final (:index, :errors) =
          DartFileIndexer.parse(purchasesSettingFile, text);
      expect(errors, isEmpty);
      // The entry of the template of the role, not that of the module,
      // whose widget has the same name.
      expect(
        [
          for (final import in index.imports)
            '${import.uri} as ${import.prefix}',
        ],
        [
          'package:my_app/core/purchases/restore_purchases_setting.dart as entry',
        ],
      );
      expect(
        index.declarations.map((declaration) => declaration.name),
        ['restorePurchasesSetting', 'RestoreTexts', 'restoreTexts'],
      );
      expect(
        text,
        contains(
          'const Type restorePurchasesSetting = '
          'entry.RestorePurchasesSetting;',
        ),
      );
      // Each language of the app in its order, in English where the texts
      // have no translation.
      const english = r'''
    title: 'Restore purchases',
    active: 'Your premium access is back.',
    none: 'No purchases to restore.',
    failed: 'Couldn\'t restore purchases. Try again.',
''';
      expect(
        text,
        contains(
          'const Map<String, RestoreTexts> restoreTexts = {\n'
          "  'uk': (\n"
          "    title: 'Відновити покупки',\n"
          "    active: 'Преміум-доступ відновлено.',\n"
          "    none: 'Немає покупок для відновлення.',\n"
          "    failed: 'Не вдалося відновити покупки. Спробуйте ще раз.',\n"
          '  ),\n'
          "  'en': (\n"
          '$english'
          '  ),\n'
          "  'de': (\n"
          '$english'
          '  ),\n'
          '};\n',
        ),
      );
      // An app without the localization role is in English alone.
      expect(
        test.generatedFiles!(
          withEntries({purchasesRole, settingsScreenRole}),
          'my_app',
        )[purchasesSettingFile],
        contains(
          'const Map<String, RestoreTexts> restoreTexts = {\n'
          "  'en': (\n"
          '$english'
          '  ),\n'
          '};\n',
        ),
      );

      // The test taps one entry: an app in which the template of the role
      // gives the settings screen none, or two, is no app of the matrix.
      for (final (entries, count) in [
        (others, 0),
        ([ofRole, ofRole], 2),
      ]) {
        expect(
          () => test.generatedFiles!(
            withEntries(
              {purchasesRole, settingsScreenRole},
              entries: entries,
            ),
            'my_app',
          ),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              'The template of the purchases role gives the settings screen '
                  'of purchases $count entries, rather than the entry that '
                  'restores purchases alone.',
            ),
          ),
          reason: '$count',
        );
      }
    });
  });

  group('the tests of the app icon', () {
    /// An app of the module [module] with [roles], whichever module provides
    /// them.
    MatrixApp appWith(ModuleId module, Set<Role> roles) => MatrixApp(
          'icon',
          [module],
          hook: RoleHookRequest(
            data: const [],
            presentRoles: roles,
            context: ContractHarness.defaultContext,
          ),
        );

    test(
        'the test of the role applies to the apps with the role, whichever '
        'module provides it, and reads the paths of the roles', () {
      final test = named('app_icon_role');

      expect(
        test.appliesTo(appWith(const ModuleId('other'), {appIconRole})),
        isTrue,
      );
      expect(test.appliesTo(appWith(const ModuleId('other'), {})), isFalse);
      expect(test.values!(apps.first), {
        'image_file': AppIconRole.imageFile,
        'foreground_file': AppIconRole.foregroundFile,
        'android_manifest_file': AppEntryRole.androidManifestFile,
        'xcode_project_file': AppEntryRole.xcodeProjectFile,
      });
      expect(test.devDependencies, ['xml']);
      expect(test.mocks, isNull);
      expect(test.startProbe, isNull);
    });

    test('the test of launcher_icons applies to the apps with the module', () {
      final test = named('launcher_icons');

      expect(
        test.appliesTo(appWith(LauncherIconsModule.id, const {appIconRole})),
        isTrue,
      );
      expect(
        test.appliesTo(appWith(const ModuleId('other'), {appIconRole})),
        isFalse,
      );
      expect(test.values!(apps.first), {
        'xcode_project_file': AppEntryRole.xcodeProjectFile,
      });
    });
  });

  group('the test of the env role', () {
    const shopKey = EnvKey(
      'SHOP_PUBLIC_KEY',
      description: 'The public key of the shop',
    );
    const shopUrl = EnvKey('SHOP_TERMS_URL', description: 'The terms');
    const feedUrl = EnvKey('FEED_URL', description: 'The address of the feed');

    /// An app with [roles] whose modules give the env role [keys], each
    /// with its module.
    MatrixApp appWith(
      Set<Role> roles, {
      List<(ModuleId, EnvKey)> keys = const [],
      List<ModuleId>? everyModuleWith,
    }) =>
        MatrixApp(
          'env',
          const [ModuleId('shop')],
          everyModuleWith: everyModuleWith,
          hook: RoleHookRequest(
            data: [
              for (final (module, key) in keys)
                envRole.data(key).withOrigin(ModuleOrigin(module)),
              envRole
                  .data(const EnvToolArguments(['--values=.env']))
                  .withOrigin(const ModuleOrigin(ModuleId('values'))),
            ],
            presentRoles: roles,
            context: ContractHarness.defaultContext,
          ),
        );

    const shop = ModuleId('shop');
    const feed = ModuleId('feed');
    final withKeys = appWith(
      {envRole},
      keys: [(shop, shopKey), (shop, shopUrl), (feed, feedUrl)],
    );

    test(
        'applies to the apps with the role whose modules give it keys, '
        'whichever module provides the role, or to those of them that it is '
        'given, and only reads', () async {
      final test = await envRoleAppTest();

      expect(p.basename(test.directory), 'env_role');
      expect(Directory(test.directory).existsSync(), isTrue);
      expect(test.roles, {envRole});
      expect(test.appliesTo(withKeys), isTrue);
      // An app with the role and no key has no getter to read, and an app
      // without the role has no AppEnv.
      expect(test.appliesTo(appWith({envRole})), isFalse);
      expect(
        test.appliesTo(
          appWith(const {}, keys: [(shop, shopKey)]),
        ),
        isFalse,
      );
      // It gives no value, has no mocks, and no probe: the values of an app
      // on a device are those of its developer.
      expect(test.envValues, isNull);
      expect(test.values, isNull);
      expect(test.mocks, isNull);
      expect(test.startProbe, isNull);
      // The matrix of the CLI runs it in the apps whose roles and modules give
      // the role keys: those of dio, whose role gives the key of its address,
      // of revenuecat, of the paywall, of admob, of sentry and of posthog,
      // whose tests give the keys values in .env, those of in_app_review,
      // whose role gives the key of the App Store ID, those of
      // email_feedback, whose test gives the key of its address a value, and
      // those with every module.
      expect(
        [
          for (final app in apps)
            if (named('env_role').appliesTo(app)) app.name,
        ],
        [
          'dio with auth',
          'dio',
          _rcAll,
          _rcAuthSettings,
          _rcAuthL10n,
          _rcSettingsL10n,
          _rcAuth,
          _rcSettings,
          _rcL10n,
          _rc,
          ..._paywall,
          ..._admob,
          ..._inAppReview,
          ..._emailFeedback,
          _urL10n,
          _ur,
          'sentry with di',
          'sentry',
          'posthog with di, router',
          'posthog with di',
          'posthog with router',
          'posthog',
          _postHogOff,
          ..._everyModule,
        ],
      );

      // As the fixtures take it, only in the apps with every module.
      final everyModule = await envRoleAppTest(
        among: (app) => app.everyModuleWith != null,
      );
      expect(everyModule.appliesTo(withKeys), isFalse);
      expect(
        everyModule.appliesTo(
          appWith(
            {envRole},
            keys: [(shop, shopKey)],
            everyModuleWith: const [],
          ),
        ),
        isTrue,
      );
      expect(
        everyModule.appliesTo(appWith({envRole}, everyModuleWith: const [])),
        isFalse,
      );
    });

    test(
        'gets the file of the values of the app and its keys, each with its '
        'getter of AppEnv, in the order of the role, from the data of the '
        'role', () async {
      final test = await envRoleAppTest();

      final files = test.generatedFiles!(withKeys, 'my_app');

      expect(files.keys, [envKeysFile]);
      final text = files[envKeysFile]!;
      final (:index, :errors) = DartFileIndexer.parse(envKeysFile, text);
      expect(errors, isEmpty);
      expect(
        [for (final import in index.imports) import.uri],
        ['package:my_app/core/env/app_env.dart'],
      );
      expect(
        index.declarations.map((declaration) => declaration.name),
        ['dotEnvFile', 'AppKey', 'appKeys', 'envSupplied'],
      );
      expect(text, contains("const String dotEnvFile = '.env';"));
      expect(text, contains('final bool envSupplied = AppEnv.supplied;'));
      expect(
        text,
        contains(
          'final List<AppKey> appKeys = [\n'
          '  (\n'
          "    name: 'SHOP_PUBLIC_KEY',\n"
          "    getter: 'shopPublicKey',\n"
          '    read: () => AppEnv.shopPublicKey,\n'
          '  ),\n'
          '  (\n'
          "    name: 'SHOP_TERMS_URL',\n"
          "    getter: 'shopTermsUrl',\n"
          '    read: () => AppEnv.shopTermsUrl,\n'
          '  ),\n'
          '  (\n'
          "    name: 'FEED_URL',\n"
          "    getter: 'feedUrl',\n"
          '    read: () => AppEnv.feedUrl,\n'
          '  ),\n'
          '];\n',
        ),
      );
      // The test of the role reads the file of the values from the path of
      // the role, which the matrix writes the values into.
      expect(EnvRole.dotEnvFile, matrixEnv.file);
      // It imports the file that the matrix writes next to it, and no file
      // of the app.
      final testFile = File(
        p.join(test.directory, 'test', 'env_role', 'env_role_test.dart'),
      );
      final parsed = DartFileIndexer.parse(
        'test/env_role/env_role_test.dart',
        testFile.readAsStringSync(),
      );
      expect(parsed.errors, isEmpty);
      expect(
        [for (final import in parsed.index.imports) import.uri],
        ['dart:io', 'package:flutter_test/flutter_test.dart', 'keys.dart'],
      );
      expect(p.posix.basename(envKeysFile), 'keys.dart');
      expect(
        p.posix.dirname(envKeysFile),
        p.posix.dirname('test/env_role/env_role_test.dart'),
      );
    });
  });

  group('the test of the state management role', () {
    const counter = SharedState(
      'counterValue',
      listenable: FunctionRef(
        'counterValueListenable',
        import: ImportRef.app('features/counter/counter.dart'),
      ),
      type: TypeRef('int'),
      description: 'The value of the counter.',
    );

    /// An app with [roles] and the data of the state management role:
    /// [entries], each with its owner, and the bridges of a provider of the
    /// tests.
    MatrixApp appWith(
      Set<Role> roles, {
      List<(ContributionOrigin, SharedState)> entries = const [],
    }) =>
        MatrixApp(
          'state',
          const [ModuleId('counter')],
          hook: RoleHookRequest(
            data: [
              stateManagementRole
                  .data(const _BridgesOfTest())
                  .withOrigin(const ModuleOrigin(ModuleId('state_kit'))),
              for (final (owner, entry) in entries)
                stateManagementRole.data(entry).withOrigin(owner),
            ],
            presentRoles: roles,
            context: ContractHarness.defaultContext,
          ),
        );

    const theme = RoleTemplateOrigin(themeRole);
    const localization = RoleTemplateOrigin(localizationRole);
    const auth = RoleTemplateOrigin(authRole);
    const purchases = RoleTemplateOrigin(purchasesRole);
    const counterModule = ModuleOrigin(ModuleId('counter'));
    // The watcher of the counter, which the provider of the tests gives for
    // the code of a widget that the test of the role passes it.
    const child = '((Object? value) => _shown(seen, value))';
    const watcherOfCounter = '$child(bridges.read(bridges.counterValueBridge))';
    final withEntries = appWith(
      {stateManagementRole, themeRole, localizationRole, authRole},
      entries: [
        (counterModule, counter),
        (theme, ThemeRole.modeState),
        (localization, LocalizationRole.localeState),
        (auth, AuthRole.sessionState),
        (purchases, PurchasesRole.accessState),
      ],
    );

    test(
        'applies to the apps whose modules and roles give the role entries, '
        'whichever modules provide the roles, and has neither mocks nor a '
        'probe', () async {
      final test = await stateManagementRoleAppTest();

      expect(p.basename(test.directory), 'state_management_role');
      expect(Directory(test.directory).existsSync(), isTrue);
      expect(
        test.roles,
        {stateManagementRole, themeRole, localizationRole, authRole},
      );
      expect(test.appliesTo(withEntries), isTrue);
      expect(
        test.appliesTo(
          appWith({stateManagementRole}, entries: [(counterModule, counter)]),
        ),
        isTrue,
      );
      // A state manager without entries renders no bridge, and an entry
      // applies only where the state manager is.
      expect(test.appliesTo(appWith({stateManagementRole})), isFalse);
      expect(
        test.appliesTo(appWith(const {}, entries: [(counterModule, counter)])),
        isFalse,
      );
      // The bridges are Dart, and the start of an app on a device builds the
      // root wrappers of its provider already.
      expect(test.envValues, isNull);
      expect(test.values, isNull);
      expect(test.mocks, isNull);
      expect(test.startProbe, isNull);
      // The matrix of the CLI runs it in the apps with a state manager and a
      // value of a controller: those of the sign-in, with the session, those
      // of the paywall, with the premium access, and those with every
      // module.
      expect(
        [
          for (final app in apps)
            if (named('state_management_role').appliesTo(app)) app.name,
        ],
        [..._signIn, ..._paywall, ..._everyModule],
      );
    });

    test(
        'gets the entries of the app, each with its function and the watcher '
        'that the provider of the role gives, in the order of the role, and '
        'the changes of the values of the roles of the app through their '
        'controllers, and what puts them back', () async {
      final test = await stateManagementRoleAppTest();

      final files = test.generatedFiles!(withEntries, 'my_app');

      expect(files.keys, [stateBridgesFile]);
      final text = files[stateBridgesFile]!;
      final (:index, :errors) = DartFileIndexer.parse(stateBridgesFile, text);
      expect(errors, isEmpty);
      // The library of each function and of each controller once, with a
      // prefix of its own, those of the code of the watchers as the
      // provider gives them, and ThemeMode for the changes of the theme.
      String directive(IndexedImport import) => [
            import.uri,
            if (import.prefix case final prefix?) 'as $prefix',
            if (import.show.isNotEmpty) 'show ${import.show.join(', ')}',
          ].join(' ');
      expect(
        [for (final import in index.imports) directive(import)],
        [
          'package:flutter/foundation.dart show ValueListenable',
          'package:flutter/material.dart show ThemeMode',
          'package:flutter/widgets.dart show SizedBox, Widget',
          'package:my_app/core/auth/app_session.dart as entry3',
          'package:my_app/core/l10n/app_locale.dart as entry2',
          'package:my_app/core/purchases/app_purchases.dart as entry4',
          'package:my_app/core/state/bridges_of_test.dart as bridges',
          'package:my_app/core/theme/theme_mode.dart as entry1',
          'package:my_app/features/counter/counter.dart as entry0',
        ],
      );
      // Flutter 3.50 deprecates the library of ThemeMode, which the apps
      // keep, and the analysis of the app with its tests fails on any issue.
      expect(
        text,
        contains(
          '// ignore: deprecated_member_use\n'
          "import 'package:flutter/material.dart' show ThemeMode;\n",
        ),
      );
      expect(
        index.declarations.map((declaration) => declaration.name),
        [
          'BridgeEntry',
          'bridgeEntries',
          'BridgeChange',
          'bridgeChanges',
          'bridgeRestores',
          '_shown',
        ],
      );
      expect(
        text,
        contains(
          'final List<BridgeEntry> bridgeEntries = [\n'
          '  (\n'
          "    name: 'counterValue',\n"
          '    listenable: entry0.counterValueListenable,\n'
          '    watch: (seen) =>\n'
          '        $watcherOfCounter,\n'
          '  ),\n'
          '  (\n'
          "    name: 'themeMode',\n"
          '    listenable: entry1.themeModeListenable,\n',
        ),
      );
      expect(
        [
          for (final entry in RegExp(r"^    name: '(\w+)',$", multiLine: true)
              .allMatches(text))
            entry[1],
        ],
        [
          'counterValue',
          'themeMode',
          'localizationLocale',
          'authSession',
          'purchasesAccess',
        ],
      );
      // The theme mode, the language and the session change through their
      // controllers, each to a value other than the one before; the premium
      // access and the value of a module do not.
      expect(
        text,
        contains(
          'final List<BridgeChange> bridgeChanges = [\n'
          '  (\n'
          "    entry: 'themeMode',\n"
          "    what: 'choosing the dark theme mode',\n"
          '    change: () => entry1.appThemeMode.choose(ThemeMode.dark),\n'
          '  ),\n'
          '  (\n'
          "    entry: 'themeMode',\n"
          "    what: 'choosing the light theme mode',\n"
          '    change: () => entry1.appThemeMode.choose(ThemeMode.light),\n'
          '  ),\n'
          '  (\n'
          "    entry: 'localizationLocale',\n"
          "    what: 'choosing the last language of the app',\n"
          '    change: () => entry2.appLocale.choose(entry2.appLocales.last),\n'
          '  ),\n'
          '  (\n'
          "    entry: 'localizationLocale',\n"
          "    what: 'following the languages of the device again',\n"
          '    change: () => entry2.appLocale.choose(null),\n'
          '  ),\n'
          '  (\n'
          "    entry: 'authSession',\n"
          "    what: 'signing a new account up',\n"
          '    change: () => entry3.appSession.signUp(\n'
          "      email: 'state-bridges@state-management-tests.example.com',\n"
          "      password: 'State-bridges-2468',\n"
          '    ),\n'
          '  ),\n'
          '];\n',
        ),
      );
      // When the test ends, it puts back the theme mode of the device and
      // the languages of the device; nothing takes the new account away.
      expect(
        text,
        contains(
          'final List<Future<void> Function()> bridgeRestores = [\n'
          '  () => entry1.appThemeMode.choose(ThemeMode.system),\n'
          '  () => entry2.appLocale.choose(null),\n'
          '];\n',
        ),
      );
      // The changes call the controllers in the files of the roles, the
      // same files as the functions of their entries.
      expect(
        [
          for (final file in [
            ThemeRole.themeModeFile,
            LocalizationRole.appLocaleFile,
            AuthRole.sessionFile,
          ])
            file.substring('lib/'.length),
        ],
        [
          ThemeRole.modeState.listenable.import.uri,
          LocalizationRole.localeState.listenable.import.uri,
          AuthRole.sessionState.listenable.import.uri,
        ],
      );

      // An app whose entries have no change has an empty list, which is a
      // constant, and imports nothing for the changes.
      final without = test.generatedFiles!(
        appWith(
          {stateManagementRole},
          entries: [
            (counterModule, counter),
            (purchases, PurchasesRole.accessState),
          ],
        ),
        'my_app',
      )[stateBridgesFile]!;
      expect(DartFileIndexer.parse(stateBridgesFile, without).errors, isEmpty);
      expect(
        without,
        contains('const List<BridgeChange> bridgeChanges = [];\n'),
      );
      expect(
        without,
        contains(
          'const List<Future<void> Function()> bridgeRestores = [];\n',
        ),
      );
      expect(without, isNot(contains('material.dart')));

      // The test imports the file that the matrix writes next to it, and of
      // the files of the app only the one with main(), which every app has.
      final testFile = File(
        p.join(
          test.directory,
          'test',
          'state_management_role',
          'state_bridges_test.dart',
        ),
      );
      final parsed = DartFileIndexer.parse(
        'test/state_management_role/state_bridges_test.dart',
        testFile.readAsStringSync(),
      );
      expect(parsed.errors, isEmpty);
      expect(
        [for (final import in parsed.index.imports) import.uri],
        [
          'package:flutter/foundation.dart',
          'package:flutter/widgets.dart',
          'package:flutter_test/flutter_test.dart',
          'package:{{app_name}}/main.dart',
          'of_app.dart',
        ],
      );
      expect(AppEntryRole.mainFile, 'lib/main.dart');
      expect(p.posix.basename(stateBridgesFile), 'of_app.dart');
      expect(
        p.posix.dirname(stateBridgesFile),
        'test/state_management_role',
      );
    });
  });

  group('the test of the remote config role', () {
    const greeting = RemoteConfigKey.text(
      'shop_greeting',
      defaultValue: "It's open",
      description: 'The greeting of the shop',
    );
    const open = RemoteConfigKey.boolean(
      'shop_open',
      defaultValue: true,
      description: 'Whether the shop is open',
    );
    const limit = RemoteConfigKey.integer(
      'feed_limit',
      defaultValue: 3,
      description: 'How many items the feed shows',
    );
    const ratio = RemoteConfigKey.decimal(
      'feed_ratio',
      defaultValue: 1,
      description: 'The ratio of the feed',
    );

    /// An app with [roles] whose modules give the remote config role
    /// [parameters], each with its module.
    MatrixApp appWith(
      Set<Role> roles, {
      List<(ModuleId, RemoteConfigKey)> parameters = const [],
      List<ModuleId>? everyModuleWith,
    }) =>
        MatrixApp(
          'remote config',
          const [ModuleId('shop')],
          everyModuleWith: everyModuleWith,
          hook: RoleHookRequest(
            data: [
              remoteConfigRole
                  .data(
                    const RemoteConfigImplementation(
                      type: TypeRef(
                        'BackendRemoteConfig',
                        import: ImportRef.app('core/backend/backend.dart'),
                      ),
                      create: FactoryRef(
                        'createBackendRemoteConfig',
                        import: ImportRef.app('core/backend/backend.dart'),
                      ),
                    ),
                  )
                  .withOrigin(const ModuleOrigin(ModuleId('backend'))),
              for (final (module, key) in parameters)
                remoteConfigRole.data(key).withOrigin(ModuleOrigin(module)),
            ],
            presentRoles: roles,
            context: ContractHarness.defaultContext,
          ),
        );

    const shop = ModuleId('shop');
    const feed = ModuleId('feed');
    final withParameters = appWith(
      {remoteConfigRole},
      parameters: [
        (shop, greeting),
        (shop, open),
        (feed, limit),
        (feed, ratio),
      ],
    );

    test(
        'applies to the apps with the role, with parameters and without, '
        'whichever module provides it, or to those of them that it is given: '
        'in the CLI, the apps of the paywall with the role, the app of '
        'firebase_remote_config, the apps of update_required and the apps '
        'with every module', () async {
      final test = await remoteConfigRoleAppTest();

      expect(p.basename(test.directory), 'remote_config_role');
      expect(Directory(test.directory).existsSync(), isTrue);
      expect(test.roles, {remoteConfigRole});
      // The test checks both sides of an app with parameters and of one
      // without, which asks the backend nothing.
      expect(test.appliesTo(withParameters), isTrue);
      expect(test.appliesTo(appWith({remoteConfigRole})), isTrue);
      expect(test.appliesTo(appWith(const {})), isFalse);
      // It gives no value, has no mocks, and no probe: on a device the
      // provider of the app checks itself with a probe of its own module.
      expect(test.envValues, isNull);
      expect(test.values, isNull);
      expect(test.mocks, isNull);
      expect(test.startProbe, isNull);
      expect(
        [
          for (final app in apps)
            if (test.appliesTo(app)) app.name,
        ],
        [
          ..._paywallWith({'remote_config'}),
          'firebase_remote_config',
          _urL10n,
          _ur,
          ..._everyModule,
        ],
      );
      expect(named('remote_config_role').directory, test.directory);
      for (final app in apps) {
        expect(
          named('remote_config_role').appliesTo(app),
          test.appliesTo(app),
          reason: app.name,
        );
      }

      // As the fixtures take it, only in the apps with every module.
      final everyModule = await remoteConfigRoleAppTest(
        among: (app) => app.everyModuleWith != null,
      );
      expect(everyModule.appliesTo(withParameters), isFalse);
      expect(
        everyModule.appliesTo(
          appWith({remoteConfigRole}, everyModuleWith: const []),
        ),
        isTrue,
      );
    });

    test(
        'gets the parameters of the app, each with its type, its default and '
        'its getter, in the order of the role, and the parameter outside the '
        'app of the mocks, from the data of the role', () async {
      final test = await remoteConfigRoleAppTest();

      final files = test.generatedFiles!(withParameters, 'my_app');

      expect(files.keys, [remoteConfigKeysFile]);
      final text = files[remoteConfigKeysFile]!;
      final (:index, :errors) = DartFileIndexer.parse(
        remoteConfigKeysFile,
        text,
      );
      expect(errors, isEmpty);
      expect(
        [for (final import in index.imports) import.uri],
        ['package:my_app/core/remote_config/app_remote_config.dart'],
      );
      expect(
        index.declarations.map((declaration) => declaration.name),
        ['checkParameter', 'AppParameter', 'appParameters'],
      );
      expect(
        text,
        contains(
          "const String checkParameter =\n    'remote_config_role_check';",
        ),
      );
      expect(
        text,
        contains(
          'final List<AppParameter> appParameters = [\n'
          '  (\n'
          "    name: 'shop_greeting',\n"
          "    type: 'text',\n"
          "    defaultValue: 'It\\'s open',\n"
          '    read: (values) => values.shopGreeting,\n'
          '  ),\n'
          '  (\n'
          "    name: 'shop_open',\n"
          "    type: 'boolean',\n"
          '    defaultValue: true,\n'
          '    read: (values) => values.shopOpen,\n'
          '  ),\n'
          '  (\n'
          "    name: 'feed_limit',\n"
          "    type: 'integer',\n"
          '    defaultValue: 3,\n'
          '    read: (values) => values.feedLimit,\n'
          '  ),\n'
          '  (\n'
          "    name: 'feed_ratio',\n"
          "    type: 'decimal',\n"
          '    defaultValue: 1.0,\n'
          '    read: (values) => values.feedRatio,\n'
          '  ),\n'
          '];\n',
        ),
      );
      expect(RemoteConfigRole.checkParameter, 'remote_config_role_check');

      // An app without parameters has an empty list, which is a constant.
      final without = test.generatedFiles!(
        appWith({remoteConfigRole}),
        'my_app',
      )[remoteConfigKeysFile]!;
      expect(
        DartFileIndexer.parse(remoteConfigKeysFile, without).errors,
        isEmpty,
      );
      expect(
        without,
        contains('const List<AppParameter> appParameters = [];\n'),
      );

      // Its tests import the file that the matrix writes next to them.
      for (final name in [
        'controller_test.dart',
        'provider_test.dart',
        'next_start_test.dart',
        'remote_config_role.dart',
      ]) {
        final source = File(
          p.join(test.directory, 'test', 'remote_config_role', name),
        ).readAsStringSync();
        expect(source, contains("import 'keys.dart';"), reason: name);
      }
      expect(p.posix.basename(remoteConfigKeysFile), 'keys.dart');
      expect(p.posix.dirname(remoteConfigKeysFile), 'test/remote_config_role');
    });
  });

  test(
      'the test of the feedback role applies to the apps with the role, '
      'whichever module provides it, or to those of them that it is given; '
      'the matrix of the CLI runs it in every app with the role', () async {
    MatrixApp appWith(Set<Role> roles, {List<ModuleId>? everyModuleWith}) =>
        MatrixApp(
          'feedback',
          const [ModuleId('mail')],
          everyModuleWith: everyModuleWith,
          hook: RoleHookRequest(
            data: const [],
            presentRoles: roles,
            context: ContractHarness.defaultContext,
          ),
        );
    final test = await feedbackRoleAppTest();

    expect(p.basename(test.directory), 'feedback_role');
    expect(Directory(test.directory).existsSync(), isTrue);
    expect(test.roles, {feedbackRole});
    expect(test.appliesTo(appWith({feedbackRole})), isTrue);
    expect(
      test.appliesTo(appWith({feedbackRole, settingsScreenRole})),
      isTrue,
    );
    expect(test.appliesTo(appWith({settingsScreenRole})), isFalse);
    // It gives no value, writes no file, and has no mocks and no probe: an
    // open on a device would leave the app.
    expect(test.envValues, isNull);
    expect(test.values, isNull);
    expect(test.generatedFiles, isNull);
    expect(test.mocks, isNull);
    expect(test.startProbe, isNull);
    // The matrix of the CLI runs it in every app with the role, which
    // email_feedback provides there: the apps of the module and the apps
    // with every module.
    final registered = named('feedback_role');
    expect(registered.roles, test.roles);
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [
        for (final app in apps)
          if (app.hook!.presentRoles.contains(feedbackRole)) app.name,
      ],
    );
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [..._emailFeedback, ..._everyModule],
    );
    // Each of its two test files starts the app once, since the start-up of
    // an app may not run twice: one for appFeedback over a service of the
    // test, and one for the service of the provider.
    expect(
      {
        for (final file
            in Directory(p.join(test.directory, 'test', 'feedback_role'))
                .listSync())
          p.basename(file.path),
      },
      {'feedback_role.dart', 'controller_test.dart', 'feedback_role_test.dart'},
    );

    // As the fixtures take it, only in the apps with every module.
    final everyModule = await feedbackRoleAppTest(
      among: (app) => app.everyModuleWith != null,
    );
    expect(everyModule.appliesTo(appWith({feedbackRole})), isFalse);
    expect(
      everyModule.appliesTo(
        appWith({feedbackRole}, everyModuleWith: const []),
      ),
      isTrue,
    );
    expect(
      everyModule.appliesTo(appWith(const {}, everyModuleWith: const [])),
      isFalse,
    );
  });

  test(
      'the test of the entry "Write to us" applies to the apps with the '
      'feedback role and the settings screen role, whichever modules provide '
      'them, and gets the widget of the entry and its title in each language '
      'of the app from the data of the roles', () async {
    const settingFile = ImportRef.app('core/feedback/feedback_setting.dart');
    RoleData<Object> entry(TypeRef widget, ContributionOrigin origin) =>
        settingsScreenRole
            .data(SettingsEntry(widget: widget))
            .withOrigin(origin);
    final ofRole = entry(
      const TypeRef('FeedbackSetting', import: settingFile),
      const RoleTemplateOrigin(feedbackRole),
    );
    // An entry of a module, whose widget has the same name, and one of the
    // template of another role.
    final others = [
      entry(
        const TypeRef(
          'FeedbackSetting',
          import: ImportRef.app('features/help/feedback_setting.dart'),
        ),
        const ModuleOrigin(ModuleId('help')),
      ),
      entry(
        const TypeRef(
          'ThemeModeSetting',
          import: ImportRef.app('core/theme/theme_mode_setting.dart'),
        ),
        const RoleTemplateOrigin(themeRole),
      ),
    ];
    MatrixApp withEntries(
      Set<Role> roles, {
      List<RoleData<Object>>? entries,
      List<String>? languages,
    }) =>
        MatrixApp(
          'feedback',
          const [ModuleId('mail'), ModuleId('screen')],
          hook: RoleHookRequest(
            data: entries ?? [others.first, ofRole, others.last],
            presentRoles: roles,
            context: ContractHarness.defaultContext,
            choices: {
              if (languages != null)
                localizationRole: LocalizationChoice(languages),
            },
          ),
        );
    final test = await feedbackSettingAppTest();

    expect(p.basename(test.directory), 'feedback_setting');
    expect(Directory(test.directory).existsSync(), isTrue);
    // A test of the feedback role, whose template gives the entry.
    expect(test.roles, {feedbackRole});
    // A tap would leave the app on a device.
    expect(test.startProbe, isNull);
    expect(test.mocks, isNull);
    expect(test.values, isNull);
    expect(test.envValues, isNull);
    expect(
      test.appliesTo(withEntries({feedbackRole, settingsScreenRole})),
      isTrue,
    );
    expect(test.appliesTo(withEntries({feedbackRole})), isFalse);
    expect(test.appliesTo(withEntries({settingsScreenRole})), isFalse);
    // The apps of the matrix of the CLI with both roles: the apps of
    // email_feedback with a settings screen, and the apps with every module.
    final registered = named('feedback_setting');
    expect(registered.roles, test.roles);
    final applies = [
      for (final app in apps)
        if (registered.appliesTo(app)) app.name,
    ];
    expect(applies, [
      for (final app in apps)
        if (app.hook!.presentRoles
            .containsAll({feedbackRole, settingsScreenRole}))
          app.name,
    ]);
    expect(applies, [_efAll, _efSettings, ..._everyModule]);
    for (final app in apps.where(registered.appliesTo)) {
      // It opens the settings screen with the helper of the tests of the
      // settings screen role, and takes the service of the test from the
      // files of the test of the feedback role, which apply to each of its
      // apps.
      for (final helper in ['settings_screen_role', 'feedback_role']) {
        expect(
          named(helper).appliesTo(app),
          isTrue,
          reason: '$helper in ${app.name}',
        );
      }
      final text =
          registered.generatedFiles!(app, 'my_app')[feedbackSettingFile]!;
      final (:index, :errors) = DartFileIndexer.parse(
        feedbackSettingFile,
        text,
      );
      expect(errors, isEmpty, reason: app.name);
      expect(
        [
          for (final import in index.imports)
            '${import.uri} as ${import.prefix}',
        ],
        ['package:my_app/core/feedback/feedback_setting.dart as entry'],
        reason: app.name,
      );
    }
    expect('lib/${settingFile.uri}', FeedbackRole.settingFile);

    final files = test.generatedFiles!(
      withEntries(
        {feedbackRole, settingsScreenRole, localizationRole},
        languages: ['uk', 'en', 'de'],
      ),
      'my_app',
    );
    expect(files.keys, [feedbackSettingFile]);
    final text = files[feedbackSettingFile]!;
    final (:index, :errors) = DartFileIndexer.parse(feedbackSettingFile, text);
    expect(errors, isEmpty);
    // The entry of the template of the role, not that of the module, whose
    // widget has the same name.
    expect(
      [for (final import in index.imports) '${import.uri} as ${import.prefix}'],
      ['package:my_app/core/feedback/feedback_setting.dart as entry'],
    );
    expect(
      index.declarations.map((declaration) => declaration.name),
      ['feedbackSetting', 'feedbackTitles'],
    );
    expect(
      text,
      contains('const Type feedbackSetting = entry.FeedbackSetting;'),
    );
    // Each language of the app in its order, in English where the title has
    // no translation.
    expect(
      text,
      contains(
        'const Map<String, String> feedbackTitles = {\n'
        "  'uk': '${FeedbackRole.settingTitle.textIn('uk')}',\n"
        "  'en': 'Write to us',\n"
        "  'de': 'Write to us',\n"
        '};\n',
      ),
    );
    // An app without the localization role is in English alone.
    expect(
      test.generatedFiles!(
        withEntries({feedbackRole, settingsScreenRole}),
        'my_app',
      )[feedbackSettingFile],
      contains(
        'const Map<String, String> feedbackTitles = {\n'
        "  'en': 'Write to us',\n"
        '};\n',
      ),
    );

    // The test taps one entry: an app in which the template of the role
    // gives the settings screen none, or two, is no app of the matrix.
    for (final (entries, count) in [
      (others, 0),
      ([ofRole, ofRole], 2),
    ]) {
      expect(
        () => test.generatedFiles!(
          withEntries({feedbackRole, settingsScreenRole}, entries: entries),
          'my_app',
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'The template of the $feedbackRole gives the settings screen of '
                'feedback $count entries, rather than the entry "Write to us" '
                'alone.',
          ),
        ),
        reason: '$count',
      );
    }
  });

  test(
      'the test of email_feedback applies to the apps with the module, '
      'whatever else they have, gives the key of the module an address in '
      '.env, gets the texts of the module in each language of the app, '
      'declares the mocks of its platform side for the tests of every module '
      'of those apps, and has a probe for the start check', () {
    final test = named('email_feedback');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [..._emailFeedback, ..._everyModule],
    );
    // It tests what only this provider of the feedback role does, what
    // reaches the developer, so it names no role: the tests of the role
    // check what every provider keeps to.
    expect(test.roles, isEmpty);
    expect(test.values, isNull);
    // An address with a +, which the link must keep as %2B, so that the
    // provider has what it needs in the tests of every app.
    expect(
      test.envValues!(apps.firstWhere(test.appliesTo)),
      {'EMAIL_FEEDBACK_ADDRESS': 'feedback+tests@example.com'},
    );
    // The mocks put a device with a mail app in front of the platform side
    // of url_launcher, whose interface the app does not have.
    expect(test.devDependencies, ['url_launcher_platform_interface']);
    expect(test.mocks!.path, 'test/email_feedback_mocks.dart');
    expect(test.mocks!.function, 'mockEmailFeedback');
    expect(
      (
        test.startProbe!.path,
        test.startProbe!.function,
        test.startProbe!.answer
      ),
      (
        'integration_test/email_feedback/probe.dart',
        'probeEmailFeedback',
        null,
      ),
    );
    for (final file in [
      test.mocks!.path,
      test.startProbe!.path,
      'test/email_feedback/email_feedback.dart',
      'test/email_feedback/mail_test.dart',
      'test/email_feedback/fallback_test.dart',
      'test/email_feedback/probe_test.dart',
    ]) {
      expect(
        File(p.joinAll([test.directory, ...file.split('/')])).existsSync(),
        isTrue,
        reason: file,
      );
    }
    final mocks = File(
      p.joinAll([test.directory, ...test.mocks!.path.split('/')]),
    ).readAsStringSync();
    final (index: mocksIndex, errors: mocksErrors) =
        DartFileIndexer.parse(test.mocks!.path, mocks);
    expect(mocksErrors, isEmpty);
    final function = mocksIndex.declarations
        .singleWhere((declaration) => declaration.name == test.mocks!.function);
    expect(function.kind, DeclarationKind.function);
    expect(function.type, 'MailDevice');

    // The texts of the module in each language of the app, and the flavor
    // for a release.
    for (final app in apps.where(test.appliesTo)) {
      final files = test.generatedFiles!(app, 'my_app');
      expect(files.keys, [emailFeedbackOfAppFile], reason: app.name);
      final text = files[emailFeedbackOfAppFile]!;
      final (:index, :errors) =
          DartFileIndexer.parse(emailFeedbackOfAppFile, text);
      expect(errors, isEmpty, reason: app.name);
      expect(index.imports, isEmpty, reason: app.name);
      expect(
        index.declarations.map((declaration) => declaration.name),
        ['emailFeedbackTexts', 'releaseFlavor'],
        reason: app.name,
      );
      expect(
        text,
        contains("const String releaseFlavor = 'prod';"),
        reason: app.name,
      );
      final languages = app.hook!.presentRoles.contains(localizationRole)
          ? ['en', 'uk']
          : ['en'];
      for (final language in languages) {
        final subject = EmailFeedbackModule.texts.texts.first;
        expect(
          text,
          contains(
            "  '$language': {\n"
            "    'subject': '${subject.textIn(language) ?? subject.en}',\n",
          ),
          reason: '${app.name} in $language',
        );
      }
      expect(
        text.contains("'uk': {"),
        languages.contains('uk'),
        reason: app.name,
      );
    }
  });

  test(
      'the test of local_notifications applies to the apps with the module, '
      'whatever else they have, declares the mocks of its platform side for '
      'the tests of every module of those apps, and has a probe for the '
      'start check', () {
    final test = named('local_notifications');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [
        ..._localNotifications,
        ..._firebaseMessaging,
        ..._everyModule,
      ],
    );
    // It tests what only this provider of the notifications role does, so
    // it names no role: the test of the role checks what every provider
    // keeps to.
    expect(test.roles, isEmpty);
    expect(test.values, isNull);
    expect(test.generatedFiles, isNull);
    // The mocks answer the method channel of the plugin, whose library the
    // app has as a dependency already.
    expect(test.devDependencies, isEmpty);
    expect(test.mocks!.path, 'test/local_notifications_mocks.dart');
    expect(test.mocks!.function, 'mockLocalNotifications');
    expect(
      test.startProbe!.path,
      'integration_test/local_notifications/probe.dart',
    );
    expect(test.startProbe!.function, 'probeLocalNotifications');
    for (final path in [test.mocks!.path, test.startProbe!.path]) {
      expect(
        File(p.joinAll([test.directory, ...path.split('/')])).existsSync(),
        isTrue,
        reason: path,
      );
    }
    // The mocks are a function of their file that takes nothing and
    // returns the device in memory, as the configuration of the tests of an
    // app calls it.
    final mocks = File(
      p.joinAll([test.directory, ...test.mocks!.path.split('/')]),
    ).readAsStringSync();
    final (:index, :errors) = DartFileIndexer.parse(test.mocks!.path, mocks);
    expect(errors, isEmpty);
    final function = index.declarations
        .singleWhere((declaration) => declaration.name == test.mocks!.function);
    expect(function.kind, DeclarationKind.function);
    expect(function.type, 'MockLocalNotifications');
    expect(
      [
        for (final parameter in function.parameters)
          if (parameter.kind.name.startsWith('required')) parameter.name,
      ],
      isEmpty,
    );
  });

  test(
      'the test of in_app_review applies to the apps with the module, '
      'whatever else they have, gets the keys of the review role, and '
      'declares the mocks of its platform side for the tests of every module '
      'of those apps, with no probe of its own', () {
    final test = named('in_app_review');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [..._inAppReview, _urL10n, _ur, ..._everyModule],
    );
    // It tests what only this provider of the review role does, so it names
    // no role: the tests of the role check what every provider keeps to.
    expect(test.roles, isEmpty);
    expect(test.generatedFiles, isNull);
    // The keys of the role, which its provider knows, with which a test
    // saves the state of a review that is due.
    expect(
      test.values!(apps.firstWhere(test.appliesTo)),
      containsPair('launches_key', ReviewRole.launchesKey),
    );
    // The mocks put a recorder of the pages of the stores in front of the
    // platform side of url_launcher, whose interface the app does not have.
    expect(test.devDependencies, ['url_launcher_platform_interface']);
    expect(test.mocks!.path, 'test/in_app_review_mocks.dart');
    expect(test.mocks!.function, 'mockInAppReview');
    // The probe of the review role reaches the platform side of the
    // provider on a device.
    expect(test.startProbe, isNull);
    final mocks = File(
      p.joinAll([test.directory, ...test.mocks!.path.split('/')]),
    ).readAsStringSync();
    final (:index, :errors) = DartFileIndexer.parse(test.mocks!.path, mocks);
    expect(errors, isEmpty);
    final function = index.declarations
        .singleWhere((declaration) => declaration.name == test.mocks!.function);
    expect(function.kind, DeclarationKind.function);
    expect(function.type, 'MockInAppReview');
    expect(
      [
        for (final parameter in function.parameters)
          if (parameter.kind.name.startsWith('required')) parameter.name,
      ],
      isEmpty,
    );
    // Every value that its files read is filled in.
    final read = <String>{};
    for (final file in Directory(test.directory)
        .listSync(recursive: true)
        .whereType<File>()) {
      read.addAll([
        for (final use
            in RegExp(r'\{\{(\w+)\}\}').allMatches(file.readAsStringSync()))
          use[1]!,
      ]);
    }
    expect(
      read.difference({'app_name'}),
      everyElement(
        isIn(test.values!(apps.firstWhere(test.appliesTo)).keys),
      ),
    );
  });

  test(
      'the test of revenuecat applies to the apps with the module, whatever '
      'else they have, gives the keys of the module values of the tests in '
      '.env, declares the mocks of its platform side for the tests of every '
      'module of those apps, and has a probe for the start check', () {
    final test = named('revenuecat');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [
        _rcAll,
        _rcAuthSettings,
        _rcAuthL10n,
        _rcSettingsL10n,
        _rcAuth,
        _rcSettings,
        _rcL10n,
        _rc,
        ..._paywall,
        ..._everyModule,
      ],
    );
    // It tests what only this provider of the purchases role does, so it
    // names no role: the tests of the role check what every provider keeps
    // to.
    expect(test.roles, isEmpty);
    expect(test.values, isNull);
    expect(test.generatedFiles, isNull);
    expect(test.devDependencies, isEmpty);
    // Keys for the stores of the platforms, which only the mocks take, and
    // none for the Test Store, which a debug build would take instead, the
    // same in every app.
    for (final app in apps.where(test.appliesTo)) {
      expect(
        test.envValues!(app),
        {
          'REVENUECAT_APPLE_KEY': 'appl_tests',
          'REVENUECAT_GOOGLE_KEY': 'goog_tests',
          'REVENUECAT_TEST_KEY': '',
        },
        reason: app.name,
      );
    }
    expect(test.mocks!.path, 'test/revenuecat_mocks.dart');
    expect(test.mocks!.function, 'mockRevenueCat');
    expect(test.startProbe!.path, 'integration_test/revenuecat/probe.dart');
    expect(test.startProbe!.function, 'probeRevenueCat');
    // The mocks are a function of their file that takes nothing and
    // returns RevenueCat in memory, as the configuration of the tests of an
    // app calls it, and the probe a function of its file that takes the one
    // that waits until the screen settles, as the start check calls it.
    String fileOf(String path) =>
        File(p.joinAll([test.directory, ...path.split('/')]))
            .readAsStringSync();
    final mocks = DartFileIndexer.parse(
      test.mocks!.path,
      fileOf(test.mocks!.path),
    );
    expect(mocks.errors, isEmpty);
    final function = mocks.index.declarations
        .singleWhere((declaration) => declaration.name == test.mocks!.function);
    expect(function.kind, DeclarationKind.function);
    expect(function.type, 'MockRevenueCat');
    expect(function.parameters, isEmpty);
    final probe = DartFileIndexer.parse(
      test.startProbe!.path,
      fileOf(test.startProbe!.path),
    );
    expect(probe.errors, isEmpty);
    final probing = probe.index.declarations.singleWhere(
      (declaration) => declaration.name == test.startProbe!.function,
    );
    expect(probing.kind, DeclarationKind.function);
    expect(probing.type, 'Future<List<String>>');
    expect(
      [
        for (final parameter in probing.parameters)
          '${parameter.kind.name} ${parameter.type}',
      ],
      ['requiredPositional Future<void> Function()'],
    );
  });

  test(
      'the test of firebase_messaging applies to the apps with the module, '
      'whatever else they have, declares the mocks of its platform side for '
      'the tests of every module of those apps, and has a probe for the '
      'start check', () {
    final test = named('firebase_messaging');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [..._firebaseMessaging, ..._everyModule],
    );
    // It tests what only this provider of the push role does, so it names
    // no role: the test of the role checks what every provider keeps to.
    expect(test.roles, isEmpty);
    expect(test.values, isNull);
    expect(test.generatedFiles, isNull);
    // The mocks answer the method channel of the plugin, whose library the
    // app has as a dependency already, and use the mocks of Firebase Core,
    // whose test adds what they need.
    expect(test.devDependencies, isEmpty);
    expect(named('firebase_core').appliesTo, isNotNull);
    for (final app in apps.where(test.appliesTo)) {
      expect(named('firebase_core').appliesTo(app), isTrue, reason: app.name);
    }
    expect(test.mocks!.path, 'test/firebase_messaging_mocks.dart');
    expect(test.mocks!.function, 'mockFirebaseMessaging');
    expect(
      test.startProbe!.path,
      'integration_test/firebase_messaging/probe.dart',
    );
    expect(test.startProbe!.function, 'probeFirebaseMessaging');
    for (final path in [test.mocks!.path, test.startProbe!.path]) {
      expect(
        File(p.joinAll([test.directory, ...path.split('/')])).existsSync(),
        isTrue,
        reason: path,
      );
    }
    // The mocks are a function of their file that takes nothing and
    // returns the device in memory, as the configuration of the tests of an
    // app calls it.
    final mocks = File(
      p.joinAll([test.directory, ...test.mocks!.path.split('/')]),
    ).readAsStringSync();
    final (:index, :errors) = DartFileIndexer.parse(test.mocks!.path, mocks);
    expect(errors, isEmpty);
    final function = index.declarations
        .singleWhere((declaration) => declaration.name == test.mocks!.function);
    expect(function.kind, DeclarationKind.function);
    expect(function.type, 'MockFirebaseMessaging');
    expect(
      [
        for (final parameter in function.parameters)
          if (parameter.kind.name.startsWith('required')) parameter.name,
      ],
      isEmpty,
    );
  });

  test(
      'the test of firebase_remote_config applies to the apps with the '
      'module, whatever else they have, declares the mocks of its platform '
      'side for the tests of every module of those apps, and has a probe for '
      'the start check, which asks for a value published in Remote Config', () {
    final test = named('firebase_remote_config');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [
        ..._paywallWith({'remote_config'}),
        'firebase_remote_config',
        _urL10n,
        _ur,
        ..._everyModule,
      ],
    );
    // It tests what only this provider of the remote config role does, so
    // it names no role: the test of the role checks what every provider
    // keeps to, and runs in every app that this test runs in.
    expect(test.roles, isEmpty);
    expect(test.values, isNull);
    expect(test.generatedFiles, isNull);
    expect(test.envValues, isNull);
    for (final app in apps.where(test.appliesTo)) {
      expect(
        named('remote_config_role').appliesTo(app),
        isTrue,
        reason: app.name,
      );
      expect(named('firebase_core').appliesTo(app), isTrue, reason: app.name);
    }
    // The mocks answer the messages of the plugin in the codec of its
    // platform interface, which the app has only as a dependency of the
    // plugin.
    expect(
      test.devDependencies,
      ['firebase_remote_config_platform_interface'],
    );
    expect(test.mocks!.path, 'test/firebase_remote_config_mocks.dart');
    expect(test.mocks!.function, 'mockFirebaseRemoteConfig');
    expect(
      test.startProbe!.path,
      'integration_test/firebase_remote_config/probe.dart',
    );
    expect(test.startProbe!.function, 'probeFirebaseRemoteConfig');
    expect(test.startProbe!.answer, 'firebase_remote_config');
    expect(test.startProbe!.verdict, MatrixAnswerVerdict.app);
    for (final path in [test.mocks!.path, test.startProbe!.path]) {
      expect(
        File(p.joinAll([test.directory, ...path.split('/')])).existsSync(),
        isTrue,
        reason: path,
      );
    }
    final mocks = File(
      p.joinAll([test.directory, ...test.mocks!.path.split('/')]),
    ).readAsStringSync();
    final (:index, :errors) = DartFileIndexer.parse(test.mocks!.path, mocks);
    expect(errors, isEmpty);
    final function = index.declarations
        .singleWhere((declaration) => declaration.name == test.mocks!.function);
    expect(function.kind, DeclarationKind.function);
    expect(function.type, 'MockFirebaseRemoteConfig');
    expect(
      [
        for (final parameter in function.parameters)
          if (parameter.kind.name.startsWith('required')) parameter.name,
      ],
      isEmpty,
    );
  });

  test(
      'the test of Firebase Authentication applies to the apps with the '
      'module, whatever else they have, in every mode of the auth role, '
      'declares the mocks of its platform side for the tests of every '
      'module of those apps, has a probe for the start check, and gets the '
      'languages in which the app asks Firebase for its messages from the '
      'localization role of the app', () async {
    final test = named('firebase_auth');

    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [
        // The app of Firebase Cloud Messaging with the auth role, which the
        // push role uses.
        'firebase_messaging with auth',
        'firebase_auth with localization, router',
        'firebase_auth with localization',
        'firebase_auth with router',
        'firebase_auth',
        // The apps of Google sign-in, of Sign in with Apple and of the
        // sign-in get the provider of the auth role, and so do the apps of
        // revenuecat with the auth role, which the purchases role uses.
        ..._googleSignIn,
        ..._appleSignIn,
        ..._signIn,
        'dio with auth',
        _rcAll,
        _rcAuthSettings,
        _rcAuthL10n,
        _rcAuth,
        ..._authModes,
        ..._everyModule,
      ],
    );
    // It tests what only this provider of the auth role does, so it names
    // no role: the test of the role checks what every provider keeps to.
    expect(test.roles, isEmpty);
    expect(test.values, isNull);
    // The mocks answer the messages of the plugin in the codec of its
    // platform interface, which the app has only through the plugin.
    expect(test.devDependencies, ['firebase_auth_platform_interface']);
    expect(test.mocks!.path, 'test/firebase_auth_mocks.dart');
    expect(test.mocks!.function, 'mockFirebaseAuth');
    expect(test.startProbe!.path, 'integration_test/firebase_auth/probe.dart');
    expect(test.startProbe!.function, 'probeFirebaseAuth');
    for (final path in [test.mocks!.path, test.startProbe!.path]) {
      expect(
        File(p.joinAll([test.directory, ...path.split('/')])).existsSync(),
        isTrue,
        reason: path,
      );
    }

    // The apps as they are, and with the one language that they are given.
    final (apps: english, :failed) = await _englishMatrix;
    expect(failed, isEmpty);
    for (final (matrix, languages) in [
      (apps, "['en', 'uk']"),
      (english, "['en']"),
    ]) {
      for (final app in matrix.where(test.appliesTo)) {
        final reason = '${app.name} in $languages';
        final files = test.generatedFiles!(app, 'my_app');
        expect(files.keys, [messageLanguagesFile], reason: reason);
        final text = files[messageLanguagesFile]!;
        final (:index, :errors) =
            DartFileIndexer.parse(messageLanguagesFile, text);
        expect(errors, isEmpty, reason: reason);
        expect(
          index.declarations.map((declaration) => declaration.name),
          ['messageLanguages', 'chooseLanguage'],
          reason: reason,
        );
        if (app.hook!.presentRoles.contains(localizationRole)) {
          // The languages of the role, and a choice through the language
          // that the role keeps for the app, also back to the languages of
          // the device.
          expect(
            [for (final import in index.imports) import.uri],
            ['dart:ui', 'package:my_app/core/l10n/app_locale.dart'],
            reason: reason,
          );
          expect(
            text,
            allOf(
              contains('const List<String> messageLanguages = $languages;'),
              contains(
                'Future<void> chooseLanguage(String? language) =>\n'
                '    appLocale.choose(language == null ? null : '
                'Locale(language));',
              ),
            ),
            reason: reason,
          );
        } else {
          // An app without the role asks Firebase for no language.
          expect(index.imports, isEmpty, reason: reason);
          expect(
            text,
            allOf(
              contains('const List<String> messageLanguages = [];'),
              contains(
                'Future<void> chooseLanguage(String? language) async {}',
              ),
            ),
            reason: reason,
          );
        }
      }
    }
    // Both kinds of apps are among those of the module.
    expect(
      {
        for (final app in apps.where(test.appliesTo))
          app.hook!.presentRoles.contains(localizationRole),
      },
      {true, false},
    );
  });
  test(
      'the test of the ads role applies to the apps with the role, whichever '
      'module provides it, has a probe, and gets the strip of the main '
      'navigation of an app that starts in one', () async {
    const home = ImportRef.app('features/home/home_screen.dart');
    RoleData<Object> routes({required bool destination}) => routerRole
        .data(
          RoutesData([
            Route(
              '/home',
              name: 'home',
              screen: const ScreenRef('HomeScreen', import: home),
              startCandidate: true,
              destination: destination
                  ? const Destination(
                      label: LocalizedText('homeLabel', en: 'Home'),
                      icon: Fragment('Icons.home'),
                    )
                  : null,
            ),
          ]),
        )
        .withOrigin(const ModuleOrigin(ModuleId('home')));
    MatrixApp appWith(
      Set<Role> roles, {
      List<ModuleId>? everyModuleWith,
      bool destination = true,
      // The full path of the route, after the id of its module.
      String? start = '/home/home',
    }) =>
        MatrixApp(
          'ads',
          const [ModuleId('ads')],
          everyModuleWith: everyModuleWith,
          hook: RoleHookRequest(
            data: [routes(destination: destination)],
            presentRoles: roles,
            context: ContractHarness.defaultContext,
            choices: {routerRole: RouterChoice(startPath: start)},
          ),
        );
    final test = await adsRoleAppTest();

    expect(p.basename(test.directory), 'ads_role');
    expect(Directory(test.directory).existsSync(), isTrue);
    expect(test.roles, {adsRole});
    expect(test.appliesTo(appWith({adsRole})), isTrue);
    expect(test.appliesTo(appWith({layoutRole, routerRole})), isFalse);
    expect(test.envValues, isNull);
    expect(test.values, isNull);
    expect(test.mocks, isNull);
    expect(test.startProbe!.path, 'integration_test/ads_role/probe.dart');
    expect(test.startProbe!.function, 'probeAds');
    expect(test.startProbe!.answer, isNull);
    // Each file of the test that starts the app starts it once.
    expect(
      {
        for (final file
            in Directory(p.join(test.directory, 'test', 'ads_role')).listSync())
          p.basename(file.path),
      },
      {
        'ads_role.dart',
        'controller_test.dart',
        'provider_test.dart',
        'next_start_test.dart',
        'banner_test.dart',
        'strip_banner_test.dart',
        'probe_test.dart',
      },
    );

    String fileOf(MatrixApp app) =>
        test.generatedFiles!(app, 'my_app')[adsOfAppFile]!;
    final inMainNavigation = fileOf(
      appWith({adsRole, layoutRole, routerRole}),
    );
    expect(
      inMainNavigation,
      allOf(
        contains(
          "import 'package:my_app/core/layout/shell_strip.dart';",
        ),
        contains('Finder? get shellStrip => find.byType(AppShellStrip);'),
      ),
    );
    expect(
      DartFileIndexer.parse(adsOfAppFile, inMainNavigation).errors,
      isEmpty,
    );
    for (final (name, app) in [
      ('without a layout', appWith({adsRole, routerRole})),
      (
        'with a layout that it does not start in',
        appWith({adsRole, layoutRole, routerRole}, destination: false),
      ),
      (
        'with a layout and no start route',
        appWith({adsRole, layoutRole, routerRole}, start: null),
      ),
    ]) {
      final file = fileOf(app);
      expect(
        file,
        allOf(
          contains('Finder? get shellStrip => null;'),
          isNot(contains('shell_strip.dart')),
        ),
        reason: name,
      );
      expect(DartFileIndexer.parse(adsOfAppFile, file).errors, isEmpty);
    }

    // As the fixtures take it, only in the apps with every module.
    final everyModule = await adsRoleAppTest(
      among: (app) => app.everyModuleWith != null,
    );
    expect(everyModule.appliesTo(appWith({adsRole})), isFalse);
    expect(
      everyModule.appliesTo(appWith({adsRole}, everyModuleWith: const [])),
      isTrue,
    );

    // The matrix of the CLI runs it in every app with the role: those of
    // admob, which provides it there, none of which starts in a main
    // navigation, and those with every module, which start in theirs.
    final registered = named('ads_role');
    expect(registered.roles, test.roles);
    expect(registered.startProbe!.function, test.startProbe!.function);
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [..._admob, ..._everyModule],
    );
    for (final app in apps.where(registered.appliesTo)) {
      expect(
        fileOf(app).contains('find.byType(AppShellStrip)'),
        _everyModule.contains(app.name),
        reason: app.name,
      );
    }
  });

  test(
      'the test of the premium access of the ads applies to the apps with the '
      'ads role and the purchases role, whichever modules provide them',
      () async {
    MatrixApp appWith(Set<Role> roles, {List<ModuleId>? everyModuleWith}) =>
        MatrixApp(
          'ads',
          const [ModuleId('ads')],
          everyModuleWith: everyModuleWith,
          hook: RoleHookRequest(
            data: const [],
            presentRoles: roles,
            context: ContractHarness.defaultContext,
          ),
        );
    final test = await adsPremiumAppTest();

    expect(p.basename(test.directory), 'ads_premium');
    expect(Directory(test.directory).existsSync(), isTrue);
    expect(test.roles, {adsRole, purchasesRole});
    expect(test.appliesTo(appWith({adsRole, purchasesRole})), isTrue);
    expect(test.appliesTo(appWith({adsRole})), isFalse);
    expect(test.appliesTo(appWith({purchasesRole})), isFalse);
    expect(test.generatedFiles, isNull);
    expect(test.startProbe, isNull);
    // It takes its helpers from the test of the ads role, so it applies only
    // where that test does.
    final everyModule = await adsPremiumAppTest(
      among: (app) => app.everyModuleWith != null,
    );
    expect(
      everyModule.appliesTo(appWith({adsRole, purchasesRole})),
      isFalse,
    );
    expect(
      everyModule.appliesTo(
        appWith({adsRole, purchasesRole}, everyModuleWith: const []),
      ),
      isTrue,
    );
    // The matrix of the CLI runs it in the apps with every module, the only
    // ones with both roles, where the paywall module sells premium access.
    expect(
      [
        for (final app in apps)
          if (named('ads_premium').appliesTo(app)) app.name,
      ],
      _everyModule,
    );
  });

  test(
      'the test of the entry "Privacy" applies to the apps with the ads role '
      'and the settings screen role, whichever modules provide them, and '
      'gets the widget of the entry and its texts in each language of the '
      'app', () async {
    final test = await adsSettingAppTest();

    expect(p.basename(test.directory), 'ads_setting');
    expect(Directory(test.directory).existsSync(), isTrue);
    expect(test.roles, {adsRole});
    expect(test.mocks, isNull);
    expect(test.startProbe, isNull);
    expect(test.envValues, isNull);
    expect(
      {
        for (final file in Directory(
          p.join(test.directory, 'test', 'ads_setting'),
        ).listSync())
          p.basename(file.path),
      },
      {'ads_setting_test.dart'},
    );
    final registered = named('ads_setting');
    expect(registered.roles, test.roles);
    expect(
      [
        for (final app in apps)
          if (registered.appliesTo(app)) app.name,
      ],
      [_adAll, _adSettings, ..._everyModule],
    );
    for (final (name, languages) in [
      (_adAll, ['en', 'uk']),
      (_adSettings, ['en']),
      ('every module (bloc)', ['en', 'uk']),
    ]) {
      final app = apps.singleWhere((app) => app.name == name);
      final text = test.generatedFiles!(app, 'my_app')[adsSettingFile]!;
      final (:index, :errors) = DartFileIndexer.parse(adsSettingFile, text);
      expect(errors, isEmpty, reason: name);
      expect(
        [for (final import in index.imports) '${import.prefix} ${import.uri}'],
        ['entry package:my_app/core/ads/privacy_setting.dart'],
        reason: name,
      );
      // A text in [language], or in English without a translation.
      String shown(LocalizedText text, String language) =>
          SmfNames.dartString(text.textIn(language) ?? text.en);
      expect(
        text,
        allOf([
          contains('const Type adsPrivacySetting = entry.PrivacySetting;'),
          for (final language in languages)
            contains(
              "  '$language': (\n"
              '    title: ${shown(AdsRole.privacySettingTitle, language)},\n'
              '    failed: ${shown(AdsRole.privacySettingFailed, language)},\n'
              '  ),',
            ),
        ]),
        reason: name,
      );
      expect(
        RegExp(r"^  '[a-z]+': \($", multiLine: true).allMatches(text),
        hasLength(languages.length),
        reason: name,
      );
    }
    // The test taps one entry: an app in which the template of the role
    // gives the settings screen none is no app of the test.
    expect(
      () => test.generatedFiles!(
        apps.singleWhere((app) => app.name == 'settings'),
        'my_app',
      ),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'The template of the $adsRole gives the settings screen of settings '
              '0 entries, rather than the entry that opens the privacy '
              'options alone.',
        ),
      ),
    );
  });

  test(
      'the test of the admob module applies to the apps with the module, has '
      'its mocks, values of its keys and a probe, and gets the native files '
      'of the module and the purpose of App Tracking Transparency in each '
      'language of the app', () async {
    final test = named('admob');

    expect(test.roles, isEmpty);
    expect(test.devDependencies, ['xml']);
    expect(
      (test.mocks!.path, test.mocks!.function),
      ('test/admob_mocks.dart', 'mockAdMob'),
    );
    expect(
      (
        test.startProbe!.path,
        test.startProbe!.function,
        test.startProbe!.answer
      ),
      ('integration_test/admob/probe.dart', 'probeAdMob', null),
    );
    expect(
      [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ],
      [..._admob, ..._everyModule],
    );
    final app = apps.singleWhere((app) => app.name == _adL10n);
    expect(test.envValues!(app), {
      for (final key in AdMobModule.keys)
        key.name: key == AdMobModule.iosInterstitialKey
            ? ''
            : isNot(anyOf(isNull, isEmpty)),
    });
    // The line of the purpose in a language, or null without a translation.
    String purposeLine(MapEntry<String, String?> entry) {
      final value = entry.value;
      return "  '${entry.key}': "
          "${value == null ? 'null' : SmfNames.dartString(value)},\n";
    }

    for (final (name, purposes) in [
      (
        _adL10n,
        {
          'en': AdMobModule.trackingPurpose.en,
          'uk': AdMobModule.trackingPurpose.translations['uk'],
        },
      ),
      (_ad, {'en': AdMobModule.trackingPurpose.en}),
      // A language that the purpose has no translation into, which iOS
      // shows in English.
      ('with German', {'en': AdMobModule.trackingPurpose.en, 'de': null}),
    ]) {
      final app = name == 'with German'
          ? const MatrixApp(
              'with German',
              [AdMobModule.id],
              hook: RoleHookRequest(
                data: [],
                presentRoles: {adsRole, localizationRole},
                context: ContractHarness.defaultContext,
                choices: {
                  localizationRole: LocalizationChoice(['en', 'de']),
                },
              ),
            )
          : apps.singleWhere((app) => app.name == name);
      final text = test.generatedFiles!(app, 'my_app')[admobOfAppFile]!;
      final (:index, :errors) = DartFileIndexer.parse(admobOfAppFile, text);
      expect(errors, isEmpty, reason: name);
      expect(index.imports, isEmpty, reason: name);
      expect(
        text,
        allOf(
          contains(
            'const String androidManifestFile = '
            "'${AppEntryRole.androidManifestFile}';",
          ),
          contains("const String keepRule = '${AdMobModule.keepRule.rule}';"),
          contains("  '${AdMobModule.skAdNetworkIdentifiers.first}',\n"),
          contains(
            'const Map<String, String?> trackingPurposes = {\n'
            '${purposes.entries.map(purposeLine).join()}};',
          ),
        ),
        reason: name,
      );
    }
  });
}
