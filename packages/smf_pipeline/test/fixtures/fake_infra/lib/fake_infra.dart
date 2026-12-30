/// Fake infrastructure modules for the tests of the SMF pipeline. Not
/// modules to use.
library;

import 'package:fake_infra/bundles/fake_ads_bundle.dart';
import 'package:fake_infra/bundles/fake_analytics_bundle.dart';
import 'package:fake_infra/bundles/fake_auth_bundle.dart';
import 'package:fake_infra/bundles/fake_codegen_bundle.dart';
import 'package:fake_infra/bundles/fake_config_user_bundle.dart';
import 'package:fake_infra/bundles/fake_crash_bundle.dart';
import 'package:fake_infra/bundles/fake_env_bundle.dart';
import 'package:fake_infra/bundles/fake_env_user_bundle.dart';
import 'package:fake_infra/bundles/fake_events_bundle.dart';
import 'package:fake_infra/bundles/fake_feedback_bundle.dart';
import 'package:fake_infra/bundles/fake_hiding_setting_bundle.dart';
import 'package:fake_infra/bundles/fake_l10n_bundle.dart';
import 'package:fake_infra/bundles/fake_notifications_bundle.dart';
import 'package:fake_infra/bundles/fake_parent_bundle.dart';
import 'package:fake_infra/bundles/fake_preferences_bundle.dart';
import 'package:fake_infra/bundles/fake_preferences_user_bundle.dart';
import 'package:fake_infra/bundles/fake_purchases_bundle.dart';
import 'package:fake_infra/bundles/fake_push_bundle.dart';
import 'package:fake_infra/bundles/fake_registrations_bundle.dart';
import 'package:fake_infra/bundles/fake_remote_config_bundle.dart';
import 'package:fake_infra/bundles/fake_rest_bundle.dart';
import 'package:fake_infra/bundles/fake_rest_user_bundle.dart';
import 'package:fake_infra/bundles/fake_review_bundle.dart';
import 'package:fake_infra/bundles/fake_screen_log_bundle.dart';
import 'package:fake_infra/bundles/fake_screen_log_settings_bundle.dart';
import 'package:fake_infra/bundles/fake_service_log_bundle.dart';
import 'package:fake_infra/bundles/fake_sign_in_method_bundle.dart';
import 'package:fake_infra/bundles/fake_slow_start_bundle.dart';
import 'package:fake_infra/bundles/fake_sockets_bundle.dart';
import 'package:fake_infra/bundles/fake_start_failure_bundle.dart';
import 'package:fake_infra/bundles/fake_steps_bundle.dart';
import 'package:fake_infra/bundles/fake_theme_bundle.dart';
import 'package:fake_infra/bundles/fake_usage_bundle.dart';
import 'package:smf_contracts/smf_contracts.dart';

const _material = ImportRef(
  'package:flutter/material.dart',
  ignore: ['deprecated_member_use'],
);
const _foundation = ImportRef('package:flutter/foundation.dart');

/// The delegate of the texts of the Material widgets of Flutter, which are
/// in every language that Flutter's widgets are translated into, so in
/// each language of an app. It is the delegate of the template of the
/// localization role as that template writes it, with the same prefix, so
/// the root of an app with both has it once.
const _materialDelegate = Fragment(
  '// ignore: deprecated_member_use\n'
  'flutter_localizations.GlobalMaterialLocalizations.delegate',
  imports: [
    ImportRef(
      'package:flutter_localizations/flutter_localizations.dart',
      prefix: 'flutter_localizations',
    ),
  ],
);

/// The section of the README that [FakeSocketsModule] and
/// [FakeOverlapModule] both add.
const _readmeSection = 'The app has something in every socket of its entry, '
    'with `code` and a [link](https://example.com).';

/// The comment of the pattern of `.gitignore` that [FakeSocketsModule] and
/// [FakeOverlapModule] both add.
const _logsComment = 'The logs of the fixture';

/// The rule of R8 that [FakeSocketsModule] and [FakeOverlapModule] both
/// give the app entry role, each in its own words: the receiver of
/// [FakeSocketsModule], which Android creates by its name.
const _receiverRule =
    '-keep class com.example.fixture.FixtureReceiver { <init>(); }';

/// The dictionary of `SKAdNetworkItems` that [FakeSocketsModule] and
/// [FakeOverlapModule] both add.
const _sharedNetwork = {'SKAdNetworkIdentifier': 'fixture.skadnetwork'};

/// The note for coding agents that [FakeSocketsModule] and
/// [FakeOverlapModule] both add.
const _agentNote = 'The modules of the fixture fill the sockets of the app '
    'entry, and the tests read what the sockets got.';

/// The note for coding agents of [FakeSocketsModule] alone: its files by
/// their paths, and the directories of the fixtures as a pattern.
const _filesAgentNote = 'The assets of the fixture are in `assets/fixture/`, '
    'such as `assets/fixture/readme.txt`, and the Dart files of the fixtures '
    'in the directories `lib/core/fixture_*/`.';

/// A module that puts something into every socket of the app entry that no
/// real module uses yet, and into the `flutter:` section of the pubspec,
/// and gives the role keep rules of R8.
///
/// Its checks of a build for a store stop that build while [shipFile] of
/// the app does not say `ready`, which a test changes to see them stop it.
///
/// It gives `Info.plist` the text of [infoPlistKey], which it feeds the
/// localization role with its Ukrainian translation, so the String Catalog
/// of an app with the role in Ukrainian has it.
///
/// It gives the root of the app no theme and no theme mode: each takes one
/// value, which the theme role gives in an app with a provider of it, so a
/// module that set one could not be in such an app.
///
/// The delegate that it gives the root has no texts of the module: a module
/// gives its texts to the localization role, whose provider knows the
/// languages of the app.
///
/// Its entitlements of the iOS app are of those that only a paid team
/// signs, so it lists the step by hand of the role for them,
/// [AppEntryRole.iosAppIdStep], and an app with it has a section of the
/// steps by hand in its README.
///
/// It feeds the CI role [phasesTool], as a module does whose part of the Xcode
/// project calls a tool, though the fixture has no such part and nothing
/// installs the tool.
final class FakeSocketsModule extends SmfModule {
  /// Creates the module.
  const FakeSocketsModule();

  /// The id of the module.
  static const id = ModuleId('fake_sockets');

  /// The file of the app with which the checks of a build for a store of the
  /// module stop it: the app is ready to ship while the file says `ready`,
  /// as the brick of the module writes it.
  static const shipFile = 'fixture/ship.txt';

  /// What the checks of the module say when they stop a build for a store.
  static const notReadyMessage =
      '$shipFile does not say ready: the app of the fixture is not ready to '
      'ship.';

  /// The key of `Info.plist` whose text the module gives in English and in
  /// Ukrainian.
  static const infoPlistKey = 'FixtureUsageDescription';

  /// The text of [infoPlistKey].
  static const infoPlistText = LocalizedText(
    'fixtureUse',
    en: 'A text of the fixture in Info.plist',
    translations: {'uk': 'Текст фікстури в Info.plist'},
  );

