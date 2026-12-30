import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';

import 'role_support.dart';
import 'support.dart';

/// Every built-in role.
const List<Role> _roles = [
  appEntryRole,
  stateManagementRole,
  routerRole,
  layoutRole,
  localizationRole,
  diRole,
  eventsRole,
  preferencesRole,
  analyticsRole,
  crashReportingRole,
  authRole,
  notificationsRole,
  pushRole,
  purchasesRole,
  restRole,
  remoteConfigRole,
  reviewRole,
  feedbackRole,
  adsRole,
  settingsScreenRole,
  onboardingScreenRole,
  themeRole,
  envRole,
  appIconRole,
  splashRole,
  ciRole,
];

final RegExp _mustache = RegExp(r'\{\{\{?\s*([^}]*?)\s*\}?\}\}');

void main() {
  test('the roles have distinct snake_case ids and presence flags', () {
    final ids = [for (final role in _roles) role.id];

    expect(ids.toSet(), hasLength(ids.length));
    for (final role in _roles) {
      expect(SmfNames.isSnakeCase(role.id), isTrue, reason: role.id);
      expect(role.presenceFlag, 'has_${role.id}');
      expect(role.description, isNotEmpty);
    }
  });

  test(
      'messages name the roles by their descriptions, and the env role by '
      'its id', () {
    final names = [for (final role in _roles) '$role'];

    expect(names, [
      'app entry role',
      'state management role',
      'router role',
      'layout role',
      'localization role',
      'dependency injection role',
      'events role',
      'preferences role',
      'analytics role',
      'crash reporting role',
      'authentication role',
      'notifications role',
      'push messages role',
      'purchases role',
      'REST API role',
      'remote config role',
      'store reviews role',
      'feedback role',
      'ads role',
      'settings screen role',
      'onboarding screen role',
      'theme role',
      'env role',
      'app icon role',
      'splash screen role',
      'CI role',
    ]);
  });

  test('the roles have the cardinalities and relations of the plan', () {
    Map<String, Object> shape(Role role) => {
          'cardinality': role.cardinality,
          'requires': {for (final other in role.requires) other.id},
          'uses': {for (final other in role.uses) other.id},
          'feeds': {for (final other in role.feeds) other.id},
        };

    expect(shape(stateManagementRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': <String>{},
      'uses': <String>{},
      'feeds': <String>{},
    });
    expect(shape(routerRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': <String>{},
      'uses': {'layout', 'localization'},
      'feeds': <String>{},
    });
    expect(shape(layoutRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': {'router'},
      'uses': {'localization'},
      'feeds': <String>{},
    });
    expect(shape(localizationRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': {'preferences'},
      'uses': {'settings_screen'},
      'feeds': {'state_management'},
    });
    expect(shape(diRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': <String>{},
      'uses': <String>{},
      'feeds': <String>{},
    });
    expect(shape(eventsRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': <String>{},
      'uses': {'di'},
      'feeds': <String>{},
    });
    expect(shape(preferencesRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': <String>{},
      'uses': {'di'},
      'feeds': <String>{},
    });
    expect(shape(analyticsRole), {
      'cardinality': RoleCardinality.many,
      'requires': <String>{},
      'uses': {'di', 'router'},
      'feeds': <String>{},
    });
    expect(shape(crashReportingRole), {
      'cardinality': RoleCardinality.many,
      'requires': <String>{},
      'uses': {'di'},
      'feeds': <String>{},
    });
    // The auth role works with a router, whose routes ask for the account
    // that it publishes as a condition, and with the texts of the app, which
    // the labels of the ways to sign in are. It does not work with a DI
    // container: the code of an app reaches sign-in through the session
    // that the role generates, a top-level variable.
    expect(shape(authRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': <String>{},
      'uses': {'router', 'localization'},
      'feeds': {'state_management'},
    });
    // The notifications role remembers in the preferences that it asked
    // for the permission, and gives the settings screen and the onboarding
    // an entry and a step that ask, with texts in the language of the app.
    expect(shape(notificationsRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': {'preferences'},
      'uses': {'settings_screen', 'onboarding_screen', 'localization'},
      'feeds': {'state_management'},
    });
    // The push role shows a message that arrives in the foreground through
    // the notifications, whose permission lets the app show messages, keeps
    // in the preferences that a reset of the address is due, and gives the
    // device a new address when the user of the session changes.
    expect(shape(pushRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': {'notifications', 'preferences'},
      'uses': {'auth'},
      'feeds': {'state_management'},
    });
    // The purchases belong to the user of the auth role, and the template
    // gives the settings screen an entry that restores them, with texts in
    // the language of the app. The role does not work with the router: a
    // module that asks for premium access on a route brings the guard.
    expect(shape(purchasesRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': <String>{},
      'uses': {'auth', 'settings_screen', 'localization'},
      'feeds': {'state_management', 'ads'},
    });
    // The address of the API is a value of the app, and the token of the user
    // goes with the requests in an app with sign-in.
    expect(shape(restRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': {'env'},
      'uses': {'auth'},
      'feeds': <String>{},
    });
    // The values of an app are the same whichever roles the app has: the
    // template renders the parameters that the modules give it, and the
    // provider keeps what the backend gave. The state manager follows them.
    expect(shape(remoteConfigRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': <String>{},
      'uses': <String>{},
      'feeds': {'state_management'},
    });
    // The app counts its launches and remembers its last request for a
    // review in the preferences, and the App Store ID is a value of the
    // app. The guards of the routes keep the request out of their flows,
    // and the template gives the settings screen an entry that opens the
    // page of the app in its store, with texts in the language of the app.
    expect(shape(reviewRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': {'preferences', 'env'},
      'uses': {'router', 'settings_screen', 'localization'},
      'feeds': <String>{},
    });
    // The users write to the developer through the provider, and the template
    // gives the settings screen an entry for it, with its title in the
    // language of the app. The role needs no router: a provider shows its way
    // over the screen of the context that it gets.
    expect(shape(feedbackRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': <String>{},
      'uses': {'settings_screen', 'localization'},
      'feeds': <String>{},
    });
    // The guards of the routes keep the consent form and the interstitial
    // ads out of their flows, and the template gives the settings screen an
    // entry that opens the privacy options, with texts in the language of
    // the app. The banner is in every app with the role, and shows in the
    // main navigation where the app has one.
    expect(shape(adsRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': <String>{},
      'uses': {'router', 'settings_screen', 'localization'},
      'feeds': {'layout'},
    });
    expect(shape(settingsScreenRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': {'router'},
      'uses': <String>{},
      'feeds': <String>{},
    });
    // The onboarding shows its screen at a route of the app, and the
    // labels of its steps in the language of the app.
    expect(shape(onboardingScreenRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': {'router'},
      'uses': {'localization'},
      'feeds': <String>{},
    });
    expect(shape(themeRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': {'preferences'},
      'uses': {'settings_screen', 'localization'},
      'feeds': {'state_management'},
    });
    // The values of an app are the same whichever roles the app has: the
    // template writes them into files of its own and the README, and code
    // reads them from the class of the provider.
    expect(shape(envRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': <String>{},
      'uses': <String>{},
      'feeds': <String>{},
    });
    // The icon and the splash screen are files of the native projects, which
    // no role and no code of the app reads.
    for (final role in [appIconRole, splashRole]) {
      expect(shape(role), {
        'cardinality': RoleCardinality.atMostOne,
        'requires': <String>{},
        'uses': <String>{},
        'feeds': <String>{},
      });
    }
    // A repository lives on one host, and a job of CI works with the values
    // of .env when the app has them.
    expect(shape(ciRole), {
      'cardinality': RoleCardinality.atMostOne,
      'requires': <String>{},
      'uses': {'env'},
      'feeds': <String>{},
    });
  });

  test('only the app entry is open to all modules', () {
    for (final role in _roles) {
      expect(
        role.openToAllModules,
        identical(role, appEntryRole),
        reason: role.id,
      );
    }
  });

  test('the sockets of all roles are owned, valid and have distinct tags', () {
    final tags = <String>[];
    for (final role in _roles) {
      for (final socket in role.sockets) {
        expect(socket.role, same(role), reason: '$socket');
        expect(socket.problems(), isEmpty, reason: '$socket');
        tags.addAll(socket.tags);
      }
      for (final family in role.socketFamilies) {
        expect(family.role, same(role), reason: family.name);
        tags.add(family.tagPrefix);
      }
    }
    expect(tags.toSet(), hasLength(tags.length));
    for (final tag in tags) {
      for (final other in tags) {
        if (tag != other && other.startsWith(tag) && tag.endsWith('__')) {
          fail('The family prefix $tag covers the tag $other');
        }
      }
    }
  });

  test('the role interfaces name files of the app', () {
    final dartFile = RegExp(r'^lib/[a-z0-9_/]+\.dart$');
    // A test mirrors the file of lib/ that it tests.
    final testFile = RegExp(r'^test/[a-z0-9_/]+_test\.dart$');
    // What the tests of an app use, such as a local server.
    final testSupportFile = RegExp(r'^test/[a-z0-9_/]+\.dart$');
    // A file for those who work on the app, such as the guide for coding
    // agents, is at its root.
    final rootFile = RegExp(r'^[A-Z]+\.md$');
    // A resource of the Android app that providers name, such as the small
    // icon of a notification.
    final androidResource = RegExp(
      r'^android/app/src/main/res/[a-z]+/[a-z][a-z0-9_]*\.xml$',
    );
    // The file of the values of the app, and the file of their keys, at
    // its root, where the tools that read such a file look for it.
    final valuesFile = RegExp(r'^\.env(?:\.example)?$');
    // A resource of the iOS app that the template of a role writes, such as
    // the String Catalog of the texts of Info.plist.
    final iosResource = RegExp(r'^ios/Runner/[A-Za-z][A-Za-z0-9_]*\.[a-z]+$');
    // A script that the developer or a machine runs, and the app does not.
    final scriptFile = RegExp(r'^tool/[a-z0-9_/]+\.dart$');
    // An image that a provider generates and the app does not bundle.
    final sourceImage = RegExp(r'^assets/branding/[a-z_]+\.png$');
    for (final role in _roles) {
      final interface = role.interface;
      for (final file in interface.providerFiles) {
        expect(file, matches(sourceImage), reason: file);
      }
      for (final file in interface.files) {
        expect(
          file,
          anyOf([
            matches(dartFile),
            matches(testFile),
            matches(testSupportFile),
            matches(rootFile),
            matches(androidResource),
            matches(iosResource),
            matches(valuesFile),
            matches(scriptFile),
          ]),
          reason: file,
        );
      }
      for (final symbol in interface.symbols) {
        expect(symbol.path, matches(dartFile), reason: symbol.path);
      }
    }
  });

  group('the templates of the roles', () {
    final withTemplates = [
      for (final role in _roles)
        if (role.template != null) role,
    ];

    /// The bricks of the template of [role].
    List<BrickContribution> bricksOf(Role role) => role.template!
        .contribute(testContext)
        .whereType<BrickContribution>()
        .toList();

    test(
        'exist for every role that generates files, or that checks the data '
        'of all its contributors', () {
      expect(
        [for (final role in withTemplates) role.id],
        [
          'app_entry',
          'state_management',
          'router',
          'layout',
          'localization',
          'di',
          'events',
          'preferences',
          'analytics',
          'crash_reporting',
          'auth',
          'notifications',
          'push',
          'purchases',
          'rest',
          'remote_config',
          'review',
          'feedback',
          'ads',
          'settings_screen',
          'onboarding_screen',
          'theme',
          'env',
          'app_icon',
          'splash',
          'ci',
        ],
      );
    });

    test(
        'generate exactly the files of their interfaces in every app, and '
        'other files only in the apps with the roles of a brick', () {
      for (final role in withTemplates) {
        final bricks = bricksOf(role);
        final always = [
          for (final brick in bricks)
            if (brick.when.isEmpty) brick,
        ];

        // One brick for every app with the role, or none for a role that
        // guarantees no file, such as the settings screen, whose template
        // only checks its data.
        expect(
          always,
          hasLength(role.interface.files.isEmpty ? 0 : 1),
          reason: role.id,
        );
        for (final brick in always) {
          expect(
            templatesOf(brick.bundle).keys.toSet(),
            role.interface.files.toSet(),
            reason: role.id,
          );
        }
        // A file that only some apps have is in a brick of its own, which
        // names the roles of those apps, among the roles that the role
        // requires or uses. The role does not guarantee such a file.
        for (final brick in bricks) {
          expect(brick.bundle.hooks, isEmpty, reason: role.id);
          if (brick.when.isEmpty) continue;
          expect(
            role.visibleRoles,
            containsAll(brick.when),
            reason: '${role.id}: ${brick.bundle.name}',
          );
          expect(
            templatesOf(brick.bundle).keys.toSet().intersection(
                  role.interface.files.toSet(),
                ),
            isEmpty,
            reason: '${role.id}: ${brick.bundle.name}',
          );
        }
      }
    });

    // The roles whose templates have nothing to tell a coding agent, each
    // with the reason. The template of every other role has a note in the
    // guide for coding agents. `test/agent_notes_test.dart` of
    // `smf_flutter_cli` has such a list too, for the apps of the CLI.
    const withoutNote = <Role, String>{};
    final withNotes = [
      for (final role in withTemplates)
        if (!withoutNote.containsKey(role)) role,
    ];

    /// The notes of the template of [role] for the guide for coding agents.
    List<SocketContribution> notesOf(Role role) => [
          for (final contribution in role.template!
              .contribute(testContext)
              .whereType<SocketContribution>())
            if (contribution.socket == AppEntryRole.agentSections) contribution,
        ];

    test(
        'say in the guide for coding agents what their roles guarantee, '
        'under the descriptions of the roles', () {
      const socket = AppEntryRole.agentSections;
      for (final MapEntry(key: role, value: reason) in withoutNote.entries) {
        expect(
          notesOf(role),
          isEmpty,
          reason: 'The $role is in `withoutNote` ("$reason"), but its '
              'template has a note. Remove it from `withoutNote`.',
        );
      }
      for (final role in withNotes) {
        final notes = notesOf(role);

        // One note in every app with the role.
        expect(
          notes.where((note) => note.when.isEmpty),
          hasLength(1),
          reason: 'The template of the $role contributes one note for every '
              'app with the role, an `AgentNote.ofRole` for '
              '`AppEntryRole.agentSections` under the description of the '
              'role, with what the role guarantees whichever module '
              'provides it. A role with nothing to tell a coding agent goes '
              'into `withoutNote` of this test and into `_withoutNote` of '
              '`test/agent_notes_test.dart` of `smf_flutter_cli`, with the '
              'reason. The convention of the notes is in the AGENTS.md of '
              'the repository, under "Every app gets `AGENTS.md`".',
        );
        for (final note in notes) {
          expect(note.entryKey, role.description, reason: role.id);
          expect(
            (note.entryValue! as AgentNote).isOfRole,
            isTrue,
            reason: role.id,
          );
          // A note of what only some apps with the role have, such as the
          // file of a setting in an app with a settings screen, names the
          // roles of those apps, among the roles that the role requires or
          // uses.
          expect(role.visibleRoles, containsAll(note.when), reason: role.id);
          expect(socket.problemsWith(note), isEmpty, reason: role.id);
        }
      }
    });

    test('name in the guide only files that their roles guarantee', () {
      const socket = AppEntryRole.agentSections;
      for (final role in withNotes) {
        for (final note in notesOf(role)) {
          // An app with nothing but what the app entry, the role, the
          // roles it requires and the roles of the note guarantee: the
          // files of their templates, those that their providers generate
          // and those of the symbols of their providers, and the files that
          // the template of the role generates in an app with the roles of
          // the note.
          final guaranteed = {
            for (final present in {
              appEntryRole,
              role,
              ...role.requires,
              ...note.when,
            }) ...[
              ...present.interface.files,
              ...present.interface.providerFiles,
              for (final symbol in present.interface.symbols) symbol.path,
            ],
            for (final brick in bricksOf(role))
              if (note.when.containsAll(brick.when))
                ...templatesOf(brick.bundle).keys,
          };
          final sections = socket.render([
            socket.entry(role.description, note.entryValue! as AgentNote),
          ])[socket.tag];
          final issues = appEntryRole.checkStructure(
            StructuralRuleRequest(
              hook: const RoleHookRequest(
                data: [],
                presentRoles: {appEntryRole},
                context: testContext,
              ),
              files: const {},
              texts: {AppEntryRole.agentsFile: '# AGENTS.md\n$sections\n'},
              owners: {
                for (final path in guaranteed)
                  path: const RoleTemplateOrigin(appEntryRole),
              },
            ),
          );

          expect(
            [for (final issue in issues) issue.message],
            isEmpty,
            reason: '${role.id}, in an app with ${note.when}',
          );
        }
      }
    });

    // A role's socket may also be tagged in its provider's files, as the
    // observers of the router are. The other names are the variables of the
    // render hooks of the templates, and the name of the app, which the
    // pipeline gives every brick: a test reads it in two braces, as in the
    // import of a file of the app, since a package name has nothing that
    // mustache escapes.
    test('have tags only of their own sockets, and no other mustache', () {
      final known = {
        'facade',
        'guards',
        'app_symbol',
        'app_number',
        'text_not_found_title',
        'text_not_found_action',
        'destinations',
        'strips',
        'steps',
        'labels',
        'locales',
        'locale_key',
        'locale_names',
        'text_language',
        'mode_key',
        'text_title',
        'text_system',
        'text_light',
        'text_dark',
        'auth_mode',
        'methods',
        'asked_key',
        'owner_key',
        'channel_id',
        'channel_name',
        'icon',
        'text_on',
        'text_off',
        'push_owner',
        'message_key',
        'reset_key',
        'text_active',
        'text_none',
        'text_failed',
        'env_keys',
        'env_release_error',
        'env_no_values_message',
        'rest_tokens',
        'analytics_collected_from_first_start',
        'analytics_sources',
        'analytics_set_collection',
        'analytics_set_user_id',
        'remote_config_defaults',
        'remote_config_getters',
        'launches_key',
        'first_launch_key',
        'asked_at_key',
        'asked_version_key',
        'google_play_id',
        'google_play_step',
        'testflight_step',
        'setup_heading',
        'guard_flows',
      };
      for (final role in withTemplates) {
        final ownTags = {for (final socket in role.sockets) ...socket.tags};
        for (final brick in bricksOf(role)) {
          for (final MapEntry(key: path, value: text)
              in templatesOf(brick.bundle).entries) {
            for (final match in _mustache.allMatches(text)) {
              final name = match.group(1)!;
              if (match.group(0) == '{{app_name}}') continue;
              final triple = match.group(0)!.startsWith('{{{');
              expect(triple, isTrue, reason: '$path: ${match.group(0)}');
              expect(
                ownTags.contains(name) || known.contains(name),
                isTrue,
                reason: '$path: unknown {{{$name}}}',
              );
            }
          }
        }
      }
    });
  });
}
