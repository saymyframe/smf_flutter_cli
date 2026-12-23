// The tests that the matrix of CI adds to the apps of the fixture modules
// (fixtureAppTests, which tool/matrix.dart runs), and to the app of
// several providers (severalProvidersAppTests, which
// tool/several_providers_matrix.dart runs). CI runs them only in its
// job with Flutter, which checks that they apply to some app and that they
// check the contract of their roles with every provider only at its end;
// these tests check the same without Flutter.
import 'dart:convert';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:fake_feature/bundles/fake_gate_bundle.dart';
import 'package:fake_feature/fake_feature.dart';
import 'package:fake_infra/fake_infra.dart';
import 'package:fake_roles/fake_roles.dart';
import 'package:fixture_registry/broken_providers.dart';
import 'package:fixture_registry/fixture_registry.dart';
import 'package:fixture_registry/matrix_app_tests.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_flutter_cli/matrix.dart';
import 'package:smf_flutter_cli/matrix_app_tests.dart'
    show routerWalkFile, stateBridgesFile;
import 'package:smf_pipeline/testing.dart'
    show RenderedApp, RenderedFile, flutterDeprecationProblems;
import 'package:test/test.dart';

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

/// What a test that declares the warnings of the apps of a matrix tells
/// when they differ.
const _declareWarnings = 'smf create --strict allows these warnings in the '
    'apps of CI, and stops on any other. A new warning of an app is a '
    'decision: change the modules or the case so that the app does not '
    'warn, or declare the actual warnings here.';

/// The codes of the warnings about what they are made of of every app with
/// every module of the matrix of the fixtures (see [MatrixApp.warnings]):
/// the texts of fake_second have a translation into a language that no app
/// can be in, and a text without a translation, on purpose.
const _everyModuleWarnings = [
  'localization.unsupported_language',
  'localization.untranslated',
];

/// The other apps of the matrix of the fixtures that warn of what they are
/// made of, by name, each with the codes of its warnings: those with the
/// texts of fake_second; those of the fixture gates and of the fixture
/// onboarding, whose apps have no route to start on; and those of the
/// fixture steps and of the fixture notifications with the onboarding,
/// which have no route to start on either, and with the texts of the
/// fixture steps a text without a translation, on purpose.
const _warningApps = <String, List<String>>{
  'fake_second (fake_router) with localization, badge': [
    'localization.unsupported_language',
    'localization.untranslated',
  ],
  'fake_second (go_router) with localization, badge': [
    'localization.unsupported_language',
    'localization.untranslated',
  ],
  'fake_second (fake_router) with localization': [
    'localization.unsupported_language',
    'localization.untranslated',
  ],
  'fake_second (go_router) with localization': [
    'localization.unsupported_language',
    'localization.untranslated',
  ],
  'fake_late_gate (fake_router)': ['router.no_start'],
  'fake_late_gate (go_router)': ['router.no_start'],
  'fake_gate (fake_router)': ['router.no_start'],
  'fake_gate (go_router)': ['router.no_start'],
  'fake_onboarding (fake_router) with localization': ['router.no_start'],
  'fake_onboarding (go_router) with localization': ['router.no_start'],
  'fake_onboarding (fake_router)': ['router.no_start'],
  'fake_onboarding (go_router)': ['router.no_start'],
  'fake_steps with onboarding_screen, localization': [
    'localization.untranslated',
    'router.no_start',
  ],
  'fake_steps with onboarding_screen': ['router.no_start'],
  'fake_notifications with onboarding_screen, localization': [
    'router.no_start',
  ],
  'fake_notifications with onboarding_screen': ['router.no_start'],
};

/// The codes of the warnings about what it is made of of the app of
/// several providers, which has the texts of fake_second and of the fixture
/// steps, and destinations without a layout.
const _severalProvidersWarnings = [
  'localization.unsupported_language',
  'localization.untranslated',
  'router.no_main_navigation',
];