  /// The Dart tool that the module gives the CI role.
  static const phasesTool = CiDartTool('fixture_phases', '1.0.0');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Every socket of the app entry (fixture)',
        kind: ModuleKinds.infrastructure,
        // It gives the localization role a text of Info.plist alone and the
        // CI role a tool, and renders the same files with the two and without
        // them.
        feeds: {localizationRole, ciRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeSocketsBundle),
        const PubspecContribution.sdk('flutter_localizations'),
        const PubspecContribution.flutter(
          assets: ['assets/fixture/'],
          fonts: [
            PubspecFont('FixtureSans', [
              PubspecFontAsset('fonts/FixtureSans.ttf', weight: 400),
            ]),
          ],
        ),
        const SocketContribution.code(
          AppEntryRole.topLevel,
          Fragment(
            "@pragma('vm:entry-point')\n"
            'Future<void> fixtureBackgroundHandler() async {}',
          ),
        ),
        const SocketContribution.code(
          AppEntryRole.bootstrapEarly,
          Fragment("debugPrint('early');", imports: [_foundation]),
        ),
        const SocketContribution.code(
          AppEntryRole.bootstrapPlatform,
          Fragment("debugPrint('platform');", imports: [_foundation]),
        ),
        const SocketContribution.code(
          AppEntryRole.bootstrapDi,
          Fragment("debugPrint('di');", imports: [_foundation]),
        ),
        const SocketContribution.code(
          AppEntryRole.bootstrapLate,
          Fragment("debugPrint('late');", imports: [_foundation]),
        ),
        const SocketContribution.wrap(
          AppEntryRole.rootWrappers,
          Fragment.wrap(
            'RepaintBoundary(child: ',
            ')',
            imports: [_material],
          ),
        ),
        const SocketContribution.arg(
          AppEntryRole.appArgs,
          'localizationsDelegates',
          _materialDelegate,
        ),
        const SocketContribution.wrap(
          AppEntryRole.appBuilder,
          Fragment.wrap(
            'MediaQuery.withNoTextScaling(child: ',
            ')',
            imports: [_material],
          ),
        ),
        AppEntryRole.iosDeploymentTarget.value('16.0'),
        AppEntryRole.androidManifestPermissions
            .key('android.permission.INTERNET'),
        AppEntryRole.androidManifestPermissions
            .key('android.permission.VIBRATE'),
        AppEntryRole.androidManifestApplicationMeta.entry(
          'com.example.fixture.KEY',
          const AndroidMetaData.value('fixture'),
        ),
        AppEntryRole.androidManifestApplicationMeta.entry(
          'com.example.fixture.ICON',
          const AndroidMetaData.resource('@mipmap/ic_launcher'),
        ),
        const SocketContribution.code(
          AppEntryRole.androidManifestApplicationComponents,
          Fragment(
            '        <receiver\n'
            '            android:name="com.example.fixture.FixtureReceiver"\n'
            '            android:exported="false" />',
          ),
        ),
        const SocketContribution.code(
          AppEntryRole.mainActivityIntentFilters,
          Fragment(
            '<intent-filter>\n'
            '    <action android:name="android.intent.action.VIEW" />\n'
            '    <category android:name="android.intent.category.DEFAULT" />\n'
            '    <category android:name="android.intent.category.BROWSABLE" />\n'
            '    <data android:scheme="fixture" />\n'
            '</intent-filter>',
          ),
        ),
        AppEntryRole.infoPlist.entry(
          'FixtureName',
          const PlistString('Fixture'),
        ),
        AppEntryRole.infoPlist.entry(
          'LSApplicationQueriesSchemes',
          const PlistStringArray(['fixture']),
        ),
        AppEntryRole.infoPlist.entry(
          'UIBackgroundModes',
          const PlistStringArray(['fetch']),
        ),
        // A text of Info.plist in English, and in Ukrainian in an app with
        // the localization role in Ukrainian.
        ...LocalizationRole.infoPlistText(infoPlistKey, infoPlistText),
        ciRole.data(phasesTool),
        AppEntryRole.infoPlist.entry(
          'SKAdNetworkItems',
          const PlistDictionaryArray([
            _sharedNetwork,
            {'SKAdNetworkIdentifier': 'fixture-sockets.skadnetwork'},
          ]),
        ),
        // Only a paid team signs these entitlements, so the app lists the
        // step by hand of its App ID with each.
        ...AppEntryRole.paidTeamEntitlement(
          'aps-environment',
          const PlistString('development'),
        ),
        ...AppEntryRole.paidTeamEntitlement(
          'com.apple.developer.associated-domains',
          const PlistStringArray(['applinks:example.com']),
        ),
        // The rules of R8 come in their order, whatever the order of their
        // contributions.
        appEntryRole.data(
          const AndroidKeepRule(
            _receiverRule,
            comment: 'The receiver of the fixture, which Android creates by '
                'its name',
          ),
        ),
        appEntryRole.data(
          const AndroidKeepRule(
            '-dontwarn com.example.fixture.**',
            comment: 'Classes that the fixture names only in its manifest',
          ),
        ),
        const SocketContribution.code(
          AppEntryRole.iosAppDelegateLaunch,
          Fragment('    application.applicationSupportsShakeToEdit = true'),
        ),
        // A plugin that only adds a task, so it builds with any version of
        // the Android and Kotlin plugins.
        AppEntryRole.gradleSettingsPlugins.entry(
          'io.github.ben-manes.versions',
          '0.64.0',
        ),
        AppEntryRole.gradleAppPlugins.key('io.github.ben-manes.versions'),
        AppEntryRole.gradleAppDependencies.entry(
          'androidx.annotation:annotation',
          '1.9.1',
        ),
        AppEntryRole.androidCoreLibraryDesugaring.value('2.1.4'),
        // A check of each build for a store, which passes while the file of
        // the brick says ready.
        const SocketContribution.code(
          AppEntryRole.androidStoreChecks,
          Fragment(
            '    // The fixture: $shipFile says whether the app is ready to '
            'ship.\n'
            '    if (file("../../$shipFile").readText().trim() != "ready") {\n'
            '        throw GradleException("$notReadyMessage")\n'
            '    }',
          ),
        ),
        const SocketContribution.code(
          AppEntryRole.iosStoreChecks,
          Fragment(
            '  # The fixture: $shipFile says whether the app is ready to '
            'ship.\n'
            '  if [ "\$(cat "\$SRCROOT/../$shipFile")" != ready ]; then\n'
            '    echo "error: $notReadyMessage"\n'
            '    exit 1\n'
            '  fi',
          ),
        ),
        // .gitignore has the patterns in their order, whatever the order of
        // their contributions.
        AppEntryRole.gitignore.entry(
          '/fixture.local',
          'The values of the fixture that each developer keeps',
        ),
        AppEntryRole.gitignore.entry('*.fixture.log', _logsComment),
        AppEntryRole.readmeSections.entry('Fixture', _readmeSection),
        AppEntryRole.agentSections.entry('Fixture', AgentNote(_agentNote)),
        AppEntryRole.agentSections.entry(
          'Fixture',
          AgentNote(_filesAgentNote),
        ),
      ];
}

/// A module that puts into the sockets of the app entry some of the keys
/// and values that [FakeSocketsModule] does, so an app with both merges
/// them: equal permissions, meta-data, plist strings, entitlements,
/// patterns of `.gitignore` and README sections agree, the plist arrays of
/// Info.plist and of the entitlements, the dictionaries of an array of
/// Info.plist, the comments of a pattern of `.gitignore` and those of a keep
/// rule of R8 are united, the highest versions win, those of Gradle and of
/// the library of core library desugaring too, the delegate of the
/// localizations appears once, and so do the note for coding agents and the
/// step by hand that both have. It puts nothing into the sockets of code of
/// the native files, such as the components of the Android application,
/// which would have the same code twice.
final class FakeOverlapModule extends SmfModule {
  /// Creates the module.
  const FakeOverlapModule();

  /// The id of the module.
  static const id = ModuleId('fake_overlap');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'The keys of fake_sockets again (fixture)',
        kind: ModuleKinds.infrastructure,
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        const PubspecContribution.sdk('flutter_localizations'),
        const SocketContribution.arg(
          AppEntryRole.appArgs,
          'localizationsDelegates',
          _materialDelegate,
        ),
        AppEntryRole.iosDeploymentTarget.value('15.4'),
        AppEntryRole.androidManifestPermissions
            .key('android.permission.INTERNET'),
        AppEntryRole.androidManifestApplicationMeta.entry(
          'com.example.fixture.KEY',
          const AndroidMetaData.value('fixture'),
        ),
        AppEntryRole.infoPlist.entry(
          'FixtureName',
          const PlistString('Fixture'),
        ),
        AppEntryRole.infoPlist.entry(
          'UIBackgroundModes',
          const PlistStringArray(['remote-notification']),
        ),
        AppEntryRole.infoPlist.entry(
          'SKAdNetworkItems',
          const PlistDictionaryArray([
            {'SKAdNetworkIdentifier': 'fixture-overlap.skadnetwork'},
            _sharedNetwork,
          ]),
        ),
        // Only a paid team signs these entitlements, so the app lists the
        // step by hand of its App ID with each.
        ...AppEntryRole.paidTeamEntitlement(
          'aps-environment',
          const PlistString('development'),
        ),
        ...AppEntryRole.paidTeamEntitlement(
          'com.apple.developer.associated-domains',
          const PlistStringArray(['applinks:example.org']),
        ),
        AppEntryRole.gradleSettingsPlugins.entry(
          'io.github.ben-manes.versions',
          '0.63.0',
        ),
        AppEntryRole.gradleAppPlugins.key('io.github.ben-manes.versions'),
        AppEntryRole.gradleAppDependencies.entry(
          'androidx.annotation:annotation',
          '1.8.0',
        ),
        AppEntryRole.androidCoreLibraryDesugaring.value('2.1.3'),
        // The rule of fake_sockets in other words: the file of the rules
        // has both comments.
        appEntryRole.data(
          const AndroidKeepRule(
            _receiverRule,
            comment: 'What Android creates of the fixture by reflection',
          ),
        ),
        AppEntryRole.gitignore.entry('*.fixture.log', _logsComment),
        // The pattern of fake_sockets in other words: .gitignore has both.
        AppEntryRole.gitignore.entry(
          '/fixture.local',
          'What the fixture keeps on one machine',
        ),
        AppEntryRole.readmeSections.entry('Fixture', _readmeSection),
        AppEntryRole.agentSections.entry('Fixture', AgentNote(_agentNote)),
      ];
}

