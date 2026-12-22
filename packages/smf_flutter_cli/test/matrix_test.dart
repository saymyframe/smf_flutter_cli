import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:mirrors';

import 'package:file/memory.dart';
import 'package:mason/mason.dart' show MasonBundle, MasonBundledFile;
import 'package:smf_bloc/smf_bloc.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_flutter_cli/matrix.dart';
import 'package:smf_flutter_cli/matrix_env.dart';
import 'package:smf_flutter_cli/smf_flutter_cli.dart';
import 'package:smf_flutter_core/smf_flutter_core.dart';
import 'package:smf_home_flutter/smf_home_flutter.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:smf_riverpod/smf_riverpod.dart';
import 'package:test/test.dart';

import 'mode_registry.dart';

/// The package that declares the class of each of [modules], as the
/// matrix tools give them to [appTestsReport].
Map<ModuleId, String> _packagesOf(List<SmfModule> modules) => {
      for (final module in modules)
        module.descriptor.id:
            (reflectClass(module.runtimeType).owner! as LibraryMirror)
                .uri
                .pathSegments
                .first,
    };

/// The directory `app_tests` of the package [package], next to its `lib/`.
Future<String> _appTestsOf(String package) async {
  final library = await Isolate.resolvePackageUri(
    Uri.parse('package:$package/'),
  );
  return '${Directory.fromUri(library!).parent.path}/app_tests';
}

/// A module whose contributions cannot be collected.
final class _Broken extends SmfModule {
  const _Broken();

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: ModuleId('broken'),
        description: 'Broken',
        kind: ModuleKinds.infrastructure,
      );

  @override
  List<Contribution> contribute(ModuleContext context) =>
      throw StateError('broken');
}

/// A provider of the analytics role whose contributions cannot be
/// collected, so the matrix has no app with it.
final class _BrokenAnalytics extends SmfModule {
  const _BrokenAnalytics();

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: ModuleId('broken_analytics'),
        description: 'Broken analytics',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(analyticsRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) =>
      throw StateError('broken');
}

/// A role that an app can have several providers of, whose file declares
/// only types, so that none of its functions reaches every provider; with
/// [generates] false, a role whose template leaves out its file.
final class _TypesRole extends Role<String> {
  const _TypesRole(this.id, {required this.generates});

  /// The file of the role in the app.
  static const file = 'lib/core/types/types.dart';

  @override
  final String id;

  /// Whether the template of the role generates [file].
  final bool generates;

  @override
  String get description => 'Types';

  @override
  RoleCardinality get cardinality => RoleCardinality.many;

  @override
  RoleInterface get interface => const RoleInterface(files: [file]);

  @override
  RoleTemplate<String> get template => _TypesTemplate(generates: generates);
}

const _typesRole = _TypesRole('types', generates: true);

const _typesRoleWithoutFile = _TypesRole('types_without', generates: false);

/// The template of a [_TypesRole], which generates its file if [generates].
final class _TypesTemplate extends RoleTemplate<String> {
  const _TypesTemplate({required this.generates});

  final bool generates;

  @override
  List<Contribution> contribute(ModuleContext context) => [
        if (generates)
          BrickContribution(
            MasonBundle(
              name: 'types_role',
              description: 'The types of the role',
              version: '0.1.0',
              files: [
                MasonBundledFile(
                  _TypesRole.file,
                  base64.encode(
                    utf8.encode(
                      '/// A type of the role.\n'
                      'abstract interface class Types {}\n',
                    ),
                  ),
                  'text',
                ),
              ],
            ),
          ),
      ];
}

/// A provider of [_typesRole], or of [_typesRoleWithoutFile] without
/// [file].
final class _TypesProvider extends SmfModule {
  const _TypesProvider({this.file = true});

  /// Whether the template of the role generates its file.
  final bool file;

  @override
  ModuleDescriptor get descriptor => ModuleDescriptor(
        id: const ModuleId('types_provider'),
        description: 'Types',
        kind: ModuleKinds.infrastructure,
        providers: [
          RoleProvider.plain(file ? _typesRole : _typesRoleWithoutFile),
        ],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => const [];
}

/// An infrastructure module [id] with [steps] after generation, which
/// depends on the modules [dependsOn], requires the roles [requires] and
/// provides the roles [provides].
final class _WithSteps extends SmfModule {
  const _WithSteps(
    this.id, {
    this.steps = const [],
    this.dependsOn = const {},
    this.requires = const {},
    this.provides = const {},
  });

  final ModuleId id;
  final List<PostGenStep> steps;
  final Set<ModuleId> dependsOn;
  final Set<Role> requires;
  final Set<Role> provides;