void main() {
  late MatrixAppTests appTests;
  late List<MatrixApp> apps;

  setUpAll(() async {
    appTests = await fixtureAppTests();
    final (apps: matrix, :failed) = await matrixOf(fixtureModules());
    expect(failed, isEmpty);
    apps = matrix;
  });

  /// The name of the directory of the files of [test], whose path joins its
  /// names with `\` on Windows, but for the last.
  String nameOf(MatrixAppTest test) =>
      test.directory.split(RegExp(r'[/\\]')).last;

  /// The app test whose files are in the directory [name].
  MatrixAppTest named(String name) =>
      appTests.tests.singleWhere((test) => nameOf(test) == name);

  /// The names of the apps that [test] applies to.
  List<String> appsOf(MatrixAppTest test) => [
        for (final app in apps)
          if (test.appliesTo(app)) app.name,
      ];

  test(
      'the apps of the matrix of the fixtures that warn of what they are '
      'made of are those that the fixtures declare, with the codes they '
      'declare', () {
    final everyModule = [
      for (final app in apps)
        if (app.everyModuleWith != null) app,
    ];
    expect(everyModule, isNotEmpty);
    for (final app in everyModule) {
      expect(app.warnings, _everyModuleWarnings, reason: app.name);
    }
    expect(
      {
        for (final app in apps)
          if (app.everyModuleWith == null && app.warnings.isNotEmpty)
            app.name: app.warnings,
      },
      _warningApps,
      reason: _declareWarnings,
    );
  });

  test('each app test applies to an app of the matrix', () {
    expect(appTests.tests, isNotEmpty);
    for (final test in appTests.tests) {
      expect(appsOf(test), isNotEmpty, reason: test.directory);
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
                    in generate(app, 'fixture_app').entries)
                  RenderedFile(
                    path: path,
                    bytes: utf8.encode(text),
                    owner: ModuleOrigin(ModuleId(nameOf(test))),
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
      'the app tests check the contract of the router role, of the layout '
      'role, of the DI role, of the events role, of the preferences role, '
      'of the localization role, of the theme role, of the app entry role, '
      'of the auth role, of the onboarding screen role, of the notifications '
      'role, of the push role, of the purchases role, of the env role, of the '
      'remote config role, of the review role, of the feedback role and of '
      'the analytics role with every provider of each, which they tell apart '
      'by the roles of the app only', () {
    expect(
      appTests.testedRoles,
      containsAll([
        routerRole,
        layoutRole,
        diRole,
        eventsRole,
        preferencesRole,
        localizationRole,
        themeRole,
        appEntryRole,
        authRole,
        onboardingScreenRole,
        notificationsRole,
        pushRole,
        purchasesRole,
        envRole,
        remoteConfigRole,
        reviewRole,
        feedbackRole,
        analyticsRole,
        stateManagementRole,
      ]),
    );
    // The test of the setting of collection checks that every provider of
    // the analytics role keeps it, and follows what the role chose.
    expect(named('analytics_collection').roles, {analyticsRole});
    expect(named('auth_role').roles, {authRole});
    expect(named('auth_methods').roles, {authRole});
    expect(
      named('onboarding_screen_role').roles,
      {onboardingScreenRole, routerRole},
    );
    expect(named('notifications_role').roles, {notificationsRole});
    expect(named('notifications_step').roles, {notificationsRole});
    expect(named('push_role').roles, {pushRole});
    // The test of the address that follows the session checks the template
    // of the push role, which follows it, and the contract of its
    // providers.
    expect(named('push_session').roles, {pushRole});
    expect(named('purchases_role').roles, {purchasesRole});
    // The test of the purchases of the users of the session checks the
    // template of the purchases role, which follows the session, and the
    // contract of its providers.
    expect(named('purchases_session').roles, {purchasesRole});
    expect(named('purchases_device').roles, {purchasesRole});
    expect(named('env_role').roles, {envRole});
    expect(named('remote_config_role').roles, {remoteConfigRole});
    expect(named('review_role').roles, {reviewRole});
    // No review is due in the flow of a guard, which the router tells the
    // template of the review role of.
    expect(named('review_flows').roles, {reviewRole, routerRole});
    expect(named('feedback_role').roles, {feedbackRole});
    // The test of the module that reads values of .env tests a module.
    expect(named('env_variables').roles, isEmpty);
    expect(named('localization_role').roles, {localizationRole});
    expect(named('router_screens').roles, {routerRole});
    expect(named('router_listeners').roles, {routerRole});
    expect(named('router_guards').roles, {routerRole});
    expect(named('router_conditions').roles, {routerRole});
    expect(named('router_flow_opens').roles, {routerRole});
    expect(named('router_guards_fallback').roles, {routerRole});
    expect(named('layout_guards').roles, {routerRole});
    expect(named('router_fallback').roles, {routerRole});
    expect(named('layout_screens').roles, {routerRole, layoutRole});
    expect(named('di_role').roles, {diRole});
    expect(named('di_disposal').roles, {diRole});
    expect(named('events_role').roles, {eventsRole});
    expect(named('preferences_role').roles, {preferencesRole});
    expect(named('preferences_restorers').roles, {preferencesRole});
    expect(named('router_walk').roles, {routerRole});
    expect(named('router_walk_guards').roles, {routerRole});
    // The test of the theme role checks that the root of the app, which
    // the provider of the app entry builds, follows the theme mode.
    expect(named('theme_role').roles, {themeRole, appEntryRole});
    // The test of the look of the fixture theme checks that the root
    // follows a widget that the themes of a provider read from its context.
    expect(named('theme_look').roles, {appEntryRole});
    // Which flavor a command without --flavor builds only a run shows.
    expect(named('flavors').roles, {appEntryRole});
    // Whether the screens hear of Reduce Motion only a run shows.
    expect(named('reduced_motion').roles, {appEntryRole});
    // The test of the bridges changes the values of the entries of the
    // theme role, of the localization role and of the auth role through
    // their controllers.
    expect(
      named('state_management_role').roles,
      {stateManagementRole, themeRole, localizationRole, authRole},
    );

    expect(appTests.roleProblems(fixtureModules(), apps), isEmpty);
  });

  test(
      'no app test reads the name or the options of an app of the matrix: '
      'each takes what a role chose for the app, such as the value of a '
      'mode option, from the roles of the app', () {
    expect(appTests.modeProblems(apps), isEmpty);
  });

  test(
      'the test of the DI role applies only to the apps with the role whose '
      'services have every lifetime, of each DI container', () {
    final diRoleTest = named('di_role');

    for (final app in apps) {
      final hook = app.hook!;
      final lifetimes = hook.presentRoles.contains(diRole)
          ? {
              for (final registration
                  in diRole.graphOf(diRole.hookInput(hook)).ordered)
                registration.lifetime,
            }
          : const <DiLifetime>{};
      expect(
        diRoleTest.appliesTo(app),
        lifetimes.containsAll(DiLifetime.values),
        reason: app.name,
      );
    }
    // Those of the fixture services, with each container.
    expect(
      appsOf(diRoleTest),
      containsAll([
        'fake_registrations (fake_di)',
        'fake_registrations (get_it)',
      ]),
    );
  });

  test(
      'the test of the disposal of the fixture services applies to the apps '
      'with them, of each DI container, which have the test of the DI role '
      'too', () {
    final disposal = appsOf(named('di_disposal'));

    expect(disposal, [
      for (final app in apps)
        if (app.modules.contains(FakeRegistrationsModule.id)) app.name,
    ]);
    expect(
      disposal,
      containsAll([
        'fake_registrations (fake_di)',
        'fake_registrations (get_it)',
      ]),
    );
    // So it adds no app to those that run flutter test for the DI role.
    expect(appsOf(named('di_role')), containsAll(disposal));
  });

  test(
      'the tests of the events role, of the preferences role, of the '
      'localization role, of the theme role, of the notifications role, of '
      'the push role, of the purchases role and of the walk of the routes '
      'apply only to the apps with every module, which have the roles and '
      'run flutter test for other tests already', () {
    final everyModule = [
      for (final app in apps)
        if (app.everyModuleWith != null) app,
    ];

    expect(appsOf(named('events_role')), [
      for (final app in everyModule) app.name,
    ]);
    // So do the test of the preferences that the CLI keeps, the test of
    // the restorers of the fixture setting, which every such app has, the
    // test of the theme role that the CLI keeps, for the fixture theme,
    // and the test of the look of that theme, which every such app has.
    for (final name in [
      'preferences_role',
      'preferences_restorers',
      'theme_role',
      'theme_look',
      // The test of the flavor of a running app that the CLI keeps.
      'flavors',
      // The test of less motion that the CLI keeps.
      'reduced_motion',
      // The test of the notifications that the CLI keeps, for the fixture
      // notifications, which every such app has, and its test of the step
      // that the template of their role gives the fixture onboarding.
      'notifications_role',
      'notifications_step',
      // The test of the push messages that the CLI keeps, for the fixture
      // push messages, which every such app has.
      'push_role',
      // The tests of the purchases that the CLI keeps, for the fixture
      // purchases, which every such app has, with the fixture sign-in.
      'purchases_role',
      'purchases_session',
    ]) {
      expect(
        appsOf(named(name)),
        [for (final app in everyModule) app.name],
        reason: name,
      );
    }
    // So does the test of the localization role that the CLI keeps: each
    // such app has the texts of the second fixture feature, in two
    // languages of the app.
    expect(appsOf(named('localization_role')), [
      for (final app in everyModule) app.name,
    ]);
    for (final app in everyModule) {
      final input = localizationRole.hookInput(app.hook!);
      expect(
        localizationRole.localesIn(input),
        ['en', 'uk'],
        reason: app.name,
      );
      expect(localizationRole.textsIn(input), isNotEmpty, reason: app.name);
    }
    // So does the walk of the routes, which goes to the start screens of
    // both fixture features, destinations of the main navigation, with
    // each router and each layout.
    expect(appsOf(named('router_walk')), [
      for (final app in everyModule) app.name,
    ]);
    // One for each combination of the providers of the roles that take one,
    // and each once more for every other combination of the values of the
    // three mode options of the fixtures: the two of the collection of the
    // analytics role, the three modes of the auth role and the two of the
    // fixture clock.
    expect(everyModule, hasLength(96));
    expect(everyModule.where((app) => app.modes.isEmpty), hasLength(8));
    for (final app in everyModule) {
      expect(
        app.hook!.presentRoles,
        containsAll([
          eventsRole,
          preferencesRole,
          themeRole,
          notificationsRole,
          pushRole,
          purchasesRole,
          authRole,
        ]),
        reason: app.name,
      );
      expect(
        app.modules,
        containsAll([
          FakePreferencesUserModule.id,
          FakeThemeModule.id,
          FakeNotificationsModule.id,
          FakePushModule.id,
          FakePurchasesModule.id,
        ]),
        reason: app.name,
      );
      expect(appsOf(named('router_screens')), contains(app.name));
    }
  });

  test(
      'the test of the setting of analytics collection applies to the apps '
      'with every module that have the analytics role, those of the other '
      'value of its mode option among them, and gets whether the app '
      'collects from its first start from the choice of the role', () {
    final collection = named('analytics_collection');
    final everyModule = [
      for (final app in apps)
        if (app.everyModuleWith != null) app,
    ];

    expect(appsOf(collection), [for (final app in everyModule) app.name]);
    expect(
      {for (final app in everyModule) app.name: collection.values!(app)},
      {
        for (final app in everyModule)
          app.name: {
            'collected_from_first_start':
                '${!app.name.contains(' --analytics-collection=off')}',
          },
      },
    );
    // Half of the apps with every module collect nothing before their code
    // chose.
    expect(
      [
        for (final app in everyModule)
          if (collection.values!(app)['collected_from_first_start'] == 'false')
            app,
      ],
      hasLength(48),
    );
    // The value comes from the choice of the role, which an app has without
    // the option too, and from nothing else of the app.
    final byDefault = everyModule.first;
    expect(
      collection.values!(
        MatrixApp(
          byDefault.name,
          byDefault.modules,
          everyModuleWith: byDefault.everyModuleWith,
          hook: byDefault.hook,
        ),
      ),
      {'collected_from_first_start': 'true'},
    );
    // The matrix writes no file for it, and it has neither mocks nor a
    // probe for the start check.
    expect(collection.generatedFiles, isNull);
    expect(collection.mocks, isNull);
    expect(collection.startProbe, isNull);
  });

  test(
      'the test of the hours of the fixture clock applies to the apps with '
      'every module, which have the clock and the module that uses it, and '
      'gets the hours that the clock role chose for each: 24 in an app that '
      'got no value of the option of the role, and 12 in the app of the '
      'other value, in each combination of the collection of the analytics '
      'role and of the mode of the auth role', () {
    final clockHours = named('clock_hours');
    final everyModule = [
      for (final app in apps)
        if (app.everyModuleWith != null) app,
    ];

    // It tests a module, not the contract of a role.
    expect(clockHours.roles, isEmpty);
    expect(appsOf(clockHours), [for (final app in everyModule) app.name]);
    expect(
      {for (final app in everyModule) app.name: clockHours.values!(app)},
      {
        for (final app in everyModule)
          app.name: {
            'clock_hours': app.name.endsWith(' --clock-hours=12') ? '12' : '24',
          },
      },
    );
    // Each app with every module has a clock of 12 hours once in each
    // combination of the two values of the collection of the analytics role
    // and the three modes of the auth role, whose options come before that
    // of the clock in the name of an app.
    expect(
      [
        for (final app in everyModule)
          if (clockHours.values!(app)['clock_hours'] == '12') app.name,
      ],
      hasLength(48),
    );
    // The hours come from the choice of the role, which an app has without
    // the option too.
    final byDefault = everyModule.first;
    expect(
      clockHours.values!(
        MatrixApp(
          byDefault.name,
          byDefault.modules,
          everyModuleWith: byDefault.everyModuleWith,
          hook: byDefault.hook,
        ),
      ),
      {'clock_hours': '24'},
    );
    // The apps of the clock alone run no test for it.
    for (final name in [
      'fake_clock_badge',
      'fake_clock_user with clock, badge',
      'clock by fake_clock_badge --clock-hours=12',
    ]) {
      expect(
        clockHours.appliesTo(apps.singleWhere((app) => app.name == name)),
        isFalse,
        reason: name,
      );
    }
  });

  test(
      'the test of the onboarding screen role applies to the apps with '
      'every module, whose modules give the role steps, those of the fixture '
      'steps among them, and not to the apps of the fixture steps alone', () {
    final onboarding = named('onboarding_screen_role');
    List<String> stepsOf(MatrixApp app) {
      final hook = app.hook!;
      return hook.presentRoles.contains(onboardingScreenRole)
          ? [
              for (final step in onboardingScreenRole
                  .stepsIn(onboardingScreenRole.hookInput(hook)))
                step.fullName,
            ]
          : const [];
    }

    expect(appsOf(onboarding), [
      for (final app in apps)
        if (app.everyModuleWith != null) app.name,
    ]);
    // The tests use the two steps of the fixture steps, ask and then
    // confirm, the step after it.
    for (final app in apps.where(onboarding.appliesTo)) {
      expect(
        stepsOf(app).join(' '),
        contains('fake_steps.ask fake_steps.confirm'),
        reason: app.name,
      );
    }
    // The apps of the fixture steps with the role have the steps too, and
    // run no flutter test for them.
    final alone = apps.singleWhere(
      (app) => app.name == 'fake_steps with onboarding_screen, localization',
    );
    expect(stepsOf(alone), ['fake_steps.ask', 'fake_steps.confirm']);
    expect(onboarding.appliesTo(alone), isFalse);
    // An app without steps has no test of the role.
    for (final app in apps) {
      if (stepsOf(app).isEmpty) {
        expect(onboarding.appliesTo(app), isFalse, reason: app.name);
      }
    }
  });

  test(
      'the tests of the onboarding screen role get the screen of the '
      'provider of the role and the texts of each step in each language of '
      'the app, as the template of the role reads them, and in English alone '
      'in an app without the localization role', () {
    final onboarding = named('onboarding_screen_role');

    /// The file that the matrix writes for the app named [name], whose
    /// package is `my_app`, parsed.
    CompilationUnit fileOf(String name) {
      final files = onboarding.generatedFiles!(
        apps.singleWhere((app) => app.name == name),
        'my_app',
      );
      expect(files.keys, [onboardingGuardsFile, onboardingOfAppFile]);
      return parseString(content: files[onboardingOfAppFile]!).unit;
    }

    List<String?> importsOf(CompilationUnit unit) => [
          for (final directive in unit.directives.whereType<ImportDirective>())
            directive.uri.stringValue,
        ];

    /// The source of the value of the top-level constant [name] of [unit].
    String valueOf(CompilationUnit unit, String name) => unit.declarations
        .whereType<TopLevelVariableDeclaration>()
        .expand((declaration) => declaration.variables.variables)
        .singleWhere((variable) => variable.name.lexeme == name)
        .initializer!
        .toSource();

    /// The steps of `appSteps` of [unit], each by its name, with its texts
    /// by the code of each language, each text by the name of its field.
    Map<String, Map<String, Map<String, String?>>> stepsIn(
      CompilationUnit unit,
    ) {
      final list = unit.declarations
          .whereType<TopLevelVariableDeclaration>()
          .expand((declaration) => declaration.variables.variables)
          .singleWhere((variable) => variable.name.lexeme == 'appSteps')
          .initializer! as ListLiteral;
      Map<String, Expression> fieldsOf(Expression record) => {
            for (final field in (record as RecordLiteral)
                .fields
                .cast<RecordLiteralNamedField>())
              field.name.lexeme: field.fieldExpression,
          };
      String? stringOf(Expression value) =>
          value is NullLiteral ? null : (value as StringLiteral).stringValue;
      return {
        for (final step in list.elements.cast<Expression>())
          stringOf(fieldsOf(step)['name']!)!: {
            for (final entry in (fieldsOf(step)['texts']! as SetOrMapLiteral)
                .elements
                .cast<MapLiteralEntry>())
              stringOf(entry.key)!: {
                for (final MapEntry(key: field, :value)
                    in fieldsOf(entry.value).entries)
                  field: stringOf(value),
              },
          },
      };
    }

    /// The source of the body of the function [name] of [unit].
    String bodyOf(CompilationUnit unit, String name) => unit.declarations
        .whereType<FunctionDeclaration>()
        .singleWhere((function) => function.name.lexeme == name)
        .functionExpression
        .body
        .toSource();

    const screen = 'package:my_app/features/fake_onboarding/'
        'fixture_onboarding_screen.dart';
    final localized = fileOf('every module (fake_router, fake_di, fake_bloc)');
    expect(importsOf(localized), [
      'package:flutter/widgets.dart',
      'package:my_app/core/l10n/app_locale.dart',
      screen,
    ]);
    expect(
      valueOf(localized, 'onboardingScreen'),
      'screen.FixtureOnboardingScreen',
    );
    expect(
      bodyOf(localized, 'newOnboardingScreen'),
      '=> screen.FixtureOnboardingScreen();',
    );
    expect(valueOf(localized, 'stepLanguages'), "['en', 'uk']");
    // The steps of the fixture steps, in the order of the role: the text of
    // confirm without a translation reads in English in Ukrainian too, and
    // confirm has no later. Then the step that the template of the
    // notifications role gives the onboarding, since the app has the
    // fixture notifications: the steps of the templates of roles come after
    // those of the modules.
    expect(stepsIn(localized), {
      'fake_steps.ask': {
        'en': {
          'title': 'A step that asks',
          'text': 'The fixture asks for something here.',
          'action': 'Ask',
          'later': 'Not now',
        },
        'uk': {
          'title': 'Крок, що питає',
          'text': 'Тут фікстура про щось питає.',
          'action': 'Спитати',
          'later': 'Не зараз',
        },
      },
      'fake_steps.confirm': {
        'en': {
          'title': 'A step that confirms',
          'text': 'The fixture confirms something here.',
          'action': 'Confirm',
          'later': null,
        },
        'uk': {
          'title': 'Крок, що підтверджує',
          'text': 'The fixture confirms something here.',
          'action': 'Підтвердити',
          'later': null,
        },
      },
      'notifications.permission': {
        for (final language in ['en', 'uk'])
          language: {
            for (final (field, text) in [
              ('title', NotificationsRole.stepTitle),
              ('text', NotificationsRole.stepText),
              ('action', NotificationsRole.stepAction),
              ('later', NotificationsRole.stepLater),
            ])
              field: text.textIn(language),
          },
      },
    });
    expect(stepsIn(localized).keys, [
      'fake_steps.ask',
      'fake_steps.confirm',
      'notifications.permission',
    ]);
    expect(
      bodyOf(localized, 'chooseLanguage'),
      '=> appLocale.choose(Locale(language));',
    );

    // Without the localization role, the steps are in English, and the app
    // has no language to choose.
    final english = fileOf('fake_steps with onboarding_screen');
    expect(importsOf(english), ['package:flutter/widgets.dart', screen]);
    expect(valueOf(english, 'stepLanguages'), "['en']");
    expect(
      {
        for (final MapEntry(key: name, value: texts)
            in stepsIn(english).entries)
          name: texts.keys,
      },
      {
        'fake_steps.ask': ['en'],
        'fake_steps.confirm': ['en'],
      },
    );
    expect(
      stepsIn(english)['fake_steps.ask']!['en'],
      stepsIn(localized)['fake_steps.ask']!['en'],
    );
    expect(bodyOf(english, 'chooseLanguage'), 'async {}');

    // An app whose provider names no route of its own is no app of the
    // matrix: the rules of the role report it first.
    final steps = apps.singleWhere(
      (app) => app.name == 'fake_steps with onboarding_screen',
    );
    final withoutRoute = MatrixApp(
      'steps',
      steps.modules,
      hook: RoleHookRequest(
        data: [
          for (final data in steps.hook!.data)
            if (data.value is! OnboardingScreenRoute) data,
        ],
        presentRoles: steps.hook!.presentRoles,
        context: steps.hook!.context,
      ),
    );
    expect(
      () => onboarding.generatedFiles!(withoutRoute, 'my_app'),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'No module of steps names a route of its own as the onboarding '
              'screen.',
        ),
      ),
    );
  });

  test(
      'the tests of the onboarding screen role get the guards of the fixture '
      'gates in an app with them, to keep the user on a gate and to have the '
      'guards notify, and nothing to change in any other app', () {
    final onboarding = named('onboarding_screen_role');

    /// The file of the guards that the matrix writes for [app], whose
    /// package is `my_app`, parsed.
    CompilationUnit guardsOf(MatrixApp app) => parseString(
          content:
              onboarding.generatedFiles!(app, 'my_app')[onboardingGuardsFile]!,
        ).unit;

    /// The bodies of the top-level functions of [unit], by name.
    Map<String, String> bodiesOf(CompilationUnit unit) => {
          for (final function
              in unit.declarations.whereType<FunctionDeclaration>())
            function.name.lexeme: function.functionExpression.body.toSource(),
        };

    List<String?> importsOf(CompilationUnit unit) => [
          for (final directive in unit.directives.whereType<ImportDirective>())
            directive.uri.stringValue,
        ];

    const gatesFile = 'lib/features/fake_gate/fixture_gates.dart';
    final applies = apps.where(onboarding.appliesTo).toList();
    final withGates = [
      for (final app in applies)
        if (app.modules.contains(FakeGateModule.id)) app,
    ];
    // The apps with every module of the state manager of the fixture gates
    // have them, and those of the other state manager have no guard.
    expect(withGates, isNotEmpty);
    expect(withGates.length, lessThan(applies.length));
    for (final app in applies) {
      final unit = guardsOf(app);
      final bodies = bodiesOf(unit);
      expect(bodies.keys, ['keepOnGate', 'notifyGuards'], reason: app.name);
      if (withGates.contains(app)) {
        expect(
          importsOf(unit),
          ['package:my_app/${gatesFile.substring('lib/'.length)}'],
          reason: app.name,
        );
        expect(
          bodies,
          {
            'keepOnGate': '=> fixtureGate.value = !keep;',
            'notifyGuards': 'async {fixtureGate.poke(); await settle(); '
                'fixtureSecondGate.poke(); await settle(); '
                'fixtureHolder.value = false; await settle(); '
                'fixtureHolder.value = true; await settle();}',
          },
          reason: app.name,
        );
      } else {
        expect(importsOf(unit), isEmpty, reason: app.name);
        expect(
          bodies,
          {'keepOnGate': '{}', 'notifyGuards': 'async {}'},
          reason: app.name,
        );
      }
    }

    // What the file names is in the file of the fixture gates: the three
    // gates, of which the guard of the badge reads the last, and poke() of
    // a gate, which notifies without a change.
    final gates = parseString(
      content: utf8
          .decode(
            base64.decode(
              fakeGateBundle.files
                  .singleWhere((file) => file.path == gatesFile)
                  .data,
            ),
          )
          .replaceAll('{{{open}}}', 'true'),
    ).unit;
    expect(
      [
        for (final declaration
            in gates.declarations.whereType<TopLevelVariableDeclaration>())
          for (final variable in declaration.variables.variables)
            variable.name.lexeme,
      ],
      containsAll(['fixtureGate', 'fixtureSecondGate', 'fixtureHolder']),
    );
    final gate = gates.declarations.whereType<ClassDeclaration>().singleWhere(
          (type) => type.namePart.typeName.lexeme == 'FixtureGate',
        );
    expect(
      [
        for (final member in gate.body.members.whereType<MethodDeclaration>())
          member.name.lexeme,
      ],
      contains('poke'),
    );
  });

  test(
      'the test of the notifications role applies to the apps with every '
      'module, where the fixture notifications provide the role, and not to '
      'the apps of the fixture alone, which the matrix only analyzes', () {
    final notificationsTest = named('notifications_role');
    final withRole = [
      for (final app in apps)
        if (app.hook!.presentRoles.contains(notificationsRole)) app.name,
    ];

    expect(
      withRole,
      containsAll([
        'fake_notifications with localization',
        'fake_notifications',
      ]),
    );
    expect(appsOf(notificationsTest), [
      for (final app in apps)
        if (app.everyModuleWith != null) app.name,
    ]);
    for (final app in apps.where(notificationsTest.appliesTo)) {
      expect(
        notificationsTest.values!(app),
        {'asked_key': NotificationsRole.askedKey},
        reason: app.name,
      );
    }
  });

  test(
      'the test of the step of the notifications that the CLI keeps applies '
      'to the apps with every module, where the fixture onboarding shows the '
      'step that the template of the notifications role gives it, and the '
      'test of the entry of the notifications on the settings screen to no '
      'app, since no app of the matrix of the fixtures has both the '
      'notifications role and the settings screen role', () {
    final step = named('notifications_step');

    expect(appsOf(step), [
      for (final app in apps)
        if (app.everyModuleWith != null) app.name,
    ]);
    for (final app in apps.where(step.appliesTo)) {
      // It takes the service of the test from the files of the test of the
      // notifications role, which applies to each of its apps.
      expect(
        named('notifications_role').appliesTo(app),
        isTrue,
        reason: app.name,
      );
      expect(
        step.generatedFiles!(app, 'my_app').values.single,
        contains(
          'const bool Function() stepShows = '
          'step0.notificationsStepShows;\n',
        ),
        reason: app.name,
      );
    }
    // The test of the entry is not registered for the fixtures: it would
    // apply to no app, which fails the run. Once an app of the matrix has
    // both roles, such as with a fixture provider of the settings screen
    // role, the test belongs among those of the fixtures.
    expect(
      [
        for (final test in appTests.tests)
          if (nameOf(test) == 'notifications_setting') test,
      ],
      isEmpty,
    );
    expect(
      [
        for (final app in apps)
          if (app.hook!.presentRoles
              .containsAll({notificationsRole, settingsScreenRole}))
            app.name,
      ],
      isEmpty,
      reason: 'Register notificationsSettingAppTest() in fixtureAppTests() '
          'for these apps.',
    );
  });

  test(
      'the tests of the push role apply to the apps with every module, '
      'where the fixture push messages provide the role, and not to the apps '
      'of the fixture alone, which the matrix only analyzes; the test of the '
      'session runs where the fixture sign-in is next to them', () {
    final pushTest = named('push_role');
    final sessionTest = named('push_session');
    final withRole = [
      for (final app in apps)
        if (app.hook!.presentRoles.contains(pushRole)) app.name,
    ];

    expect(withRole, containsAll(['fake_push with auth', 'fake_push']));
    expect(appsOf(pushTest), [
      for (final app in apps)
        if (app.everyModuleWith != null) app.name,
    ]);
    expect(appsOf(sessionTest), [
      for (final app in apps)
        if (app.everyModuleWith != null &&
            app.hook!.presentRoles.contains(authRole))
          app.name,
    ]);
    // Every app with every module has the fixture sign-in, in each mode of
    // the auth role.
    expect(appsOf(sessionTest), appsOf(pushTest));
    for (final app in apps.where(pushTest.appliesTo)) {
      expect(
        pushTest.values!(app),
        {'push_owner': pushRole.id},
        reason: app.name,
      );
    }
  });

  test(
      'the tests of the purchases role apply to the apps with every module, '
      'where the fixture purchases provide the role next to the fixture '
      'sign-in, and not to the apps of the fixture alone, which the matrix '
      'only analyzes; the test of the session runs where the test of the '
      'role, whose helpers it uses, runs', () {
    final roleTest = named('purchases_role');
    final sessionTest = named('purchases_session');
    final withRole = [
      for (final app in apps)
        if (app.hook!.presentRoles.contains(purchasesRole)) app.name,
    ];

    // The purchases role uses the auth role and the localization role, so
    // its provider has an app with the fixture sign-in and one without,
    // each with the texts of the app and without them.
    expect(
      withRole,
      containsAll([
        'fake_purchases with auth, localization',
        'fake_purchases with auth',
        'fake_purchases with localization',
        'fake_purchases',
      ]),
    );
    final everyModule = [
      for (final app in apps)
        if (app.everyModuleWith != null) app.name,
    ];
    expect(appsOf(roleTest), everyModule);
    expect(appsOf(sessionTest), everyModule);
    // In each mode of the auth role, whose apps with every module the
    // matrix has once more for each other mode.
    expect(
      {
        for (final app in apps.where(sessionTest.appliesTo))
          authRole.modeIn(authRole.hookInput(app.hook!)),
      },
      AuthMode.values.toSet(),
    );
    expect(roleTest.startProbe!.function, 'probePurchases');
    // The purchases of the user of the device of an app without sign-in run
    // in the apps of the fixture alone without the fixture sign-in, which
    // no app with every module is.
    expect(appsOf(named('purchases_device')), [
      'fake_purchases with localization',
      'fake_purchases',
    ]);
    // The test of the entry that restores purchases is not registered for
    // the fixtures: no app of their matrix has a settings screen next to the
    // purchases, so it would apply to no app, which fails the run. Once an
    // app of the matrix has both roles, such as with a fixture provider of
    // the settings screen role, the test belongs among those of the
    // fixtures.
    expect(
      [
        for (final test in appTests.tests)
          if (nameOf(test) == 'purchases_setting') test,
      ],
      isEmpty,
    );
    expect(
      [
        for (final app in apps)
          if (app.hook!.presentRoles
              .containsAll({purchasesRole, settingsScreenRole}))
            app.name,
      ],
      isEmpty,
      reason: 'Register purchasesSettingAppTest() in fixtureAppTests() for '
          'these apps.',
    );
  });

  test(
      'the tests of the REST role apply to the apps with every module, where '
      'the fixture REST provides the role next to the fixture sign-in, in each '
      'mode of the auth role, and the test of the module that makes requests '
      'to each app with that module; only the first gives the key of the role '
      'a value, and only the first has a probe', () {
    final roleTest = named('rest_role');
    final sessionTest = named('rest_session');
    final moduleTest = named('rest_consumer');
    final everyModule = [
      for (final app in apps)
        if (app.everyModuleWith != null) app.name,
    ];
    final key = RestRole.baseAddressKey.name;

    expect(
      [
        for (final app in apps)
          if (app.hook!.presentRoles.contains(restRole) &&
              app.everyModuleWith == null)
            app.name,
      ],
      ['fake_rest with auth', 'fake_rest', 'fake_rest_user'],
      reason: 'The role uses the auth role, so its provider has an app with '
          'the fixture sign-in and one without, and the module requires it.',
    );
    expect(appsOf(roleTest), everyModule);
    expect(appsOf(sessionTest), everyModule);
    expect(
      {
        for (final app in apps.where(sessionTest.appliesTo))
          authRole.modeIn(authRole.hookInput(app.hook!)),
      },
      AuthMode.values.toSet(),
    );
    expect(appsOf(moduleTest), ['fake_rest_user', ...everyModule]);
    expect(roleTest.roles, {restRole});
    expect(sessionTest.roles, {restRole});
    expect(moduleTest.roles, isEmpty, reason: 'It tests a module.');
    expect(roleTest.startProbe!.function, 'probeRest');
    expect(sessionTest.startProbe, isNull);
    expect(moduleTest.startProbe, isNull);
    for (final app in apps.where(roleTest.appliesTo)) {
      expect(roleTest.envValues!(app).keys, [key], reason: app.name);
      expect(sessionTest.envValues, isNull, reason: app.name);
      expect(moduleTest.envValues, isNull, reason: app.name);
    }
  });

  test(
      'the test of the remote config role applies to the apps with every '
      'module, where the fixture remote config provides the role and the '
      'module that reads parameters gives it one of each type, and to the app '
      'of the fixture remote config alone, which has no parameter, but not to '
      'that of the module alone, which the matrix only analyzes', () {
    final roleTest = named('remote_config_role');
    final everyModule = [
      for (final app in apps)
        if (app.everyModuleWith != null) app,
    ];

    // The role neither requires nor uses a role, so its provider has one app,
    // and the module that requires it one.
    expect(
      [
        for (final app in apps)
          if (app.hook!.presentRoles.contains(remoteConfigRole) &&
              app.everyModuleWith == null)
            app.name,
      ],
      ['fake_remote_config', 'fake_config_user'],
    );
    // The test selects the apps without parameters by the data of the role,
    // so both sides of an app with parameters and of one without run.
    expect(appsOf(roleTest), [
      'fake_remote_config',
      for (final app in everyModule) app.name,
    ]);
    final alone = apps.singleWhere((app) => app.name == 'fake_remote_config');
    expect(
      remoteConfigRole.keysIn(remoteConfigRole.hookInput(alone.hook!)),
      isEmpty,
    );
    expect(roleTest.startProbe, isNull);
    expect(roleTest.mocks, isNull);
    expect(roleTest.envValues, isNull);
    for (final app in everyModule) {
      final keys = remoteConfigRole.keysIn(
        remoteConfigRole.hookInput(app.hook!),
      );
      expect(
        [for (final key in keys) (key.name, key.type)],
        [for (final key in FakeConfigUserModule.keys) (key.name, key.type)],
        reason: app.name,
      );
      expect(
        {for (final key in keys) key.type},
        RemoteParameterType.values.toSet(),
        reason: 'The module gives the role a parameter of each type, so the '
            'test reads each type in ${app.name}.',
      );
      final files = roleTest.generatedFiles!(app, 'fixture_app');
      final file = files['test/remote_config_role/keys.dart']!;
      for (final key in keys) {
        expect(
          file,
          contains('read: (values) => values.${key.getter},'),
          reason: app.name,
        );
      }
    }
  });

  test(
      'the test of the state management role applies to the apps with every '
      'module, where a fixture state manager follows a value of each template '
      'of a role that keeps one, remote config among them, and to no app of '
      'a state manager without such a value', () {
    final roleTest = named('state_management_role');
    final everyModule = [
      for (final app in apps)
        if (app.everyModuleWith != null) app,
    ];

    expect(appsOf(roleTest), [for (final app in everyModule) app.name]);
    // The apps of the fixture state managers alone, and those of the fixture
    // feature, have no value to follow.
    expect(
      [
        for (final app in apps)
          if (app.hook!.presentRoles.contains(stateManagementRole) &&
              app.everyModuleWith == null &&
              !roleTest.appliesTo(app))
            app.name,
      ],
      containsAll(['fake_bloc', 'fake_riverpod']),
    );
    for (final app in everyModule) {
      final input = stateManagementRole.hookInput(app.hook!);
      expect(
        [
          for (final entry in stateManagementRole.sharedStateIn(input))
            '${entry.name} of ${entry.owner}',
        ],
        [
          'localizationLocale of role:localization',
          'themeMode of role:theme',
          'authSession of role:auth',
          'notificationsPermission of role:notifications',
          'pushAddress of role:push',
          'purchasesAccess of role:purchases',
          'remoteConfigValues of role:remote_config',
        ],
        reason: app.name,
      );
      final file =
          roleTest.generatedFiles!(app, 'fixture_app')[stateBridgesFile]!;
      // The theme mode, the language and the session change in each app.
      expect(
        RegExp(r"^    entry: '(\w+)',$", multiLine: true)
            .allMatches(file)
            .map((match) => match[1]),
        [
          'themeMode',
          'themeMode',
          'localizationLocale',
          'localizationLocale',
          'authSession',
        ],
        reason: app.name,
      );
    }
  });

  test(
      'the test of the feedback role applies to the apps with every module, '
      'where the fixture feedback provides the role, but not to those of the '
      'fixture feedback alone, which the matrix only analyzes', () {
    final roleTest = named('feedback_role');

    // The role uses the settings screen and the localization role, and the
    // registry has no settings screen, so the fixture feedback has an app
    // with the texts of the app and one without them.
    expect(
      [
        for (final app in apps)
          if (app.hook!.presentRoles.contains(feedbackRole) &&
              app.everyModuleWith == null)
            app.name,
      ],
      ['fake_feedback with localization', 'fake_feedback'],
    );
    expect(appsOf(roleTest), [
      for (final app in apps)
        if (app.everyModuleWith != null) app.name,
    ]);
    for (final app in apps) {
      if (app.everyModuleWith == null) continue;
      expect(
        app.modules,
        contains(FakeFeedbackModule.id),
        reason: 'The fixture feedback provides the role in ${app.name}.',
      );
    }
    expect(roleTest.startProbe, isNull);
    expect(roleTest.mocks, isNull);
    expect(roleTest.envValues, isNull);
    expect(roleTest.values, isNull);
    expect(roleTest.generatedFiles, isNull);
    // The test of the entry "Write to us" is not registered for the
    // fixtures: no app of their matrix has a settings screen next to the
    // feedback, so it would apply to no app, which fails the run. Once an
    // app of the matrix has both roles, such as with a fixture provider of
    // the settings screen role, the test belongs among those of the
    // fixtures.
    expect(
      [
        for (final test in appTests.tests)
          if (nameOf(test) == 'feedback_setting') test,
      ],
      isEmpty,
    );
    expect(
      [
        for (final app in apps)
          if (app.hook!.presentRoles
              .containsAll({feedbackRole, settingsScreenRole}))
            app.name,
      ],
      isEmpty,
      reason: 'Register feedbackSettingAppTest() in fixtureAppTests() for '
          'these apps.',
    );
  });

  test(
      'the test of the env role applies to the apps with every module, where '
      'the fixture values of .env provide the role and the module that reads '
      'values of .env gives it keys, and not to the apps of the two alone, '
      'which the matrix only analyzes; there the test of that module gives '
      'its keys a value in double quotes, an empty value and none, and the '
      'test of the role gives no value', () {
    final roleTest = named('env_role');
    final valuesTest = named('env_variables');
    final everyModule = [
      for (final app in apps)
        if (app.everyModuleWith != null) app,
    ];

    // The module uses the role, so it has an app with the role and one
    // without, and the provider has an app without keys, as has the provider
    // of the CI role, which uses the role.
    expect(
      [
        for (final app in apps)
          if (app.modules.contains(FakeEnvModule.id) ||
              app.modules.contains(FakeEnvUserModule.id))
            if (app.everyModuleWith == null) app.name,
      ],
      [
        // The fixture reviews require the role, whose key the template of
        // their role gives.
        'fake_review (fake_router) with router, localization',
        'fake_review (go_router) with router, localization',
        'fake_review (fake_router) with router',
        'fake_review (go_router) with router',
        'fake_review with localization',
        'fake_review',
        'fake_env',
        'fake_env_user with env',
        'fake_env_user',
        // The fixture REST requires the role, whose key it gives, and the
        // module that makes requests through it.
        'fake_rest with auth',
        'fake_rest',
        'fake_rest_user',
        'fake_ci with env',
      ],
    );
    expect(appsOf(roleTest), [for (final app in everyModule) app.name]);
    expect(appsOf(valuesTest), appsOf(roleTest));
    for (final app in everyModule) {
      final keys = envRole.keysIn(envRole.hookInput(app.hook!));
      expect(
        [for (final key in keys) key.name],
        [
          for (final key in FakeEnvUserModule.keys) key.name,
          ReviewRole.appStoreIdKey.name,
          RestRole.baseAddressKey.name,
        ],
        reason: app.name,
      );
      // A value in double quotes, an empty one, and none, as of a key that
      // the file lacks: each case of the test of the role.
      expect(valuesTest.envValues!(app), {
        'FAKE_ENV_USER_FIRST': 'the first value # of the fixture',
        'FAKE_ENV_USER_SECOND': '',
        'FAKE_ENV_USER_THIRD': null,
      });
      expect(roleTest.envValues, isNull);
      expect(roleTest.generatedFiles!(app, 'fixture_app').keys, [
        'test/env_role/keys.dart',
      ]);
    }
  });

  test(
      'the test of the review role applies to the apps with every module, '
      'where the fixture reviews provide the role, and not to the apps of the '
      'fixture alone, which the matrix only analyzes; the test of the flows '
      'of the guards applies to those with the fixture gates, with each '
      'router', () {
    final roleTest = named('review_role');
    final flowsTest = named('review_flows');
    final everyModule = [
      for (final app in apps)
        if (app.everyModuleWith != null) app,
    ];
    final withGates = [
      for (final app in everyModule)
        if (app.modules.contains(FakeGateModule.id)) app,
    ];

    expect(
      [
        for (final app in apps)
          if (app.hook!.presentRoles.contains(reviewRole) &&
              app.everyModuleWith == null)
            app.name,
      ],
      [
        'fake_review (fake_router) with router, localization',
        'fake_review (go_router) with router, localization',
        'fake_review (fake_router) with router',
        'fake_review (go_router) with router',
        'fake_review with localization',
        'fake_review',
      ],
    );
    expect(appsOf(roleTest), [for (final app in everyModule) app.name]);
    expect(appsOf(flowsTest), [for (final app in withGates) app.name]);
    expect(withGates, isNotEmpty);
    const routers = [ModuleId('fake_router'), ModuleId('go_router')];
    expect(
      {
        for (final app in withGates)
          for (final router in routers)
            if (app.modules.contains(router)) router,
      },
      routers.toSet(),
      reason: 'The test of the flows runs with each router.',
    );
    for (final app in everyModule) {
      expect(roleTest.values!(app), {
        'launches_key': 'review.launches',
        'first_launch_key': 'review.first_launch',
        'asked_at_key': 'review.asked_at',
        'asked_version_key': 'review.asked_version',
        'flavor_suffixes': '.dev,.staging',
      });
      expect(roleTest.generatedFiles, isNull);
      expect(roleTest.mocks, isNull);
      expect(roleTest.startProbe!.function, 'probeReview');
      expect(flowsTest.values, isNull);
    }
    // The test of the entry that opens the page of the app in its store is
    // not registered for the fixtures: no app of their matrix has a settings
    // screen next to the reviews, so it would apply to no app, which fails
    // the run. Once an app of the matrix has both roles, such as with a
    // fixture provider of the settings screen role, the test belongs among
    // those of the fixtures.
    expect(
      [
        for (final test in appTests.tests)
          if (nameOf(test) == 'review_setting') test,
      ],
      isEmpty,
    );
    expect(
      [
        for (final app in apps)
          if (app.hook!.presentRoles
              .containsAll({reviewRole, settingsScreenRole}))
            app.name,
      ],
      isEmpty,
      reason: 'Register reviewSettingAppTest() in fixtureAppTests() for these '
          'apps.',
    );
  });

  test(
      'the test of the auth role applies to every app with the role, the '
      'apps of the fixture sign-in alone, with a router and without one, '
      'and the apps with every module, in each mode of the role, and gets '
      'the mode that the role chose for each: required in an app that got '
      'no value of the option of the role', () {
    final authTest = named('auth_role');
    const ofModes = 'auth by fake_auth (fake_router) with router, localization';
    final withRole = [
      for (final app in apps)
        if (app.hook!.presentRoles.contains(authRole)) app,
    ];

    expect(appsOf(authTest), [for (final app in withRole) app.name]);
    expect(
      appsOf(authTest),
      containsAll([
        // The role uses the router role and the localization role, so its
        // provider has an app with each router and one without, each with
        // the texts of the app and without them, and the app of each other
        // mode has the first router and the texts.
        'fake_auth (fake_router) with router, localization',
        'fake_auth (go_router) with router, localization',
        'fake_auth (fake_router) with router',
        'fake_auth (go_router) with router',
        'fake_auth with localization',
        'fake_auth',
        // The fixture way to sign in requires the role.
        'fake_sign_in_method with localization',
        'fake_sign_in_method',
        // The fixture purchases use the role.
        'fake_purchases with auth, localization',
        'fake_purchases with auth',
        for (final mode in ['guest', 'anonymous']) '$ofModes --auth-mode=$mode',
        for (final app in apps)
          if (app.everyModuleWith != null) app.name,
      ]),
    );
    // The apps without the role get no test of it.
    expect(authTest.appliesTo(apps.first), isFalse);
    expect(apps.first.hook!.presentRoles, isNot(contains(authRole)));
    final modeInName = RegExp(r' --auth-mode=(\w+)');
    expect(
      {for (final app in withRole) app.name: authTest.values!(app)},
      {
        for (final app in withRole)
          app.name: {
            'auth_mode': modeInName.firstMatch(app.name)?[1] ?? 'required',
          },
      },
    );
    // The apps of each mode: those of the fixture alone, six in the
    // default mode and one in each other mode, the two of the fixture way
    // to sign in, the two of the fixture purchases with the role, the one
    // of the fixture REST with the role and the one of the fixture push
    // messages with the role in the default mode, and each app
    // with every module with a clock of 24 hours and with one of 12, each
    // also collecting nothing before its code chose.
    expect(
      {
        for (final mode in AuthMode.values)
          mode.name: withRole
              .where((app) => authTest.values!(app)['auth_mode'] == mode.name)
              .length,
      },
      {'required': 44, 'guest': 33, 'anonymous': 33},
    );
    // The mode comes from the choice of the role, which an app has without
    // the option too.
    final byDefault = withRole.first;
    expect(
      authTest.values!(
        MatrixApp(byDefault.name, byDefault.modules, hook: byDefault.hook),
      ),
      {'auth_mode': 'required'},
    );
    // The matrix writes no file for it, and it has neither mocks nor a
    // probe for the start check: nobody can sign in on a device.
    expect(authTest.generatedFiles, isNull);
    expect(authTest.mocks, isNull);
    expect(authTest.startProbe, isNull);
  });

  test(
      'the test of the ways to sign in of the auth role applies to the apps '
      'whose modules give the role a way to sign in, the apps of the fixture '
      'way to sign in and the apps with every module, in each mode of the '
      'role, by the data of the role', () {
    final methodsTest = named('auth_methods');
    final withMethods = [
      for (final app in apps)
        if (app.hook!.presentRoles.contains(authRole) &&
            authRole.methodsIn(authRole.hookInput(app.hook!)).isNotEmpty)
          app.name,
    ];

    expect(appsOf(methodsTest), withMethods);
    expect(appsOf(methodsTest), [
      'fake_sign_in_method with localization',
      'fake_sign_in_method',
      for (final app in apps)
        if (app.everyModuleWith != null) app.name,
    ]);
    // The apps of the fixture sign-in alone, which have the role and no way
    // to sign in, get no test of it, and neither do the apps without the
    // role.
    expect(
      appsOf(methodsTest),
      isNot(anyOf(contains('fake_auth'), contains(apps.first.name))),
    );
    expect(
      {
        for (final app in apps)
          if (methodsTest.appliesTo(app))
            authRole.modeIn(authRole.hookInput(app.hook!)),
      },
      AuthMode.values.toSet(),
    );
    // It reads the ways to sign in from the app, so the matrix writes no
    // file for it, and it has no values, no mocks and no probe for the
    // start check: nobody can sign in on a device.
    expect(methodsTest.generatedFiles, isNull);
    expect(methodsTest.values, isNull);
    expect(methodsTest.mocks, isNull);
    expect(methodsTest.startProbe, isNull);
  });

  /// The modules of the fixtures that provide the router role.
  List<ModuleId> routers() => [
        for (final module in fixtureModules())
          if (module.descriptor.provides.contains(routerRole))
            module.descriptor.id,
      ];

  test(
      'the apps with every module come with the fixture gates and without '
      'them, with each router: the gates are in the apps with the state '
      'manager that they depend on, whichever the other providers are, so '
      'every covering of the pairs of providers has both kinds for each '
      'router; and the fixture late gate is in the apps with the fixture '
      'gates, before them, though the app asks its guard after their gates, '
      'and the guard of a condition of the fixture gates after every gate', () {
    final everyModule = [
      for (final app in apps)
        if (app.everyModuleWith != null) app,
    ];
    bool hasGates(MatrixApp app) => app.modules.contains(FakeGateModule.id);

    expect(routers(), hasLength(greaterThan(1)));
    for (final app in everyModule) {
      expect(
        hasGates(app),
        app.modules.contains(FakeGateModule.stateManager),
        reason: app.name,
      );
      expect(
        app.modules.contains(FakeLateGateModule.id),
        hasGates(app),
        reason: app.name,
      );
      if (!hasGates(app)) continue;
      // The stages of the guards go against the order of their modules.
      expect(
        app.modules.indexOf(FakeLateGateModule.id),
        lessThan(app.modules.indexOf(FakeGateModule.id)),
        reason: app.name,
      );
      // And the guards that stand for a condition come after the gates,
      // that of a later stage too, though their module declares the first
      // of them second.
      final facade = routerRole.facadeOf(routerRole.hookInput(app.hook!));
      expect(
        [
          for (final guard in facade.guards)
            [
              guard.fullName,
              guard.guard.stage.name,
              if (guard.guard.condition case final condition?) '$condition',
            ].join(' '),
        ],
        [
          'fake_gate.first welcome',
          'fake_gate.second welcome',
          'fake_late_gate.late identity',
          'fake_gate.holder welcome badge.holder',
          'fake_gate.senior welcome badge.senior',
        ],
        reason: app.name,
      );
      expect(
        [
          for (final feature in facade.features)
            for (final guard in feature.guards) guard.fullName,
        ],
        [
          'fake_late_gate.late',
          'fake_gate.first',
          'fake_gate.holder',
          'fake_gate.second',
          'fake_gate.senior',
        ],
        reason: app.name,
      );
      // The app has the role of the conditions, which the fixture gates
      // require, and the routes of the second fixture feature ask for
      // them, one of them for both.
      expect(app.hook!.presentRoles, contains(badgeRole), reason: app.name);
      expect(
        [
          for (final route in facade.routesAsking(BadgeRole.holder))
            route.fullName,
        ],
        [
          'fake_second.vault',
          'fake_second.members',
          'fake_second.memberCard',
          'fake_second.loungeSeat',
        ],
        reason: app.name,
      );
      expect(
        [
          for (final route in facade.routesAsking(BadgeRole.senior))
            route.fullName,
        ],
        ['fake_second.lounge', 'fake_second.loungeSeat'],
        reason: app.name,
      );
    }
    // A state manager is a role that takes one provider and has two here,
    // so each router is in an app with each of them.
    for (final router in routers()) {
      final ofRouter = everyModule.where((app) => app.modules.contains(router));
      expect(ofRouter.where(hasGates), isNotEmpty, reason: '$router');
      expect(
        ofRouter.where((app) => !hasGates(app)),
        isNotEmpty,
        reason: '$router',
      );
    }
  });

  test(
      'the tests of the listeners of the screen, of the layout and of the '
      'walk of the routes run in apps without guards too, with each router '
      'and a main navigation, which is what most apps are', () {
    for (final name in [
      'router_screens',
      'router_listeners',
      'layout_screens',
      'router_walk',
    ]) {
      final test = named(name);
      for (final router in routers()) {
        expect(
          [
            for (final app in apps)
              if (test.appliesTo(app) &&
                  app.modules.contains(router) &&
                  app.hook!.presentRoles.contains(layoutRole) &&
                  routerRole
                      .facadeOf(routerRole.hookInput(app.hook!))
                      .guards
                      .isEmpty)
                app.name,
          ],
          isNotEmpty,
          reason: '$name runs in no app of $router without guards and with '
              'a main navigation.',
        );
      }
    }
  });

  test(
      'the tests of the guards of the routes apply to the apps with every '
      'module that have the fixture gates and the fixture late gate, with '
      'each router, which run flutter test for other tests already; with a '
      'page over the main navigation, to those of them with a layout', () {
    final guards = named('router_guards');
    final withLayout = named('layout_guards');

    expect(appsOf(guards), [
      for (final app in apps)
        if (app.everyModuleWith != null &&
            app.modules.contains(FakeGateModule.id))
          app.name,
    ]);
    // They close and open the late gate too, so no app of either module
    // alone has them.
    for (final app in apps) {
      if (!guards.appliesTo(app)) continue;
      expect(app.modules, contains(FakeLateGateModule.id), reason: app.name);
    }
    // The test with the main navigation uses the helpers of the tests of
    // the guards.
    expect(appsOf(guards), containsAll(appsOf(withLayout)));
    for (final test in [guards, withLayout]) {
      for (final router in routers()) {
        expect(
          [
            for (final app in apps)
              if (test.appliesTo(app) && app.modules.contains(router)) app.name,
          ],
          isNotEmpty,
          reason: 'No app with $router has ${nameOf(test)}.',
        );
      }
    }
  });

  test(
      'the tests of a guard that stands for a condition apply to the apps '
      'with the tests of the guards, which have the guard of the fixture '
      'gates for the condition of the fixture badge role and the routes of '
      'the second fixture feature that ask for it, with each router', () {
    final conditions = named('router_conditions');

    // They use the helpers of the tests of the guards, and close and open
    // the gates and the late gate too.
    expect(appsOf(conditions), appsOf(named('router_guards')));
    for (final app in apps) {
      if (!conditions.appliesTo(app)) continue;
      final facade = routerRole.facadeOf(routerRole.hookInput(app.hook!));
      final guard = facade.guardFor(BadgeRole.holder);
      expect(guard?.fullName, 'fake_gate.holder', reason: app.name);
      // The guard has the flow of a gate of its module, and does not bring
      // the user back.
      expect(
        [
          for (final other in facade.guards)
            if (other.isGate && other.target == guard!.target) other.fullName,
        ],
        ['fake_gate.first'],
        reason: app.name,
      );
      expect(guard!.guard.resumes, isFalse, reason: app.name);
      // One route lists the condition itself below a route that asks
      // for nothing, so that a router has to ask about the route of a
      // location and not about the route above it. Another asks by being
      // below one that does. All are outside the main navigation.
      final routes = facade.routesAsking(BadgeRole.holder);
      String asks(FacadeRoute route) {
        final own = '${route.route.name} ${route.route.conditions.length}';
        final parent = route.parent;
        return parent == null
            ? own
            : '$own below ${parent.route.name}, which asks for '
                '${parent.conditions.length}';
      }

      // And one asks for a second condition too, by being below a route
      // that asks for that one.
      expect(
        routes.map(asks),
        [
          'vault 1 below outside, which asks for 0',
          'members 1',
          'memberCard 0 below members, which asks for 1',
          'loungeSeat 1 below lounge, which asks for 1',
        ],
        reason: app.name,
      );
      for (final route in routes) {
        expect(route.topLevel.route.destination, isNull, reason: app.name);
      }
      // The second condition has a guard of its own, with another flow:
      // that of the second gate. The app asks it after the first.
      final second = facade.guardFor(BadgeRole.senior);
      expect(second?.fullName, 'fake_gate.senior', reason: app.name);
      expect(
        [
          for (final other in facade.guards)
            if (other.isGate && other.target == second!.target) other.fullName,
        ],
        ['fake_gate.second'],
        reason: app.name,
      );
      expect(second!.target, isNot(guard.target), reason: app.name);
      expect(
        facade.guards.indexOf(guard),
        lessThan(facade.guards.indexOf(second)),
        reason: app.name,
      );
    }
    for (final router in routers()) {
      expect(
        [
          for (final app in apps)
            if (conditions.appliesTo(app) && app.modules.contains(router))
              app.name,
        ],
        isNotEmpty,
        reason: 'No app with $router has the tests of the conditions.',
      );
    }
    // No app of the second fixture feature without the fixture gates has
    // them: its routes that ask for the condition have no guard there.
    for (final app in apps) {
      if (!app.modules.contains(FakeSecondModule.id)) continue;
      if (app.modules.contains(FakeGateModule.id)) continue;
      expect(conditions.appliesTo(app), isFalse, reason: app.name);
      expect(
        routerRole
            .facadeOf(routerRole.hookInput(app.hook!))
            .guardFor(BadgeRole.holder),
        isNull,
        reason: app.name,
      );
    }
  });

  test(
      'the test of the guards over the fallback screen applies to the apps '
      'with the fixture gates in which no route starts the app, with each '
      'router', () {
    final fallback = named('router_guards_fallback');

    expect(appsOf(fallback), [
      for (final router in routers()) 'fake_gate ($router)',
    ]);
    for (final app in apps) {
      if (!fallback.appliesTo(app)) continue;
      expect(
        routerRole.startIn(routerRole.hookInput(app.hook!)),
        isNull,
        reason: app.name,
      );
    }
  });

  test(
      'the app of the fixture setting without the preferences gets no test '
      'of the preferences', () {
    final without = apps.singleWhere(
      (app) => app.name == 'fake_preferences_user',
    );

    expect(without.hook!.presentRoles, isNot(contains(preferencesRole)));
    for (final name in ['preferences_role', 'preferences_restorers']) {
      expect(named(name).appliesTo(without), isFalse, reason: name);
    }
  });

  test(
      'the test of the walk of the routes while a guard keeps the user out '
      'applies to the apps with the walk and the fixture gates, with each '
      'router', () {
    final walkGuards = named('router_walk_guards');

    expect(appsOf(walkGuards), isNotEmpty);
    // It runs the walk that the CLI keeps, with the file that the matrix
    // writes for it.
    expect(appsOf(named('router_walk')), containsAll(appsOf(walkGuards)));
    for (final app in apps) {
      if (!walkGuards.appliesTo(app)) continue;
      expect(
        app.modules,
        containsAll(const [ModuleId('fake_gate'), ModuleId('fake_late_gate')]),
        reason: app.name,
      );
    }
    for (final module in fixtureModules()) {
      if (!module.descriptor.provides.contains(routerRole)) continue;
      expect(
        [
          for (final app in apps)
            if (walkGuards.appliesTo(app) &&
                app.modules.contains(module.descriptor.id))
              app.name,
        ],
        isNotEmpty,
        reason: 'No app with ${module.descriptor.id} has the test of the walk '
            'while a guard keeps the user out.',
      );
    }
  });

  test(
      'the walk of the routes goes to the routes of the fixture gates and '
      'of the fixture late gate, the flows of their guards, and to the '
      'routes of the other fixtures, those that ask for a condition among '
      'them, in the order of the routes of the app; and its file has the '
      'targets of the guards in the order the app asks the guards, by their '
      'stages, each once', () {
    // The apps with every fixture, where the test of the walk closes and
    // opens a gate: the walk has locations of the flows of the guards,
    // locations that ask for a condition and others to check there.
    final withGates = apps.where(named('router_walk_guards').appliesTo);
    expect(withGates, isNotEmpty);
    for (final app in withGates) {
      final file =
          named('router_walk').generatedFiles!(app, 'my_app')[routerWalkFile]!;
      final targetsAt = file.indexOf('guardTargets = [');
      expect(targetsAt, isPositive, reason: app.name);
      // The routes come in the order of the modules, the late gate first.
      expect(
        _walkedRoutesOf(file),
        [
          'fake_feature.home',
          'fake_second.second',
          'fake_second.outside',
          'fake_second.vault',
          'fake_second.members',
          'fake_second.memberCard',
          'fake_second.lounge',
          'fake_second.loungeSeat',
          'fake_late_gate.gate',
          'fake_gate.gate',
          'fake_gate.step',
          'fake_gate.second',
          'fake_onboarding.onboarding',
        ],
        reason: app.name,
      );
      // The targets come in the order of the guards, the late gate last.
      // The guard of a condition, which the app asks after it, shows the
      // target of the first guard, which the file has once.
      expect(
        [
          for (final route in RegExp(r"route: '([\w.]+)'").allMatches(
            file.substring(
              targetsAt,
              file.indexOf('const ShownScreen startOfApp'),
            ),
          ))
            route[1],
        ],
        ['fake_gate.gate', 'fake_gate.second', 'fake_late_gate.gate'],
        reason: app.name,
      );
    }
  });

  test(
      'the test of a request that opens the flow of a condition applies to '
      'each app with the tests of the conditions, and its apps have the '
      'guard of the condition and the route that the test asks for', () {
    final opens = named('router_flow_opens');

    expect(appsOf(opens), containsAll(appsOf(named('router_conditions'))));
    for (final app in apps.where(opens.appliesTo)) {
      final facade = routerRole.facadeOf(routerRole.hookInput(app.hook!));
      expect(
        facade.guardFor(BadgeRole.holder)?.fullName,
        'fake_gate.holder',
        reason: app.name,
      );
      expect(
        [
          for (final route in facade.routesAsking(BadgeRole.holder))
            route.fullName,
        ],
        contains('fake_second.members'),
        reason: app.name,
      );
    }
  });

  test(
      'the tests that use the helpers of router_screens apply only to the '
      'apps that have them', () {
    final routerScreens = appsOf(named('router_screens'));

    for (final name in [
      'router_listeners',
      'router_guards',
      'router_conditions',
      'router_flow_opens',
      'layout_guards',
      'router_walk_guards',
      'layout_screens',
      'go_router_screens',
      'go_router_branches',
      'go_router_conditions',
      'bottom_tabs_screens',
    ]) {
      expect(routerScreens, containsAll(appsOf(named(name))), reason: name);
    }
  });

  test(
      'the test of the conditions of go_router applies to the apps of '
      'go_router with the tests of the conditions, whose helpers it uses', () {
    final conditions = named('go_router_conditions');
    final withConditions = apps.where(conditions.appliesTo).toList();

    expect(withConditions, isNotEmpty);
    for (final app in withConditions) {
      expect(app.modules, contains(const ModuleId('go_router')));
      // Each guard of the app that stands for a condition has routes that
      // ask for it.
      final facade = routerRole.facadeOf(routerRole.hookInput(app.hook!));
      expect(
        [
          for (final guard in facade.guards)
            if (guard.guard.condition case final condition?)
              facade.routesAsking(condition).length,
        ],
        [isPositive, isPositive],
        reason: app.name,
      );
    }
    expect(
      appsOf(named('router_conditions')),
      containsAll(appsOf(conditions)),
    );
    // And to each app of go_router with those tests.
    expect(
      appsOf(conditions),
      [
        for (final app in apps)
          if (named('router_conditions').appliesTo(app) &&
              app.modules.contains(const ModuleId('go_router')))
            app.name,
      ],
    );
    expect(conditions.roles, isEmpty);
  });

  test(
      'the test of the branches of go_router applies to the apps of '
      'go_router with a main navigation of both fixture features, those '
      'with guards and those without', () {
    final branches = named('go_router_branches');
    bool hasGuards(MatrixApp app) =>
        routerRole.facadeOf(routerRole.hookInput(app.hook!)).guards.isNotEmpty;
    final withBranches = apps.where(branches.appliesTo).toList();

    // The router asks the guards in the redirect of its routes, which stays
    // with the routes that get a new main navigation.
    expect(withBranches.where(hasGuards), isNotEmpty);
    expect(withBranches.where((app) => !hasGuards(app)), isNotEmpty);
    for (final app in withBranches) {
      expect(
        [
          for (final route
              in layoutRole.destinationsIn(layoutRole.hookInput(app.hook!)))
            route.fullName,
        ],
        containsAll(['fake_feature.home', 'fake_second.second']),
        reason: app.name,
      );
    }
    // And to no app that the tests of go_router of every app do not apply
    // to.
    expect(
      appsOf(named('go_router_screens')),
      containsAll(appsOf(branches)),
    );
    expect(named('go_router_screens').roles, isEmpty);
    expect(branches.roles, isEmpty);
  });

  test(
      'the test of the tabs of bottom_tabs applies only to the apps with the '
      'tests of the layout, whose labels of the destinations it reads', () {
    final tabs = appsOf(named('bottom_tabs_screens'));

    expect(tabs, isNotEmpty);
    expect(appsOf(named('layout_screens')), containsAll(tabs));
  });

  test(
      'the tests of the screens get the locations that a router shows from '
      'any page: of the routes that need no values, that no guard keeps the '
      'user from, and that are outside the main navigation of an app with '
      'one', () {
    final screens = named('router_screens');

    /// The classes of the locations in the file that the matrix writes for
    /// [app], whose package is `my_app`.
    List<String> locationsOf(MatrixApp app) {
      final files = screens.generatedFiles!(app, 'my_app');
      expect(files.keys, [locationsFromAnyPageFile, notFoundOfAppFile]);
      final unit = parseString(content: files[locationsFromAnyPageFile]!).unit;
      expect(
        [
          for (final directive in unit.directives.whereType<ImportDirective>())
            directive.uri.stringValue,
        ],
        ['package:my_app/core/router/navigation.dart'],
      );
      final list = unit.declarations
          .whereType<TopLevelVariableDeclaration>()
          .single
          .variables;
      expect(list.isConst, isTrue);
      expect(list.type!.toSource(), 'List<AppLocation>');
      final variable = list.variables.single;
      expect(variable.name.lexeme, 'locationsFromAnyPage');
      return [
        for (final location in (variable.initializer! as ListLiteral).elements)
          (location as MethodInvocation).toSource(),
      ];
    }

    final withTests = [
      for (final app in apps)
        if (screens.appliesTo(app)) app,
    ];
    expect(withTests, isNotEmpty);
    for (final app in withTests) {
      final hook = app.hook!;
      final facade = routerRole.facadeOf(routerRole.hookInput(hook));
      final layout = hook.presentRoles.contains(layoutRole);
      // Every app that the tests apply to has such a location, which they
      // ask its router for from its error screen. Without a main
      // navigation, the start route of the fixture feature is one, and the
      // route below it needs a value. With one, both are in it, and so is
      // the destination of the second fixture feature, whose route outside
      // the main navigation is left. The routes of the flows of the guards,
      // and those that ask for a condition, are none either. The screen of
      // the fixture onboarding, which has no guard, is one in an app with
      // it.
      expect(
        locationsOf(app),
        [
          if (layout)
            'FakeSecondOutsideLocation()'
          else
            'FakeFeatureHomeLocation()',
          if (app.modules.contains(FakeOnboardingModule.id))
            'FakeOnboardingOnboardingLocation()',
        ],
        reason: app.name,
      );
      expect(
        {for (final route in facade.destinations) route.fullName},
        layout
            ? containsAll(['fake_feature.home', 'fake_second.second'])
            : anything,
        reason: app.name,
      );
    }
    // An app with a router whose only routes are in its main navigation, or
    // that has none, has no such location.
    final withoutRoutes = [
      for (final app in apps)
        if (app.hook case final hook?
            when hook.presentRoles.contains(routerRole) &&
                routerRole.facadeOf(routerRole.hookInput(hook)).routes.isEmpty)
          app,
    ];
    expect(withoutRoutes, isNotEmpty);
    for (final app in withoutRoutes) {
      expect(locationsOf(app), isEmpty, reason: app.name);
    }
  });

  group(
      'the texts of the not-found screen of the router role that the matrix '
      'writes for the tests of the screens', () {
    /// The file of the texts of [app], whose package is `my_app`.
    Map<String, String> textsOf(MatrixApp app) {
      final files = named('router_screens').generatedFiles!(app, 'my_app');
      expect(files.keys, [locationsFromAnyPageFile, notFoundOfAppFile]);
      return _declarationsOf(files[notFoundOfAppFile]!);
    }

    /// The cell of the app `my_app` on the screen, as the template of the
    /// router role shows it.
    const cell = 'const ({String symbol, String number}) notFoundCell = '
        "(symbol: 'Ma', number: '5');";

    test(
        'are in each language of an app with the localization role, as the '
        'template of the router role gives them the role', () {
      final everyModule = [
        for (final app in apps)
          if (app.everyModuleWith != null) app,
      ];

      expect(everyModule, isNotEmpty);
      for (final app in everyModule) {
        expect(named('router_screens').appliesTo(app), isTrue);
        expect(
          textsOf(app),
          {
            'import': 'package:flutter/widgets.dart, '
                'package:my_app/core/l10n/app_locale.dart',
            'notFoundLanguages': 'const List<String> notFoundLanguages = '
                "['en', 'uk'];",
            'notFoundTexts': 'const Map<String, ({String title, String '
                "action})> notFoundTexts = {'en' : (title: 'Page not found', "
                "action: 'Go to the start screen'), 'uk' : (title: "
                "'Сторінку не знайдено', action: 'На стартовий екран')};",
            'notFoundCell': cell,
            'chooseLanguage': 'Future<void> chooseLanguage(String language) '
                '=> appLocale.choose(Locale(language));',
          },
          reason: app.name,
        );
      }
    });

    test(
        'are in English alone for an app without the localization role, '
        'whose file names nothing of that role', () {
      final english = [
        for (final app in apps)
          if (named('router_screens').appliesTo(app) &&
              !app.hook!.presentRoles.contains(localizationRole))
            app,
      ];

      expect(english, isNotEmpty);
      for (final app in english) {
        expect(
          textsOf(app),
          {
            'import': '',
            'notFoundLanguages': 'const List<String> notFoundLanguages = '
                "['en'];",
            'notFoundTexts': 'const Map<String, ({String title, String '
                "action})> notFoundTexts = {'en' : (title: 'Page not found', "
                "action: 'Go to the start screen')};",
            'notFoundCell': cell,
            'chooseLanguage': 'Future<void> chooseLanguage(String language) '
                'async {}',
          },
          reason: app.name,
        );
      }
    });

    test('have the symbol and the number of the name of the app in its cell',
        () {
      final app = apps.firstWhere(named('router_screens').appliesTo);
      final files = named('router_screens').generatedFiles!(app, 'shop');

      expect(
        _declarationsOf(files[notFoundOfAppFile]!)['notFoundCell'],
        'const ({String symbol, String number}) notFoundCell = '
        "(symbol: 'Sh', number: '4');",
      );
    });
  });

  group(
      'the labels of the destinations that the matrix writes for the tests '
      'of the layout', () {
    /// The file of the labels of [app], whose package is `my_app`.
    Map<String, String> labelsOf(MatrixApp app) {
      final files = named('layout_screens').generatedFiles!(app, 'my_app');
      expect(files.keys, [destinationLabelsFile]);
      return _declarationsOf(files[destinationLabelsFile]!);
    }

    test(
        'are in each language of an app with the localization role: the '
        'label of a feature that gave the role its text in that language, '
        'and that of a feature that does not list the role in English', () {
      final everyModule = [
        for (final app in apps)
          if (app.everyModuleWith != null) app,
      ];

      expect(everyModule, isNotEmpty);
      for (final app in everyModule) {
        expect(named('layout_screens').appliesTo(app), isTrue);
        expect(
          labelsOf(app),
          {
            'import': 'package:flutter/widgets.dart, '
                'package:my_app/core/l10n/app_locale.dart',
            'labelLanguages': "const List<String> labelLanguages = ['en', "
                "'uk'];",
            'destinationLabels': 'const Map<String, List<String>> '
                "destinationLabels = {'en' : ['Fixture', 'Second'], "
                "'uk' : ['Fixture', 'Другий']};",
            'chooseLanguage': 'Future<void> chooseLanguage(String language) '
                '=> appLocale.choose(Locale(language));',
            'followDevice': 'Future<void> followDevice() => '
                'appLocale.choose(null);',
          },
          reason: app.name,
        );
      }
    });

    test(
        'are in English alone for an app without the localization role, '
        'whose file names nothing of that role', () async {
      // The app of a broken layout, which has both fixture features and no
      // texts.
      final provider = brokenProviders().firstWhere(
        (provider) =>
            identical(provider.role, layoutRole) &&
            !provider.app.contains(FakeL10nModule.id),
      );
      final (:app, :problems) = await provider.failingApp.check();
      expect(problems, isEmpty);
      expect(app!.hook!.presentRoles, isNot(contains(localizationRole)));
      expect(named('layout_screens').appliesTo(app), isTrue);

      expect(labelsOf(app), {
        'import': '',
        'labelLanguages': "const List<String> labelLanguages = ['en'];",
        'destinationLabels': 'const Map<String, List<String>> '
            "destinationLabels = {'en' : ['Fixture', 'Second']};",
        'chooseLanguage': 'Future<void> chooseLanguage(String language) '
            'async {}',
        'followDevice': 'Future<void> followDevice() async {}',
      });
    });

    test(
        'are in the languages of the app only, with the English text of a '
        'label that has no translation into one of them', () async {
      // The app of the broken layout with texts, in the languages of
      // --locales.
      final provider = brokenProviders().firstWhere(
        (provider) =>
            identical(provider.role, layoutRole) &&
            provider.app.contains(FakeL10nModule.id),
      );
      final (apps: all, :failed) = await matrixOf(
        provider.modules,
        roleOptions: const {'locales': 'en'},
      );
      expect(failed, isEmpty);
      final app = all.firstWhere(named('layout_screens').appliesTo);

      final labels = labelsOf(app);
      expect(
        labels['labelLanguages'],
        "const List<String> labelLanguages = ['en'];",
      );
      expect(
        labels['destinationLabels'],
        'const Map<String, List<String>> destinationLabels = '
        "{'en' : ['Fixture', 'Second']};",
      );
      // The app has the role, so the file puts it into a language.
      expect(labels['chooseLanguage'], contains('appLocale.choose('));
    });
  });

  group('the app of several providers', () {
    late MatrixAppTests severalProviders;
    late List<MatrixApp> matrix;
    late MatrixApp everyModule;

    setUpAll(() async {
      severalProviders = await severalProvidersAppTests();
      final (apps: all, :failed) = await matrixOf(severalProvidersModules());
      expect(failed, isEmpty);
      matrix = all;
      // The app that the tool of several providers checks: the one that its
      // selection takes of the matrix that a run with it builds.
      final checked = await matrixOf(
        severalProvidersModules(),
        everyModuleApps: severalProvidersApps.everyModuleApps,
      );
      everyModule = severalProvidersApps.of(checked.apps).single.$2;
    });

    test(
        'warns of what it is made of with the codes that the fixtures '
        'declare', () {
      expect(
        everyModule.warnings,
        _severalProvidersWarnings,
        reason: _declareWarnings,
      );
    });

    /// The app test of the app of several providers whose files are in the
    /// directory [name].
    MatrixAppTest ofSeveral(String name) =>
        severalProviders.tests.singleWhere((test) => nameOf(test) == name);

    test(
        'is the app with every module with the first state manager, in the '
        'first mode of the auth role, which Firebase Authentication provides '
        'there, and collecting analytics from its first start: the matrix of '
        'the registry has such an app for each of the two state managers '
        'that the sign-in has a variant for, and each once more for each '
        'other combination of the mode and of the collection, all of which '
        'the tool leaves out', () {
      expect(
        [
          for (final app in matrix)
            if (app.everyModuleWith != null) app.name,
        ],
        [
          'every module (bloc)',
          'every module (riverpod)',
          for (final stateManager in const ['bloc', 'riverpod'])
            for (final collection in const ['', ' --analytics-collection=off'])
              for (final mode in const [
                '',
                ' --auth-mode=guest',
                ' --auth-mode=anonymous',
              ])
                if ('$collection$mode'.isNotEmpty)
                  'every module ($stateManager)$collection$mode',
        ],
      );
      expect(everyModule.name, 'every module (bloc)');
      expect(everyModule.everyModuleWith, isEmpty);
      expect(everyModule.modes, isEmpty);
      // It gets no value of the options, so the roles choose their first
      // values, as for a user who does not give the options.
      expect(
        everyModule.roleOptions.keys,
        isNot(anyOf(contains('auth-mode'), contains('analytics-collection'))),
      );
      expect(
        authRole.modeIn(authRole.hookInput(everyModule.hook!)),
        AuthMode.required,
      );
      expect(
        analyticsRole.collectionIn(analyticsRole.hookInput(everyModule.hook!)),
        AnalyticsCollection.on,
      );
    });

    test(
        'gets the app tests of the modules of the CLI, the tests of the DI '
        'role, of the events role, of the preferences role, of the auth '
        'role, of the purchases role, of the settings screen role, of the '
        'theme role and of the remote config role, the tests of the paywall '
        'and of update_required, the mocks of the fixture '
        'providers, the tests of the '
        'roles of several providers and the test of the onboarding screen '
        'role, which all apply to it', () {
      expect(
        [for (final test in severalProviders.tests) nameOf(test)],
        containsAll([
          'firebase_core',
          'firebase_crashlytics',
          'firebase_analytics',
          'screen_views',
          'firebase_auth',
          'auth_role',
          'onboarding',
          'settings',
          'shared_preferences',
          'home',
          'di_role',
          'events_role',
          'preferences_role',
          'router_walk',
          'settings_screen_role',
          'theme_role',
          'theme_setting',
          'flavors',
          'reduced_motion',
          'fake_crash',
          'fake_analytics',
          'analytics_role',
          'analytics_sources',
          'crash_reporting_role',
          'localization_role',
          'language_setting',
          'onboarding_screen_role',
          'notifications_role',
          'notifications_setting',
          'notifications_step',
          'revenuecat',
          'purchases_role',
          'purchases_session',
          'purchases_setting',
          'paywall',
          'paywall_look',
          'paywall_analytics',
          'email_feedback',
          'feedback_role',
          'feedback_setting',
          'app_icon_role',
          'launcher_icons',
          'splash_role',
          'native_splash',
          'state_management_role',
          'remote_config_role',
          'firebase_remote_config',
          'update_required',
        ]),
      );
      // The test of the purchases of the user of the device is for an app
      // without sign-in, and the test of what the start check makes of the
      // first screen of an app needs no module, so the app whose only role
      // is the app entry runs it.
      expect(
        [for (final test in severalProviders.tests) nameOf(test)],
        isNot(anyOf(contains('purchases_device'), contains('start_screen'))),
      );
      for (final test in severalProviders.tests) {
        expect(test.appliesTo(everyModule), isTrue, reason: test.directory);
      }
    });

    test(
        'starts on the screen of the fixture feature, with the start screen '
        'of the CLI among its routes, so the app test of that screen, which '
        'applies to it, goes to its screen through the navigation of the '
        'router role', () {
      final input = routerRole.hookInput(everyModule.hook!);

      expect(routerRole.startIn(input)!.fullName, 'fake_second.second');
      expect(
        [
          for (final route in routerRole.facadeOf(input).routes)
            if (!route.hasRequiredParams) route.fullName,
        ],
        contains('home.home'),
      );
      expect(ofSeveral('home').appliesTo(everyModule), isTrue);
    });

    test(
        'has the setting of the language, with texts in two languages: its '
        'app has the localization role and the settings screen role, and '
        'the test of the setting, a test of the localization role, applies '
        'to it with the helper of the tests of the settings screen', () {
      final hook = everyModule.hook!;
      final setting = ofSeveral('language_setting');

      expect(
        hook.presentRoles,
        containsAll([localizationRole, settingsScreenRole, preferencesRole]),
      );
      expect(
        localizationRole.localesIn(localizationRole.hookInput(hook)),
        ['en', 'uk'],
      );
      expect(
        [
          for (final entry in settingsScreenRole
              .entriesIn(settingsScreenRole.hookInput(hook)))
            entry.file,
        ],
        contains(LocalizationRole.languageSettingFile),
      );
      expect(setting.roles, {localizationRole});
      expect(setting.appliesTo(everyModule), isTrue);
      // It opens the settings screen with the helper of those tests, which
      // every app that it applies to has.
      for (final app in matrix.where(setting.appliesTo)) {
        expect(
          ofSeveral('settings_screen_role').appliesTo(app),
          isTrue,
          reason: app.name,
        );
      }
    });

    test(
        'has the entry of the notifications on the settings screen and the '
        'step of the notifications in the onboarding, which the template of '
        'the role gives them with the provider of the CLI, and the tests of '
        'both, tests of the notifications role, apply to it with the helpers '
        'of the tests of the settings screen and of the notifications', () {
      final hook = everyModule.hook!;

      expect(
        [
          for (final module in severalProvidersModules())
            if (module.descriptor.provides.contains(notificationsRole))
              module.descriptor.id,
        ],
        [const ModuleId('local_notifications')],
      );
      expect(
        [
          for (final entry in settingsScreenRole
              .entriesIn(settingsScreenRole.hookInput(hook)))
            entry.file,
        ],
        contains(NotificationsRole.settingFile),
      );
      expect(
        [
          for (final step in onboardingScreenRole
              .stepsIn(onboardingScreenRole.hookInput(hook)))
            step.fullName,
        ],
        contains('notifications.${NotificationsRole.stepName}'),
      );
      for (final (name, helpers) in [
        (
          'notifications_setting',
          ['settings_screen_role', 'notifications_role'],
        ),
        ('notifications_step', ['notifications_role']),
      ]) {
        final test = ofSeveral(name);
        expect(test.roles, {notificationsRole}, reason: name);
        expect(test.appliesTo(everyModule), isTrue, reason: name);
        for (final app in matrix.where(test.appliesTo)) {
          for (final helper in helpers) {
            expect(
              ofSeveral(helper).appliesTo(app),
              isTrue,
              reason: '$helper for $name in ${app.name}',
            );
          }
        }
      }
    });

    test(
        'has the entry that restores purchases on the settings screen, which '
        'the template of the purchases role gives it with the provider of '
        'the CLI, and the test of the entry, a test of the purchases role, '
        'applies to it with the helpers of the tests of the settings screen '
        'and of the purchases', () {
      expect(
        [
          for (final module in severalProvidersModules())
            if (module.descriptor.provides.contains(purchasesRole))
              module.descriptor.id,
        ],
        [const ModuleId('revenuecat')],
      );
      expect(
        [
          for (final entry in settingsScreenRole
              .entriesIn(settingsScreenRole.hookInput(everyModule.hook!)))
            entry.file,
        ],
        contains(PurchasesRole.settingFile),
      );
      final test = ofSeveral('purchases_setting');
      expect(test.roles, {purchasesRole});
      expect(test.appliesTo(everyModule), isTrue);
      for (final app in matrix.where(test.appliesTo)) {
        for (final helper in ['settings_screen_role', 'purchases_role']) {
          expect(
            ofSeveral(helper).appliesTo(app),
            isTrue,
            reason: '$helper in ${app.name}',
          );
        }
      }
    });

    test(
        'has the entry "Write to us" on the settings screen, which the '
        'template of the feedback role gives it with the provider of the CLI, '
        'and the test of the entry, a test of the feedback role, applies to it '
        'with the helpers of the tests of the settings screen and of the '
        'feedback', () {
      expect(
        [
          for (final module in severalProvidersModules())
            if (module.descriptor.provides.contains(feedbackRole))
              module.descriptor.id,
        ],
        [const ModuleId('email_feedback')],
      );
      expect(
        [
          for (final entry in settingsScreenRole
              .entriesIn(settingsScreenRole.hookInput(everyModule.hook!)))
            entry.file,
        ],
        contains(FeedbackRole.settingFile),
      );
      for (final name in ['feedback_role', 'feedback_setting']) {
        expect(ofSeveral(name).roles, {feedbackRole}, reason: name);
        expect(ofSeveral(name).appliesTo(everyModule), isTrue, reason: name);
      }
      final test = ofSeveral('feedback_setting');
      for (final app in matrix.where(test.appliesTo)) {
        for (final helper in ['settings_screen_role', 'feedback_role']) {
          expect(
            ofSeveral(helper).appliesTo(app),
            isTrue,
            reason: '$helper in ${app.name}',
          );
        }
      }
    });

    test(
        'checks the contract of the analytics role and of the crash reporting '
        'role with every provider of each, which it tells apart by the roles '
        'of the app only, in the app with every module only', () {
      expect(
        severalProviders.testedRoles,
        {analyticsRole, crashReportingRole, onboardingScreenRole},
      );
      for (final (name, role) in [
        ('analytics_role', analyticsRole),
        ('analytics_sources', analyticsRole),
        ('crash_reporting_role', crashReportingRole),
      ]) {
        final test = ofSeveral(name);
        expect(test.roles, {role}, reason: name);
        // The tests look at the service log of the fixtures, which only the
        // apps with every module of the registry are sure to have: the one
        // that the tool checks, and the same app in the other modes of the
        // auth role.
        expect(
          [
            for (final app in matrix)
              if (test.appliesTo(app)) app,
          ],
          [
            for (final app in matrix)
              if (app.everyModuleWith != null) app,
          ],
          reason: name,
        );
        expect(test.appliesTo(everyModule), isTrue, reason: name);
      }

      expect(
        severalProviders.roleProblems(severalProvidersModules(), matrix),
        isEmpty,
      );
      expect(severalProviders.modeProblems(matrix), isEmpty);
    });

    test(
        'checks the onboarding screen role with the onboarding of the CLI, '
        'which provides it there, and with the steps of the fixture steps, '
        'whose calls the test reads, in the apps with every module', () {
      final test = ofSeveral('onboarding_screen_role');
      final hook = everyModule.hook!;
      final input = onboardingScreenRole.hookInput(hook);

      expect(test.roles, {onboardingScreenRole, routerRole});
      expect(
        [
          for (final module in severalProvidersModules())
            if (module.descriptor.provides.contains(onboardingScreenRole))
              module.descriptor.id,
        ],
        [const ModuleId('onboarding')],
      );
      expect(hook.presentRoles, contains(onboardingScreenRole));
      // The two steps of the fixture steps, and then the step of the
      // notifications role, whose provider of the CLI the registry has: the
      // steps of one stage come in the order of their contributors, the
      // modules before the templates of the roles. The step of the paywall,
      // an offer, comes after every permission, also after the step of the
      // template of a role.
      expect(
        [
          for (final step in onboardingScreenRole.stepsIn(input)) step.fullName,
        ],
        [
          'fake_steps.ask',
          'fake_steps.confirm',
          'notifications.permission',
          'paywall.offer',
        ],
      );
      expect(onboardingScreenRole.screenIn(input)!.fullPath, '/onboarding');
      expect(
        [
          for (final app in matrix)
            if (test.appliesTo(app)) app,
        ],
        [
          for (final app in matrix)
            if (app.everyModuleWith != null) app,
        ],
      );
      expect(test.appliesTo(everyModule), isTrue);
    });
  });
}

/// The top-level declarations of the Dart [code] by name, each as its
/// source, and the URIs of its imports under the name `import`.
Map<String, String> _declarationsOf(String code) {
  final unit = parseString(content: code).unit;
  return {
    'import': [
      for (final directive in unit.directives.whereType<ImportDirective>())
        directive.uri.stringValue,
    ].join(', '),
    for (final declaration in unit.declarations)
      if (declaration case FunctionDeclaration(:final name))
        name.lexeme: declaration.toSource()
      else if (declaration case TopLevelVariableDeclaration(:final variables))
        variables.variables.single.name.lexeme: declaration.toSource(),
  };
}