/// A provider of the localization role that keeps the texts of the app in
/// one Dart file, with a delegate written by hand: no tool generates code
/// from its files, as one does from the files of translations of a
/// provider that has them.
///
/// Its render hook writes a getter for each text of the app, which returns
/// the text in the language of the texts, among the languages of the app,
/// or in English.
final class FakeL10nModule extends SmfModule {
  /// Creates the module.
  const FakeL10nModule();

  /// The id of the module.
  static const id = ModuleId('fake_l10n');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'The texts of the app in one Dart file (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [_FakeL10nProvider()],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeL10nBundle),
        SocketContribution.arg(
          AppEntryRole.appArgs,
          'localizationsDelegates',
          Fragment(
            'FixtureTexts.delegate',
            imports: [LocalizationRole.appTexts.importRef],
          ),
        ),
      ];
}

final class _FakeL10nProvider extends RoleProvider<TextsData> {
  const _FakeL10nProvider();

  @override
  Role<TextsData> get role => localizationRole;

  @override
  RoleOutput render(RoleHookInput<TextsData> input) {
    final locales = localizationRole.localesIn(input);
    return RoleOutput(
      vars: {
        'getters': Fragment(
          [
            for (final text in localizationRole.textsIn(input))
              _getterOf(text, locales),
          ].join('\n\n'),
        ),
      },
    );
  }

  /// The getter of [text] in the class of the texts, which returns its
  /// translation into the language of the texts, among [locales], or its
  /// English text.
  String _getterOf(AppText text, List<String> locales) {
    final translations = [
      for (final language in locales)
        if (text.text.translations[language] case final translation?)
          "        '$language' => ${SmfNames.dartString(translation)},",
    ];
    final english = SmfNames.dartString(text.text.en);
    return [
      '  /// The $text.',
      if (translations.isEmpty)
        '  String get ${text.getter} => $english;'
      else ...[
        '  String get ${text.getter} => switch (language) {',
        ...translations,
        '        _ => $english,',
        '      };',
      ],
    ].join('\n');
  }
}

/// A provider of the analytics role whose service starts asynchronously and
/// sends what it records to a platform side of its own, which only the
/// mocks of its app tests answer, with a navigator observer for every
/// navigator of the router, which notes the routes that come on its
/// navigator, and a listener of the screen the user sees.
///
/// Its start sends the platform side whether the app collects before its
/// code chose (`analyticsCollectedFromFirstStart` of the role), as
/// `collectByDefault`. The platform side, like the SDK of a provider, keeps
/// the setting of collection across starts, and takes that default only
/// when it has kept nothing.
final class FakeAnalyticsModule extends SmfModule {
  /// Creates the module.
  const FakeAnalyticsModule();

  /// The id of the module.
  static const id = ModuleId('fake_analytics');

  static const _file = ImportRef.app(
    'core/fixture_analytics/fixture_analytics.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Analytics with a platform side (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(analyticsRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeAnalyticsBundle),
        analyticsRole.data(
          const AnalyticsImplementation.async(
            type: TypeRef('FixtureAnalytics', import: _file),
            init: FactoryRef('initFixtureAnalytics', import: _file),
          ),
        ),
        const SocketContribution.item(
          RouterRole.observers,
          Fragment('() => FixtureObserver()', imports: [_file]),
          when: {routerRole},
        ),
        const SocketContribution.item(
          RouterRole.screenListeners,
          Fragment('noteFixtureScreen', imports: [_file]),
          when: {routerRole},
        ),
      ];
}

/// A module that logs the screens the user sees with a listener of the
/// screen of the router role, which it requires, and has no routes: so an
/// app with it and without routes to start on starts on the fallback screen
/// of the app entry, and an app with it and the fixture analytics has two
/// listeners of the screen. It uses the settings screen role: in an app
/// with a settings screen, it generates the widget of its settings, two
/// rows that belong together, and gives the role an entry for it. The
/// widget has the class name of the setting of the second fixture feature,
/// `FixtureSetting`, in a file of its own: an app with both analyzes only
/// if the screen imports the file of each with a prefix of its own, as the
/// role asks of every provider.
final class FakeScreenLogModule extends SmfModule {
  /// Creates the module.
  const FakeScreenLogModule();

  /// The id of the module.
  static const id = ModuleId('fake_screen_log');

  static const _file = ImportRef.app(
    'core/fixture_screen_log/fixture_screen_log.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'A log of the screens the user sees (fixture)',
        kind: ModuleKinds.infrastructure,
        requires: {routerRole},
        uses: {settingsScreenRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeScreenLogBundle),
        const SocketContribution.item(
          RouterRole.screenListeners,
          Fragment('noteFixtureScreenLog', imports: [_file]),
        ),
        // Only an app with a settings screen gets the widget of the
        // setting, and only there does the entry apply.
        BrickContribution(
          fakeScreenLogSettingsBundle,
          when: const {settingsScreenRole},
        ),
        settingsScreenRole.data(
          const SettingsEntry(
            widget: TypeRef(
              'FixtureSetting',
              import: ImportRef.app(
                'core/fixture_screen_log/fixture_screen_log_setting.dart',
              ),
            ),
          ),
        ),
      ];
}

/// A module whose only setting the settings screen shows on every platform
/// but iOS. It uses the settings screen role and has nothing else: in an app
/// with a settings screen, it generates the widget of the setting and the
/// function that says whether the screen shows it, and gives the role its
/// entry with that function ([SettingsEntry.showIf]). So a test that has
/// the app run on iOS sees the screen leave the entry out, and the line
/// next to it.
final class FakeHidingSettingModule extends SmfModule {
  /// Creates the module.
  const FakeHidingSettingModule();

  /// The id of the module.
  static const id = ModuleId('fake_hiding_setting');

  static const _file = ImportRef.app(
    'core/fixture_hiding_setting/fixture_hiding_setting.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'A setting that the settings screen leaves out on iOS '
            '(fixture)',
        kind: ModuleKinds.infrastructure,
        uses: {settingsScreenRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        // Only an app with a settings screen gets the widget of the setting
        // and its function, and only there does the entry apply.
        BrickContribution(
          fakeHidingSettingBundle,
          when: const {settingsScreenRole},
        ),
        settingsScreenRole.data(
          const SettingsEntry(
            widget: TypeRef('FixtureHidingSetting', import: _file),
            showIf: FunctionRef('fixtureHidingSettingShows', import: _file),
          ),
        ),
      ];
}

/// A provider of the crash reporting role whose service is ready only
/// after an asynchronous start, and which sends every report to a platform
/// side of its own, which only the mocks of its app tests answer.
final class FakeCrashModule extends SmfModule {
  /// Creates the module.
  const FakeCrashModule();

  /// The id of the module.
  static const id = ModuleId('fake_crash');

  static const _file = ImportRef.app('core/fixture_crash/fixture_crash.dart');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Crash reporting that starts asynchronously (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(crashReportingRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeCrashBundle),
        crashReportingRole.data(
          const RoleImplementation.async(
            type: TypeRef('FixtureCrashReporter', import: _file),
            init: FactoryRef('initFixtureCrashReporter', import: _file),
          ),
        ),
      ];
}

/// A provider of the analytics role and of the crash reporting role whose
/// services, created synchronously, note each call in lists that the tests
/// of those roles read, and misbehave when a test says so: their factories
/// throw, they throw as they are called or return a future that fails, and
/// the analytics service changes the map of parameters that it gets.
///
/// Its analytics service sends nothing to a backend, so it keeps the
/// guarantee of the analytics role about collection by nature: with
/// collection off, it sends nothing, as with collection on.
///
/// The tests of a role that an app can have several providers of look at
/// what reaches it, next to the other providers of the role, whose own
/// tests check what they do with a call.
final class FakeServiceLogModule extends SmfModule {
  /// Creates the module.
  const FakeServiceLogModule();