  @override
  ModuleDescriptor get descriptor => ModuleDescriptor(
        id: id,
        description: 'With steps',
        kind: ModuleKinds.infrastructure,
        dependsOn: dependsOn,
        requires: requires,
        providers: [for (final role in provides) RoleProvider.plain(role)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => steps;
}

/// A role that an app can have any number of providers of, as the crash
/// reporting role, whose providers give it nothing.
final class _ManyRole extends Role<Object> {
  const _ManyRole();

  @override
  String get id => 'many';

  @override
  String get description => 'Many';

  @override
  RoleCardinality get cardinality => RoleCardinality.many;
}

const _many = _ManyRole();

/// A step that needs an external service.
const _configure = PostGenStep(
  ToolRef('tool'),
  ['configure'],
  external: true,
  skippable: true,
);

/// The matrix of the modules of the CLI, which several tests read: built
/// once, when a test reads it first, since the contract harness renders
/// each of its apps.
final Future<({List<MatrixApp> apps, List<ContractResult> failed})> _cliMatrix =
    matrixOf(smfModules);

/// The apps of the matrix of the CLI that warn of what they are made of,
/// by name, each with the codes of its warnings (see [MatrixApp.warnings]),
/// but the apps with every module, of which none warns.
///
/// The harness builds the app of a module with only the modules that it
/// needs: such an app has no route to start on, since only home has one,
/// and the destination of its feature has no main navigation to lead to it,
/// since the app has no layout. The apps of a module with the settings
/// screen, such as those of the theme, of RevenueCat, of the paywall, of
/// the notifications, of admob, of in_app_review and of email_feedback, get
/// the settings feature for it, and the apps of the
/// notifications and of the paywall with the onboarding screen get the
/// onboarding feature, which has no route to start on either, and neither
/// has the paywall. An
/// app of Google sign-in has no way to sign in that the App Store takes as
/// its equivalent on iOS, which the apps with every module have in Sign in
/// with Apple (guideline 4.8). The apps of update_required have no route to
/// start on either, but no destination, so no main navigation is missing.
const _warningApps = <String, List<String>>{
  'settings with localization': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'settings': ['router.no_main_navigation', 'router.no_start'],
  'material_theme with settings_screen, localization': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'material_theme with settings_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'revenuecat with auth, settings_screen, localization': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'revenuecat with auth, settings_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'revenuecat with settings_screen, localization': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'revenuecat with settings_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (bloc) with localization, settings_screen, onboarding_screen, '
      'remote_config': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (riverpod) with localization, settings_screen, onboarding_screen, '
      'remote_config': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (bloc) with localization, settings_screen, onboarding_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (riverpod) with localization, settings_screen, onboarding_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (bloc) with localization, settings_screen, remote_config': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (riverpod) with localization, settings_screen, remote_config': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (bloc) with localization, onboarding_screen, remote_config': [
    'router.no_start',
  ],
  'paywall (riverpod) with localization, onboarding_screen, remote_config': [
    'router.no_start',
  ],
  'paywall (bloc) with settings_screen, onboarding_screen, remote_config': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (riverpod) with settings_screen, onboarding_screen, remote_config': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (bloc) with localization, settings_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (riverpod) with localization, settings_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (bloc) with localization, onboarding_screen': ['router.no_start'],
  'paywall (riverpod) with localization, onboarding_screen': [
    'router.no_start',
  ],
  'paywall (bloc) with settings_screen, onboarding_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (riverpod) with settings_screen, onboarding_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (bloc) with localization, remote_config': ['router.no_start'],
  'paywall (riverpod) with localization, remote_config': ['router.no_start'],
  'paywall (bloc) with settings_screen, remote_config': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (riverpod) with settings_screen, remote_config': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (bloc) with onboarding_screen, remote_config': ['router.no_start'],
  'paywall (riverpod) with onboarding_screen, remote_config': [
    'router.no_start',
  ],
  'paywall (bloc) with localization': ['router.no_start'],
  'paywall (riverpod) with localization': ['router.no_start'],
  'paywall (bloc) with settings_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (riverpod) with settings_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'paywall (bloc) with onboarding_screen': ['router.no_start'],
  'paywall (riverpod) with onboarding_screen': ['router.no_start'],
  'paywall (bloc) with remote_config': ['router.no_start'],
  'paywall (riverpod) with remote_config': ['router.no_start'],
  'paywall (bloc)': ['router.no_start'],
  'paywall (riverpod)': ['router.no_start'],
  'onboarding with localization': ['router.no_start'],
  'onboarding': ['router.no_start'],
  'google_sign_in with localization': ['auth.no_equivalent_sign_in'],
  'google_sign_in': ['auth.no_equivalent_sign_in'],
  'local_notifications with settings_screen, onboarding_screen, '
      'localization': ['router.no_main_navigation', 'router.no_start'],
  'local_notifications with settings_screen, onboarding_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'local_notifications with settings_screen, localization': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'local_notifications with onboarding_screen, localization': [
    'router.no_start',
  ],
  'local_notifications with settings_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'local_notifications with onboarding_screen': ['router.no_start'],
  'sign_in (bloc) with localization': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'sign_in (riverpod) with localization': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'sign_in (bloc)': ['router.no_main_navigation', 'router.no_start'],
  'sign_in (riverpod)': ['router.no_main_navigation', 'router.no_start'],
  'admob with router, settings_screen, localization': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'admob with router, settings_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'in_app_review with router, settings_screen, localization': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'in_app_review with router, settings_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'email_feedback with settings_screen, localization': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'email_feedback with settings_screen': [
    'router.no_main_navigation',
    'router.no_start',
  ],
  'update_required with localization': ['router.no_start'],
  'update_required': ['router.no_start'],
};

void main() {
  test(
      'the matrix of the CLI has the app of flutter_core with and without the '
      'router and the localization, which gets the preferences and is the '
      'app of the localization alone, the app of the router with the '
      'layout, with the localization, which gets the preferences, and '
      'without it, one for each state manager, the apps of home and of '
      'settings with the localization, which get the router and the '
      'preferences, the apps of home and of settings without it, the '
      'apps of the theme with the settings screen and the localization and '
      'without each, which all get the preferences, the app of the DI '
      'container, the apps of the events and of the preferences with the '
      'DI container and without, the app of the values of .env, the apps '
      'of RevenueCat with the sign-in, the settings screen and the '
      'localization and without each, which all get the values of .env, the '
      'apps of the paywall for each state manager with the localization, '
      'the settings screen, the onboarding screen and remote config and '
      'without each, which get RevenueCat, the values of .env and the '
      'router, the app of Firebase '
      'Remote Config, which gets Firebase, the apps of update_required with '
      'the localization and without, which get the router, remote config and '
      'the reviews, the apps of CI with '
      'the values of .env and without, the apps of the onboarding with the '
      'localization and without, which get the preferences and the router, '
      'the apps of the notifications with the settings screen, the '
      'onboarding screen and the localization and without each, which all '
      'get the preferences, the '
      'app of Firebase, the app of Crashlytics '
      'with the DI container and without, which gets Firebase, the apps of '
      'Firebase Analytics with and without the DI container and the router, '
      'which get Firebase, the apps of PostHog with and without the DI '
      'container and the router, which get the values of .env, the apps of '
      'Firebase Cloud Messaging with Firebase Authentication and without it, '
      'which get Firebase and the notifications with their preferences, the '
      'apps of '
      'Firebase Authentication with and '
      'without the localization and the router, which get Firebase, the '
      'apps of Google sign-in and of Sign in with Apple with the '
      'localization and without, which get Firebase Authentication, the '
      'apps of the sign-in for each state manager with the localization '
      'and without, which get Firebase Authentication and the router, one '
      'of Firebase Authentication with the router for each other mode of '
      'the auth role, one each of Firebase Analytics and of PostHog with the '
      'DI container and the router that collects nothing before its code '
      'chose, and one of '
      'every module for each state manager, each once more for each other '
      'combination of the mode of the auth role and of the collection of '
      'the analytics role', () async {
    final (:apps, :failed) = await _cliMatrix;
    // The modules whose labels and titles are texts of the app, each with
    // the provider of the texts. The app of settings with it is the app of
    // the localization with the settings screen too.
    String localized(String module) => '$module with localization '
        '($module, gen_l10n, flutter_core, go_router, shared_preferences)';
    String everyModule(String stateManager) => 'every module ($stateManager) '
        '(flutter_core, go_router, bottom_tabs, home, settings, onboarding, '
        'material_theme, gen_l10n, local_notifications, get_it, $stateManager, '
        'event_bus, shared_preferences, firebase_core, firebase_messaging, '
        'firebase_auth, google_sign_in, apple_sign_in, sign_in, dio, '
        'revenuecat, paywall, admob, in_app_review, email_feedback, '
        'firebase_remote_config, update_required, dart_define, '
        'firebase_crashlytics, sentry, firebase_analytics, posthog, '
        'launcher_icons, native_splash, github_actions)';
    // The app of the sign-in with a state manager, which gets the provider
    // of the auth role and its Firebase, the settings screen, which has
    // the entry of the account, and the router.
    String signIn(String stateManager, {bool localized = false}) => [
          'sign_in ($stateManager)${localized ? ' with localization' : ''} ',
          '(sign_in, ${localized ? 'gen_l10n, ' : ''}flutter_core, ',
          'firebase_auth, firebase_core, settings, go_router, $stateManager',
          '${localized ? ', shared_preferences' : ''})',
        ].join();
    // The app of Firebase Authentication with the router and the
    // localization in another mode of the auth role, which uses both.
    String inMode(String mode) => 'auth by firebase_auth with router, '
        'localization --auth-mode=$mode (firebase_auth, go_router, gen_l10n, '
        'firebase_core, flutter_core, shared_preferences)';
    // The app of Firebase Analytics with the DI container and the router,
    // which its role uses, that collects nothing before its code chose.
    const analyticsOff = 'analytics by firebase_analytics with di, router '
        '--analytics-collection=off (firebase_analytics, get_it, go_router, '
        'firebase_core, flutter_core)';
    // The same app of PostHog, which gets the values of .env.
    const postHogOff = 'analytics by posthog with di, router '
        '--analytics-collection=off (posthog, get_it, go_router, '
        'flutter_core, dart_define)';
    // The options of the apps with every module of the other combinations
    // of the mode of the auth role and of the collection of the analytics
    // role, in the order of the matrix.
    const otherModes = [
      '--analytics-collection=off',
      '--auth-mode=guest',
      '--auth-mode=guest --analytics-collection=off',
      '--auth-mode=anonymous',
      '--auth-mode=anonymous --analytics-collection=off',
    ];
    // An app with every module with the options [modes].
    String everyModuleIn(String stateManager, String modes) =>
        everyModule(stateManager).replaceFirst(
          'every module ($stateManager)',
          'every module ($stateManager) $modes',
        );

    expect(failed, isEmpty);
    expect(apps.map((app) => '$app'), [
      equals(
        'flutter_core with router, localization (flutter_core, go_router, '
        'gen_l10n, shared_preferences)',
      ),
      'flutter_core with router (flutter_core, go_router)',
      equals(
        'flutter_core with localization (flutter_core, gen_l10n, '
        'shared_preferences)',
      ),
      'flutter_core (flutter_core)',
      // The router with the layout and the localization, which its role
      // uses, and with the layout alone.
      equals(
        'go_router with layout, localization (go_router, bottom_tabs, '
        'gen_l10n, flutter_core, shared_preferences)',
      ),
      'go_router with layout (go_router, bottom_tabs, flutter_core)',
      localized('home'),
      'home (home, flutter_core, go_router)',
      localized('settings'),
      'settings (settings, flutter_core, go_router)',
      equals(
        'onboarding with localization (onboarding, gen_l10n, flutter_core, '
        'shared_preferences, go_router)',
      ),
      'onboarding (onboarding, flutter_core, shared_preferences, go_router)',
      equals(
        'material_theme with settings_screen, localization (material_theme, '
        'settings, gen_l10n, flutter_core, shared_preferences, go_router)',
      ),
      equals(
        'material_theme with settings_screen (material_theme, settings, '
        'flutter_core, shared_preferences, go_router)',
      ),
      equals(
        'material_theme with localization (material_theme, gen_l10n, '
        'flutter_core, shared_preferences)',
      ),
      'material_theme (material_theme, flutter_core, shared_preferences)',
      equals(
        'local_notifications with settings_screen, onboarding_screen, '
        'localization (local_notifications, settings, onboarding, gen_l10n, '
        'flutter_core, shared_preferences, go_router)',
      ),
      equals(
        'local_notifications with settings_screen, onboarding_screen '
        '(local_notifications, settings, onboarding, flutter_core, '
        'shared_preferences, go_router)',
      ),
      equals(
        'local_notifications with settings_screen, localization '
        '(local_notifications, settings, gen_l10n, flutter_core, '
        'shared_preferences, go_router)',
      ),
      equals(
        'local_notifications with onboarding_screen, localization '
        '(local_notifications, onboarding, gen_l10n, flutter_core, '
        'shared_preferences, go_router)',
      ),
      equals(
        'local_notifications with settings_screen (local_notifications, '
        'settings, flutter_core, shared_preferences, go_router)',
      ),
      equals(
        'local_notifications with onboarding_screen (local_notifications, '
        'onboarding, flutter_core, shared_preferences, go_router)',
      ),
      equals(
        'local_notifications with localization (local_notifications, '
        'gen_l10n, flutter_core, shared_preferences)',
      ),
      equals(
        'local_notifications (local_notifications, flutter_core, '
        'shared_preferences)',
      ),
      'get_it (get_it, flutter_core)',
      'bloc (bloc, flutter_core)',
      'riverpod (riverpod, flutter_core)',
      'event_bus with di (event_bus, get_it, flutter_core)',
      'event_bus (event_bus, flutter_core)',
      'shared_preferences with di (shared_preferences, get_it, flutter_core)',
      'shared_preferences (shared_preferences, flutter_core)',
      'firebase_core (firebase_core, flutter_core)',
      equals(
        'firebase_messaging with auth (firebase_messaging, firebase_auth, '
        'firebase_core, flutter_core, local_notifications, '
        'shared_preferences)',
      ),
      equals(
        'firebase_messaging (firebase_messaging, firebase_core, flutter_core, '
        'local_notifications, shared_preferences)',
      ),
      equals(
        'firebase_auth with localization, router (firebase_auth, gen_l10n, '
        'go_router, firebase_core, flutter_core, shared_preferences)',
      ),
      equals(
        'firebase_auth with localization (firebase_auth, gen_l10n, '
        'firebase_core, flutter_core, shared_preferences)',
      ),
      equals(
        'firebase_auth with router (firebase_auth, go_router, firebase_core, '
        'flutter_core)',
      ),
      'firebase_auth (firebase_auth, firebase_core, flutter_core)',
      equals(
        'google_sign_in with localization (google_sign_in, gen_l10n, '
        'flutter_core, firebase_auth, firebase_core, shared_preferences)',
      ),
      equals(
        'google_sign_in (google_sign_in, flutter_core, firebase_auth, '
        'firebase_core)',
      ),
      equals(
        'apple_sign_in with localization (apple_sign_in, gen_l10n, '
        'flutter_core, firebase_auth, firebase_core, shared_preferences)',
      ),
      equals(
        'apple_sign_in (apple_sign_in, flutter_core, firebase_auth, '
        'firebase_core)',
      ),
      signIn('bloc', localized: true),
      signIn('riverpod', localized: true),
      signIn('bloc'),
      signIn('riverpod'),
      // dio with the provider of the auth role that the REST role uses, and
      // without it, with the provider of the env role that it requires.
      equals(
        'dio with auth (dio, firebase_auth, firebase_core, flutter_core, '
        'dart_define)',
      ),
      'dio (dio, flutter_core, dart_define)',
      // RevenueCat with each subset of the roles that the purchases role
      // uses, with Firebase Authentication and its Firebase for the auth.
      equals(
        'revenuecat with auth, settings_screen, localization (revenuecat, '
        'firebase_auth, settings, gen_l10n, firebase_core, flutter_core, '
        'dart_define, go_router, shared_preferences)',
      ),
      equals(
        'revenuecat with auth, settings_screen (revenuecat, firebase_auth, '
        'settings, firebase_core, flutter_core, dart_define, go_router)',
      ),
      equals(
        'revenuecat with auth, localization (revenuecat, firebase_auth, '
        'gen_l10n, firebase_core, flutter_core, dart_define, '
        'shared_preferences)',
      ),
      equals(
        'revenuecat with settings_screen, localization (revenuecat, '
        'settings, gen_l10n, flutter_core, dart_define, go_router, '
        'shared_preferences)',
      ),
      equals(
        'revenuecat with auth (revenuecat, firebase_auth, firebase_core, '
        'flutter_core, dart_define)',
      ),
      equals(
        'revenuecat with settings_screen (revenuecat, settings, flutter_core, '
        'dart_define, go_router)',
      ),
      equals(
        'revenuecat with localization (revenuecat, gen_l10n, flutter_core, '
        'dart_define, shared_preferences)',
      ),
      'revenuecat (revenuecat, flutter_core, dart_define)',
      // The paywall with each state manager and each subset of the roles
      // that it uses, with RevenueCat and its values of .env for the
      // purchases, and the router. The onboarding gets the preferences, and
      // remote config its Firebase.
      for (final (uses, others) in [
        (
          ' with localization, settings_screen, onboarding_screen, '
              'remote_config',
          'gen_l10n, settings, onboarding, firebase_remote_config, '
              'firebase_core, flutter_core, revenuecat, dart_define, '
              'go_router, %, shared_preferences',
        ),
        (
          ' with localization, settings_screen, onboarding_screen',
          'gen_l10n, settings, onboarding, flutter_core, revenuecat, '
              'dart_define, go_router, %, shared_preferences',
        ),
        (
          ' with localization, settings_screen, remote_config',
          'gen_l10n, settings, firebase_remote_config, firebase_core, '
              'flutter_core, revenuecat, dart_define, go_router, %, '
              'shared_preferences',
        ),
        (
          ' with localization, onboarding_screen, remote_config',
          'gen_l10n, onboarding, firebase_remote_config, firebase_core, '
              'flutter_core, revenuecat, dart_define, go_router, %, '
              'shared_preferences',
        ),
        (
          ' with settings_screen, onboarding_screen, remote_config',
          'settings, onboarding, firebase_remote_config, firebase_core, '
              'flutter_core, revenuecat, dart_define, go_router, %, '
              'shared_preferences',
        ),
        (
          ' with localization, settings_screen',
          'gen_l10n, settings, flutter_core, revenuecat, dart_define, '
              'go_router, %, shared_preferences',
        ),
        (
          ' with localization, onboarding_screen',
          'gen_l10n, onboarding, flutter_core, revenuecat, dart_define, '
              'go_router, %, shared_preferences',
        ),
        (
          ' with settings_screen, onboarding_screen',
          'settings, onboarding, flutter_core, revenuecat, dart_define, '
              'go_router, %, shared_preferences',
        ),
        (
          ' with localization, remote_config',
          'gen_l10n, firebase_remote_config, firebase_core, flutter_core, '
              'revenuecat, dart_define, go_router, %, shared_preferences',
        ),
        (
          ' with settings_screen, remote_config',
          'settings, firebase_remote_config, firebase_core, flutter_core, '
              'revenuecat, dart_define, go_router, %',
        ),
        (
          ' with onboarding_screen, remote_config',
          'onboarding, firebase_remote_config, firebase_core, flutter_core, '
              'revenuecat, dart_define, go_router, %, shared_preferences',
        ),
        (
          ' with localization',
          'gen_l10n, flutter_core, revenuecat, dart_define, go_router, %, '
              'shared_preferences',
        ),
        (
          ' with settings_screen',
          'settings, flutter_core, revenuecat, dart_define, go_router, %',
        ),
        (
          ' with onboarding_screen',
          'onboarding, flutter_core, revenuecat, dart_define, go_router, %, '
              'shared_preferences',
        ),
        (
          ' with remote_config',
          'firebase_remote_config, firebase_core, flutter_core, revenuecat, '
              'dart_define, go_router, %',
        ),
        ('', 'flutter_core, revenuecat, dart_define, go_router, %'),
      ])
        for (final stateManager in ['bloc', 'riverpod'])
          [
            'paywall ($stateManager)$uses (paywall,',
            '${others.replaceFirst('%', stateManager)})',
          ].join(' '),
      // admob with each subset of the roles that the ads role uses, the
      // settings screen with the router that it requires and the
      // localization with the preferences that it requires, and the
      // provider of the values of .env, which the module requires.
      equals(
        'admob with router, settings_screen, localization (admob, go_router, '
        'settings, gen_l10n, flutter_core, dart_define, shared_preferences)',
      ),
      equals(
        'admob with router, settings_screen (admob, go_router, settings, '
        'flutter_core, dart_define)',
      ),
      equals(
        'admob with router, localization (admob, go_router, gen_l10n, '
        'flutter_core, dart_define, shared_preferences)',
      ),
      equals('admob with router (admob, go_router, flutter_core, dart_define)'),
      equals(
        'admob with localization (admob, gen_l10n, flutter_core, dart_define, '
        'shared_preferences)',
      ),
      equals('admob (admob, flutter_core, dart_define)'),
      // in_app_review with each subset of the roles that the review role
      // uses, the settings screen with the router that it requires, and the
      // providers of the preferences and of the values of .env, which the
      // role requires.
      equals(
        'in_app_review with router, settings_screen, localization '
        '(in_app_review, go_router, settings, gen_l10n, flutter_core, '
        'shared_preferences, dart_define)',
      ),
      equals(
        'in_app_review with router, settings_screen (in_app_review, '
        'go_router, settings, flutter_core, shared_preferences, dart_define)',
      ),
      equals(
        'in_app_review with router, localization (in_app_review, go_router, '
        'gen_l10n, flutter_core, shared_preferences, dart_define)',
      ),
      equals(
        'in_app_review with router (in_app_review, go_router, flutter_core, '
        'shared_preferences, dart_define)',
      ),
      equals(
        'in_app_review with localization (in_app_review, gen_l10n, '
        'flutter_core, shared_preferences, dart_define)',
      ),
      equals(
        'in_app_review (in_app_review, flutter_core, shared_preferences, '
        'dart_define)',
      ),
      // email_feedback with each subset of the roles that the feedback role
      // uses, the settings screen with the router that it requires and the
      // localization with the preferences that it requires, and the
      // provider of the values of .env, which the module requires.
      equals(
        'email_feedback with settings_screen, localization (email_feedback, '
        'settings, gen_l10n, flutter_core, dart_define, go_router, '
        'shared_preferences)',
      ),
      equals(
        'email_feedback with settings_screen (email_feedback, settings, '
        'flutter_core, dart_define, go_router)',
      ),
      equals(
        'email_feedback with localization (email_feedback, gen_l10n, '
        'flutter_core, dart_define, shared_preferences)',
      ),
      'email_feedback (email_feedback, flutter_core, dart_define)',
      equals(
        'firebase_remote_config (firebase_remote_config, firebase_core, '
        'flutter_core)',
      ),
      // update_required with the localization and without, which gets the
      // router, the providers of remote config and of the reviews that it
      // requires, Firebase, and the preferences and the values of .env that
      // the review role requires.
      equals(
        'update_required with localization (update_required, gen_l10n, '
        'flutter_core, firebase_remote_config, firebase_core, in_app_review, '
        'go_router, shared_preferences, dart_define)',
      ),
      equals(
        'update_required (update_required, flutter_core, '
        'firebase_remote_config, firebase_core, in_app_review, go_router, '
        'shared_preferences, dart_define)',
      ),
      'dart_define (dart_define, flutter_core)',
      equals(
        'firebase_crashlytics with di (firebase_crashlytics, get_it, '
        'firebase_core, flutter_core)',
      ),
      equals(
        'firebase_crashlytics (firebase_crashlytics, firebase_core, '
        'flutter_core)',
      ),
      // Sentry with the DI container, which registers the reporter, and
      // without, each with the provider of the env role, which it requires.
      'sentry with di (sentry, get_it, flutter_core, dart_define)',
      'sentry (sentry, flutter_core, dart_define)',
      equals(
        'firebase_analytics with di, router (firebase_analytics, get_it, '
        'go_router, firebase_core, flutter_core)',
      ),
      equals(
        'firebase_analytics with di (firebase_analytics, get_it, '
        'firebase_core, flutter_core)',
      ),
      equals(
        'firebase_analytics with router (firebase_analytics, go_router, '
        'firebase_core, flutter_core)',
      ),
      equals(
        'firebase_analytics (firebase_analytics, firebase_core, flutter_core)',
      ),
      // PostHog with the DI container and the router, which its role uses,
      // and without each, each with the provider of the env role, which it
      // requires.
      equals(
        'posthog with di, router (posthog, get_it, go_router, flutter_core, '
        'dart_define)',
      ),
      'posthog with di (posthog, get_it, flutter_core, dart_define)',
      'posthog with router (posthog, go_router, flutter_core, dart_define)',
      'posthog (posthog, flutter_core, dart_define)',
      'launcher_icons (launcher_icons, flutter_core)',
      'native_splash (native_splash, flutter_core)',
      // CI with the values of .env, which its build writes, and without.
      'github_actions with env (github_actions, dart_define, flutter_core)',
      'github_actions (github_actions, flutter_core)',
      inMode('guest'),
      inMode('anonymous'),
      analyticsOff,
      postHogOff,
      everyModule('bloc'),
      everyModule('riverpod'),
      // The apps with every module of the other combinations of the mode of
      // the auth role and of the collection of the analytics role come
      // last.
      for (final stateManager in const ['bloc', 'riverpod'])
        for (final modes in otherModes) everyModuleIn(stateManager, modes),
    ]);
    // The apps with every module tell apart by the providers other than
    // the first of their roles, bloc of the state managers, and those of
    // another mode have the providers of the app with their modules.
    expect(
      [for (final app in apps) app.everyModuleWith],
      [
        for (final _ in apps.skip(12)) isNull,
        isEmpty,
        [RiverpodModule.id],
        for (final _ in otherModes) isEmpty,
        for (final _ in otherModes) [RiverpodModule.id],
      ],
    );
    // An app of another mode has the mode as its option, and any other app
    // has no option: its role chooses the first mode.
    const authApp = 'auth by firebase_auth with router, localization';
    const analyticsApp = 'analytics by firebase_analytics with di, router';
    Map<String, String> optionsOf(String modes) => {
          for (final option in modes.split(' '))
            option.substring(2).split('=').first: option.split('=').last,
        };
    expect(
      [
        for (final app in apps)
          if (app.modes.isNotEmpty || app.roleOptions.isNotEmpty)
            [app.name, app.modes, app.roleOptions],
      ],
      [
        for (final mode in const ['guest', 'anonymous'])
          [
            '$authApp --auth-mode=$mode',
            {'auth-mode': mode},
            {'auth-mode': mode},
          ],
        for (final app in const [
          analyticsApp,
          'analytics by posthog with di, router',
        ])
          [
            '$app --analytics-collection=off',
            {'analytics-collection': 'off'},
            {'analytics-collection': 'off'},
          ],
        for (final stateManager in const ['bloc', 'riverpod'])
          for (final modes in otherModes)
            [
              'every module ($stateManager) $modes',
              optionsOf(modes),
              optionsOf(modes),
            ],
      ],
    );
  });

  test(
      'no app with every module warns of what it is made of, those that CI '
      'starts included, and the other apps of the matrix that warn are those '
      'that the CLI declares, with the codes it declares', () async {
    final (:apps, :failed) = await _cliMatrix;
    final started = await everyModuleAppsOf(
      smfModules,
      withoutExternalSteps: true,
    );

    expect(failed, isEmpty);
    expect(started.failed, isEmpty);
    // They are the apps that CI builds for Android and iOS, starts on
    // devices and generates with smf from pub.dev, and what a user gets
    // with every module.
    expect(
      [
        for (final app in apps)
          if (app.everyModuleWith != null && app.warnings.isNotEmpty)
            '${app.name}: ${app.warnings}',
        for (final app in started.apps)
          if (app.warnings.isNotEmpty)
            '${app.name} without external steps: ${app.warnings}',
      ],
      isEmpty,
    );
    expect(
      {
        for (final app in apps)
          if (app.everyModuleWith == null && app.warnings.isNotEmpty)
            app.name: app.warnings,
      },
      _warningApps,
      reason: 'smf create --strict allows these warnings in the apps of CI, '
          'and stops on any other. A new warning of an app is a decision: '
          'change the modules or the case so that the app does not warn, '
          'or declare the actual map here.',
    );
    final settings = apps.singleWhere((app) => app.name == 'settings');
    expect(
      settings.createArguments('app_1', '/apps').reversed.take(3),
      [
        '--strict',
        '--allow-warning=router.no_start',
        '--allow-warning=router.no_main_navigation',
      ],
    );
  });

  test(
      'an app with every module is named after the providers other than '
      'the first of their roles, so its name stays when another role gets '
      'a second provider', () async {
    Future<List<String>> packageNames(List<SmfModule> modules) async {
      final (:apps, :failed) = await everyModuleAppsOf(modules);
      expect(failed, isEmpty);
      return [for (final app in apps) '${app.name}: ${app.packageName('app')}'];
    }

    expect(
      await packageNames(const [FlutterCoreModule(), BlocModule()]),
      ['every module: app'],
    );
    expect(
      await packageNames(
        const [FlutterCoreModule(), BlocModule(), RiverpodModule()],
      ),
      ['every module (bloc): app', 'every module (riverpod): app_riverpod'],
    );
    // Any other app of the matrix is named as it is given.
    expect(const MatrixApp('bloc', []).packageName('app'), 'app');
  });

  test(
      'an app with every module is named after the providers of the roles '
      'that take one, not after those of a role that takes many, which every '
      'app has, also when the apps without external steps leave its first '
      'provider out', () async {
    // The first provider of the role that takes many has a step that needs
    // an external service, as Firebase Crashlytics among the crash
    // reporters, so the apps without external steps have only the second.
    const external = _WithSteps(
      ModuleId('many_external'),
      steps: [_configure],
      provides: {_many},
    );
    const local = _WithSteps(ModuleId('many_local'), provides: {_many});
    final modules = [...smfModules, external, local];

    for (final withoutExternalSteps in [false, true]) {
      final (:apps, :failed) = await everyModuleAppsOf(
        modules,
        withoutExternalSteps: withoutExternalSteps,
      );

      expect(failed, isEmpty);
      expect(
        [for (final app in apps) app.modules],
        everyElement(contains(local.id)),
      );
      expect(
        [for (final app in apps) app.packageName('start_app')],
        ['start_app', 'start_app_riverpod'],
        reason: 'withoutExternalSteps: $withoutExternalSteps',
      );
    }
  });

  test('the apps with every module have every module', () async {
    final (:apps, :failed) = await everyModuleAppsOf(smfModules);

    expect(failed, isEmpty);
    expect(apps.map((app) => app.modules.length), [
      smfModules.length - 1,
      smfModules.length - 1,
    ]);
    expect(apps.map((app) => app.modules), [
      isNot(contains(RiverpodModule.id)),
      isNot(contains(BlocModule.id)),
    ]);
  });

  test(
      'the apps with every module without external steps leave out the '
      'modules whose steps need an external service, those among them that '
      'continue a step of another module included, those that depend on '
      'them, and those that are then left without a provider of a role they '
      'require', () async {
    const build = PostGenStepId(ModuleId('local'), 'build');
    const local = _WithSteps(
      ModuleId('local'),
      steps: [
        PostGenStep(ToolRef('tool'), ['build'], id: build),
      ],
    );
    const external = _WithSteps(ModuleId('external'), steps: [_configure]);
    // It continues the step of local, which needs nothing outside the app,
    // with a step that does, so the app keeps local without it.
    const followUp = _WithSteps(
      ModuleId('follow_up'),
      dependsOn: {ModuleId('local')},
      steps: [
        PostGenStep(
          ToolRef('tool'),
          ['configure'],
          followUpOf: build,
          external: true,
          skippable: true,
        ),
      ],
    );
    const dependent = _WithSteps(
      ModuleId('dependent'),
      dependsOn: {ModuleId('external')},
    );
    // Push messages come only from Firebase Cloud Messaging, which depends
    // on Firebase Core, whose step configures an app in a Firebase project.
    const messages = _WithSteps(
      ModuleId('messages'),
      requires: {pushRole},
    );
    final modules = [
      ...smfModules,
      local,
      external,
      followUp,
      dependent,
      messages,
    ];

    final (:apps, :failed) = await everyModuleAppsOf(
      modules,
      withoutExternalSteps: true,
    );

    expect(failed, isEmpty);
    String without(String stateManager) => 'every module ($stateManager) '
        '(flutter_core, go_router, bottom_tabs, home, settings, onboarding, '
        'material_theme, gen_l10n, local_notifications, get_it, $stateManager, '
        'event_bus, shared_preferences, dio, revenuecat, paywall, admob, '
        'in_app_review, email_feedback, dart_define, sentry, posthog, '
        'launcher_icons, native_splash, github_actions, local)';
    expect(apps.map((app) => '$app'), [
      without('bloc'),
      without('riverpod'),
    ]);
    expect(apps.map((app) => app.everyModuleWith), [
      isEmpty,
      [RiverpodModule.id],
    ]);

    // Without the option, the apps have them all.
    final every = await everyModuleAppsOf(modules);
    expect(every.failed, isEmpty);
    for (final app in every.apps) {
      expect(
        app.modules,
        containsAll(const [
          ModuleId('local'),
          ModuleId('external'),
          ModuleId('follow_up'),
          ModuleId('dependent'),
          ModuleId('messages'),
        ]),
      );
    }
  });

  test('the options of roles reach every app', () async {
    final (:apps, :failed) = await matrixOf(
      smfModules,
      roleOptions: {'flavor': 'dev'},
    );

    expect(failed, isEmpty);
    expect(apps, isNotEmpty);
    for (final app in apps) {
      // An app of another mode of a role has that mode among its options
      // too.
      expect(
        app.roleOptions,
        {'flavor': 'dev', ...app.modes},
        reason: '$app',
      );
      expect(
        app.createArguments('app_1', '/apps'),
        contains('--flavor=dev'),
        reason: '$app',
      );
    }
  });

  test(
      'an app of the matrix has the data and the roles of its case, and the '
      'choices of the roles, such as the route it starts on', () async {
    final (:apps, :failed) = await _cliMatrix;
    MatrixApp named(String name) => apps.singleWhere((app) => app.name == name);

    expect(failed, isEmpty);
    // Of the modules of the CLI, only home has a route that can start the
    // app; an app with a router but without it starts on the fallback
    // screen of its app entry, and an app without a router has no route.
    for (final app in apps) {
      final input = routerRole.hookInput(app.hook!);
      expect(
        routerRole.startIn(input)?.fullName,
        app.modules.contains(HomeModule.id) ? 'home.home' : isNull,
        reason: '$app',
      );
      expect(input.context, ContractHarness.defaultContext, reason: '$app');
    }
    expect(
      named('flutter_core with router').hook!.presentRoles,
      contains(routerRole),
    );
    expect(
      named('flutter_core').hook!.presentRoles,
      isNot(contains(routerRole)),
    );
    expect(const MatrixApp('home', [HomeModule.id]).hook, isNull);
  });

  test(
      'an app of the matrix names every module, asks nothing and allows the '
      'warnings that it has on purpose', () {
    const app = MatrixApp(
      'home with router',
      [ModuleId('flutter_core'), ModuleId('router'), ModuleId('home')],
      roleOptions: {'start': '/home', 'unset': null},
      warnings: ['router.no_main_navigation', 'router.no_start'],
    );

    expect(app.createArguments('app_1', '/apps'), [
      'create',
      'app_1',
      '-m',
      'flutter_core,router,home',
      '--start=/home',
      '-o',
      '/apps',
      '--on-conflict',
      'replace',
      '--no-input',
      '--skip-external-setup',
      '--no-dart-fix',
      '--allow-warning=router.no_main_navigation',
      '--allow-warning=router.no_start',
      '--strict',
    ]);
    // An app without warnings allows none, so --strict stops on any.
    expect(
      const MatrixApp('home', [ModuleId('home')]).createArguments('a', '/b'),
      isNot(contains(startsWith('--allow-warning'))),
    );
    // As smf create makes an app by default, with the full dart fix, and
    // otherwise the same.
    expect(
      app.createArguments('app_1', '/apps', dartFix: true),
      [
        for (final argument in app.createArguments('app_1', '/apps'))
          if (argument != '--no-dart-fix') argument,
      ],
    );
  });

  group('the apps of the other values of a mode option of a role', () {
    /// The names of [apps].
    List<String> names(List<MatrixApp> apps) => [
          for (final app in apps) app.name,
        ];

    test(
        'are the apps with every module once more for each other value, with '
        'the option, the value as their mode and as the choice of the role, '
        'and the providers of the app with their modules', () async {
      final (:apps, :failed) = await modeAppsOf(doorsOfWood);
      final every = await everyModuleAppsOf(doorsOfWood);

      expect(failed, isEmpty);
      expect(names(every.apps), ['every module (oak)', 'every module (pine)']);
      expect(names(apps), [
        'every module (oak) --access=guests',
        'every module (oak) --access=anyone',
        'every module (pine) --access=guests',
        'every module (pine) --access=anyone',
      ]);
      for (final (index, app) in apps.indexed) {
        final twin = every.apps[index ~/ 2];
        final value = const ['guests', 'anyone'][index % 2];

        expect(app.modes, {'access': value}, reason: app.name);
        expect(app.modules, twin.modules, reason: app.name);
        expect(app.everyModuleWith, twin.everyModuleWith, reason: app.name);
        expect(
          app.createArguments('app_1', '/apps'),
          contains('--access=$value'),
          reason: app.name,
        );
        expect(doors.modeIn(app.hook!, 'access'), value, reason: app.name);
        // The app with the first value gets no value from the matrix: the
        // role chooses it.
        expect(twin.modes, isEmpty, reason: twin.name);
        expect(
          twin.createArguments('app_1', '/apps'),
          isNot(contains(startsWith('--access'))),
          reason: twin.name,
        );
        expect(doors.modeIn(twin.hook!, 'access'), 'members');
      }
    });

    test(
        'leave the app with the first value without the option on the '
        'command line, though its role asked the harness for a value, and '
        'with the other answers of the harness, which a run without a '
        'terminal needs', () async {
      final (:apps, :failed) = await matrixOf(
        const [FlutterCoreModule(), fence],
      );
      MatrixApp named(String name) =>
          apps.singleWhere((app) => app.name == name);

      expect(failed, isEmpty);
      expect(names(apps), [
        'flutter_core',
        'fence',
        'gate by fence --latch=shut',
      ]);
      // The role asked for the latch and for the side, and the harness
      // answered with the first value of each.
      final open = named('fence');
      expect(gate.modeIn(open.hook!, 'latch'), 'open');
      expect(gate.modeIn(open.hook!, 'side'), 'front');
      expect(open.modes, isEmpty);
      // The side is no mode option, so `smf create` gets the answer. It
      // gets no latch: the role chooses the first value without it, as for
      // a user who does not give the option.
      expect(open.roleOptions, {'side': 'front'});
      expect(
        open.createArguments('app_1', '/apps'),
        allOf(
          contains('--side=front'),
          isNot(contains(startsWith('--latch'))),
        ),
      );
      // The app of the other value gets it, and the answer for the side.
      final shut = named('gate by fence --latch=shut');
      expect(gate.modeIn(shut.hook!, 'latch'), 'shut');
      expect(shut.modes, {'latch': 'shut'});
      expect(shut.roleOptions, {'latch': 'shut', 'side': 'front'});
      expect(
        shut.createArguments('app_1', '/apps'),
        containsAll(['--latch=shut', '--side=front']),
      );
    });

    test(
        'are none for modules without such an option, and for an option that '
        'the options of every app give a value', () async {
      final without = await modeAppsOf(
        const [FlutterCoreModule(), BlocModule(), RiverpodModule()],
      );
      expect(without.failed, isEmpty);
      expect(without.apps, isEmpty);

      final fixed = await modeAppsOf(
        doorsOfWood,
        roleOptions: const {'access': 'guests'},
      );
      expect(fixed.failed, isEmpty);
      expect(fixed.apps, isEmpty);
      // Every app of the matrix then has that value, and none is the app of
      // a mode.
      final (:apps, :failed) = await matrixOf(
        doorsOfWood,
        roleOptions: const {'access': 'guests'},
      );
      expect(failed, isEmpty);
      for (final app in apps) {
        expect(app.modes, isEmpty, reason: app.name);
        expect(app.roleOptions, {'access': 'guests'}, reason: app.name);
      }
      expect(names(apps), isNot(contains(contains(' --'))));
    });

    test(
        'are the last apps of the matrix, after its apps with every module, '
        'each an app of its own next to the app with its modules and the '
        'first value', () async {
      final (:apps, :failed) = await matrixOf(doorsOfWood);

      expect(failed, isEmpty);
      expect(names(apps), [
        'flutter_core',
        'lock',
        'oak',
        'pine',
        // The apps of the provider of the role for the other values.
        'doors by lock --access=guests',
        'doors by lock --access=anyone',
        'every module (oak)',
        'every module (pine)',
        'every module (oak) --access=guests',
        'every module (oak) --access=anyone',
        'every module (pine) --access=guests',
        'every module (pine) --access=anyone',
      ]);
      expect(
        [for (final app in apps) app.modes['access']],
        [
          for (final _ in apps.take(4)) isNull,
          'guests',
          'anyone',
          isNull,
          isNull,
          'guests',
          'anyone',
          'guests',
          'anyone',
        ],
      );
      // Each is an app with every module too, with the providers of the app
      // with its modules.
      expect(
        {
          for (final app in apps)
            if (app.everyModuleWith case final providers?) app.name: providers,
        },
        {
          'every module (oak)': isEmpty,
          'every module (pine)': [pine.id],
          'every module (oak) --access=guests': isEmpty,
          'every module (oak) --access=anyone': isEmpty,
          'every module (pine) --access=guests': [pine.id],
          'every module (pine) --access=anyone': [pine.id],
        },
      );
    });

    test(
        'come after every other app of the matrix, so the others have the '
        'same numbers whichever of them a run takes', () async {
      // Two roles with a mode option: a pairwise covering takes only some
      // of the apps of their values.
      const modules = [...doorsOfWood, tower];
      bool isMode(MatrixApp app) =>
          app.everyModuleWith != null && app.modes.isNotEmpty;

      final all = await matrixOf(modules);
      final pairwise = await matrixOf(
        modules,
        everyModuleApps: EveryModuleCombinations.pairwise,
      );
      final named = await matrixOf(
        modules,
        everyModuleApps: const NamedEveryModuleApp('every module (oak)'),
      );

      final others = names(all.apps.where((app) => !isMode(app)).toList());
      expect(others, [
        'flutter_core',
        'lock',
        'oak',
        'pine',
        'tower',
        'doors by lock --access=guests',
        'doors by lock --access=anyone',
        'bells by tower --chime=off',
        'every module (oak)',
        'every module (pine)',
      ]);
      expect(names(all.apps).take(others.length), others);
      expect(names(pairwise.apps).take(others.length), others);
      // Two values of one option and one of the other, with each of the
      // two providers of the wood.
      expect(all.apps.skip(others.length), hasLength(10));
      expect(pairwise.apps.skip(others.length), hasLength(lessThan(10)));
      expect(
        pairwise.apps.skip(others.length),
        everyElement(predicate(isMode, 'an app with every module of a mode')),
      );
      // A run for one app with every module has none of them.
      expect(names(named.apps), others.take(9));
    });

    test(
        'are the app of the provider of the role for a value when that app '
        'has every module, which is then an app with every module of that '
        'mode, apart from the app with the first value', () async {
      final (:apps, :failed) = await matrixOf(
        const [FlutterCoreModule(), lock],
      );

      expect(failed, isEmpty);
      expect(
        [
          for (final app in apps)
            '${app.name}: ${app.everyModuleWith} ${app.modes}',
        ],
        [
          'flutter_core: null {}',
          // The app with every module and the first value.
          'lock: [] {}',
          'doors by lock --access=guests: [] {access: guests}',
          'doors by lock --access=anyone: [] {access: anyone}',
        ],
      );
    });

    test('that the contract harness finds errors in are among the failed ones',
        () async {
      const modules = [FlutterCoreModule(), lock, _Broken()];

      final modes = await modeAppsOf(modules);
      final (:apps, :failed) = await matrixOf(modules);

      expect(modes.apps, isEmpty);
      expect(
        [for (final result in modes.failed) '${result.contractCase}'],
        ['every module --access=guests', 'every module --access=anyone'],
      );
      expect(
        [for (final result in failed) '${result.contractCase}'],
        containsAll(
          ['every module --access=guests', 'every module --access=anyone'],
        ),
      );
      expect(names(apps), isNot(contains(startsWith('every module'))));
    });
  });

  test(
      'the report of the app tests names the answer of CI that the probe of '
      'each asks for, if it asks for one, and what gives the verdict on it',
      () async {
    final cli = await _appTestsOf('smf_flutter_cli');
    const probe = 'integration_test/probe.dart';

    final report = await appTestsReport(
      [
        MatrixAppTest(
          '$cli/messages',
          appliesTo: (_) => true,
          startProbe: const MatrixStartProbe(
            probe,
            'probeMessages',
            answer: 'messages',
          ),
        ),
        MatrixAppTest(
          '$cli/events',
          appliesTo: (_) => true,
          startProbe: const MatrixStartProbe(
            probe,
            'probeEvents',
            answer: 'events',
            verdict: MatrixAnswerVerdict.exitCode,
          ),
        ),
        MatrixAppTest(
          '$cli/walk',
          appliesTo: (_) => true,
          startProbe: const MatrixStartProbe(probe, 'probeRoutes'),
        ),
        MatrixAppTest('$cli/plain', appliesTo: (_) => true),
      ],
      modules: const [FlutterCoreModule()],
      packages: const {FlutterCoreModule.id: 'smf_flutter_core'},
      apps: () async => const [
        MatrixApp('app', [FlutterCoreModule.id]),
      ],
    );

    expect(
      [for (final test in report) (test['answer'], test['verdict'])],
      [('messages', 'app'), ('events', 'exitCode'), (null, null), (null, null)],
    );
    for (final test in report.sublist(2)) {
      expect(test.containsKey('answer'), isFalse);
      expect(test.containsKey('verdict'), isFalse);
    }
  });

  test(
      'the report of the app tests names the modules of the package that '
      'keeps each, the apps it applies to without them, and the roles whose '
      'contract it checks', () async {
    final home = await _appTestsOf('smf_home_flutter');
    final cli = await _appTestsOf('smf_flutter_cli');
    const packages = {
      FlutterCoreModule.id: 'smf_flutter_core',
      HomeModule.id: 'smf_home_flutter',
    };
    const withHome = MatrixApp(
      'with home',
      [FlutterCoreModule.id, HomeModule.id],
      roleOptions: {'start': '/home'},
    );
    const withoutHome = MatrixApp('without home', [FlutterCoreModule.id]);
    // An app with every module, with home in place of the first provider of
    // a role.
    const everyModule = MatrixApp(
      'every module',
      [FlutterCoreModule.id, HomeModule.id],
      everyModuleWith: [HomeModule.id],
    );
    var built = 0;
    Future<List<MatrixApp>> apps() async {
      built++;
      return const [withHome, withoutHome, everyModule];
    }

    final report = await appTestsReport(
      [
        // Tests of home that apply to every app, to the apps with home, to
        // the apps with the option of home, and to the apps with every
        // module, which the apps keep without it, and to the app with every
        // module and home, which it does not.
        MatrixAppTest('$home/everywhere', appliesTo: (_) => true),
        MatrixAppTest(
          '$home/with_home',
          appliesTo: (app) => app.modules.contains(HomeModule.id),
        ),
        MatrixAppTest(
          '$home/start',
          appliesTo: (app) => app.roleOptions['start'] == '/home',
        ),
        MatrixAppTest(
          '$home/every_module',
          appliesTo: (app) => app.everyModuleWith != null,
        ),
        MatrixAppTest(
          '$home/every_module_with_home',
          appliesTo: (app) =>
              app.everyModuleWith?.contains(HomeModule.id) ?? false,
        ),
        // A test of a package of no module of the matrix.
        MatrixAppTest('$cli/start', appliesTo: (_) => true),
        // A test of the contract of roles, which the report names by their
        // ids.
        MatrixAppTest(
          '$cli/of_roles',
          appliesTo: (app) =>
              app.hook?.presentRoles.contains(routerRole) ?? false,
          roles: {routerRole, layoutRole},
        ),
      ],
      modules: const [FlutterCoreModule(), HomeModule()],
      packages: packages,
      apps: apps,
    );

    expect(report, [
      {
        'directory': '$home/everywhere',
        'modules': ['home'],
        'appliesWithout': ['with home', 'without home', 'every module'],
        'uses': <Object>[],
        'roles': <String>[],
        'roleFunctionUses': <Object>[],
        'envKeys': <Object>[],
      },
      {
        'directory': '$home/with_home',
        'modules': ['home'],
        'appliesWithout': <String>[],
        'uses': [
          {
            'module': 'home',
            'package': 'smf_home_flutter',
            'apps': ['with home', 'every module'],
          },
        ],
        'roles': <String>[],
        'roleFunctionUses': <Object>[],
        'envKeys': <Object>[],
      },
      {
        'directory': '$home/start',
        'modules': ['home'],
        'appliesWithout': ['with home'],
        'uses': <Object>[],
        'roles': <String>[],
        'roleFunctionUses': <Object>[],
        'envKeys': <Object>[],
      },
      {
        'directory': '$home/every_module',
        'modules': ['home'],
        'appliesWithout': ['every module'],
        'uses': <Object>[],
        'roles': <String>[],
        'roleFunctionUses': <Object>[],
        'envKeys': <Object>[],
      },
      {
        'directory': '$home/every_module_with_home',
        'modules': ['home'],
        'appliesWithout': <String>[],
        'uses': [
          {
            'module': 'home',
            'package': 'smf_home_flutter',
            'apps': ['every module'],
          },
        ],
        'roles': <String>[],
        'roleFunctionUses': <Object>[],
        'envKeys': <Object>[],
      },
      {
        'directory': '$cli/start',
        'modules': <String>[],
        'appliesWithout': <String>[],
        'uses': <Object>[],
        'roles': <String>[],
        'roleFunctionUses': <Object>[],
        'envKeys': <Object>[],
      },
      {
        'directory': '$cli/of_roles',
        'modules': <String>[],
        'appliesWithout': <String>[],
        'uses': <Object>[],
        'roles': ['router', 'layout'],
        'roleFunctionUses': <Object>[],
        'envKeys': <Object>[],
      },
    ]);
    // It builds the apps once for all the tests, and not without tests.
    expect(built, 1);
    expect(
      await appTestsReport(
        const [],
        modules: const [FlutterCoreModule(), HomeModule()],
        packages: packages,
        apps: apps,
      ),
      isEmpty,
    );
    expect(built, 1);
  });

  group(
      'the report of the app tests names the uses, in the Dart files of each '
      'test, of the functions of the roles that an app can have several '
      'providers of', () {
    const path = 'lib/core/crash_reporting/crash_reporter.dart';

    /// The uses of the functions of the roles of [modules] that the report
    /// names in the tests of the [files] by path.
    Future<Object?> usesIn(
      Map<String, String> files, {
      List<SmfModule> modules = smfModules,
    }) async {
      final fileSystem = MemoryFileSystem();
      for (final MapEntry(key: path, value: text) in files.entries) {
        fileSystem.file('/tests/a/$path')
          ..createSync(recursive: true)
          ..writeAsStringSync(text);
      }
      final report = await appTestsReport(
        [MatrixAppTest('/tests/a', appliesTo: (_) => true)],
        modules: modules,
        packages: const {},
        apps: () async => const [],
        fileSystem: fileSystem,
      );
      return report.single['roleFunctionUses'];
    }

    const imports = """
import 'package:{{app_name}}/core/crash_reporting/crash_reporter.dart';
import 'package:{{app_name}}/core/crash_reporting/crash_reporter.dart'
    as role;
""";

    for (final (use, code) in [
      ('a call of it', 'createCrashReporter();'),
      ('a call of it with a prefix', 'role.createCrashReporter();'),
      ('a tear-off of it', 'final create = createCrashReporter;'),
      (
        'a tear-off of it with a prefix',
        'final create = role.createCrashReporter;'
      ),
    ]) {
      test('such as $use, through an import of its file, with its role',
          () async {
        expect(
          await usesIn({
            'test/a_test.dart': '$imports\nvoid main() {\n  $code\n}\n',
          }),
          [
            {
              'use': 'test/a_test.dart: createCrashReporter() of $path',
              'role': 'crash_reporting',
            },
          ],
        );
      });
    }

    test(
        'also through a conditional import whose configuration names its '
        'file', () async {
      expect(
        await usesIn({
          'test/a_test.dart': """
import 'stub.dart'
    if (dart.library.io) 'package:{{app_name}}/core/crash_reporting/crash_reporter.dart'
    as role;

void main() {
  role.createCrashReporter();
}
""",
        }),
        [
          {
            'use': 'test/a_test.dart: createCrashReporter() of $path',
            'role': 'crash_reporting',
          },
        ],
      );
    });

    test('but no use of a function of the same name from another file',
        () async {
      expect(
        await usesIn({
          'test/a_test.dart': """
import 'package:{{app_name}}/core/crash_reporting/crash_reporter.dart'
    as role;
import 'package:{{app_name}}/core/crash_reporting/other_crash_reporter.dart';
import 'package:{{app_name}}/core/crash_reporting/other_crash_reporter.dart'
    as other;

void main() {
  createCrashReporter();
  other.installCrashReporting();
  final create = other.createCrashReporter;
}
""",
        }),
        isEmpty,
      );
    });

    test(
        'in the files of the test by their path, of every such role, but '
        'the hidden files and those that are not Dart', () async {
      const call = """
import 'package:{{app_name}}/core/crash_reporting/crash_reporter.dart';

void main() => installCrashReporting();
""";
      const analytics = 'lib/analytics.dart: createAnalyticsService() of '
          'lib/core/analytics/analytics_service.dart';

      expect(
        await usesIn({
          'test/a_test.dart': call,
          'test/.dart_tool/b.dart': call,
          '.hidden/c.dart': call,
          'test/notes.txt': call,
          'lib/analytics.dart': """
import 'package:{{app_name}}/core/analytics/analytics_service.dart';

final analytics = createAnalyticsService();
""",
        }),
        [
          {'use': analytics, 'role': 'analytics'},
          {
            'use': 'test/a_test.dart: installCrashReporting() of $path',
            'role': 'crash_reporting',
          },
        ],
      );
    });

    test('and has none to look for of a role whose file declares only types',
        () async {
      expect(
        await usesIn(
          {
            'test/a_test.dart': """
import 'package:{{app_name}}/core/types/types.dart';

Type type() => Types;
""",
          },
          modules: const [FlutterCoreModule(), _TypesProvider()],
        ),
        isEmpty,
      );
    });

    test(
        'and fails when the contract harness renders no app of a provider of '
        'such a role, or one without the file of the role', () async {
      await expectLater(
        usesIn(
          const {},
          modules: const [FlutterCoreModule(), _BrokenAnalytics()],
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            startsWith(
              'The contract harness renders no app of broken_analytics, '
              'which provides the analytics role: error [broken_analytics]',
            ),
          ),
        ),
      );
      await expectLater(
        usesIn(
          const {},
          modules: const [FlutterCoreModule(), _TypesProvider(file: false)],
        ),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'The app of types_provider that the contract harness renders has '
                'no ${_TypesRole.file} of the types role.',
          ),
        ),
      );
    });
  });

  test(
      'the report of the app tests names the modules whose ids each uses: '
      'those that, with another module in their place, change whether it '
      'applies to an app, the values of its files there or the files it '
      'generates', () async {
    final (:apps, :failed) = await _cliMatrix;
    final withHome = [
      for (final app in apps)
        if (app.modules.contains(HomeModule.id)) app.name,
    ];
    final cli = await _appTestsOf('smf_flutter_cli');
    bool hasRouter(MatrixApp app) =>
        app.hook!.presentRoles.contains(routerRole);
    String startScreenOf(MatrixApp app) =>
        routerRole.startIn(routerRole.hookInput(app.hook!))?.fullName ?? '/';

    final report = await appTestsReport(
      [
        // The start screen that the router role chose for the app, by the
        // routes of its modules, as a value and in a file that it
        // generates.
        MatrixAppTest(
          '$cli/by_role',
          appliesTo: hasRouter,
          values: (app) => {'start_screen': startScreenOf(app)},
          generatedFiles: (app, packageName) => {
            'test/start_screen.dart': "const start = '${startScreenOf(app)}';",
          },
        ),
        // The start screen by whether the app has home, which a second
        // feature that can start the app would make wrong.
        MatrixAppTest(
          '$cli/start_by_id',
          appliesTo: hasRouter,
          values: (app) => {
            'start_screen':
                app.modules.contains(HomeModule.id) ? 'home.home' : '/',
          },
        ),
        // The apps whose case is named after home.
        MatrixAppTest(
          '$cli/by_name',
          appliesTo: (app) => app.name.startsWith('home'),
        ),
        // The apps with a router, found by looking every module of the app
        // up by its id, which fails with another module in its place.
        MatrixAppTest(
          '$cli/by_lookup',
          appliesTo: (app) => [
            for (final id in app.modules)
              smfModules.singleWhere((module) => module.descriptor.id == id),
          ].any((module) => module.descriptor.provides.contains(routerRole)),
        ),
        // A file that it generates by whether the app has home.
        MatrixAppTest(
          '$cli/files_by_id',
          appliesTo: hasRouter,
          generatedFiles: (app, packageName) => {
            'test/start_screen.dart': app.modules.contains(HomeModule.id)
                ? "const start = 'home.home';"
                : "const start = '/';",
          },
        ),
      ],
      modules: smfModules,
      packages: _packagesOf(smfModules),
      apps: () async => apps,
    );

    expect(failed, isEmpty);
    expect(withHome, isNotEmpty);
    // The apps of each module that a test uses, by the id of the module.
    Map<String, Object?> usesOf(Map<String, Object> test) => {
          for (final use in test['uses']! as List<Object>)
            if (use case {'module': final String id, 'apps': final apps})
              id: apps,
        };
    expect(report.map((test) => test['modules']), everyElement(isEmpty));
    expect(usesOf(report[0]), isEmpty);
    expect(report[1]['uses'], [
      {'module': 'home', 'package': 'smf_home_flutter', 'apps': withHome},
    ]);
    expect(usesOf(report[2]), {
      'home': ['home with localization', 'home'],
    });
    expect(
      usesOf(report[3]).keys,
      unorderedEquals([
        for (final module in smfModules) module.descriptor.id.value,
      ]),
    );
    expect(report[4]['uses'], [
      {'module': 'home', 'package': 'smf_home_flutter', 'apps': withHome},
    ]);
  });

  test(
      'the report of the app tests names each key that a test gives the apps '
      'a value of, with the module that gives the app the key and its '
      'package, or the role whose template gives it, and none where nothing '
      'in the app gives it', () async {
    final home = await _appTestsOf('smf_home_flutter');
    const withHome = MatrixApp('with home', [
      FlutterCoreModule.id,
      HomeModule.id,
    ]);
    const withoutHome = MatrixApp('without home', [FlutterCoreModule.id]);
    // The apps with home have its key, as the values of the env role do.
    final env = MatrixEnv(
      file: '.env',
      toolArguments: (app) => const [],
      keys: (app) => {
        if (app.modules.contains(HomeModule.id))
          'HOME_URL': (module: HomeModule.id, role: null),
        'ROLE_KEY': (module: null, role: 'board'),
      },
    );
    final tests = [
      MatrixAppTest(
        '$home/values',
        appliesTo: (_) => true,
        envValues: (app) => {
          'HOME_URL': 'https://home.example',
          'X_KEY': null,
          'ROLE_KEY': 'a value',
        },
      ),
      MatrixAppTest('$home/none', appliesTo: (_) => true),
    ];

    Future<List<Map<String, Object>>> report({MatrixEnv? env}) =>
        appTestsReport(
          tests,
          modules: const [FlutterCoreModule(), HomeModule()],
          packages: const {
            FlutterCoreModule.id: 'smf_flutter_core',
            HomeModule.id: 'smf_home_flutter',
          },
          apps: () async => const [withHome, withoutHome],
          env: env,
        );

    final keys = [
      for (final test in await report(env: env)) test['envKeys'],
    ];
    expect(keys, [
      [
        {
          'key': 'HOME_URL',
          'module': 'home',
          'package': 'smf_home_flutter',
          'role': null,
          'apps': ['with home'],
        },
        {
          'key': 'X_KEY',
          'module': null,
          'package': null,
          'role': null,
          'apps': ['with home', 'without home'],
        },
        {
          'key': 'ROLE_KEY',
          'module': null,
          'package': null,
          'role': 'board',
          'apps': ['with home', 'without home'],
        },
        {
          'key': 'HOME_URL',
          'module': null,
          'package': null,
          'role': null,
          'apps': ['without home'],
        },
      ],
      <Object>[],
    ]);
    // Without the keys of the apps, nothing gives a key.
    expect(
      (await report()).first['envKeys'],
      [
        for (final key in const ['HOME_URL', 'X_KEY', 'ROLE_KEY'])
          {
            'key': key,
            'module': null,
            'package': null,
            'role': null,
            'apps': ['with home', 'without home'],
          },
      ],
    );
  });

  group('runMatrix', () {
    late List<String> log;
    late List<List<String>> created;
    late List<String> tested;
    late List<MatrixEnv?> testedWith;

    setUp(() {
      log = [];
      created = [];
      tested = [];
      testedWith = [];
    });

    Future<int> run({
      List<SmfModule> modules = const [FlutterCoreModule()],
      int createCode = 0,
      List<LeftOut> leftOut = const [],
      List<SkippedStep> skippedSteps = const [],
      int analyzeCode = 0,
      String? analyzeOutput,
      List<MatrixAppTest> appTests = const [],
      Set<Role> testedRoles = const {},
      int testCode = 0,
      Set<String>? only,
      bool everyModule = false,
      EveryModuleSelection everyModuleApps = EveryModuleCombinations.all,
      MatrixEnv? env,
      bool dartFix = false,
    }) =>
        runMatrix(
          modules,
          directory: '/apps',
          appTests: MatrixAppTests(appTests, testedRoles: testedRoles),
          selection: MatrixSelection(
            only: only,
            everyModule: everyModule,
            everyModuleApps: everyModuleApps,
            dartFix: dartFix,
          ),
          env: env,
          commands: MatrixCommands(
            log: log.add,
            create: (arguments, onCreated) async {
              created.add(arguments);
              if (createCode == 0) {
                onCreated(
                  GeneratedApp(
                    name: arguments[1],
                    path: '/apps/${arguments[1]}',
                    leftOut: leftOut,
                    skippedSteps: skippedSteps,
                  ),
                );
              }
              return createCode;
            },
            analyze: (directory) async =>
                (analyzeCode, analyzeOutput ?? 'Analyzed $directory'),
            test: (generated, app, tests, {env}) async {
              tested.add(
                '${generated.name} (${app.name}): '
                '${[for (final test in tests) test.directory].join(', ')}',
              );
              testedWith.add(env);
              return (testCode, 'Tested ${generated.path}');
            },
          ),
        );

    test('generates and analyzes every app', () async {
      expect(await run(), 0);

      expect(created.single.take(2), ['create', 'app_1']);
      expect(log, [
        '\n=== app_1: flutter_core (flutter_core)',
        'Analyzed /apps/app_1',
        '\n1 apps generated in /apps.',
      ]);
    });

    test(
        'generates each app without the full dart fix, to check the '
        'generated code as it is, and with it when told, as smf create makes '
        'an app by default', () async {
      expect(await run(), 0);
      expect(created.single, contains('--no-dart-fix'));

      created.clear();
      expect(await run(dartFix: true), 0);
      expect(created.single.take(2), ['create', 'app_1']);
      expect(created.single, isNot(contains('--no-dart-fix')));
      expect(created.single, isNot(contains('--dart-fix')));
    });

    test(
        'fails when an app is not generated, is left without a module or '
        'has issues', () async {
      expect(await run(createCode: 1), 1);
      expect(
        log.last,
        'app_1 (flutter_core (flutter_core)): smf create exited with 1.',
      );

      expect(
        await run(leftOut: const [LeftOut(ModuleId('x'), 'broken')]),
        1,
      );
      expect(log.last, contains('smf create left out x.'));

      expect(await run(analyzeCode: 3), 1);
      expect(log.last, contains('flutter analyze exited with 3.'));
    });

    test(
        'fails an app whose analysis has only an info that Flutter 3.50 '
        'deprecates its material library, as flutter analyze of a user does',
        () async {
      const deprecated = "   info • 'package:flutter/material.dart' is "
          "deprecated and shouldn't be used. Use "
          'package:material_ui/material_ui.dart instead • lib/app.dart:6:1 • '
          'deprecated_member_use';

      expect(
        await run(
          analyzeCode: 1,
          analyzeOutput: '$deprecated\n\n1 issue found.',
        ),
        1,
      );
      expect(log.last, contains('flutter analyze exited with 1.'));
    });

    test('fails when a step failed, not when CI leaves it for later', () async {
      const later = SkippedStep(
        'Log in',
        'firebase login',
        'the run skips external setup',
      );
      expect(await run(skippedSteps: const [later]), 0);

      expect(
        await run(
          skippedSteps: const [
            later,
            SkippedStep(
              'Configure',
              'flutterfire configure',
              'it exited with code 1',
              failed: true,
            ),
          ],
        ),
        1,
      );
      expect(
        log.last,
        'app_1 (flutter_core (flutter_core)): the step Configure: '
        'flutterfire configure (it exited with code 1).',
      );
    });

    test('runs the tests that apply to an app once it passed the analysis',
        () async {
      final core = MatrixAppTest(
        '/tests/core',
        appliesTo: (app) => app.modules.contains(FlutterCoreModule.id),
      );
      final other = MatrixAppTest(
        '/tests/other',
        appliesTo: (app) => app.modules.contains(const ModuleId('other')),
      );

      expect(await run(appTests: [core]), 0);
      expect(tested, ['app_1 (flutter_core): /tests/core']);
      expect(log, [
        '\n=== app_1: flutter_core (flutter_core)',
        'Analyzed /apps/app_1',
        'Tested /apps/app_1',
        '\n1 apps generated in /apps.',
      ]);

      // Only the tests that apply to the app go into it.
      expect(await run(appTests: [core, other]), 1);
      expect(tested, hasLength(2));
      expect(tested.last, 'app_1 (flutter_core): /tests/core');

      expect(await run(appTests: [core], analyzeCode: 1), 1);
      expect(tested, hasLength(2));

      expect(await run(appTests: [core], testCode: 2), 1);
      expect(tested, hasLength(3));
      expect(
        log.last,
        'app_1 (flutter_core (flutter_core)): its tests failed with the exit '
        'code 2.',
      );
    });

    test(
        'gives the tests of each app the values of the apps of the run, for '
        'the file of the values and the arguments of flutter test', () async {
      final core = MatrixAppTest('/tests/core', appliesTo: (app) => true);
      final env = MatrixEnv(
        file: '.values',
        toolArguments: (app) => [],
        keys: (app) => const {},
      );

      expect(await run(appTests: [core], env: env), 0);
      expect(await run(appTests: [core]), 0);
      expect(testedWith, [same(env), isNull]);
    });

    test('checks only the apps it is given, which keep their numbers',
        () async {
      const modules = [FlutterCoreModule(), BlocModule()];
      final bloc = MatrixAppTest(
        '/tests/bloc',
        appliesTo: (app) => app.modules.contains(BlocModule.id),
      );

      expect(
        await run(modules: modules, appTests: [bloc], only: {'bloc'}),
        0,
      );
      expect(created.single.take(2), ['create', 'app_2']);
      expect(tested, ['app_2 (bloc): /tests/bloc']);
      expect(log.last, '\n1 apps generated in /apps.');

      // Tests of an app that is not checked do not run, and are no problem.
      expect(
        await run(modules: modules, appTests: [bloc], only: {'flutter_core'}),
        0,
      );
      expect(created.last.take(2), ['create', 'app_1']);
      expect(tested, hasLength(1));
    });

    test(
        'checks only the apps with every module when it is asked to, also '
        'those that other cases built already', () async {
      const modules = [FlutterCoreModule(), BlocModule(), RiverpodModule()];

      expect(await run(modules: modules, everyModule: true), 0);

      // The app of bloc is the app with every module and bloc, and that of
      // riverpod the one with riverpod.
      expect(
        created.map((arguments) => arguments.take(4).join(' ')),
        [
          'create app_2 -m bloc,flutter_core',
          'create app_3 -m riverpod,flutter_core',
        ],
      );
      expect(log.last, '\n2 apps generated in /apps.');
    });

    test('fails when it is given an app that the matrix does not have',
        () async {
      expect(await run(only: {'flutter_core', 'bloc'}), 1);

      expect(created, hasLength(1));
      expect(log.sublist(log.indexOf('Problems:') + 1), [
        'No app of the matrix is bloc.',
      ]);
    });

    test('fails when tests apply to no app', () async {
      final other = MatrixAppTest(
        '/tests/other',
        appliesTo: (app) => app.modules.contains(const ModuleId('other')),
      );

      expect(await run(appTests: [other]), 1);
      expect(tested, isEmpty);
      expect(log.last, 'The tests of /tests/other apply to no app.');
    });

    test(
        'for one app with every module holds the tests against the matrix '
        'with all of them, which other runs check: tests of another of '
        'them, or of the apps of another value of a mode option, are no '
        'problem, and tests that apply to no app of that matrix are', () async {
      const oak = NamedEveryModuleApp('every module (oak)');
      final ofPine = MatrixAppTest(
        '/tests/pine',
        appliesTo: (app) =>
            app.everyModuleWith != null &&
            app.modules.contains(const ModuleId('pine')),
      );
      final ofGuests = MatrixAppTest(
        '/tests/guests',
        appliesTo: (app) =>
            app.everyModuleWith != null &&
            doors.modeIn(app.hook!, 'access') == 'guests',
      );
      // A test of the role of the wood in the apps with every module, where
      // the run has no app with pine, its second provider.
      final ofWood = MatrixAppTest(
        '/tests/wood',
        appliesTo: (app) => app.everyModuleWith != null,
        roles: {wood},
      );
      final ofNone = MatrixAppTest(
        '/tests/none',
        appliesTo: (app) => app.modules.contains(const ModuleId('other')),
      );

      expect(
        await run(
          modules: doorsOfWood,
          appTests: [ofPine, ofGuests, ofWood],
          testedRoles: {wood},
          everyModule: true,
          everyModuleApps: oak,
        ),
        0,
        reason: log.join('\n'),
      );
      // It checks its app alone, with the tests that apply to it.
      expect(created.single.take(2), ['create', 'app_7']);
      expect(tested, ['app_7 (every module (oak)): /tests/wood']);

      expect(
        await run(
          modules: doorsOfWood,
          appTests: [ofPine, ofGuests, ofNone],
          everyModule: true,
          everyModuleApps: oak,
        ),
        1,
      );
      expect(log.sublist(log.indexOf('Problems:') + 1), [
        'The tests of /tests/none apply to no app.',
      ]);

      // A run of the matrix with a covering has the apps that CI checks,
      // so a test of an app that the covering lacks is a problem there.
      final ofAll = MatrixAppTest(
        '/tests/all',
        appliesTo: (app) =>
            app.hook!.presentRoles.containsAll([doors, bells]) &&
            doors.modeIn(app.hook!, 'access') == 'guests' &&
            bells.modeIn(app.hook!, 'chime') == 'off',
      );
      expect(
        await run(
          modules: const [...doorsOfWood, tower],
          appTests: [ofAll],
          everyModuleApps: EveryModuleCombinations.pairwise,
        ),
        0,
      );
      log.clear();
      expect(
        await run(
          modules: doorsOfWood,
          appTests: [ofAll],
          everyModuleApps: EveryModuleCombinations.pairwise,
        ),
        1,
      );
      expect(log.last, 'The tests of /tests/all apply to no app.');
    });

    group('with tests of the apps of a mode option', () {
      /// The problems that the run logged.
      List<String> problems() => log.contains('Problems:')
          ? log.sublist(log.indexOf('Problems:') + 1)
          : [];

      /// The problem that the tests of [directory] read [read] of the apps
      /// [names], what it is and how an app differs without it, and would
      /// [effect] there otherwise.
      String byCase(
        String directory,
        (String, String) read,
        String effect,
        String names,
      ) =>
          'The tests of $directory read ${read.$1}: ${read.$2}, they would '
          '$effect in these apps of the matrix: $names. The name, the role '
          'options and the modes of an app say how the matrix generates it. A '
          'test takes what a role chose for the app, such as the value of a '
          'mode option, from the roles of the app (MatrixApp.hook), with a '
          'function of the role, since the role may choose it without the '
          'option.';

      const theName = (
        'the name of the app (MatrixApp.name)',
        'under another name',
      );
      const theOptions = (
        'the role options of the app (MatrixApp.roleOptions)',
        'without them',
      );
      const theModes = (
        'the modes of the app (MatrixApp.modes)',
        'without them',
      );
      const together = (
        'the name, the role options or the modes of the app, one where it '
            'lacks another',
        'under another name and without its role options and modes',
      );

      /// The apps of the other values of the option of the doors: those of
      /// their provider, and those with every module.
      const guests = 'doors by lock --access=guests, '
          'every module (oak) --access=guests, '
          'every module (pine) --access=guests';
      const anyone = 'doors by lock --access=anyone, '
          'every module (oak) --access=anyone, '
          'every module (pine) --access=anyone';
      const ofModes = 'doors by lock --access=guests, '
          'doors by lock --access=anyone, '
          'every module (oak) --access=guests, '
          'every module (oak) --access=anyone, '
          'every module (pine) --access=guests, '
          'every module (pine) --access=anyone';

      test(
          'passes when they take the mode of an app from the choice of the '
          'role, to select their apps and to fill their files', () async {
        final byChoice = MatrixAppTest(
          '/tests/doors',
          appliesTo: (app) => app.hook!.presentRoles.contains(doors),
          values: (app) => {'access': doors.modeIn(app.hook!, 'access')},
          generatedFiles: (app, packageName) => {
            'test/access.dart': "const access = '"
                "${doors.modeIn(app.hook!, 'access')}';\n",
          },
          roles: {doors},
        );
        final ofGuests = MatrixAppTest(
          '/tests/guests',
          appliesTo: (app) =>
              app.hook!.presentRoles.contains(doors) &&
              doors.modeIn(app.hook!, 'access') == 'guests',
        );

        expect(
          await run(
            modules: doorsOfWood,
            appTests: [byChoice, ofGuests],
            testedRoles: {doors},
          ),
          0,
        );
        expect(problems(), isEmpty);
        // The app of the provider of the doors and the two apps with every
        // module, each for each of the three values.
        expect(tested, hasLength(9));
        expect(tested.where((app) => app.contains('/tests/guests')), [
          'app_5 (doors by lock --access=guests): /tests/doors, /tests/guests',
          equals(
            'app_9 (every module (oak) --access=guests): /tests/doors, '
            '/tests/guests',
          ),
          equals(
            'app_11 (every module (pine) --access=guests): /tests/doors, '
            '/tests/guests',
          ),
        ]);
      });

      test(
          'fails when they select their apps by the name, the modes or the '
          'options of an app, and tells which of them they read', () async {
        final byName = MatrixAppTest(
          '/tests/name',
          appliesTo: (app) => app.name.endsWith('--access=guests'),
        );
        final byModes = MatrixAppTest(
          '/tests/modes',
          appliesTo: (app) => app.modes['access'] == 'anyone',
        );
        final byOptions = MatrixAppTest(
          '/tests/options',
          appliesTo: (app) => app.roleOptions['access'] == 'guests',
        );

        expect(
          await run(
            modules: doorsOfWood,
            appTests: [byName, byModes, byOptions],
          ),
          1,
        );
        expect(problems(), [
          equals(byCase('/tests/name', theName, 'apply otherwise', guests)),
          equals(byCase('/tests/modes', theModes, 'apply otherwise', anyone)),
          equals(
            byCase('/tests/options', theOptions, 'apply otherwise', guests),
          ),
        ]);
      });

      test(
          'fails when they take the values of their files or generate files '
          'by the options, the modes or the name of an app, also when they '
          'select nothing by it or look the app up by its name, and tells '
          'what they would do otherwise', () async {
        bool hasDoors(MatrixApp app) => app.hook!.presentRoles.contains(doors);
        final values = MatrixAppTest(
          '/tests/values',
          appliesTo: hasDoors,
          values: (app) => {'access': app.roleOptions['access'] ?? 'members'},
        );
        final files = MatrixAppTest(
          '/tests/files',
          appliesTo: hasDoors,
          generatedFiles: (app, packageName) => {
            'test/access.dart': '// ${app.modes}\n',
          },
        );
        // The name of the app in a comment of a file selects nothing, and
        // is still read from the name.
        final comment = MatrixAppTest(
          '/tests/comment',
          appliesTo: (app) => app.modes.isEmpty && hasDoors(app),
          generatedFiles: (app, packageName) => {
            'test/about.dart': '// The tests of ${app.name}.\n',
          },
        );
        // A table of the apps by their names has no other app.
        final lookup = MatrixAppTest(
          '/tests/lookup',
          appliesTo: (app) => app.modules.length == 1,
          values: (app) => {
            'kind': const {'flutter_core': 'the app entry alone'}[app.name]!,
          },
        );
        // The values that the tests give an app, by its name.
        final envValues = MatrixAppTest(
          '/tests/env',
          appliesTo: hasDoors,
          envValues: (app) => {'DOORS_OF': app.name},
        );
        // The value of the option, or else the mode: neither alone changes
        // what the test gets, since an app of a mode has both.
        final either = MatrixAppTest(
          '/tests/either',
          appliesTo: hasDoors,
          values: (app) => {
            'access':
                app.roleOptions['access'] ?? app.modes['access'] ?? 'members',
          },
        );

        expect(
          await run(
            modules: doorsOfWood,
            appTests: [values, files, comment, lookup, envValues, either],
          ),
          1,
        );
        expect(problems(), [
          equals(
            byCase(
              '/tests/values',
              theOptions,
              'get other values for their files',
              ofModes,
            ),
          ),
          equals(
            byCase('/tests/files', theModes, 'generate other files', ofModes),
          ),
          // The apps with the doors and their first value: under another
          // name the comment differs, and without their modes the tests
          // would apply to the apps of the other values too.
          equals(
            byCase(
              '/tests/comment',
              theName,
              'generate other files',
              'lock, every module (oak), every module (pine)',
            ),
          ),
          equals(
            byCase('/tests/comment', theModes, 'apply otherwise', ofModes),
          ),
          equals(byCase('/tests/lookup', theName, 'fail', 'flutter_core')),
          equals(
            byCase(
              '/tests/env',
              theName,
              'give the app other values',
              'lock, doors by lock --access=guests, doors by lock '
                  '--access=anyone, every module (oak), every module (pine), '
                  'every module (oak) --access=guests, every module (oak) '
                  '--access=anyone, every module (pine) --access=guests, every '
                  'module (pine) --access=anyone',
            ),
          ),
          equals(
            byCase(
              '/tests/either',
              together,
              'get other values for their files',
              ofModes,
            ),
          ),
        ]);
      });
    });

    group('with tests of a role', () {
      const modules = [FlutterCoreModule(), BlocModule(), RiverpodModule()];

      /// The problems that the run logged.
      List<String> problems() => log.contains('Problems:')
          ? log.sublist(log.indexOf('Problems:') + 1)
          : [];

      /// Tests of the state management role in the apps that [appliesTo]
      /// accepts.
      MatrixAppTest stateTest(bool Function(MatrixApp app) appliesTo) =>
          MatrixAppTest(
            '/tests/state',
            appliesTo: appliesTo,
            roles: {stateManagementRole},
          );

      /// The problem that the tests of the state management role tell its
      /// provider [id] apart by its id in the apps [names].
      String byId(String id, String names) =>
          'The tests of /tests/state check the state management role, but '
          'select their apps, take the values of their files, generate files '
          'or give the app values by the id of $id, which provides it: with '
          'another module in its place, they would apply otherwise, or get '
          'or give other values or files, in these apps of the matrix: '
          '$names. A test of a role takes '
          'what it needs of the providers of the role from the roles of the '
          'app (MatrixApp.hook), such as whether the app has the role '
          '(presentRoles), so that a new provider of the role gets the test '
          'as it is.';

      test(
          'passes when they apply to an app of every provider of the role, '
          'which they select by the roles of the app', () async {
        final byRole = stateTest(
          (app) => app.hook!.presentRoles.contains(stateManagementRole),
        );
        // Tests that generate a file from the roles of the app.
        final generating = MatrixAppTest(
          '/tests/state',
          appliesTo: (app) =>
              app.hook!.presentRoles.contains(stateManagementRole),
          generatedFiles: (app, packageName) => {
            'test/roles.dart': [
              for (final role in app.hook!.presentRoles) '// ${role.id}\n',
            ].join(),
          },
          roles: {stateManagementRole},
        );

        for (final test in [byRole, generating]) {
          expect(
            await run(
              modules: modules,
              appTests: [test],
              testedRoles: {stateManagementRole},
            ),
            0,
          );
          expect(problems(), isEmpty);
        }
        expect(tested, isNotEmpty);
      });

      test(
          'fails when they leave out a provider of the role, as they do when '
          'they select the apps of another provider by its id', () async {
        final byModule = stateTest(
          (app) => app.modules.contains(BlocModule.id),
        );

        expect(await run(modules: modules, appTests: [byModule]), 1);
        expect(problems(), [
          equals(byId('bloc', 'bloc')),
          equals(
            'The tests of /tests/state check the state management role, but '
            'apply to no app with riverpod, which provides it: a test of a '
            'role applies to the apps of every provider of the role, which '
            'it selects by the role.',
          ),
        ]);
      });

      test(
          'fails when they tell the providers of the role apart by their ids, '
          'also when they apply to the apps of each', () async {
        // The apps of each provider by its id, and the apps of the modules
        // that provide the role, looked up by their ids, which finds no
        // module with another id.
        final byIds = stateTest(
          (app) =>
              app.modules.contains(BlocModule.id) ||
              app.modules.contains(RiverpodModule.id),
        );
        final byLookup = stateTest(
          (app) => app.modules.any(
            (id) => modules.any(
              (module) =>
                  module.descriptor.id == id &&
                  module.descriptor.provides.contains(stateManagementRole),
            ),
          ),
        );

        for (final test in [byIds, byLookup]) {
          expect(await run(modules: modules, appTests: [test]), 1);
          expect(problems(), [
            equals(byId('bloc', 'bloc')),
            equals(byId('riverpod', 'riverpod')),
          ]);
          log.clear();
        }

        // A value of the files by the id of a provider.
        final values = MatrixAppTest(
          '/tests/state',
          appliesTo: (app) =>
              app.hook!.presentRoles.contains(stateManagementRole),
          values: (app) => {
            'manager': app.modules.contains(BlocModule.id) ? 'bloc' : 'other',
          },
          roles: {stateManagementRole},
        );
        expect(await run(modules: modules, appTests: [values]), 1);
        expect(problems(), [equals(byId('bloc', 'bloc'))]);
        log.clear();

        // A file that the tests generate by the id of a provider.
        final files = MatrixAppTest(
          '/tests/state',
          appliesTo: (app) =>
              app.hook!.presentRoles.contains(stateManagementRole),
          generatedFiles: (app, packageName) => {
            'test/manager.dart':
                app.modules.contains(RiverpodModule.id) ? 'riverpod' : 'other',
          },
          roles: {stateManagementRole},
        );
        expect(await run(modules: modules, appTests: [files]), 1);
        expect(problems(), [equals(byId('riverpod', 'riverpod'))]);
        log.clear();

        // Values that the tests give the app by the id of a provider.
        final valuesOfApp = MatrixAppTest(
          '/tests/state',
          appliesTo: (app) =>
              app.hook!.presentRoles.contains(stateManagementRole),
          envValues: (app) => {
            'STATE_MANAGER':
                app.modules.contains(BlocModule.id) ? 'bloc' : null,
          },
          roles: {stateManagementRole},
        );
        expect(await run(modules: modules, appTests: [valuesOfApp]), 1);
        expect(problems(), [equals(byId('bloc', 'bloc'))]);
      });

      test(
          'fails when no test checks a role that the matrix tests, for each '
          'provider of the role', () async {
        // Tests of what only one provider does name no role.
        final ofBloc = MatrixAppTest(
          '/tests/bloc',
          appliesTo: (app) => app.modules.contains(BlocModule.id),
        );

        expect(
          await run(
            modules: modules,
            appTests: [ofBloc],
            testedRoles: {stateManagementRole},
          ),
          1,
        );
        expect(problems(), [
          for (final id in ['bloc', 'riverpod'])
            equals(
              'No test of the state management role applies to an app with '
              '$id, which provides it: nothing checks at runtime that $id '
              'keeps the contract of the role.',
            ),
        ]);

        // A role that no module provides has nothing to check.
        expect(
          await run(modules: modules, testedRoles: {routerRole}),
          0,
        );
      });

      test(
          'leaves out a provider that the matrix has no app of, whose cases '
          'failed', () async {
        expect(
          await run(
            modules: const [FlutterCoreModule(), _BrokenAnalytics()],
            testedRoles: {analyticsRole},
          ),
          1,
        );
        // Only the cases that failed are problems: those of the provider and
        // of the app with every module, each also for the other value of the
        // mode option of the analytics role.
        expect(problems(), [
          startsWith('broken_analytics: error [broken_analytics]'),
          startsWith(
            'analytics by broken_analytics --analytics-collection=off: '
            'error [broken_analytics]',
          ),
          startsWith('every module: error [broken_analytics]'),
          startsWith(
            'every module --analytics-collection=off: error [broken_analytics]',
          ),
        ]);
      });
    });

    test('fails when the contract harness finds errors in a case', () async {
      expect(
        await run(modules: const [FlutterCoreModule(), _Broken()]),
        1,
      );

      final problems = log.sublist(log.indexOf('Problems:') + 1);
      expect(problems, [
        startsWith('broken: error [broken]: broken failed to contribute'),
        startsWith('every module: error [broken]'),
      ]);
    });
  });

  group('createEveryModuleApps', () {
    late List<String> log;
    late List<List<String>> created;

    setUp(() {
      log = [];
      created = [];
    });

    /// The values of the apps, whose tool arguments are [toolArguments].
    MatrixEnv envWith(List<String> Function(MatrixApp app) toolArguments) =>
        MatrixEnv(
          file: '.env',
          toolArguments: toolArguments,
          keys: (_) => const {},
        );

    /// Creates the apps, with the values of [env], none by default, in
    /// [fileSystem], a new one by default, with a create that generates
    /// each app there as an empty directory.
    Future<int> create({
      List<SmfModule> modules = smfModules,
      String name = 'start_app',
      bool withoutExternalSteps = false,
      List<String> options = const [],
      int code = 0,
      bool generates = true,
      List<LeftOut> leftOut = const [],
      List<SkippedStep> skippedSteps = const [],
      MatrixEnv? env,
      MemoryFileSystem? fileSystem,
    }) {
      final apps = fileSystem ?? MemoryFileSystem();
      return createEveryModuleApps(
        modules,
        directory: apps.directory('/apps'),
        name: name,
        options: options,
        apps: EveryModuleApps(withoutExternalSteps: withoutExternalSteps),
        env: env ?? envWith((_) => const []),
        commands: MatrixCommands(
          log: log.add,
          create: (arguments, onCreated) async {
            created.add(arguments);
            if (generates) {
              apps
                  .directory('/apps/${arguments[1]}')
                  .createSync(recursive: true);
              onCreated(
                GeneratedApp(
                  name: arguments[1],
                  path: '/apps/${arguments[1]}',
                  leftOut: leftOut,
                  skippedSteps: skippedSteps,
                ),
              );
            }
            return code;
          },
        ),
      );
    }

    /// The paths of the files and the directories right in /apps of
    /// [fileSystem], each with the text of a file.
    Map<String, String?> appsIn(MemoryFileSystem fileSystem) => {
          for (final entity in fileSystem.directory('/apps').listSync())
            entity.path: switch (entity) {
              final File file => file.readAsStringSync(),
              _ => null,
            },
        };

    test(
        'writes next to each app, outside it, the arguments of the flutter '
        'tool that build the app with its values, one on each line, and an '
        'empty file for an app that needs none', () async {
      final fileSystem = MemoryFileSystem();
      fileSystem.file('/apps/start_app_riverpod.tool_arguments')
        ..createSync(recursive: true)
        ..writeAsStringSync('--of-an-earlier-run\n');

      expect(
        await create(
          env: envWith(
            (app) => app.modules.contains(RiverpodModule.id)
                ? const ['--dart-define-from-file=.env', 'two words']
                : const [],
          ),
          fileSystem: fileSystem,
        ),
        0,
      );

      expect(appsIn(fileSystem), {
        '/apps/start_app': null,
        '/apps/start_app$toolArgumentsExtension': '',
        '/apps/start_app_riverpod': null,
        '/apps/start_app_riverpod$toolArgumentsExtension':
            '--dart-define-from-file=.env\ntwo words\n',
      });
      expect(fileSystem.directory('/apps/start_app').listSync(), isEmpty);
      expect(log, isNot(contains('Problems:')));
    });

    test(
        'the tool of the matrix gives each app with every module of the CLI '
        'the arguments of the provider of its values', () async {
      final fileSystem = MemoryFileSystem();

      expect(await create(env: matrixEnv, fileSystem: fileSystem), 0);

      final files = appsIn(fileSystem);
      expect(
        files.keys,
        unorderedEquals([
          '/apps/start_app',
          '/apps/start_app.tool_arguments',
          '/apps/start_app_riverpod',
          '/apps/start_app_riverpod.tool_arguments',
        ]),
      );
      // Every app with every module has keys of the env role, so a release
      // build of it needs the arguments of its provider.
      for (final arguments in [
        files['/apps/start_app.tool_arguments'],
        files['/apps/start_app_riverpod.tool_arguments'],
      ]) {
        expect(arguments, matches(RegExp(r'^(\S[^\n]*\n)+$')));
      }
    });

    /// A file system with a file of the tool arguments of an earlier run
    /// next to each app.
    MemoryFileSystem withEarlierFiles() {
      final fileSystem = MemoryFileSystem();
      for (final app in ['start_app', 'start_app_riverpod']) {
        fileSystem.file('/apps/$app$toolArgumentsExtension')
          ..createSync(recursive: true)
          ..writeAsStringSync('--of-an-earlier-run\n');
      }
      return fileSystem;
    }

    test(
        'deletes the file of the tool arguments of an earlier run, and writes '
        'none for an argument that the file cannot hold or an app that is not '
        'generated; with --explain the files stay', () async {
      for (final argument in ['', 'two\nlines', 'a\rb']) {
        final fileSystem = withEarlierFiles();
        expect(
          await create(
            env: envWith((_) => ['--first', argument]),
            fileSystem: fileSystem,
          ),
          1,
          reason: argument,
        );
        expect(
          log.sublist(log.lastIndexOf('Problems:') + 1),
          [
            for (final app in ['start_app', 'start_app_riverpod'])
              allOf(
                startsWith('$app (every module ('),
                endsWith(
                  'a tool argument of the app is empty or has a line break, '
                  'which /apps/$app.tool_arguments cannot hold.',
                ),
              ),
          ],
          reason: argument,
        );
        expect(
          appsIn(fileSystem),
          {'/apps/start_app': null, '/apps/start_app_riverpod': null},
        );
      }

      final notGenerated = withEarlierFiles();
      expect(
        await create(
          code: 1,
          generates: false,
          env: envWith((_) => const ['--a']),
          fileSystem: notGenerated,
        ),
        1,
      );
      expect(appsIn(notGenerated), isEmpty);

      final explained = withEarlierFiles();
      final earlier = appsIn(explained);
      expect(
        await create(
          options: const ['--explain'],
          generates: false,
          env: envWith((_) => const ['--a']),
          fileSystem: explained,
        ),
        0,
      );
      expect(appsIn(explained), earlier);
    });

    test(
        'generates each app with every module under a name of its own, '
        'with the options of CI and the options given', () async {
      expect(
        await create(
          withoutExternalSteps: true,
          options: const ['--org', 'com.example.ci'],
        ),
        0,
      );

      List<String> arguments(String name, String stateManager) => [
            'create',
            name,
            '-m',
            [
              'flutter_core',
              'go_router',
              'bottom_tabs',
              'home',
              'settings',
              'onboarding',
              'material_theme',
              'gen_l10n',
              'local_notifications',
              'get_it',
              stateManager,
              'event_bus',
              'shared_preferences',
              'dio',
              'revenuecat',
              'paywall',
              'admob',
              'in_app_review',
              'email_feedback',
              'dart_define',
              'sentry',
              'posthog',
              'launcher_icons',
              'native_splash',
              'github_actions',
            ].join(','),
            '-o',
            '/apps',
            '--on-conflict',
            'replace',
            '--no-input',
            '--skip-external-setup',
            '--no-dart-fix',
            '--strict',
            '--org',
            'com.example.ci',
          ];
      expect(created, [
        arguments('start_app', 'bloc'),
        arguments('start_app_riverpod', 'riverpod'),
      ]);
      expect(log, [
        startsWith('\n=== start_app: every module (bloc) (flutter_core, '),
        startsWith('\n=== start_app_riverpod: every module (riverpod) '),
      ]);

      // With every module, Firebase among them.
      expect(await create(), 0);
      expect(created.last, contains(startsWith('flutter_core,')));
      expect(
        created.last[created.last.indexOf('-m') + 1].split(','),
        contains('firebase_core'),
      );
    });

    test(
        'fails when an app is not generated, is left without a module or '
        'a step failed', () async {
      expect(await create(code: 1), 1);
      expect(log.sublist(log.indexOf('Problems:') + 1), [
        startsWith('start_app (every module (bloc) '),
        allOf(
          startsWith('start_app_riverpod (every module (riverpod) '),
          endsWith('smf create exited with 1.'),
        ),
      ]);

      expect(await create(generates: false), 1);
      expect(log.last, endsWith('smf create exited with 0.'));

      expect(
        await create(leftOut: const [LeftOut(ModuleId('x'), 'broken')]),
        1,
      );
      expect(log.last, endsWith('smf create left out x.'));

      expect(
        await create(
          skippedSteps: const [
            SkippedStep(
              'Configure',
              'tool configure',
              'it exited with 1',
              failed: true,
            ),
          ],
        ),
        1,
      );
      expect(
        log.last,
        endsWith('the step Configure: tool configure (it exited with 1).'),
      );
    });

    test(
        'generates nothing with a name that smf create would take for an '
        'option, as when the options come before it', () async {
      expect(
        await create(name: '--org', options: const ['com.example.ci', 'x']),
        64,
      );

      expect(created, isEmpty);
      expect(log, [
        equals(
          'The name of the apps, --org, starts with -, so smf create would '
          'take it for an option: give the name right after the directory, '
          'and the options of smf create after it.',
        ),
      ]);
    });

    test('with --explain, only checks that smf create succeeds', () async {
      expect(
        await create(options: const ['--explain'], generates: false),
        0,
      );
      expect(created, everyElement(contains('--explain')));
      expect(log, isNot(contains('Problems:')));

      expect(
        await create(options: const ['--explain'], generates: false, code: 64),
        1,
      );
      expect(log.last, endsWith('smf create exited with 64.'));
    });

    test('fails when the contract harness finds errors in an app', () async {
      expect(
        await create(modules: const [FlutterCoreModule(), _Broken()]),
        1,
      );

      expect(created, isEmpty);
      expect(log, [
        'Problems:',
        startsWith('every module: error [broken]: broken failed to contribute'),
      ]);
    });
  });

  test(
      'the matrix runs flutter, but dart analyze in place of flutter analyze '
      'in a directory whose path has letters beyond ASCII', () {
    expect(matrixCommand(['analyze'], '/tmp/SMF apps/app_1'), [
      'flutter',
      'analyze',
    ]);
    expect(matrixCommand(['analyze'], '/tmp/SMF apps застосунки é/app_1'), [
      'dart',
      'analyze',
      '--fatal-infos',
    ]);
    expect(
      matrixCommand(['test'], '/tmp/SMF apps застосунки é/app_1'),
      ['flutter', 'test'],
    );
    expect(
      matrixCommand(['pub', 'add', 'dev:x'], r'C:\застосунки\app_1'),
      ['flutter', 'pub', 'add', 'dev:x'],
    );
  });

  group('analyzeApp', () {
    const deprecated = "   info • 'package:flutter/material.dart' is "
        "deprecated and shouldn't be used. Use "
        'package:material_ui/material_ui.dart instead • lib/app.dart:6:1 • '
        'deprecated_member_use';

    /// Analyzes an app whose analysis exits with [code] and prints
    /// [printed], and returns the exit code, the commands that it ran and
    /// what it said.
    Future<(int, List<String>, List<String>)> analyze(
      int code,
      String printed,
    ) async {
      final commands = <String>[];
      final said = <String>[];
      final analyzed = await analyzeApp(
        '/tmp/SMF apps/app_1',
        flutter: (arguments, directory) async {
          commands.add('${arguments.join(' ')} in $directory');
          return (code, printed);
        },
        say: said.add,
      );
      return (analyzed, commands, said);
    }

    test('analyzes the app as the matrix does, and says what it found',
        () async {
      final (code, commands, said) = await analyze(0, 'No issues found!\n');

      expect(code, 0);
      expect(commands, ['analyze in /tmp/SMF apps/app_1']);
      expect(said, ['No issues found!']);
    });

    test(
        'fails with the exit code of an analysis whose only issues are infos '
        'that Flutter 3.50 deprecates the localizations of its material and '
        'cupertino libraries, as flutter analyze of a user does', () async {
      // What flutter analyze of Flutter 3.50 reports of the code that
      // gen-l10n writes from the l10n.yaml of a published release of the
      // CLI that does not ignore those deprecations, such as 0.8.1.
      const material = "   info • 'GlobalMaterialLocalizations' is "
          "deprecated and shouldn't be used. Use GlobalMaterialLocalizations "
          'from package:material_ui/material_ui.dart instead • '
          'lib/l10n/app_localizations.dart:90:9 • deprecated_member_use';
      const cupertino = "   info • 'GlobalCupertinoLocalizations' is "
          "deprecated and shouldn't be used. Use GlobalCupertinoLocalizations "
          'from package:cupertino_ui/cupertino_ui.dart instead • '
          'lib/l10n/app_localizations.dart:91:9 • deprecated_member_use';
      final (code, _, said) =
          await analyze(1, '$material\n$cupertino\n\n2 issues found.');

      expect(code, 1);
      expect(said.single, endsWith('2 issues found.'));
    });

    test('fails with the exit code of an analysis with any other issue',
        () async {
      const unused = '   info • Unused import • lib/app.dart:1:8 • '
          'unused_import';
      final (code, _, said) =
          await analyze(1, '$deprecated\n$unused\n\n2 issues found.');

      expect(code, 1);
      expect(said.single, endsWith('2 issues found.'));
    });
  });

  test('the tests of an app go into it with their placeholders filled', () {
    final fileSystem = MemoryFileSystem();
    fileSystem.file('/tests/core/test/core_test.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        "import 'package:{{app_name}}/app.dart';\n// {{screen}}\n",
      );
    fileSystem.file('/tests/core/.hidden/notes.txt')
      ..createSync(recursive: true)
      ..writeAsStringSync('{{nothing}}');
    fileSystem.file('/tests/core/lib/options.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('const options = 1;\n');
    fileSystem.file('/tests/more/test/more_test.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('// {{app_name}}\n');
    fileSystem.file('/apps/app_1/lib/options.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('const options = 0;\n');
    const app = MatrixApp('home', [ModuleId('home')]);

    final added = addAppTests(
      (
        generated: const GeneratedApp(
          name: 'my_app',
          path: '/apps/app_1',
        ),
        app: app,
      ),
      [
        MatrixAppTest(
          '/tests/core',
          appliesTo: (app) => true,
          values: (app) => {'screen': '${app.modules.single}.home'},
        ),
        MatrixAppTest('/tests/more', appliesTo: (app) => true),
      ],
      fileSystem: fileSystem,
    );

    expect(added, [
      'lib/options.dart',
      'test/core_test.dart',
      'test/more_test.dart',
    ]);
    String read(String path) =>
        fileSystem.file('/apps/app_1/$path').readAsStringSync();
    expect(
      read('test/core_test.dart'),
      "import 'package:my_app/app.dart';\n// home.home\n",
    );
    expect(read('lib/options.dart'), 'const options = 1;\n');
    expect(read('test/more_test.dart'), '// my_app\n');
    expect(fileSystem.directory('/apps/app_1/.hidden').existsSync(), isFalse);
  });

  test('the tests of an app go into it only when their files fit', () {
    final fileSystem = MemoryFileSystem();
    fileSystem.file('/tests/core/test/core_test.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('// {{app_name}} {{screen}}\n');
    fileSystem.file('/tests/more/test/core_test.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('// more\n');
    const app = MatrixApp('home', [ModuleId('home')]);
    List<String> add(List<MatrixAppTest> tests) => addAppTests(
          (
            generated: const GeneratedApp(
              name: 'my_app',
              path: '/apps/app_1',
            ),
            app: app,
          ),
          tests,
          fileSystem: fileSystem,
        );
    // A problem reads as its message, also where it is printed.
    Matcher throwsProblem(String message) => throwsA(
          isA<MatrixAppTestException>()
              .having((error) => error.message, 'message', message)
              .having((error) => '$error', 'text', message),
        );

    expect(
      () => add([MatrixAppTest('/tests/core', appliesTo: (app) => true)]),
      throwsProblem(
        'The tests of /tests/core keep {{screen}} in test/core_test.dart: no '
        'value fills it.',
      ),
    );
    expect(
      () => add([
        MatrixAppTest(
          '/tests/core',
          appliesTo: (app) => true,
          values: (app) => {'screen': 'home.home'},
        ),
        MatrixAppTest('/tests/more', appliesTo: (app) => true),
      ]),
      throwsProblem(
        'The tests of /tests/core and /tests/more both have '
        'test/core_test.dart.',
      ),
    );
    expect(fileSystem.directory('/apps/app_1').existsSync(), isFalse);
  });

  test(
      'the tests of an app go into it with the files that they generate for '
      'the app of the matrix, as they generate them', () {
    final fileSystem = MemoryFileSystem();
    fileSystem.file('/tests/core/test/core/core_test.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync("import 'services.dart';\n// {{app_name}}\n");
    fileSystem.file('/tests/more/test/more_test.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('// more\n');
    const app = MatrixApp('home', [ModuleId('home')]);
    final generating = <String>[];

    final added = addAppTests(
      (
        generated: const GeneratedApp(
          name: 'my_app',
          path: '/apps/app_1',
        ),
        app: app,
      ),
      [
        MatrixAppTest(
          '/tests/core',
          appliesTo: (app) => true,
          generatedFiles: (app, packageName) {
            generating.add('${app.name} as $packageName');
            return {
              // What the app is, with the name of its package, and no
              // placeholder filled.
              'test/core/services.dart':
                  "import 'package:$packageName/app.dart';\n"
                      '// ${app.modules.single} {{app_name}}\n',
              'lib/services.dart': '// ${app.name}\n',
            };
          },
        ),
        MatrixAppTest('/tests/more', appliesTo: (app) => true),
      ],
      fileSystem: fileSystem,
    );

    expect(generating, ['home as my_app']);
    expect(added, [
      'test/core/core_test.dart',
      'test/core/services.dart',
      'lib/services.dart',
      'test/more_test.dart',
    ]);
    String read(String path) =>
        fileSystem.file('/apps/app_1/$path').readAsStringSync();
    expect(read('test/core/core_test.dart'), contains('// my_app\n'));
    expect(
      read('test/core/services.dart'),
      "import 'package:my_app/app.dart';\n// home {{app_name}}\n",
    );
    expect(read('lib/services.dart'), '// home\n');
  });

  test(
      'the files that tests generate go into the app of the matrix only at '
      'paths in it that no other file of the tests has', () {
    final fileSystem = MemoryFileSystem();
    fileSystem.file('/tests/core/test/core_test.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('// core\n');
    fileSystem.file('/tests/more/test/more_test.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('// more\n');
    const app = MatrixApp('home', [ModuleId('home')]);
    List<String> add(
      Map<String, String> files, {
      MatrixApp? matrixApp = app,
    }) =>
        addAppTests(
          (
            generated: const GeneratedApp(
              name: 'my_app',
              path: '/apps/app_1',
            ),
            app: matrixApp,
          ),
          [
            MatrixAppTest('/tests/core', appliesTo: (app) => true),
            MatrixAppTest(
              '/tests/more',
              appliesTo: (app) => true,
              generatedFiles: (app, packageName) => files,
            ),
          ],
          fileSystem: fileSystem,
        );
    // A problem reads as its message.
    Matcher throwsProblem(String message) => throwsA(
          isA<MatrixAppTestException>()
              .having((error) => error.message, 'message', message),
        );

    for (final (path, other) in [
      // A file of other tests, and one of their own.
      ('test/core_test.dart', '/tests/core'),
      ('test/more_test.dart', '/tests/more'),
    ]) {
      expect(
        () => add({path: '// generated\n'}),
        throwsProblem(
          'The tests of /tests/more generate $path, which the tests of '
          '$other have too.',
        ),
        reason: path,
      );
    }
    for (final path in [
      '',
      '/test/services.dart',
      '../services.dart',
      'test/../../services.dart',
      'test/./services.dart',
      'test//services.dart',
      r'test\services.dart',
      'C:/services.dart',
    ]) {
      expect(
        () => add({path: '// generated\n'}),
        throwsProblem(
          'The tests of /tests/more generate a file at "$path", which is no '
          'path in the app, such as test/services.dart: names separated by /, '
          r'none of them empty, . or .., and none with \ or :.',
        ),
        reason: path,
      );
    }
    // An app that smf create generated outside the matrix, which the files
    // of an app of the matrix do not fit.
    expect(
      () => add({'test/services.dart': '// generated\n'}, matrixApp: null),
      throwsProblem(
        'The tests of /tests/more generate files for an app of the matrix, '
        'but the app is none.',
      ),
    );
    expect(fileSystem.directory('/apps/app_1').existsSync(), isFalse);
  });

  group('the mocks of the tests of an app', () {
    late MemoryFileSystem fileSystem;
    const app = MatrixApp('home', [ModuleId('home')]);

    setUp(() {
      fileSystem = MemoryFileSystem();
      for (final path in [
        '/tests/core/test/core_mocks.dart',
        '/tests/core/test/core_test.dart',
        '/tests/core/lib/options.dart',
        '/tests/crash/test/mocks/crash_mocks.dart',
        '/tests/start/integration_test/start_check.dart',
      ]) {
        fileSystem.file(path)
          ..createSync(recursive: true)
          ..writeAsStringSync('// {{app_name}}\n');
      }
    });

    List<String> add(List<MatrixAppTest> tests) => addAppTests(
          (
            generated: const GeneratedApp(
              name: 'my_app',
              path: '/apps/app_1',
            ),
            app: app,
          ),
          tests,
          fileSystem: fileSystem,
        );

    const core = MatrixMocks('test/core_mocks.dart', 'mockCore');
    const crash = MatrixMocks('test/mocks/crash_mocks.dart', 'mockCrash');

    test(
        'go into the app with the configuration of its tests, which sets up '
        'the mocks of each test that declares them, in the order of the '
        'tests, before the tests of each test file', () {
      final added = add([
        MatrixAppTest('/tests/core', appliesTo: (_) => true, mocks: core),
        MatrixAppTest('/tests/start', appliesTo: (_) => true),
        MatrixAppTest('/tests/crash', appliesTo: (_) => true, mocks: crash),
      ]);

      expect(added, [
        'lib/options.dart',
        'test/core_mocks.dart',
        'test/core_test.dart',
        'integration_test/start_check.dart',
        'test/mocks/crash_mocks.dart',
        'test/flutter_test_config.dart',
      ]);
      final config = fileSystem
          .file('/apps/app_1/test/flutter_test_config.dart')
          .readAsStringSync();
      expect(
        config,
        endsWith('''
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'core_mocks.dart' as mocks0;
import 'mocks/crash_mocks.dart' as mocks1;

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    mocks0.mockCore();
    mocks1.mockCrash();
  });
  await testMain();
}
'''),
      );
      // flutter test calls testExecutable of the configuration with the
      // main() of each test file in test/.
      final index =
          DartFileIndexer.index('test/flutter_test_config.dart', config);
      expect(
        index.declarations.map((declaration) => declaration.name),
        ['testExecutable'],
      );
      expect(
        [
          for (final import in index.imports)
            if (import.prefix case final prefix?) '$prefix: ${import.uri}',
        ],
        ['mocks0: core_mocks.dart', 'mocks1: mocks/crash_mocks.dart'],
      );
      expect(
        [
          for (final call in index.invocations)
            if (call.target case final target?) '$target.${call.name}',
        ],
        [
          'TestWidgetsFlutterBinding.ensureInitialized',
          'mocks0.mockCore',
          'mocks1.mockCrash',
        ],
      );
    });

    test('leave the tests of an app without mocks as they are', () {
      final added = add([
        MatrixAppTest('/tests/core', appliesTo: (_) => true),
        MatrixAppTest('/tests/start', appliesTo: (_) => true),
      ]);

      expect(added, isNot(contains('test/flutter_test_config.dart')));
      expect(
        fileSystem
            .file('/apps/app_1/test/flutter_test_config.dart')
            .existsSync(),
        isFalse,
      );
    });

    test(
        'are in a file of their tests in test/, and the configuration is no '
        'file of a test', () {
      // A problem reads as its message.
      Matcher throwsProblem(String message) => throwsA(
            isA<MatrixAppTestException>()
                .having((error) => error.message, 'message', message),
          );
      String declared(String directory, String path) =>
          'The tests of $directory declare their mocks in $path, which is no '
          'file of theirs in test/.';

      for (final path in [
        // No file of the tests.
        'test/gone_mocks.dart',
        // A file of the tests out of test/.
        'lib/options.dart',
        // A file of other tests.
        'test/mocks/crash_mocks.dart',
      ]) {
        expect(
          () => add([
            MatrixAppTest(
              '/tests/core',
              appliesTo: (_) => true,
              mocks: MatrixMocks(path, 'mock'),
            ),
            MatrixAppTest('/tests/crash', appliesTo: (_) => true),
          ]),
          throwsProblem(declared('/tests/core', path)),
          reason: path,
        );
      }

      fileSystem.file('/tests/start/test/flutter_test_config.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync('// Of the tests.\n');
      expect(
        () => add([
          MatrixAppTest('/tests/core', appliesTo: (_) => true, mocks: core),
          MatrixAppTest('/tests/start', appliesTo: (_) => true),
        ]),
        throwsProblem(
          'The tests of /tests/start have test/flutter_test_config.dart, '
          'which the matrix writes for the mocks of the tests.',
        ),
      );
      expect(fileSystem.directory('/apps/app_1').existsSync(), isFalse);
    });
  });

  group('the probes of the tests of an app', () {
    late MemoryFileSystem fileSystem;
    const app = MatrixApp('home', [ModuleId('home')]);

    setUp(() {
      fileSystem = MemoryFileSystem();
      for (final path in [
        '/tests/walk/integration_test/walk/walk.dart',
        '/tests/walk/test/walk_test.dart',
        '/tests/start/integration_test/start_check.dart',
        '/tests/services/test/services_test.dart',
      ]) {
        fileSystem.file(path)
          ..createSync(recursive: true)
          ..writeAsStringSync('// {{app_name}}\n');
      }
    });

    List<String> add(List<MatrixAppTest> tests) => addAppTests(
          (
            generated: const GeneratedApp(
              name: 'my_app',
              path: '/apps/app_1',
            ),
            app: app,
          ),
          tests,
          fileSystem: fileSystem,
        );

    MatrixAppTest walk({String path = 'integration_test/walk/walk.dart'}) =>
        MatrixAppTest(
          '/tests/walk',
          appliesTo: (_) => true,
          startProbe: MatrixStartProbe(path, 'probeRoutes'),
        );
    // A probe in a file that the tests generate for the app.
    final services = MatrixAppTest(
      '/tests/services',
      appliesTo: (_) => true,
      generatedFiles: (app, packageName) => {
        'integration_test/services/probe.dart': '// ${app.name}\n',
      },
      startProbe: const MatrixStartProbe(
        'integration_test/services/probe.dart',
        'probeServices',
      ),
    );
    final start = MatrixAppTest(
      '/tests/start',
      appliesTo: (_) => true,
      readsStartProbes: true,
    );

    test(
        'go into the app with the list of the probes, which the tests that '
        'run them import: the probe of each test, in the order of the '
        'tests, after the name of its directory', () {
      final added = add([services, start, walk()]);

      expect(added, [
        'test/services_test.dart',
        'integration_test/services/probe.dart',
        'integration_test/start_check.dart',
        'integration_test/walk/walk.dart',
        'test/walk_test.dart',
        startProbesFile,
        startAnswersFile,
        startBuildArgumentsFile,
        startReleaseArgumentsFile,
      ]);
      expect(startProbesFile, 'integration_test/start_probes.dart');
      final list =
          fileSystem.file('/apps/app_1/$startProbesFile').readAsStringSync();
      expect(
        list,
        endsWith('''
import 'services/probe.dart' as probe0;
import 'walk/walk.dart' as probe1;

/// The probes of the tests of the app, each with the name of its tests: a
/// function that goes through the running app, with the function that
/// waits until the screen settles, and returns the problems that it finds.
const List<(String, Future<List<String>> Function(Future<void> Function()))>
    startProbes = [
  ('services', probe0.probeServices),
  ('walk', probe1.probeRoutes),
];
'''),
      );
      // The check imports it next to itself, and reads startProbes.
      final (:index, :errors) = DartFileIndexer.parse(startProbesFile, list);
      expect(errors, isEmpty);
      expect(
        index.declarations.map((declaration) => declaration.name),
        ['startProbes'],
      );
      expect(
        [
          for (final import in index.imports) '${import.prefix}: ${import.uri}',
        ],
        ['probe0: services/probe.dart', 'probe1: walk/walk.dart'],
      );
      expect(
        [
          for (final access in index.memberAccesses)
            '${access.enclosingDeclaration}: ${access.target}.${access.name}',
        ],
        [
          'startProbes: probe0.probeServices',
          'startProbes: probe1.probeRoutes',
        ],
      );
    });

    test(
        'go into the list as none when no test that goes into the app has '
        'one, and the list goes into no app without tests that run them', () {
      expect(add([start]), contains(startProbesFile));
      final list =
          fileSystem.file('/apps/app_1/$startProbesFile').readAsStringSync();
      final (:index, :errors) = DartFileIndexer.parse(startProbesFile, list);
      expect(errors, isEmpty);
      expect(index.imports, isEmpty);
      expect(index.memberAccesses, isEmpty);
      expect(list, contains('startProbes = [\n];\n'));

      fileSystem.directory('/apps/app_1').deleteSync(recursive: true);
      expect(add([services, walk()]), isNot(contains(startProbesFile)));
      expect(
        fileSystem.file('/apps/app_1/$startProbesFile').existsSync(),
        isFalse,
      );
    });

    test(
        'are in a file of their tests in integration_test/, with the tests '
        'that run them or without, and the list is no file of a test', () {
      // A problem reads as its message.
      Matcher throwsProblem(String message) => throwsA(
            isA<MatrixAppTestException>()
                .having((error) => error.message, 'message', message),
          );

      for (final path in [
        // No file of the tests.
        'integration_test/walk/gone.dart',
        // A file of the tests out of integration_test/.
        'test/walk_test.dart',
        // A file of other tests.
        'integration_test/start_check.dart',
        'integration_test/services/probe.dart',
      ]) {
        for (final tests in [
          [walk(path: path), start, services],
          [walk(path: path), services],
        ]) {
          expect(
            () => add(tests),
            throwsProblem(
              'The tests of /tests/walk declare their probe in $path, which '
              'is no file of theirs in integration_test/.',
            ),
            reason: '$path with ${tests.length} tests',
          );
        }
      }

      fileSystem.file('/tests/walk/integration_test/start_probes.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync('// Of the tests.\n');
      expect(
        () => add([walk(), start]),
        throwsProblem(
          'The tests of /tests/walk have integration_test/start_probes.dart, '
          'which the matrix writes for the probes of the tests.',
        ),
      );
      expect(fileSystem.directory('/apps/app_1').existsSync(), isFalse);
    });

    /// The tests of [directory] with a probe in a file of their own in
    /// `integration_test/`, named after the directory, that asks for
    /// [answer], with the [verdict] on it.
    MatrixAppTest asking(
      String directory,
      String answer, {
      MatrixAnswerVerdict verdict = MatrixAnswerVerdict.app,
    }) {
      final probe = 'integration_test/${directory.split('/').last}.dart';
      fileSystem.file('$directory/$probe')
        ..createSync(recursive: true)
        ..writeAsStringSync('// {{app_name}}\n');
      return MatrixAppTest(
        directory,
        appliesTo: (_) => true,
        startProbe: MatrixStartProbe(
          probe,
          'probe',
          answer: answer,
          verdict: verdict,
        ),
      );
    }

    /// The text of the file at [path] of the app.
    String read(String path) =>
        fileSystem.file('/apps/app_1/$path').readAsStringSync();

    test(
        'go into the app with the answers of CI that they ask for and the '
        'arguments that build the app, next to the list, each on a line of '
        'its own, for the script that starts the app on a device: an answer '
        'by its name, with exit-code after it when its exit code is the '
        'verdict on it', () {
      expect(startAnswersFile, 'integration_test/start_answers');
      expect(startBuildArgumentsFile, 'integration_test/start_build_arguments');
      expect(
        startReleaseArgumentsFile,
        'integration_test/start_release_arguments',
      );

      final added = addAppTests(
        (
          generated: const GeneratedApp(
            name: 'my_app',
            path: '/apps/app_1',
          ),
          app: app,
        ),
        [
          asking('/tests/messages', 'messages'),
          start,
          walk(),
          asking(
            '/tests/events',
            'events',
            verdict: MatrixAnswerVerdict.exitCode,
          ),
          asking('/tests/access', 'access_2'),
        ],
        buildArguments: const ['--dart-define-from-file=.env', '--flavor=ci'],
        releaseBuildArguments: const ['--flavor', 'store'],
        fileSystem: fileSystem,
      );

      expect(
        added,
        containsAll([
          startProbesFile,
          startAnswersFile,
          startBuildArgumentsFile,
          startReleaseArgumentsFile,
        ]),
      );
      expect(read(startAnswersFile), 'messages\nevents exit-code\naccess_2\n');
      expect(
        read(startBuildArgumentsFile),
        '--dart-define-from-file=.env\n--flavor=ci\n',
      );
      expect(read(startReleaseArgumentsFile), '--flavor\nstore\n');
    });

    test(
        'give the app no answer and no build argument without them, and only '
        'with tests that run the probes', () {
      expect(add([start, walk()]), containsAll([startAnswersFile]));
      expect(read(startAnswersFile), '');
      expect(read(startBuildArgumentsFile), '');
      expect(read(startReleaseArgumentsFile), '');

      fileSystem.directory('/apps/app_1').deleteSync(recursive: true);
      final added = addAppTests(
        (
          generated: const GeneratedApp(
            name: 'my_app',
            path: '/apps/app_1',
          ),
          app: app,
        ),
        [asking('/tests/messages', 'messages')],
        buildArguments: const ['--dart-define-from-file=.env'],
        releaseBuildArguments: const ['--flavor', 'store'],
        fileSystem: fileSystem,
      );
      expect(added, isNot(contains(startAnswersFile)));
      expect(added, isNot(contains(startBuildArgumentsFile)));
      expect(added, isNot(contains(startReleaseArgumentsFile)));
    });

    test(
        'ask for answers with names that the script takes, each of one probe '
        'only, and the build arguments fit on their lines', () {
      Matcher throwsProblem(String message) => throwsA(
            isA<MatrixAppTestException>()
                .having((error) => error.message, 'message', message),
          );
      List<String> addWith(
        List<MatrixAppTest> tests, {
        List<String> buildArguments = const [],
        List<String> releaseBuildArguments = const [],
      }) =>
          addAppTests(
            (
              generated: const GeneratedApp(
                name: 'my_app',
                path: '/apps/app_1',
              ),
              app: app,
            ),
            tests,
            buildArguments: buildArguments,
            releaseBuildArguments: releaseBuildArguments,
            fileSystem: fileSystem,
          );

      for (final answer in ['', 'Messages', 'push-messages', 'a b']) {
        for (final tests in [
          [start, asking('/tests/messages', answer)],
          [asking('/tests/messages', answer)],
        ]) {
          expect(
            () => addWith(tests),
            throwsProblem(
              'The probe of /tests/messages asks for the answer "$answer", '
              'but the name of an answer has only small letters, digits and '
              'underscores, as the script of CI takes it.',
            ),
            reason: '"$answer" with ${tests.length} tests',
          );
        }
      }
      expect(
        () => addWith([
          asking('/tests/messages', 'messages'),
          start,
          asking('/tests/other', 'messages'),
        ]),
        throwsProblem(
          'The probes of /tests/messages and /tests/other both ask for the '
          'answer messages.',
        ),
      );
      for (final argument in ['', '--a\n--b', '--a\r']) {
        expect(
          () => addWith([start], buildArguments: ['--flavor=ci', argument]),
          throwsProblem(
            'A build argument of the app is empty or has a line break, which '
            'integration_test/start_build_arguments cannot hold.',
          ),
          reason: argument,
        );
        expect(
          () => addWith(
            [start],
            releaseBuildArguments: ['--flavor=ci', argument],
          ),
          throwsProblem(
            'A build argument of the app is empty or has a line break, which '
            'integration_test/start_release_arguments cannot hold.',
          ),
          reason: argument,
        );
      }
      expect(fileSystem.directory('/apps/app_1').existsSync(), isFalse);
    });

    test(
        'take the exit code of their answer for the verdict on it only with '
        'an answer, and the verdict of the app by default', () {
      MatrixStartProbe probe({String? answer, MatrixAnswerVerdict? verdict}) =>
          verdict == null
              ? MatrixStartProbe('integration_test/p.dart', 'p', answer: answer)
              : MatrixStartProbe(
                  'integration_test/p.dart',
                  'p',
                  answer: answer,
                  verdict: verdict,
                );

      expect(probe().verdict, MatrixAnswerVerdict.app);
      expect(probe(answer: 'messages').verdict, MatrixAnswerVerdict.app);
      expect(
        probe(answer: 'events', verdict: MatrixAnswerVerdict.exitCode).verdict,
        MatrixAnswerVerdict.exitCode,
      );
      expect(
        () => probe(verdict: MatrixAnswerVerdict.exitCode),
        throwsA(isA<AssertionError>()),
        reason: 'Without an answer, no command has an exit code.',
      );
    });

    test('the answers and the build arguments are no files of a test', () {
      for (final (path, what) in [
        (startAnswersFile, 'the answers that their probes ask for'),
        (startBuildArgumentsFile, 'the arguments that build the app'),
        (
          startReleaseArgumentsFile,
          'the arguments that build the app as a release',
        ),
      ]) {
        final file = fileSystem.file('/tests/walk/$path')
          ..createSync(recursive: true)
          ..writeAsStringSync('of the tests\n');
        expect(
          () => add([walk(), start]),
          throwsA(
            isA<MatrixAppTestException>().having(
              (error) => error.message,
              'message',
              'The tests of /tests/walk have $path, which the matrix writes '
                  'for $what.',
            ),
          ),
        );
        file.deleteSync();
      }
      expect(fileSystem.directory('/apps/app_1').existsSync(), isFalse);
    });
  });

  group('appTestsFor', () {
    const app = MatrixApp('home', [ModuleId('home')]);
    const other = MatrixApp('other', [ModuleId('other')]);
    bool onlyHome(MatrixApp app) => app.name == 'home';
    final start = MatrixAppTest(
      '/tests/start',
      appliesTo: (_) => true,
      readsStartProbes: true,
    );
    const probe = MatrixStartProbe('integration_test/probe.dart', 'probe');
    final walk =
        MatrixAppTest('/tests/walk', appliesTo: onlyHome, startProbe: probe);
    final services = MatrixAppTest(
      '/tests/services',
      appliesTo: (_) => true,
      startProbe: probe,
    );
    final plain = MatrixAppTest('/tests/plain', appliesTo: (_) => true);
    final all = [walk, plain, start, services];
    List<String> directories(List<MatrixAppTest> tests) =>
        [for (final test in tests) test.directory];

    test(
        'adds to the tests named for an app of the matrix, with tests that '
        'run the probes, each other test with a probe that applies to it', () {
      expect(directories(appTestsFor(app, [start], all)), [
        '/tests/start',
        '/tests/walk',
        '/tests/services',
      ]);
      expect(directories(appTestsFor(other, [start], all)), [
        '/tests/start',
        '/tests/services',
      ]);
      // A test named with them goes into the app once, where it is named.
      expect(directories(appTestsFor(app, [services, start], all)), [
        '/tests/services',
        '/tests/start',
        '/tests/walk',
      ]);
      // Without tests that run the probes, only the tests named.
      expect(directories(appTestsFor(app, [plain, walk], all)), [
        '/tests/plain',
        '/tests/walk',
      ]);
    });

    test('fails on a test named for an app that it does not apply to', () {
      expect(
        () => appTestsFor(other, [start, walk], all),
        throwsA(
          isA<MatrixAppTestException>().having(
            (error) => error.message,
            'message',
            'The tests of /tests/walk do not apply to other.',
          ),
        ),
      );
    });
  });

  group('runAppTests', () {
    late MemoryFileSystem fileSystem;
    late List<String> commands;
    const app = MatrixApp('home', [ModuleId('home')]);
    const generated = GeneratedApp(name: 'my_app', path: '/apps/app_1');

    setUp(() {
      fileSystem = MemoryFileSystem();
      fileSystem.file('/tests/core/test/core_test.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync('// {{app_name}}\n');
      commands = [];
    });

    Future<(int, String)> run(
      List<MatrixAppTest> tests, {
      Map<String, int> codes = const {},
    }) =>
        runAppTests(
          generated,
          app,
          tests,
          fileSystem: fileSystem,
          flutter: (arguments, directory) async {
            final command = arguments.join(' ');
            commands.add('$directory: $command');
            return (codes[command] ?? 0, '[$command]');
          },
        );

    test('adds the tests, their dev dependencies, and runs them', () async {
      final (code, output) = await run([
        MatrixAppTest(
          '/tests/core',
          appliesTo: (app) => true,
          devDependencies: const ['mocks', 'more_mocks'],
        ),
      ]);

      expect(code, 0);
      expect(commands, [
        '/apps/app_1: pub add dev:mocks dev:more_mocks',
        '/apps/app_1: analyze',
        '/apps/app_1: test',
      ]);
      expect(
        output,
        'Added the tests test/core_test.dart.\n'
        '[pub add dev:mocks dev:more_mocks][analyze][test]',
      );
      expect(
        fileSystem.file('/apps/app_1/test/core_test.dart').readAsStringSync(),
        '// my_app\n',
      );
    });

    test(
        'stops at an analysis with only an info that Flutter 3.50 deprecates '
        'its material library, and runs no test', () async {
      final tests = [MatrixAppTest('/tests/core', appliesTo: (app) => true)];

      final (code, output) = await runAppTests(
        generated,
        app,
        tests,
        fileSystem: fileSystem,
        flutter: (arguments, directory) async {
          commands.add(arguments.join(' '));
          return arguments.join(' ') == 'analyze'
              ? (
                  1,
                  "   info • 'package:flutter/material.dart' is deprecated "
                      "and shouldn't be used. Use "
                      'package:material_ui/material_ui.dart instead • '
                      'test/core_test.dart:1:1 • deprecated_member_use\n'
                      '\n1 issue found.\n',
                )
              : (0, '');
        },
      );

      expect(code, 1, reason: output);
      expect(commands, ['analyze']);
      expect(output, endsWith('\nflutter analyze exited with 1.'));
    });

    test('stops at the first command that fails, and names it', () async {
      final tests = [MatrixAppTest('/tests/core', appliesTo: (app) => true)];

      final (code, output) = await run(tests, codes: {'analyze': 3});

      expect(code, 3);
      expect(commands, ['/apps/app_1: analyze']);
      expect(output, endsWith('[analyze]\nflutter analyze exited with 3.'));
    });

    test('fails with a problem of the files of the tests', () async {
      final (code, output) = await run([
        MatrixAppTest(
          '/tests/core',
          appliesTo: (app) => true,
          values: (app) => {'app_name': '{{name}}'},
        ),
      ]);

      expect(code, 1);
      expect(output, contains('keep {{name}} in test/core_test.dart'));
      expect(commands, isEmpty);
    });

    group('with values of the apps', () {
      /// The file of the values of the app.
      const path = '/apps/app_1/.values';

      /// The file of the values as the role writes it: a comment at the
      /// top, and each key under a comment, without a value.
      const written = '# The values of the app.\n'
          '#\n'
          '# Write a value as it is, or in double quotes.\n'
          '\n'
          '# The key of the shop.\n'
          'SHOP_KEY=\n'
          '\n'
          '# The page of the terms.\n'
          'SHOP_TERMS=\n'
          '\n'
          '# A text of the shop.\n'
          'SHOP_TEXT=\n'
          '\n'
          '# The address of the feed.\n'
          'FEED_URL=\n';

      /// How the app gets its values: from [path], with two arguments of
      /// `flutter test` that name the app.
      final env = MatrixEnv(
        file: '.values',
        toolArguments: (app) => ['--values=.values', '--of=${app.name}'],
        keys: (app) => const {},
      );

      /// The tests of the shop, which give the values of [shop] to every
      /// app.
      MatrixAppTest shopTests(Map<String, String?> shop) => MatrixAppTest(
            '/tests/core',
            appliesTo: (app) => true,
            envValues: (app) => shop,
          );

      /// The tests of the feed, without files, which give the values of
      /// [feed] to every app.
      MatrixAppTest feedTests(Map<String, String?> feed) => MatrixAppTest(
            '/tests/feed',
            appliesTo: (app) => true,
            envValues: (app) => feed,
          );

      Future<(int, String)> runWith(
        List<MatrixAppTest> tests, {
        MatrixEnv? withEnv,
      }) =>
          runAppTests(
            generated,
            app,
            tests,
            env: withEnv,
            fileSystem: fileSystem,
            flutter: (arguments, directory) async {
              final command = arguments.join(' ');
              commands.add('$directory: $command');
              return (0, '[$command]');
            },
          );

      setUp(() {
        fileSystem.file(path)
          ..createSync(recursive: true)
          ..writeAsStringSync(written);
        fileSystem.directory('/tests/feed').createSync(recursive: true);
      });

      test(
          'writes the values of the tests into the lines of their keys, as '
          'they are or in double quotes, removes the line of a key whose '
          'value is null, keeps every other line, and runs flutter test '
          'with the tool arguments of the app', () async {
        final (code, output) = await runWith(
          [
            shopTests({
              'SHOP_KEY': 'appl_tests',
              'SHOP_TERMS': 'https://shop.example/terms#refunds',
              'SHOP_TEXT': null,
            }),
            // The same value of a key that another test gives too.
            feedTests({'FEED_URL': 'Ціни і умови', 'SHOP_KEY': 'appl_tests'}),
          ],
          withEnv: env,
        );

        expect(code, 0, reason: output);
        expect(
          fileSystem.file(path).readAsStringSync(),
          '# The values of the app.\n'
          '#\n'
          '# Write a value as it is, or in double quotes.\n'
          '\n'
          '# The key of the shop.\n'
          'SHOP_KEY=appl_tests\n'
          '\n'
          '# The page of the terms.\n'
          'SHOP_TERMS="https://shop.example/terms#refunds"\n'
          '\n'
          '# A text of the shop.\n'
          '\n'
          '# The address of the feed.\n'
          'FEED_URL="Ціни і умови"\n',
        );
        expect(commands, [
          '/apps/app_1: analyze',
          '/apps/app_1: test --values=.values --of=home',
        ]);
        // The output names the keys and no value.
        expect(
          output,
          'Added the tests test/core_test.dart.\n'
          '.values: wrote the values of SHOP_KEY, SHOP_TERMS, FEED_URL, and '
          'removed the lines of SHOP_TEXT.\n'
          '[analyze][test --values=.values --of=home]',
        );
      });

      test(
          'writes a value with a quote other than a double quote, or with '
          'white space, in double quotes, and one without in its line as it '
          'is', () async {
        final (code, _) = await runWith(
          [
            shopTests({
              'SHOP_KEY': "it's",
              'SHOP_TERMS': 'a`b',
              'SHOP_TEXT': 'a\tb',
              'FEED_URL': r'https://feed.example/?a=1&b=\2',
            }),
          ],
          withEnv: env,
        );

        expect(code, 0);
        expect(
          fileSystem.file(path).readAsLinesSync().where(
                (line) => line.contains('='),
              ),
          [
            'SHOP_KEY="it\'s"',
            'SHOP_TERMS="a`b"',
            'SHOP_TEXT="a\tb"',
            r'FEED_URL=https://feed.example/?a=1&b=\2',
          ],
        );
      });

      test(
          'removes the lines of keys whose values the tests give as null, '
          'and says so', () async {
        final (code, output) = await runWith(
          [
            shopTests({'SHOP_TEXT': null, 'FEED_URL': null}),
          ],
          withEnv: env,
        );

        expect(code, 0);
        expect(
          fileSystem.file(path).readAsStringSync(),
          written
              .replaceFirst('SHOP_TEXT=\n', '')
              .replaceFirst('FEED_URL=\n', ''),
        );
        expect(
          output,
          contains('\n.values: removed the lines of SHOP_TEXT, FEED_URL.\n'),
        );
      });

      test(
          'leaves the file as it is, and runs flutter test with the tool '
          'arguments of the app, when no test gives values', () async {
        final (code, output) = await runWith(
          [
            MatrixAppTest('/tests/core', appliesTo: (app) => true),
            feedTests({}),
          ],
          withEnv: env,
        );

        expect(code, 0);
        expect(fileSystem.file(path).readAsStringSync(), written);
        expect(output, isNot(contains('.values:')));
        expect(commands.last, '/apps/app_1: test --values=.values --of=home');
      });

      test(
          'fails, before it adds a file, when two tests give a key different '
          'values, a value and null too, and names no value', () async {
        for (final (shop, feed) in [
          ('appl_one', 'appl_two'),
          ('appl_one', null),
          (null, 'appl_two'),
        ]) {
          final (code, output) = await runWith(
            [
              shopTests({'SHOP_KEY': shop}),
              feedTests({'SHOP_KEY': feed}),
            ],
            withEnv: env,
          );

          expect(code, 1);
          expect(
            output,
            'The tests of /tests/core and /tests/feed give SHOP_KEY '
            'different values.',
          );
        }
        expect(commands, isEmpty);
        expect(fileSystem.file(path).readAsStringSync(), written);
        expect(
          fileSystem.file('/apps/app_1/test/core_test.dart').existsSync(),
          isFalse,
        );
      });

      test(
          'fails when a value has a line break or a double quote, which the '
          'file cannot hold, and names no value', () async {
        for (final value in ['a\nb', 'a\rb', 'say "hi"']) {
          final (code, output) = await runWith(
            [
              shopTests({'SHOP_TEXT': value}),
            ],
            withEnv: env,
          );

          expect(code, 1);
          expect(
            output,
            'The tests of /tests/core give SHOP_TEXT a value with a line '
            'break or a double quote, which the file of the values of the '
            'app cannot hold.',
          );
        }
        expect(commands, isEmpty);
        expect(fileSystem.file(path).readAsStringSync(), written);
      });

      test(
          'fails when the app has no file of values, or the file has no line '
          'of a key, removed or not', () async {
        for (final value in ['appl_tests', null]) {
          final (code, output) = await runWith(
            [
              shopTests({'SHOP_KEY': 'appl_tests', 'SHOP_OTHER': value}),
            ],
            withEnv: env,
          );

          expect(code, 1);
          expect(
            output,
            'The tests of /tests/core give the app a value of SHOP_OTHER, '
            'but its .values has no line of that key.',
          );
        }
        expect(fileSystem.file(path).readAsStringSync(), written);

        fileSystem.file(path).deleteSync();
        final (code, output) = await runWith(
          [
            shopTests({'SHOP_KEY': 'appl_tests'}),
          ],
          withEnv: env,
        );

        expect(code, 1);
        expect(
          output,
          'The tests of /tests/core give the app a value of SHOP_KEY, but '
          'the app has no .values.',
        );
        expect(commands, isEmpty);
      });

      test(
          'fails when the tests give values and the run has no file of '
          'values for the apps, and gives flutter test no argument without '
          'one', () async {
        final (code, output) = await runWith([
          shopTests({'SHOP_KEY': 'appl_tests'}),
        ]);

        expect(code, 1);
        expect(
          output,
          'The tests of /tests/core give the app a value of SHOP_KEY, but the '
          'matrix has no file of values for the apps (MatrixEnv).',
        );
        expect(commands, isEmpty);

        expect(
          await runWith([shopTests({})]),
          (0, 'Added the tests test/core_test.dart.\n[analyze][test]'),
        );
      });

      test(
          'fails when a test generates the file of the values, whose values '
          'the tests give through their values of the app', () async {
        final generating = MatrixAppTest(
          '/tests/feed',
          appliesTo: (app) => true,
          generatedFiles: (app, packageName) => {'.values': 'SHOP_KEY=x\n'},
        );

        final (code, output) = await runWith([generating], withEnv: env);

        expect(code, 1);
        expect(
          output,
          'The tests of /tests/feed have .values, whose values the matrix '
          'writes from those that the tests give (MatrixAppTest.envValues).',
        );
        expect(commands, isEmpty);
        expect(fileSystem.file(path).readAsStringSync(), written);
      });
    });
  });

  group('addAppTestsTo', () {
    late MemoryFileSystem fileSystem;
    late List<String> commands;
    const generated = GeneratedApp(name: 'start_app', path: '/apps/start_app');

    setUp(() {
      fileSystem = MemoryFileSystem();
      fileSystem.file('/tests/start/integration_test/start_test.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync("import 'package:{{app_name}}/main.dart';\n");
      commands = [];
    });

    Future<(int, String)> add(
      List<MatrixAppTest> tests, {
      Map<String, int> codes = const {},
      MatrixApp? app,
      MatrixEnv? env,
      List<String> releaseBuildArguments = const [],
      String? envValues,
      bool maskValues = false,
    }) =>
        addAppTestsTo(
          (generated: generated, app: app),
          tests,
          env: env,
          releaseBuildArguments: releaseBuildArguments,
          envValues:
              envValues == null ? null : (path: envValues, mask: maskValues),
          fileSystem: fileSystem,
          flutter: (arguments, directory) async {
            final command = arguments.join(' ');
            commands.add('$directory: $command');
            return (codes[command] ?? 0, '[$command]');
          },
        );

    test(
        'adds the tests to an app outside the matrix, with their dev '
        'dependencies, a package of the Flutter SDK among them, and runs '
        'nothing else', () async {
      final (code, output) = await add([
        MatrixAppTest(
          '/tests/start',
          appliesTo: (app) => true,
          devDependencies: const ['integration_test@{sdk: flutter}', 'mocks'],
        ),
      ]);

      expect(code, 0);
      const pubAdd = 'pub add dev:integration_test@{sdk: flutter} dev:mocks';
      expect(commands, ['/apps/start_app: $pubAdd']);
      expect(
        output,
        'Added the tests integration_test/start_test.dart.\n[$pubAdd]',
      );
      expect(
        fileSystem
            .file('/apps/start_app/integration_test/start_test.dart')
            .readAsStringSync(),
        "import 'package:start_app/main.dart';\n",
      );
    });

    test(
        'adds the configuration that sets up the mocks of the tests, as in '
        'an app of the matrix', () async {
      fileSystem.file('/tests/core/test/core_mocks.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync('void mockCore() {}\n');

      final (code, output) = await add([
        MatrixAppTest('/tests/start', appliesTo: (app) => true),
        MatrixAppTest(
          '/tests/core',
          appliesTo: (app) => true,
          mocks: const MatrixMocks('test/core_mocks.dart', 'mockCore'),
        ),
      ]);

      expect(code, 0);
      expect(
        output,
        'Added the tests integration_test/start_test.dart, '
        'test/core_mocks.dart, test/flutter_test_config.dart.\n',
      );
      expect(
        fileSystem
            .file('/apps/start_app/test/flutter_test_config.dart')
            .readAsStringSync(),
        contains('    mocks0.mockCore();\n'),
      );
    });

    test(
        'writes no value that the tests give into an app outside the matrix, '
        'also not into one that it adds them to as an app of the matrix',
        () async {
      final values = fileSystem.file('/apps/start_app/.env')
        ..createSync(recursive: true)
        ..writeAsStringSync('SHOP_KEY=\n');
      final tests = [
        MatrixAppTest(
          '/tests/start',
          appliesTo: (app) => true,
          envValues: (app) => {'SHOP_KEY': 'appl_tests', 'SHOP_URL': null},
        ),
      ];

      for (final app in [
        null,
        const MatrixApp('every module', [ModuleId('home')]),
      ]) {
        final (code, output) = await add(tests, app: app);

        expect(code, 0);
        expect(output, 'Added the tests integration_test/start_test.dart.\n');
        expect(values.readAsStringSync(), 'SHOP_KEY=\n');
      }
    });

    test('runs no command for tests without dev dependencies', () async {
      final (code, output) = await add([
        MatrixAppTest('/tests/start', appliesTo: (app) => true),
      ]);

      expect(code, 0);
      expect(commands, isEmpty);
      expect(output, 'Added the tests integration_test/start_test.dart.\n');
    });

    test('fails when flutter pub add fails, and names it', () async {
      final (code, output) = await add(
        [
          MatrixAppTest(
            '/tests/start',
            appliesTo: (app) => true,
            devDependencies: const ['mocks'],
          ),
        ],
        codes: {'pub add dev:mocks': 69},
      );

      expect(code, 69);
      expect(output, endsWith('\nflutter pub add dev:mocks exited with 69.'));
    });

    test(
        'fails with a placeholder that only an app of the matrix fills, '
        'before it adds anything', () async {
      fileSystem
          .file('/tests/start/integration_test/start_test.dart')
          .writeAsStringSync('// {{app_name}} {{screen}}\n');

      final (code, output) = await add([
        MatrixAppTest(
          '/tests/start',
          appliesTo: (app) => true,
          values: (app) => {'screen': 'home.home'},
          devDependencies: const ['mocks'],
        ),
      ]);

      expect(code, 1);
      expect(
        output,
        'The tests of /tests/start keep {{screen}} in '
        'integration_test/start_test.dart: no value fills it.',
      );
      expect(commands, isEmpty);
      expect(fileSystem.directory('/apps/start_app').existsSync(), isFalse);
    });

    test(
        'adds the tests to the app of the matrix that smf create generated '
        'outside it, with the values and the files of that app', () async {
      fileSystem
          .file('/tests/start/integration_test/start_test.dart')
          .writeAsStringSync('// {{app_name}} {{screen}}\n');
      final tests = [
        MatrixAppTest(
          '/tests/start',
          appliesTo: (app) => true,
          values: (app) => {'screen': '${app.modules.single}.home'},
          generatedFiles: (app, packageName) => {
            'integration_test/screens.dart': '// $packageName ${app.name}\n',
          },
        ),
      ];

      final (code, output) = await add(
        tests,
        app: const MatrixApp('every module', [ModuleId('home')]),
      );

      expect(code, 0);
      expect(
        output,
        'Added the tests integration_test/start_test.dart, '
        'integration_test/screens.dart.\n',
      );
      String read(String path) =>
          fileSystem.file('/apps/start_app/$path').readAsStringSync();
      expect(
        read('integration_test/start_test.dart'),
        '// start_app home.home\n',
      );
      expect(
        read('integration_test/screens.dart'),
        '// start_app every module\n',
      );

      // Without the app of the matrix, which the files come from.
      fileSystem.directory('/apps/start_app').deleteSync(recursive: true);
      final (failed, problem) = await add(tests);

      expect(failed, 1);
      expect(
        problem,
        'The tests of /tests/start generate files for an app of the matrix, '
        'but the app is none.',
      );
      expect(fileSystem.directory('/apps/start_app').existsSync(), isFalse);
    });

    group('for the script that starts the app on a device', () {
      /// How the apps get their values: from `.env`, with an argument of the
      /// flutter tool that names the app.
      final env = MatrixEnv(
        file: '.env',
        toolArguments: (app) => ['--dart-define-from-file=.env', app.name],
        keys: (app) => const {},
      );
      const app = MatrixApp('every_module', [ModuleId('home')]);
      final start = MatrixAppTest(
        '/tests/start',
        appliesTo: (app) => true,
        readsStartProbes: true,
      );

      /// The text of the file at [path] of the app.
      String read(String path) =>
          fileSystem.file('/apps/start_app/$path').readAsStringSync();

      test(
          'writes the arguments that build the app of the matrix with its '
          'values, and none without the app, whose roles they come from',
          () async {
        final (code, output) = await add([start], app: app, env: env);

        expect(code, 0, reason: output);
        expect(
          read(startBuildArgumentsFile),
          '--dart-define-from-file=.env\nevery_module\n',
        );
        expect(read(startAnswersFile), '');

        for (final (app, withEnv) in [(null, env), (app, null)]) {
          fileSystem.directory('/apps/start_app').deleteSync(recursive: true);
          final (code, output) = await add([start], app: app, env: withEnv);

          expect(code, 0, reason: output);
          expect(read(startBuildArgumentsFile), '');
        }
      });

      test(
          'writes the arguments that build the app as a release, whose app '
          'entry role names them, also without the app of the matrix',
          () async {
        for (final app in [app, null]) {
          fileSystem.directory('/apps/start_app').createSync(recursive: true);
          final (code, output) = await add(
            [start],
            app: app,
            releaseBuildArguments: const ['--flavor', 'store'],
          );

          expect(code, 0, reason: output);
          expect(read(startReleaseArgumentsFile), '--flavor\nstore\n');
          fileSystem.directory('/apps/start_app').deleteSync(recursive: true);
        }
      });

      group('with values of CI', () {
        const values = '/ci/values.env';
        late File dotEnv;

        setUp(() {
          dotEnv = fileSystem.file('/apps/start_app/.env')
            ..createSync(recursive: true)
            ..writeAsStringSync(
              '# The key of the shop.\n'
              'SHOP_KEY=\n'
              'SHOP_URL=https://kept.example # the page\n'
              '# The text of the shop, SHOP_TEXT=\n'
              'SHOP_TEXT = \n'
              'SHOP_NOTE=\n'
              'SHOP_PAGE= # the page of the shop\n'
              'SHOP_NAME=""\n',
            );
        });

        /// Writes [text] into the file of the values of CI.
        void writeValues(String text) => fileSystem.file(values)
          ..createSync(recursive: true)
          ..writeAsStringSync(text);

        test(
            'writes each of them into the line of its key in .env that has no '
            'value yet, as it is or in double quotes, reading both files in '
            'the forms of the env role, keeps every other line, and names the '
            'keys without a value', () async {
          writeValues(
            '# The values of CI.\n'
            '\n'
            'SHOP_KEY=test_ci_secret\r\n'
            'SHOP_URL=https://ci.example\n'
            '  SHOP_TEXT = "Ціни # без змін"  \n'
            'OTHER_KEY=other_ci_secret\n'
            'SHOP_NOTE=\n'
            'SHOP_PAGE=https://ci.example/page # the page of CI\n'
            'SHOP_NAME="Shop of CI" # the name\n',
          );

          final (code, output) = await add(
            [start],
            app: app,
            env: env,
            envValues: values,
          );

          expect(code, 0, reason: output);
          expect(
            dotEnv.readAsStringSync(),
            '# The key of the shop.\n'
            'SHOP_KEY=test_ci_secret\n'
            'SHOP_URL=https://kept.example # the page\n'
            '# The text of the shop, SHOP_TEXT=\n'
            'SHOP_TEXT="Ціни # без змін"\n'
            'SHOP_NOTE=\n'
            'SHOP_PAGE=https://ci.example/page\n'
            'SHOP_NAME="Shop of CI"\n',
          );
          expect(
            output,
            contains(
              '.env: wrote the values of SHOP_KEY, SHOP_TEXT, SHOP_PAGE, '
              'SHOP_NAME from $values. .env has no line without a value of '
              'SHOP_URL, OTHER_KEY, so the values of $values for them stay out '
              'of it.\n',
            ),
          );
          for (final value in ['secret', 'ci.example', 'Ціни', 'of CI']) {
            expect(output, isNot(contains(value)));
          }
        });

        test(
            'writes none into an app outside the matrix, whose build would get '
            'no arguments that give it the values, nor into an app without '
            '.env', () async {
          writeValues('SHOP_KEY=test_ci_secret\n');

          final (outside, problem) = await add(
            [start],
            env: env,
            envValues: values,
          );

          expect(outside, 1);
          expect(
            problem,
            'The values of $values go only into an app of the matrix: without '
            'it, the start check gets no arguments that build the app with its '
            'values (integration_test/start_build_arguments), so they would '
            'not reach the app.',
          );
          expect(dotEnv.readAsStringSync(), contains('SHOP_KEY=\n'));
          expect(
            fileSystem.file('/apps/start_app/$startProbesFile').existsSync(),
            isFalse,
          );

          dotEnv.deleteSync();
          final (without, said) = await add(
            [start],
            app: app,
            env: env,
            envValues: values,
          );

          expect(without, 0, reason: said);
          expect(dotEnv.existsSync(), isFalse);
          expect(
            said,
            contains(
              'The app has no .env, so it takes none of the values of '
              '$values.\n',
            ),
          );
        });

        test(
            'with masks of the values, as in GitHub Actions, first prints the '
            'command that hides each value of the file as it reads it, also of '
            'a key that the app has no line of, and without them none',
            () async {
          writeValues(
            'SHOP_KEY = test_ci_secret # the key\n'
            'SHOP_NAME="Shop of CI" # the name\n'
            'OTHER_KEY=other_ci_secret\n'
            'SHOP_NOTE=\n',
          );

          final (code, output) = await add(
            [start],
            app: app,
            env: env,
            envValues: values,
            maskValues: true,
          );

          expect(code, 0, reason: output);
          expect(
            output,
            contains(
              '::add-mask::test_ci_secret\n'
              '::add-mask::Shop of CI\n'
              '::add-mask::other_ci_secret\n'
              '.env: wrote the values of SHOP_KEY, SHOP_NAME from $values.',
            ),
          );
          expect(output, isNot(contains('::add-mask::\n')));

          dotEnv.deleteSync();
          final (without, said) = await add(
            [start],
            app: app,
            env: env,
            envValues: values,
            maskValues: true,
          );
          expect(without, 0, reason: said);
          expect(
            said,
            contains(
              '::add-mask::other_ci_secret\n'
              'The app has no .env, so it takes none of the values of $values.',
            ),
          );

          final (plain, quiet) = await add(
            [start],
            app: app,
            env: env,
            envValues: values,
          );
          expect(plain, 0, reason: quiet);
          expect(quiet, isNot(contains('add-mask')));
        });

        test('says so when the file gives no value', () async {
          writeValues('# No values yet.\nSHOP_KEY=\n');

          final (code, output) = await add(
            [start],
            app: app,
            env: env,
            envValues: values,
          );

          expect(code, 0, reason: output);
          expect(output, contains('$values gives no value.\n'));
          expect(dotEnv.readAsStringSync(), contains('SHOP_KEY=\n'));
        });

        test(
            'fails before it adds anything on a file that is not there, a line '
            'of either file in no form of the env role, a key given twice and '
            'values without a file of values of the apps, without a value in '
            'what it says', () async {
          const forms = 'has a value in none of the forms of a value of the '
              'env role: a plain value without white space, # or quotes, or a '
              'value in double quotes, each with a comment after it or none.';
          for (final (text, withEnv, problem) in [
            (null, env, 'There is no file of values at $values.'),
            (
              'SHOP_KEY=test_ci_secret\nexport test_ci_secret\n',
              env,
              'Line 2 of $values is neither KEY=value, a comment nor empty.',
            ),
            (
              'SHOP_KEY=test_ci_secret\nSHOP_KEY=test_ci_secret\n',
              env,
              '$values gives SHOP_KEY twice.',
            ),
            for (final value in [
              'test_ci"secret',
              "'test_ci_secret'",
              'test ci_secret',
              '"test_ci_secret',
            ])
              (
                '# A value in no form.\nSHOP_KEY=$value\n',
                env,
                'Line 2 of $values, the line of SHOP_KEY, $forms',
              ),
            (
              'SHOP_KEY=test_ci_secret\n',
              null,
              'The values of $values have no file of values of the apps to go '
                  'into (MatrixEnv).',
            ),
          ]) {
            final file = fileSystem.file(values);
            if (file.existsSync()) file.deleteSync();
            if (text != null) writeValues(text);

            final (code, output) = await add(
              [start],
              app: app,
              env: withEnv,
              envValues: values,
            );

            expect(code, 1, reason: problem);
            expect(output, problem);
            expect(
              fileSystem.file('/apps/start_app/$startProbesFile').existsSync(),
              isFalse,
            );
            expect(dotEnv.readAsStringSync(), contains('SHOP_KEY=\n'));
          }

          // And a line of .env of the app in no form, or of a key that it
          // has twice.
          writeValues('SHOP_KEY=test_ci_secret\n');
          for (final (line, problem) in [
            (
              'SHOP_BAD=kept value',
              'Line 9 of .env of the app, the line of SHOP_BAD, $forms',
            ),
            ('SHOP_KEY=', '.env of the app gives SHOP_KEY twice.'),
          ]) {
            final before = dotEnv.readAsStringSync();
            dotEnv.writeAsStringSync('$before$line\n');

            final (code, output) = await add(
              [start],
              app: app,
              env: env,
              envValues: values,
            );

            expect(code, 1, reason: line);
            expect(output, problem);
            expect(dotEnv.readAsStringSync(), '$before$line\n');
            dotEnv.writeAsStringSync(before);
          }
        });
      });
    });
  });
}