  /// The id of the module.
  static const id = ModuleId('fake_service_log');

  static const _file = ImportRef.app(
    'core/fixture_service_log/fixture_service_log.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Analytics and crash reporting that note every call '
            '(fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [
          RoleProvider.plain(analyticsRole),
          RoleProvider.plain(crashReportingRole),
        ],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeServiceLogBundle),
        analyticsRole.data(
          const AnalyticsImplementation(
            type: TypeRef('ServiceLogAnalytics', import: _file),
            create: FactoryRef('createServiceLogAnalytics', import: _file),
          ),
        ),
        crashReportingRole.data(
          const RoleImplementation(
            type: TypeRef('ServiceLogCrashReporter', import: _file),
            create: FactoryRef('createServiceLogCrashReporter', import: _file),
          ),
        ),
      ];
}

/// A module that tells the analytics what the user does with it and how the
/// user set it up, and that knows nothing of the analytics: it only feeds
/// the analytics role, with a source of events and a source of user
/// properties, whose functions are in its file in every app.
///
/// Nothing happens there until a test says so: the stream has no event and
/// the map of the properties is empty when the app starts, so the tests of
/// the role that read every call of an analytics service find none of this
/// module. The source of the events, which the module gives first, throws
/// when a test says so.
final class FakeUsageModule extends SmfModule {
  /// Creates the module.
  const FakeUsageModule();

  /// The id of the module.
  static const id = ModuleId('fake_usage');

  static const _file = ImportRef.app('core/fixture_usage/fixture_usage.dart');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Events and user properties for the analytics (fixture)',
        kind: ModuleKinds.infrastructure,
        feeds: {analyticsRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeUsageBundle),
        analyticsRole.data(
          const AnalyticsEvents(
            stream: FunctionRef('fixtureUsageEvents', import: _file),
            description: 'what the user does with the fixture',
          ),
        ),
        analyticsRole.data(
          const AnalyticsUserProperties(
            listenable: FunctionRef('fixtureUsageProperties', import: _file),
            description: 'how the user set the fixture up',
          ),
        ),
      ];
}

/// A module whose start-up does what the start-up of a real app may do and
/// what the fake time of a widget test does not let finish: it waits for a
/// timer, leaves another one running and replaces the widget that shows
/// the errors of a build.
final class FakeSlowStartModule extends SmfModule {
  /// Creates the module.
  const FakeSlowStartModule();

  /// The id of the module.
  static const id = ModuleId('fake_slow_start');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'A start-up that waits for a timer (fixture)',
        kind: ModuleKinds.infrastructure,
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeSlowStartBundle),
        const SocketContribution.code(
          AppEntryRole.bootstrapLate,
          Fragment(
            'await startFixture();',
            imports: [ImportRef.app('core/fixture_start/fixture_start.dart')],
          ),
        ),
      ];
}

/// A module whose start-up fails when a test says so, after the rest of the
/// start-up, with an error of its own after an asynchronous gap, as a
/// plugin that fails to start does. Otherwise it returns at once, so it
/// leaves no timer to the tests of the other modules.
///
/// It provides, requires and uses no role. Its code runs after that of
/// every other module in the late phase of `bootstrap()` when the registry
/// lists it last, after crash reporting has started, so the test of a
/// failed start sees the error reach the handlers that the start-up set up
/// too. The code of the templates of roles in that phase, such as the start
/// of the reviews, comes after it.
final class FakeStartFailureModule extends SmfModule {
  /// Creates the module.
  const FakeStartFailureModule();

  /// The id of the module.
  static const id = ModuleId('fake_start_failure');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'A start-up that fails when a test says so (fixture)',
        kind: ModuleKinds.infrastructure,
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeStartFailureBundle),
        const SocketContribution.code(
          AppEntryRole.bootstrapLate,
          Fragment(
            'await startFixtureOrFail();',
            imports: [
              ImportRef.app(
                'core/fixture_start_failure/fixture_start_failure.dart',
              ),
            ],
          ),
        ),
      ];
}

/// A provider of the events role, which has at most one provider, whose
/// channel opens asynchronously.
final class FakeEventsModule extends SmfModule {
  /// Creates the module.
  const FakeEventsModule();

  /// The id of the module.
  static const id = ModuleId('fake_events');

  static const _file = ImportRef.app(
    'core/fixture_events/fixture_events.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Events that start asynchronously (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(eventsRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeEventsBundle),
        eventsRole.data(
          const RoleImplementation.async(
            type: TypeRef('FixtureEvents', import: _file),
            init: FactoryRef('openFixtureEvents', import: _file),
          ),
        ),
      ];
}

/// A provider of the preferences role, which has at most one provider,
/// whose preferences are created with the app: they keep the settings in
/// memory, over a map that stands for the disk of a device, which each start
/// of the app reads anew.
final class FakePreferencesModule extends SmfModule {
  /// Creates the module.
  const FakePreferencesModule();

  /// The id of the module.
  static const id = ModuleId('fake_preferences');

  static const _file = ImportRef.app(
    'core/fixture_preferences/fixture_preferences.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Preferences in memory (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(preferencesRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakePreferencesBundle),
        preferencesRole.data(
          const RoleImplementation(
            type: TypeRef('FixturePreferences', import: _file),
            create: FactoryRef('createFixturePreferences', import: _file),
          ),
        ),
      ];
}

/// A module that works with the preferences when the app has them: it
/// keeps a setting, a number, which its restorer takes from the preferences
/// when the app starts and which it saves there from then on. It gives the
/// role two restorers, which note what they read and throw when a test says
/// so. Without the preferences, the setting lasts only as long as the app
/// runs.
final class FakePreferencesUserModule extends SmfModule {
  /// Creates the module.
  const FakePreferencesUserModule();

  /// The id of the module.
  static const id = ModuleId('fake_preferences_user');

  static const _file = ImportRef.app(
    'core/fixture_setting/fixture_setting.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'A setting that the preferences remember (fixture)',
        kind: ModuleKinds.infrastructure,
        uses: {preferencesRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakePreferencesUserBundle),
        const SocketContribution.item(
          PreferencesRole.restorers,
          Fragment('noteFixtureSetting', imports: [_file]),
          when: {preferencesRole},
        ),
        const SocketContribution.item(
          PreferencesRole.restorers,
          Fragment('restoreFixtureSetting', imports: [_file]),
          when: {preferencesRole},
        ),
      ];
}

/// A module with two steps of the onboarding, which it gives the onboarding
/// screen role in an app with that role: `ask`, with the button `later`
/// and a function that says whether the onboarding shows it, and then
/// `confirm`, without either. Their actions note each call. That of `ask`
/// fails when a test says so, and otherwise shows a screen of its own over
/// the onboarding, as a route without a page on the navigator at the root
/// of the app, which it finds from the context of the onboarding screen.
/// It waits until that screen is closed, and then for what a test holds it
/// back with. A test also says whether the onboarding shows `ask`.
///
/// It uses the localization role: the texts of the steps are texts of the
/// module, in English and in Ukrainian, but for the text of `confirm`,
/// which has no translation and reads in English in every language.
final class FakeStepsModule extends SmfModule {
  /// Creates the module.
  const FakeStepsModule();

  /// The id of the module.
  static const id = ModuleId('fake_steps');

  static const _file = ImportRef.app('core/fixture_steps/fixture_steps.dart');

  static const _askTitle = LocalizedText(
    'askTitle',
    en: 'A step that asks',
    translations: {'uk': 'Крок, що питає'},
  );
  static const _askText = LocalizedText(
    'askText',
    en: 'The fixture asks for something here.',
    translations: {'uk': 'Тут фікстура про щось питає.'},
  );
  static const _askAction = LocalizedText(
    'askAction',
    en: 'Ask',
    translations: {'uk': 'Спитати'},
  );
  static const _askLater = LocalizedText(
    'askLater',
    en: 'Not now',
    translations: {'uk': 'Не зараз'},
  );
  static const _confirmTitle = LocalizedText(
    'confirmTitle',
    en: 'A step that confirms',
    translations: {'uk': 'Крок, що підтверджує'},
  );
  static const _confirmText = LocalizedText(
    'confirmText',
    en: 'The fixture confirms something here.',
  );
  static const _confirmAction = LocalizedText(
    'confirmAction',
    en: 'Confirm',
    translations: {'uk': 'Підтвердити'},
  );

  static const _icons = [
    ImportRef(
      'package:flutter/material.dart',
      ignore: ['deprecated_member_use'],
    ),
  ];

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Two steps of the onboarding (fixture)',
        kind: ModuleKinds.infrastructure,
        uses: {onboardingScreenRole, localizationRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        // Only an app with an onboarding gets the functions of the steps
        // and their texts.
        BrickContribution(
          fakeStepsBundle,
          when: const {onboardingScreenRole},
        ),
        localizationRole.data(
          const TextsData([
            _askTitle,
            _askText,
            _askAction,
            _askLater,
            _confirmTitle,
            _confirmText,
            _confirmAction,
          ]),
          when: const {onboardingScreenRole},
        ),
        onboardingScreenRole.data(
          const OnboardingStep(
            name: 'ask',
            stage: OnboardingStage.permission,
            icon: Fragment('Icons.help_outline', imports: _icons),
            title: _askTitle,
            text: _askText,
            action: _askAction,
            later: _askLater,
            run: FunctionRef('askFixture', import: _file),
            showIf: FunctionRef('showsFixtureAsk', import: _file),
          ),
        ),
        onboardingScreenRole.data(
          const OnboardingStep(
            name: 'confirm',
            stage: OnboardingStage.permission,
            icon: Fragment('Icons.check_circle_outline', imports: _icons),
            title: _confirmTitle,
            text: _confirmText,
            action: _confirmAction,
            run: FunctionRef('confirmFixture', import: _file),
          ),
        ),
      ];
}

/// A provider of the theme role, which has at most one provider, whose look
/// depends on state of its own: its light theme and its dark theme derive
/// their colours from a colour that it keeps and that a test changes. The
/// colour is one of its own at first, so its themes differ from those that
/// Flutter gives an app without a theme.
///
/// The two functions of the themes read the colour from the context of the
/// root of the app, which the role gives them, through an inherited widget
/// that the module puts among the root wrappers: the root rebuilds in the
/// new colours when the colour changes.
///
/// The template of the role does the rest in an app with it: the theme mode
/// that the user selects, which the preferences of the app remember, and
/// the entry of the settings screen that selects it.
final class FakeThemeModule extends SmfModule {
  /// Creates the module.
  const FakeThemeModule();

  /// The id of the module.
  static const id = ModuleId('fake_theme');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'A light and a dark theme of a colour that it keeps '
            '(fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(themeRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeThemeBundle),
        SocketContribution.wrap(
          AppEntryRole.rootWrappers,
          Fragment.wrap(
            'FixtureSeedScope(notifier: fixtureSeed, child: ',
            ')',
            imports: [ThemeRole.createLightTheme.importRef],
          ),
        ),
      ];
}

/// A provider of the auth role, which has at most one provider, whose
/// service opens asynchronously, as one does that reads the storage of the
/// device. It keeps the accounts in memory, where they stand for the server
/// of a provider, and the user who is signed in on the device, whom each
/// start of the app reads anew.
///
/// A start of the app keeps the accounts and that user, and loses that the
/// user signed in a short while ago: the fixture deletes the account of a
/// user whom the start found on the device only once that user has signed
/// in again, as the role lets a provider ask. An anonymous user has nothing
/// to sign in with again, so the fixture deletes one whenever it is asked
/// to.
///
/// It takes a credential of any identity provider whose token is a test
/// token: a JSON Web Token without a signature whose payload has the issuer
/// of the credential, the subject of the identity, maybe its email address
/// and maybe a nonce, the `rawNonce` of the credential, as
/// [FakeSignInMethodModule] gives. It takes a token with a nonce once, as an
/// identity provider that checks a nonce does. It keeps each identity by
/// its issuer and its subject: a link keeps the id of the user, an identity
/// of another user is `credentialInUse`, and one whose address has an
/// account of another user is `accountExistsWithOtherMethod`. A refused
/// link takes the token too, and keeps the identity for the credential
/// object in an `Expando`, which a sign-in with the identical object then
/// takes, as the role asks of a provider.
///
/// The template of the role does the rest in an app with it, whichever
/// module provides the role: the session of the app, and the mode of the
/// app, which the fixture has the same code for.
final class FakeAuthModule extends SmfModule {
  /// Creates the module.
  const FakeAuthModule();

  /// The id of the module.
  static const id = ModuleId('fake_auth');

  static const _file = ImportRef.app('core/fixture_auth/fixture_auth.dart');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Sign-in with accounts in memory (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(authRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeAuthBundle),
        authRole.data(
          const AuthImplementation.async(
            type: TypeRef('FixtureAuth', import: _file),
            init: FactoryRef('openFixtureAuth', import: _file),
          ),
        ),
      ];
}

/// A way to sign in with the identity provider of the fixture, which a
/// module that requires the auth role gives the role: the template of the
/// role lists it in `appSignInMethods` of the app, whichever module
/// provides the role.
///
/// Its function asks no platform: it returns a credential a turn of the
/// event loop later, as a sheet of an identity provider does, and each
/// time of the one identity of the fixture, with a test token that the
/// fixture sign-in takes, a new nonce and a new authorization code. It
/// works on Android and on iOS, the App Store takes it as the equivalent
/// of a login service of a third party, and the deletion of an account
/// that signs in with it asks it for a credential again. Its label is in
/// English and in Ukrainian, a text that it gives the localization role,
/// which it uses.
final class FakeSignInMethodModule extends SmfModule {
  /// Creates the module.
  const FakeSignInMethodModule();

  /// The id of the module.
  static const id = ModuleId('fake_sign_in_method');

  /// The issuer of the tokens of the identity provider of the fixture.
  static const issuer = 'https://accounts.fixture.example.com';

  /// The label of the button of the way to sign in.
  static const label = LocalizedText(
    'label',
    en: 'Continue with the fixture',
    translations: {'uk': 'Продовжити з фікстурою'},
  );

  static const _file = ImportRef.app(
    'core/fixture_sign_in_method/fixture_sign_in_method.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Sign-in with the identity provider of the fixture '
            '(fixture)',
        kind: ModuleKinds.infrastructure,
        requires: {authRole},
        uses: {localizationRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(
          fakeSignInMethodBundle,
          vars: const {'issuer': issuer},
        ),
        authRole.data(
          const SignInMethod(
            label: label,
            icon: TypeRef('FixtureSignInIcon', import: _file),
            platforms: {AppPlatform.android, AppPlatform.ios},
            credential: FunctionRef('fixtureCredential', import: _file),
            issuer: issuer,
            appStore: AppStoreLogin.privacyFocused,
            revokesOnDeletion: true,
          ),
        ),
        localizationRole.data(const TextsData([label])),
      ];
}

/// A provider of the notifications role, which has at most one provider,
/// whose service opens asynchronously, as one does that asks the system for
/// what it keeps. It keeps in memory whether the app may show notifications
/// and the notifications that are scheduled, where they stand for the
/// settings and the alarms of the system, which each start of the app reads
/// anew.
///
/// Its system has no question for the permission, as Android before 13, so
/// a request opens the settings of the system, where the user of the tests
/// turns the notifications on, as the mocks of a provider grant the
/// permission when the app asks. Through the role, that looks like a
/// question that the user allows. It shows nothing, and tells of no tap.
///
/// The template of the role does the rest in an app with it, whichever
/// module provides the role: `appNotifications`, which remembers in the
/// preferences that the app asked.
final class FakeNotificationsModule extends SmfModule {
  /// Creates the module.
  const FakeNotificationsModule();

  /// The id of the module.
  static const id = ModuleId('fake_notifications');

  static const _file = ImportRef.app(
    'core/fixture_notifications/fixture_notifications.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Notifications in memory (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(notificationsRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeNotificationsBundle),
        notificationsRole.data(
          const RoleImplementation.async(
            type: TypeRef('FixtureNotifications', import: _file),
            init: FactoryRef('openFixtureNotifications', import: _file),
          ),
        ),
      ];
}

/// A provider of the push role, which has at most one provider, whose
/// service opens asynchronously, as one does that asks the system for what
/// it keeps. It keeps the address of the device in memory, where it stands
/// for the registration of the device with the service of push messages,
/// which each start of the app finds as the last one left it: the first
/// start registers the device, which gets its address a while later, as an
/// iPhone gets the token of APNs, and the next starts have the same
/// address.
///
/// The device shows nothing itself, so the app shows a message that
/// arrives in the foreground. No server sends a message and no user taps
/// one, so the service tells of neither.
///
/// The template of the role does the rest in an app with it, whichever
/// module provides the role: `appPush`, which shows a message through the
/// notifications of the app, the role that it requires.
final class FakePushModule extends SmfModule {
  /// Creates the module.
  const FakePushModule();

  /// The id of the module.
  static const id = ModuleId('fake_push');

  static const _file = ImportRef.app('core/fixture_push/fixture_push.dart');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Push messages in memory (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(pushRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakePushBundle),
        pushRole.data(
          const RoleImplementation.async(
            type: TypeRef('FixturePush', import: _file),
            init: FactoryRef('openFixturePush', import: _file),
          ),
        ),
      ];
}

/// A provider of the purchases role, which has at most one provider, whose
/// service opens asynchronously, as one does that asks the store for what
/// it keeps, and each of whose calls takes a turn of the event loop. Its
/// offer has three plans: one that renews each month, with a free week for
/// a user who never bought it, one that renews each year, and one that the
/// user pays for once. A purchase by a user without premium access
/// completes at once and succeeds.
///
/// It keeps in memory what each user of the app bought, and the user whom
/// the device has, where they stand for the backend of a provider and the
/// storage of the device, which each start of the app finds as the last
/// one left them. It keeps the purchases of each user as the role says,
/// with the user of the device: `identify(null)` after another user starts
/// a new user of the device with nothing bought, a user that no
/// identification named before takes over the purchases of the user of the
/// device, and a restore gives the user who is identified what was bought
/// on the device.
///
/// The template of the role does the rest in an app with it, whichever
/// module provides the role: `appPurchases`, which follows the session of
/// an app with sign-in.
final class FakePurchasesModule extends SmfModule {
  /// Creates the module.
  const FakePurchasesModule();

  /// The id of the module.
  static const id = ModuleId('fake_purchases');

  static const _file = ImportRef.app(
    'core/fixture_purchases/fixture_purchases.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Purchases in memory (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(purchasesRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakePurchasesBundle),
        purchasesRole.data(
          const RoleImplementation.async(
            type: TypeRef('FixturePurchases', import: _file),
            init: FactoryRef('openFixturePurchases', import: _file),
          ),
        ),
      ];
}

/// A provider of the remote config role, which has at most one provider, in
/// memory, whose opening and fetches each take a turn of the event loop, as
/// calls do that ask the system and a backend.
///
/// Its backend has no value of a parameter of the app, and the parameter of
/// the check of the role ([RemoteConfigRole.checkParameter]), which no app
/// reads, as the role asks of the mocks of every provider. It publishes
/// nothing while the app runs, so the service tells of no update. What the
/// service fetched and activated stands for what the device keeps, which
/// each start of the app finds as the last one left it.
///
/// The template of the role does the rest in an app with it, whichever
/// module provides the role: `appRemoteConfig`, with the defaults and the
/// getters of the parameters that the modules of the app give the role.
final class FakeRemoteConfigModule extends SmfModule {
  /// Creates the module.
  const FakeRemoteConfigModule();

  /// The id of the module.
  static const id = ModuleId('fake_remote_config');

  static const _file = ImportRef.app(
    'core/fixture_remote_config/fixture_remote_config.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Remote config in memory (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(remoteConfigRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(
          fakeRemoteConfigBundle,
          vars: {
            'check_parameter':
                SmfNames.dartString(RemoteConfigRole.checkParameter),
          },
        ),
        remoteConfigRole.data(
          const RemoteConfigImplementation(
            type: TypeRef('FixtureRemoteConfig', import: _file),
            create: FactoryRef('createFixtureRemoteConfig', import: _file),
          ),
        ),
      ];
}

/// A module that requires the remote config role and gives it one parameter
/// of each type, whose defaults the app reads while the backend gives no
/// value: a text, `fake_config_user_greeting`, a Boolean,
/// `fake_config_user_enabled`, a whole number, `fake_config_user_limit`, and
/// a number, `fake_config_user_ratio`. Its brick reads each through the
/// getter of its parameter, so all four types render and analyze.
final class FakeConfigUserModule extends SmfModule {
  /// Creates the module.
  const FakeConfigUserModule();

  /// The id of the module.
  static const id = ModuleId('fake_config_user');

  /// The parameters of the module, in their order.
  static const keys = [
    RemoteConfigKey.text(
      'fake_config_user_greeting',
      defaultValue: 'Hello',
      description: 'The greeting of the fixture',
    ),
    RemoteConfigKey.boolean(
      'fake_config_user_enabled',
      defaultValue: true,
      description: 'Whether the fixture is on',
    ),
    RemoteConfigKey.integer(
      'fake_config_user_limit',
      defaultValue: 3,
      description: 'How many the fixture takes',
    ),
    RemoteConfigKey.decimal(
      'fake_config_user_ratio',
      defaultValue: 0.5,
      description: 'The ratio of the fixture',
    ),
  ];

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Four parameters of remote config (fixture)',
        kind: ModuleKinds.infrastructure,
        requires: {remoteConfigRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeConfigUserBundle),
        for (final key in keys) remoteConfigRole.data(key),
      ];
}

/// A provider of the review role, which has at most one provider, whose
/// service is created with the app and each of whose calls takes a turn of
/// the event loop, as one does that asks the store. Its store can always
/// show its dialog, which shows nothing in the tests, a page of the store
/// always opens, and the version of the app is `1.0.0`, as the mocks of the
/// platform side of every provider of the role have it.
///
/// The template of the role does the rest in an app with it, whichever
/// module provides the role: `appReview`, which counts the launches of the
/// app in the preferences and decides when a review is due.
final class FakeReviewModule extends SmfModule {
  /// Creates the module.
  const FakeReviewModule();

  /// The id of the module.
  static const id = ModuleId('fake_review');

  static const _file = ImportRef.app(
    'core/fixture_review/fixture_review.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Store reviews in memory (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(reviewRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeReviewBundle),
        reviewRole.data(
          const RoleImplementation(
            type: TypeRef('FixtureReview', import: _file),
            create: FactoryRef('createFixtureReview', import: _file),
          ),
        ),
      ];
}

/// A provider of the ads role, which has at most one provider, on a device
/// of the European Economic Area, as the role asks of the mocks of every
/// provider: a first launch finds that the user needs to consent, and allows
/// no ads. The consent form shows when it is asked for, the user consents,
/// and the next start of the app keeps that. A banner of any width loads,
/// 50 high, a grey box that a screen reader calls "Test ad", and the fixture
/// tells that height before the load. An interstitial ad shows, and the user
/// closes it a moment later. Each call takes a turn of the event loop, and
/// no call loads an ad before the user consented.
///
/// The template of the role does the rest in an app with it, whichever
/// module provides the role: `appAds`, the banner, which the main navigation
/// shows in an app with a layout, and in an app with a settings screen the
/// entry that opens the privacy options.
final class FakeAdsModule extends SmfModule {
  /// Creates the module.
  const FakeAdsModule();

  /// The id of the module.
  static const id = ModuleId('fake_ads');

  static const _file = ImportRef.app('core/fixture_ads/fixture_ads.dart');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Ads on a device of the European Economic Area '
            '(fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(adsRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeAdsBundle),
        adsRole.data(
          const AdsImplementation(
            type: TypeRef('FixtureAds', import: _file),
            create: FactoryRef('createFixtureAds', import: _file),
          ),
        ),
      ];
}

/// A provider of the feedback role, which has at most one provider, on the
/// device of the tests, which has an app that takes what the user writes, as
/// the role asks of the mocks of every provider. The app of the device takes
/// a message a turn of the event loop after the open and notes it. Asked
/// whether it has such an app, the device says no, as Android 11 and later
/// say to an app whose manifest names no other app; the fixture never asks.
///
/// The service has what it needs, and its open reads the language of the
/// app from the context that it gets before it awaits anything. The template
/// of the role does the rest in an app with it, whichever module provides
/// the role: `appFeedback`, and in an app with a settings screen the entry
/// that opens the way to write.
final class FakeFeedbackModule extends SmfModule {
  /// Creates the module.
  const FakeFeedbackModule();

  /// The id of the module.
  static const id = ModuleId('fake_feedback');

  static const _file = ImportRef.app(
    'core/fixture_feedback/fixture_feedback.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Feedback on the device of the tests (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(feedbackRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeFeedbackBundle),
        feedbackRole.data(
          const RoleImplementation(
            type: TypeRef('FixtureFeedback', import: _file),
            create: FactoryRef('createFixtureFeedback', import: _file),
          ),
        ),
      ];
}

/// A provider of the env role with code of its own: `AppEnv` keeps in a
/// constant map what a command of the `flutter` tool read from `.env`,
/// given `--dart-define-from-file .env` (the flag and the path as two
/// arguments, which it gives the role), and a static getter of each key
/// returns its value from the map, or `null` while it is empty or missing.
/// Its `supplied` is `true` once the command declared a key of the app, and
/// `true` in an app without keys.
///
/// Its render hook writes `supplied`, the getters and the map for the keys of
/// the app. The template of the role does the rest, whichever module provides
/// it: `.env`, `.env.example`, the entry of `.env` in `.gitignore` and the
/// check that stops a release build without the values.
final class FakeEnvModule extends SmfModule {
  /// Creates the module.
  const FakeEnvModule();

  /// The id of the module.
  static const id = ModuleId('fake_env');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'The values of .env in a constant map (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [_FakeEnvProvider()],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeEnvBundle),
        envRole.data(
          const EnvToolArguments([
            '--dart-define-from-file',
            EnvRole.dotEnvFile,
          ]),
        ),
      ];
}

/// Renders the members of `AppEnv` of [FakeEnvModule] for the keys of the
/// app.
final class _FakeEnvProvider extends RoleProvider<EnvData> {
  const _FakeEnvProvider();

  @override
  Role<EnvData> get role => envRole;

  @override
  RoleOutput render(RoleHookInput<EnvData> input) {
    final keys = envRole.keysIn(input);
    return RoleOutput(
      vars: {
        'fixture_env_members': Fragment(
          [
            _suppliedOf(keys),
            if (keys.isNotEmpty) ...[
              for (final key in keys) _getterOf(key),
              _valuesOf(keys),
              _valueOf,
            ],
          ].join('\n\n'),
        ),
      },
    );
  }

  /// `supplied` for [keys]: whether the command that built the app declared
  /// one of them, or `true` without keys, which nothing can tell.
  static String _suppliedOf(List<AppEnvKey> keys) {
    final terms = [
      for (final key in keys)
        'bool.hasEnvironment(${SmfNames.dartString(key.name)})',
    ];
    final value =
        terms.isEmpty ? ' true' : '\n      ${terms.join(' ||\n      ')}';
    return '  /// Whether the command that built the app gave it the values of '
        '`.env`.\n'
        '  static const bool supplied =$value;';
  }

  /// The getter of [key], which reads its value from the map.
  static String _getterOf(AppEnvKey key) {
    final name = SmfNames.dartString(key.name);
    return '  /// The value of `${key.name}`.\n'
        '  static String? get ${key.getter} => _valueOf($name);';
  }

  /// The map of what the command that built the app read from `.env` for
  /// [keys]: an empty value as an empty text, and no entry for a key that
  /// `.env` lacks, which the command did not define.
  static String _valuesOf(List<AppEnvKey> keys) => [
        _valuesDoc,
        '  static const Map<String, String> _values = {',
        for (final name in [
          for (final key in keys) SmfNames.dartString(key.name),
        ]) ...[
          '    if (bool.hasEnvironment($name))',
          '      $name: String.fromEnvironment($name),',
        ],
        '  };',
      ].join('\n');

  /// The doc of the map of the values.
  static const _valuesDoc = '''
  /// What the command that built the app read from `.env`, by the keys of
  /// the app: an empty value as an empty text, and no entry for a key that
  /// `.env` lacks.''';

  /// The function that the getters read their values with.
  static const _valueOf = '''
  /// The value of [key], or `null` while `.env` leaves it empty or lacks
  /// it.
  static String? _valueOf(String key) {
    final value = _values[key];
    return value == null || value.isEmpty ? null : value;
  }''';
}

/// A provider of the CI role in a format of its own, which no host reads: the
/// file [file], with a block for each environment that has the name of the
/// environment in its commands, and a block for each of the three jobs of the
/// release to a store, the last of which takes the file that the second keeps.
/// A job that needs Xcode says so.
///
/// It shows that the role needs no host, and that a provider may name none of
/// the variables that the commands read, the secrets of a release too, since
/// some hosts give a job every variable of its environment. The template of the
/// role does the rest, whichever module provides it: the script that writes
/// `.env`, and the section of the role in the README.
final class FakeCiModule extends SmfModule {
  /// Creates the module.
  const FakeCiModule();

  /// The id of the module.
  static const id = ModuleId('fake_ci');

  /// The path of the file of the module.
  static const file = 'ci/pipeline.conf';

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'CI in a format of its own (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [_FakeCiProvider()],
      );
}

/// Writes the pipeline of the app for [FakeCiModule].
final class _FakeCiProvider extends RoleProvider<CiData> {
  const _FakeCiProvider();

  @override
  Role<CiData> get role => ciRole;

  @override
  RoleOutput render(RoleHookInput<CiData> input) {
    final CiPipeline(:checks, :build, :release) = ciRole.pipelineIn(input);
    return RoleOutput(
      files: {
        FakeCiModule.file: [
          '# The CI of a fixture.',
          'on push',
          for (final check in checks) _run(check),
          for (final environment in build.environments) ...[
            'on request $environment',
            for (final command in build.prepare) _run(command),
            '  run ${build.name} = ${build.command.of(environment)}',
            '  keep ${build.artifact.of(environment)}',
          ],
          for (final store in release.stores) ...[
            'on release ${store.id}, check for ${release.environment}',
            _run(store.check),
            'on release ${store.id}, build for ${release.environment}',
            if (store.needsXcode) _xcode,
            for (final command in store.build) _run(command),
            '  keep ${store.artifact}',
            'on release ${store.id}, publish for ${release.environment}',
            if (store.needsXcode) _xcode,
            '  take ${store.artifact}',
            for (final command in store.publish) _run(command),
          ],
          '',
        ].join('\n'),
      },
    );
  }

  /// The line of a job that needs Xcode, and so a Mac.
  static const _xcode = '  needs Xcode';

  /// The line of [command].
  static String _run(CiCommand command) =>
      '  run ${command.name} = ${command.command}';
}

/// A module that reads three values of `.env`, which it gives the env role
/// as keys in an app with that role: `FAKE_ENV_USER_FIRST`,
/// `FAKE_ENV_USER_SECOND` and `FAKE_ENV_USER_THIRD`. Its brick reads each
/// through the variable of its key ([EnvRole.varsOf]), so it reads `null`
/// in an app without the role.
final class FakeEnvUserModule extends SmfModule {
  /// Creates the module.
  const FakeEnvUserModule();

  /// The id of the module.
  static const id = ModuleId('fake_env_user');

  /// The keys of the module, in their order.
  static const keys = [
    EnvKey(
      'FAKE_ENV_USER_FIRST',
      description: 'The first value of the fixture',
    ),
    EnvKey(
      'FAKE_ENV_USER_SECOND',
      description: 'The second value of the fixture',
    ),
    EnvKey(
      'FAKE_ENV_USER_THIRD',
      description: 'The third value of the fixture',
    ),
  ];

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Three values of .env (fixture)',
        kind: ModuleKinds.infrastructure,
        uses: {envRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(
          fakeEnvUserBundle,
          vars: envRole.varsOf(id, keys),
        ),
        for (final key in keys) envRole.data(key),
      ];
}

/// A provider of the REST role on `HttpClient` of `dart:io`, with no package:
/// one exchange on the wire and nothing else, as the contract of
/// `RestTransport` asks. The template of the role does the rest, whichever
/// module provides it: `appRest`, its guarantees and its test server.
final class FakeRestModule extends SmfModule {
  /// Creates the module.
  const FakeRestModule();

  /// The id of the module.
  static const id = ModuleId('fake_rest');

  static const _file = ImportRef.app(
    'core/fixture_rest/fixture_rest_transport.dart',
  );

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'REST on dart:io (fixture)',
        kind: ModuleKinds.infrastructure,
        providers: [RoleProvider.plain(restRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeRestBundle),
        restRole.data(
          const RoleImplementation(
            type: TypeRef('FixtureRestTransport', import: _file),
            create: FactoryRef('createFixtureRestTransport', import: _file),
          ),
        ),
      ];
}

/// A module that makes requests through the REST role, as no module of the CLI
/// does yet: the state of a screen with the notes of a server. It names no
/// provider of the role, no router and no DI container, so it shows that one
/// import is all that such a module needs. It works in an app with sign-in and
/// in one without, a body of another shape is a reason of the role and not a
/// `TypeError`, and it cancels each call on its way when it is disposed of.
final class FakeRestUserModule extends SmfModule {
  /// Creates the module.
  const FakeRestUserModule();

  /// The id of the module.
  static const id = ModuleId('fake_rest_user');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'The notes of a server over REST (fixture)',
        kind: ModuleKinds.infrastructure,
        requires: {restRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeRestUserBundle),
      ];
}

/// A module that registers services with every capability of the DI role,
/// in each form a DI container can have to render: singletons, lazy
/// singletons and factories, with and without names; singletons created
/// asynchronously, and singletons that wait for them, named or not, by
/// saying so or by taking them; and functions that dispose of singletons of
/// each kind.
final class FakeRegistrationsModule extends SmfModule {
  /// Creates the module.
  const FakeRegistrationsModule();

  /// The id of the module.
  static const id = ModuleId('fake_registrations');

  static const _file = ImportRef.app(
    'core/fixture_services/fixture_services.dart',
  );

  static const _config = TypeRef('FixtureConfig', import: _file);
  static const _api = TypeRef('FixtureApi', import: _file);
  static const _session = TypeRef('FixtureSession', import: _file);
  static const _cache = TypeRef('FixtureCache', import: _file);
  static const _zone = TypeRef('FixtureZone', import: _file);
  static const _stamp = TypeRef('FixtureStamp', import: _file);
  static const _log = TypeRef('FixtureLog', import: _file);
  static const _index = TypeRef('FixtureIndex', import: _file);
  static const _replica = TypeRef('FixtureReplica', import: _file);
  static const _counter = TypeRef('FixtureCounter', import: _file);

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Services with every DI capability (fixture)',
        kind: ModuleKinds.infrastructure,
        requires: {diRole},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeRegistrationsBundle),
        diRole.data(
          const DiRegistration(
            type: _config,
            create: FactoryRef('createFixtureConfig', import: _file),
            lifetime: DiLifetime.singleton,
          ),
        ),
        diRole.data(
          const DiRegistration(
            type: _api,
            create: FactoryRef(
              'createFixtureApi',
              import: _file,
              deps: [ServiceRef(_config)],
            ),
          ),
        ),
        diRole.data(
          const DiRegistration(
            type: _session,
            create: FactoryRef('openFixtureSession', import: _file),
            lifetime: DiLifetime.singleton,
            isAsync: true,
          ),
        ),
        diRole.data(
          const DiRegistration(
            type: _cache,
            create: FactoryRef(
              'createFixtureCache',
              import: _file,
              deps: [ServiceRef(_api)],
            ),
            lifetime: DiLifetime.singleton,
            dependsOn: [ServiceRef(_session)],
            dispose: FunctionRef('closeFixtureCache', import: _file),
          ),
        ),
        diRole.data(
          const DiRegistration(
            type: _zone,
            create: FactoryRef('createUtcZone', import: _file),
            instanceName: 'utc',
          ),
        ),
        diRole.data(
          const DiRegistration(
            type: _stamp,
            create: FactoryRef(
              'createFixtureStamp',
              import: _file,
              deps: [ServiceRef(_zone, instanceName: 'utc')],
            ),
            lifetime: DiLifetime.factory,
          ),
        ),
        diRole.data(
          const DiRegistration(
            type: _stamp,
            create: FactoryRef('createLocalStamp', import: _file),
            lifetime: DiLifetime.factory,
            instanceName: 'local',
          ),
        ),
        diRole.data(
          const DiRegistration(
            type: _log,
            create: FactoryRef('createAuditLog', import: _file),
            lifetime: DiLifetime.singleton,
            dispose: FunctionRef('closeFixtureLog', import: _file),
            instanceName: 'audit',
          ),
        ),
        diRole.data(
          const DiRegistration(
            type: _index,
            create: FactoryRef(
              'createFixtureIndex',
              import: _file,
              deps: [ServiceRef(_session)],
            ),
            lifetime: DiLifetime.singleton,
            instanceName: 'primary',
          ),
        ),
        diRole.data(
          const DiRegistration(
            type: _session,
            create: FactoryRef('openBackupSession', import: _file),
            lifetime: DiLifetime.singleton,
            isAsync: true,
            dispose: FunctionRef('closeFixtureSession', import: _file),
            instanceName: 'backup',
          ),
        ),
        diRole.data(
          const DiRegistration(
            type: _replica,
            create: FactoryRef('openFixtureReplica', import: _file),
            lifetime: DiLifetime.singleton,
            isAsync: true,
            dependsOn: [ServiceRef(_session, instanceName: 'backup')],
          ),
        ),
        diRole.data(
          const DiRegistration(
            type: _counter,
            create: FactoryRef('createFixtureCounter', import: _file),
            dispose: FunctionRef('closeFixtureCounter', import: _file),
          ),
        ),
      ];
}

/// A module with sockets of its own, which only the modules that depend on
/// it fill: code that runs when it is set up, and a family with a member
/// for each kind of channel it opens.
final class FakeParentModule extends SmfModule {
  /// Creates the module.
  const FakeParentModule();

  /// The id of the module.
  static const id = ModuleId('fake_parent');

  /// Statements that run in `setUpFixtureParent()`, which the late phase of
  /// `bootstrap()` calls.
  static const setup = SocketRef<CodeSocket>.module(id, 'setup', CodeSocket());

  /// Statements that run when the channels of a kind open; the kinds are
  /// `alerts` and `news`.
  static const channels = SocketFamily<String, CodeSocket>.module(
    id,
    'channels',
    CodeSocket(),
    keyOf: _channelSegments,
    segments: 1,
  );

  static List<String> _channelSegments(String kind) => [kind];

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Sockets for the modules that depend on it (fixture)',
        kind: ModuleKinds.infrastructure,
        sockets: [setup],
        socketFamilies: [channels],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeParentBundle),
        const SocketContribution.code(
          AppEntryRole.bootstrapLate,
          Fragment(
            'setUpFixtureParent();',
            imports: [ImportRef.app('core/fixture_parent/fixture_parent.dart')],
          ),
        ),
      ];
}

/// A module that depends on [FakeParentModule] and fills its sockets.
final class FakeChildModule extends SmfModule {
  /// Creates the module.
  const FakeChildModule();

  /// The id of the module.
  static const id = ModuleId('fake_child');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Fills the sockets of fake_parent (fixture)',
        kind: ModuleKinds.infrastructure,
        dependsOn: {FakeParentModule.id},
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        const SocketContribution.code(
          FakeParentModule.setup,
          Fragment("debugPrint('child set up');", imports: [_foundation]),
        ),
        SocketContribution.code(
          FakeParentModule.channels('alerts'),
          const Fragment("debugPrint('child alerts');", imports: [_foundation]),
        ),
      ];
}

/// A module that needs code generation: a JSON model for `build_runner`.
final class FakeCodegenModule extends SmfModule {
  /// Creates the module.
  const FakeCodegenModule();

  /// The id of the module.
  static const id = ModuleId('fake_codegen');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'A model generated by build_runner (fixture)',
        kind: ModuleKinds.infrastructure,
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(fakeCodegenBundle),
        const PubspecContribution.hosted('json_annotation', '^4.9.0'),
        const PubspecContribution.hosted(
          'json_serializable',
          '^6.9.0',
          dev: true,
        ),
        const CodegenRequest(description: 'JSON code of FixtureModel'),
      ];
}
