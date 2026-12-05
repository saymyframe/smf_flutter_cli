@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:smf_admob/bundles/admob_bundle.dart';
import 'package:smf_admob/smf_admob.dart';
import 'package:smf_admob/src/agents.dart';
import 'package:smf_admob/src/readme.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_dart_define/smf_dart_define.dart';
import 'package:smf_flutter_core/smf_flutter_core.dart';
import 'package:smf_gen_l10n/smf_gen_l10n.dart';
import 'package:smf_go_router/smf_go_router.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:smf_settings/smf_settings.dart';
import 'package:smf_shared_preferences/smf_shared_preferences.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';
import 'package:yaml/yaml.dart';

/// The modules of the tests: flutter_core, which creates the app, this
/// module, dart_define, the provider of the env role, which the module
/// requires, and settings and gen_l10n, providers of the settings screen role
/// and of the localization role, which the ads role uses, with go_router, the
/// router that the ads role uses too and that the settings screen requires,
/// and shared_preferences, the provider of the preferences role, which the
/// localization role requires.
const List<SmfModule> _modules = [
  FlutterCoreModule(),
  GoRouterModule(),
  SettingsModule(),
  GenL10nModule(),
  SharedPreferencesModule(),
  DartDefineModule(),
  AdMobModule(),
];

/// The owner of the service of the module.
const _module = ModuleOrigin(AdMobModule.id);

/// What the contract harness finds for the app of [modules], which has no
/// errors and is rendered.
Future<ContractResult> _resultOf(List<ModuleId> modules) async {
  final result = await ContractHarness(ModuleRegistry(_modules)).check(
    ContractCase(modules.join(', '), requested: modules),
  );
  if (result.errors.isNotEmpty || result.app == null) {
    throw StateError(
      'The app of $modules has errors: ${result.errors.join('\n')}',
    );
  }
  return result;
}

/// The pubspec [text] as plain maps and lists.
Map<String, Object?> _yamlOf(String text) {
  Object? plain(Object? node) => switch (node) {
        final YamlMap map => {
            for (final MapEntry(:key, :value) in map.entries)
              '$key': plain(value),
          },
        final YamlList list => [for (final item in list) plain(item)],
        _ => node,
      };
  return plain(loadYaml(text))! as Map<String, Object?>;
}

/// The inline code of [markdown]: what stands between two backticks,
/// outside its blocks of code.
Set<String> _codeOf(String markdown) => {
      for (final match in RegExp('`([^`]+)`').allMatches(
        markdown.replaceAll(RegExp(r'```[\s\S]*?```'), ''),
      ))
        match[1]!,
    };

/// The values of the top-level dictionary of the property list [text], each
/// as its element, by its key.
Map<String, XmlElement> _plistOf(String text) {
  final entries = XmlDocument.parse(text)
      .rootElement
      .childElements
      .single
      .childElements
      .toList();
  return {
    for (var index = 0; index + 1 < entries.length; index += 2)
      entries[index].innerText: entries[index + 1],
  };
}

/// The `android:value` of each `<meta-data>` of the `<application>` of the
/// Android manifest [text], by its `android:name`.
Map<String?, String?> _metaDataOf(String text) => {
      for (final element in XmlDocument.parse(text)
          .rootElement
          .getElement('application')!
          .findElements('meta-data'))
        element.getAttribute('android:name'):
            element.getAttribute('android:value'),
    };

void main() {
  const module = AdMobModule();

  group('AdMobModule', () {
    test(
        'is infrastructure that provides the ads role and requires the env '
        'role', () {
      final descriptor = module.descriptor;

      expect(descriptor.id, const ModuleId('admob'));
      expect(descriptor.kind, ModuleKinds.infrastructure);
      expect(descriptor.provides, {adsRole});
      expect(descriptor.requires, {envRole});
      expect(descriptor.dependsOn, isEmpty);
      expect(descriptor.uses, isEmpty);
      expect(descriptor.feeds, isEmpty);
      expect(descriptor.effectiveUses, adsRole.uses);
      expect(descriptor.variants, isNull);
    });

    test('forms a valid registry with the modules of the tests', () {
      expect(ModuleRegistry.problemsOf(_modules), isEmpty);
    });

    test(
        'contributes its brick, google_mobile_ads, its implementation of the '
        'service, created with the app, its keys, the native lines of AdMob, '
        'the purpose of App Tracking Transparency, its keep rule, the checks '
        'of a build for a store, its steps by hand, its section of the README '
        'and its note for coding agents, none under a condition', () {
      final contributions = module.contribute(ContractHarness.defaultContext);

      final brick = contributions[0] as BrickContribution;
      expect(brick.bundle, same(admobBundle));
      expect(brick.bundle.name, 'admob');
      expect([for (final file in brick.bundle.files) file.path], [serviceFile]);
      expect(brick.vars.keys, {
        ...envRole.varsOf(AdMobModule.id, AdMobModule.keys).keys,
        'release_flavor',
        'readme_heading',
      });
      expect(brick.vars['release_flavor'], AppEntryRole.releaseFlavor.name);
      expect(brick.vars['readme_heading'], readmeHeading);
      final dependency = contributions[1] as PubspecDependency;
      expect(
        (dependency.package, dependency.constraint, dependency.dev),
        ('google_mobile_ads', '^9.2.0', false),
      );
      final implementation =
          (contributions[2] as RoleData<Object>).value as AdsImplementation;
      expect((contributions[2] as RoleData<Object>).role, adsRole);
      expect(implementation.type.name, 'AdMobAdsService');
      expect(implementation.create.name, 'createAdMobAdsService');
      expect(
        implementation.type.import,
        const ImportRef.app('core/ads/admob_ads_service.dart'),
      );
      expect(implementation.create.import, implementation.type.import);
      expect(
        [
          for (final contribution
              in contributions.whereType<RoleData<Object>>())
            if (contribution.role == envRole) contribution.value,
        ],
        AdMobModule.keys,
      );
      expect(
        contributions.whereType<ManualStep>(),
        [
          AdMobModule.appIdsStep,
          AdMobModule.adUnitsStep,
          AdMobModule.privacyMessagesStep,
        ],
      );
      expect(
        [
          for (final step in contributions.whereType<ManualStep>())
            step.id.wire,
        ],
        ['admob.app_ids', 'admob.ad_units', 'admob.privacy_messages'],
        reason: 'The ids of the steps name their guides for good.',
      );
      final keepRules = [
        for (final contribution in contributions.whereType<RoleData<Object>>())
          if (contribution.role == appEntryRole) contribution.value,
      ];
      expect(keepRules, [AdMobModule.keepRule]);
      expect(
        AdMobModule.keepRule.rule,
        '-keep class androidx.work.impl.WorkDatabase_Impl { <init>(); }',
      );
      expect(
        AdMobModule.keepRule.comment,
        contains('googleads/googleads-mobile-flutter#1532'),
      );
      final readme = contributions
          .whereType<SocketContribution>()
          .singleWhere((c) => c.socket == AppEntryRole.readmeSections);
      expect(readme.entryKey, readmeHeading);
      expect(readme.entryValue, readmeSection);
      final note = contributions
          .whereType<SocketContribution>()
          .singleWhere((c) => c.socket == AppEntryRole.agentSections);
      expect(note.entryKey, adsRole.description);
      expect(note.entryValue, AgentNote(agentNote));
      for (final contribution in contributions) {
        expect(contribution.when, isEmpty, reason: '$contribution');
      }
    });

    test(
        'lists the SKAdNetwork identifiers of Google and of its buyers once '
        'each, Google first', () {
      const identifiers = AdMobModule.skAdNetworkIdentifiers;

      expect(identifiers, hasLength(50));
      expect(identifiers.first, 'cstr6suwn9.skadnetwork');
      expect(identifiers.toSet(), hasLength(identifiers.length));
      for (final identifier in identifiers) {
        expect(identifier, matches(RegExp(r'^[a-z0-9]{10}\.skadnetwork$')));
      }
    });
  });

  group('the contract harness', () {
    late List<ContractResult> results;

    setUpAll(() async {
      results = await ContractHarness(ModuleRegistry(_modules)).checkAll();
    });

    test(
        'builds the apps of the module with the router, the settings screen '
        'and the localization, which the ads role uses, and without each',
        () async {
      expect(
        [
          for (final result in results)
            if (result.contractCase.requested.contains(AdMobModule.id))
              result.contractCase.name,
        ],
        _cases,
      );
      expect(
        await ContractHarness(ModuleRegistry(_modules)).uncheckedProviders(),
        isEmpty,
      );
    });

    test('finds no errors in any app, rendered code included', () {
      for (final result in results) {
        expect(
          result.errors.map((issue) => '$issue'),
          isEmpty,
          reason: '${result.contractCase}',
        );
        expect(result.app, isNotNull, reason: '${result.contractCase}');
      }
    });

    test(
        'renders the same service in every app, the only file of the module, '
        'with the steps by hand of the role and of the module', () {
      final withService = [
        for (final result in results)
          if (result.app!.files.containsKey(serviceFile)) result,
      ];
      expect(withService, hasLength(_cases.length));
      expect(
        {
          for (final result in withService)
            result.app!.files[serviceFile]!.text,
        },
        hasLength(1),
      );
      for (final result in withService) {
        expect(
          [
            for (final file in result.app!.files.values)
              if (file.owner == _module) file.path,
          ],
          [serviceFile],
          reason: '${result.contractCase}',
        );
        expect(
          [for (final step in result.manualSteps) step.step.id.wire],
          [
            'ads.store_declarations',
            'ads.app_ads_txt',
            'admob.app_ids',
            'admob.ad_units',
            'admob.privacy_messages',
          ],
          reason: '${result.contractCase}',
        );
      }
    });
  });

  group('an app with the module', () {
    late RenderedApp app;
    late RenderedApp withUkrainian;
    late RenderedApp without;

    setUpAll(() async {
      app = (await _resultOf(const [AdMobModule.id])).app!;
      withUkrainian = (await _resultOf(const [
        AdMobModule.id,
        GenL10nModule.id,
      ]))
          .app!;
      without = (await _resultOf(const [DartDefineModule.id])).app!;
    });

    test(
        'adds google_mobile_ads to the dependencies of the app, and nothing '
        'to its environment', () {
      expect(
        _yamlOf(app.files['pubspec.yaml']!.text)['dependencies'],
        {
          ...(_yamlOf(without.files['pubspec.yaml']!.text)['dependencies']!
              as Map<String, Object?>),
          'google_mobile_ads': '^9.2.0',
        },
      );
      expect(
        _yamlOf(app.files['pubspec.yaml']!.text)['environment'],
        _yamlOf(without.files['pubspec.yaml']!.text)['environment'],
      );
    });

    test(
        'creates the service with the function of the module when the ads '
        'start in bootstrap()', () {
      final init = parseString(content: app.files[AdsRole.controllerFile]!.text)
          .unit
          .declarations
          .whereType<FunctionDeclaration>()
          .singleWhere((function) => function.name.lexeme == 'initAds');
      final body = init.functionExpression.body as BlockFunctionBody;

      expect(
        [for (final statement in body.block.statements) '$statement'],
        [
          '_adsService = impl0.createAdMobAdsService();',
          'await appAds.start(_adsService);',
        ],
      );
    });

    test(
        'takes the ad units of .env only in a release build of the flavor for '
        'a store, and reads the test device of the consent form only in a '
        'debug build', () {
      final text = app.files[serviceFile]!.text;
      final unit = parseString(content: text).unit;
      final live = unit.declarations
          .whereType<TopLevelVariableDeclaration>()
          .expand((declaration) => declaration.variables.variables)
          .singleWhere((variable) => variable.name.lexeme == '_liveAds');
      final create =
          unit.declarations.whereType<FunctionDeclaration>().singleWhere(
                (function) => function.name.lexeme == 'createAdMobAdsService',
              );

      expect(live.isConst, isTrue, reason: 'The compiler evaluates it.');
      expect(
        '${live.initializer}',
        "kReleaseMode && appFlavor == '${AppEntryRole.releaseFlavor.name}'",
        reason: 'Only a release build of the flavor for a store has live ads: '
            'every other build goes to testers.',
      );
      expect(
        '${create.functionExpression.body}',
        '=> AdMobAdsService(consentTestDevice: kDebugMode ? '
            'AppEnv.admobConsentTestDevice : null);',
      );
      for (final key in AdMobModule.keys) {
        expect(text, contains('AppEnv.${key.getter}'), reason: key.name);
      }
      for (final key in AdMobModule.keys.take(4)) {
        expect(
          text,
          contains("'${key.name}',"),
          reason: 'The hint of a unit without a value names ${key.name}.',
        );
      }
    });

    test(
        'asks for the large anchored adaptive banner in one line, and starts '
        'the SDK only once UMP allows ads', () {
      final text = app.files[serviceFile]!.text;
      final index = DartFileIndexer.index(serviceFile, text);

      expect(index.declaration('AdMobAdsService'), isNotNull);
      expect(
        RegExp('getLargeAnchoredAdaptiveBannerAdSize').allMatches(text),
        hasLength(1),
      );
      expect(
        text,
        contains(
          '  Future<AdSize?> _bannerSize(int width) async =>\n'
          '      AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);\n',
        ),
      );
      expect(
        text.indexOf('if (!await _canRequestAds()) return;'),
        allOf(
          greaterThan(0),
          lessThan(text.indexOf('await MobileAds.instance.initialize();')),
        ),
        reason: 'Google asks an app to initialize the SDK only once UMP '
            'allows ads.',
      );
    });

    test('has the package only in the file of the service', () {
      expect(
        [
          for (final file in app.files.values)
            if (file.path.endsWith('.dart') &&
                file.text.contains('package:google_mobile_ads/'))
              file.path,
        ],
        [serviceFile],
      );
    });

    test(
        'puts the sample App ID of Google and the delay of the app measurement '
        'into the manifest of the Android app', () {
      final metaData = _metaDataOf(
        app.files[AppEntryRole.androidManifestFile]!.text,
      );

      expect(
        metaData[AdMobModule.androidAppIdKey],
        AdMobModule.androidSampleAppId,
      );
      expect(
        AdMobModule.androidSampleAppId,
        'ca-app-pub-3940256099942544~3347511713',
      );
      expect(metaData[AdMobModule.androidDelayMeasurementKey], 'true');
    });

    test(
        'puts the sample App ID, the delay of the app measurement, the '
        'SKAdNetwork identifiers and the purpose of App Tracking '
        'Transparency into Info.plist', () {
      final plist = _plistOf(app.files[AppEntryRole.infoPlistFile]!.text);

      expect(
        plist[AdMobModule.iosAppIdKey]!.innerText,
        AdMobModule.iosSampleAppId,
      );
      expect(
        AdMobModule.iosSampleAppId,
        'ca-app-pub-3940256099942544~1458002511',
      );
      expect(plist[AdMobModule.iosDelayMeasurementKey]!.name.local, 'true');
      expect(
        [
          for (final item in plist['SKAdNetworkItems']!.childElements)
            [for (final element in item.childElements) element.innerText],
        ],
        [
          for (final identifier in AdMobModule.skAdNetworkIdentifiers)
            ['SKAdNetworkIdentifier', identifier],
        ],
      );
      expect(
        plist[AdMobModule.trackingPurposeKey]!.innerText,
        AdMobModule.trackingPurpose.en,
      );
    });

    test(
        'gives the String Catalog of Info.plist the purpose of App Tracking '
        'Transparency in Ukrainian in an app with Ukrainian, and nothing in an '
        'app without the localization role', () {
      Map<String, Object?> stringsOf(RenderedApp app) =>
          (jsonDecode(app.files[AppEntryRole.infoPlistTextsFile]!.text)
              as Map<String, Object?>)['strings']! as Map<String, Object?>;

      expect(stringsOf(app), isEmpty);
      expect(stringsOf(withUkrainian), {
        AdMobModule.trackingPurposeKey: {
          'localizations': {
            'uk': {
              'stringUnit': {
                'state': 'translated',
                'value': AdMobModule.trackingPurpose.translations['uk'],
              },
            },
          },
        },
      });
      expect(
        AdMobModule.trackingPurpose.problems(),
        isEmpty,
      );
    });

    test('keeps for R8 the class that WorkManager creates by reflection', () {
      expect(
        app.files[AppEntryRole.androidKeepRulesFile]!.text,
        contains(
          '# ${AdMobModule.keepRule.comment}\n${AdMobModule.keepRule.rule}\n',
        ),
      );
      expect(without.files[AppEntryRole.androidKeepRulesFile], isNull);
    });

    test(
        'checks in a build for a store of the flavor for a release that the '
        'sample App IDs are gone', () {
      final gradle = app.files[AppEntryRole.gradleAppFile]!.text;
      final script = app.files[AppEntryRole.iosStoreChecksFile]!.text;

      expect(
        gradle.indexOf(AdMobModule.androidStoreCheck),
        greaterThan(gradle.indexOf('"${AppEntryRole.androidStoreBuildTask}"')),
      );
      expect(
        script.indexOf(AdMobModule.iosStoreCheck),
        greaterThan(
          script.indexOf('"${AppEntryRole.iosStoreBuildConfiguration}"'),
        ),
      );
      for (final check in [
        AdMobModule.androidStoreCheck,
        AdMobModule.iosStoreCheck,
      ]) {
        expect(
          check,
          allOf(
            contains(AdMobModule.samplePublisher),
            contains('see the section $readmeHeading of README.md'),
          ),
        );
      }
    });

    group('the section of the module in the README of the app', () {
      test(
          'refers to the sections of the ads role and of the values in '
          '.env', () {
        final readme = app.files[AppEntryRole.readmeFile]!.text;

        expect(readme, contains('\n## $readmeHeading\n\n$readmeSection'));
        expect(readme, contains('\n## ${AdsRole.readmeHeading}\n'));
        expect(readmeSection, contains('the section ${AdsRole.readmeHeading}'));
        expect(
          _codeOf(readmeSection),
          containsAll([serviceFile, '_bannerSize']),
        );
      });

      test(
          'tells where the App IDs go and what stops while they are the '
          'samples, which builds take the ad units of .env, the one line of '
          'the size of the banner, how to see the consent form, the question '
          'of App Tracking Transparency, what the consent covers, '
          'app-ads.txt and the keep rule', () {
        expect(
          readmeSection,
          allOf([
            contains('an app bundle of the flavor `prod` for Google Play, and '
                'an archive of `prod` that Xcode signs, stop'),
            contains('A release APK of `prod` still builds, with test ads, so '
                'an APK that you send to another store than Google Play is '
                'not stopped'),
            contains('Only a release build of `prod` takes them.'),
            contains('change the line of `_bannerSize`'),
            contains('addTestDeviceHashedId'),
            contains('App Review looks for that question'),
            contains('It does not turn analytics or crash reporting off'),
            contains('google.com, pub-0000000000000000, DIRECT, '
                'f08c47fec0942fa0'),
            contains(keepRuleIssue),
            contains(skAdNetworksPage),
            contains(europeanMessagePage),
            contains(idfaMessagePage),
          ]),
        );
        for (final key in AdMobModule.keys) {
          expect(_codeOf(readmeSection), contains(key.name));
        }
      });
    });

    group('the note of the module for coding agents', () {
      test(
          'is in the section of the ads role of the guide, after what the '
          'role says', () {
        final notes = app.entriesOf(AppEntryRole.agentSections);

        expect(
          {
            for (final (origin, heading, note) in notes)
              if (origin == _module ||
                  origin == const RoleTemplateOrigin(adsRole))
                (origin, heading, note.isOfRole),
          },
          {
            (_module, adsRole.description, false),
            (const RoleTemplateOrigin(adsRole), adsRole.description, true),
          },
        );
        expect(agentNote, startsWith('With `google_mobile_ads`:\n'));
        final guide = app.files[AppEntryRole.agentsFile]!.text;
        expect(guide, contains('\n${agentNote.trim()}\n'));
        expect(
          guide.indexOf(agentNote.trim()),
          greaterThan(guide.indexOf('\n## ${adsRole.description}\n')),
        );
      });

      test('names the files of the app and the code of the service', () {
        final text = app.files[serviceFile]!.text;
        final service = DartFileIndexer.index(serviceFile, text);

        expect(_codeOf(agentNote), {
          'google_mobile_ads',
          'AdMobAdsService',
          serviceFile,
          'AdsService',
          AdsRole.serviceFile,
          'ConsentInformation',
          'ConsentForm',
          'lib/',
          'appAds',
          'AppBannerAd',
          'MobileAds.instance.initialize()',
          'ConsentInformation.instance.canRequestAds()',
          'prod',
          EnvRole.dotEnvFile,
          '_liveAds',
          AdMobModule.androidAppIdKey,
          AppEntryRole.androidManifestFile,
          AdMobModule.iosAppIdKey,
          AppEntryRole.infoPlistFile,
          '_bannerSize',
          AppEntryRole.androidKeepRulesFile,
          'bootstrap()',
          'plugins.flutter.io/google_mobile_ads',
          'plugins.flutter.io/google_mobile_ads/ump',
          'setMockMethodCallHandler',
          'TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger',
        });
        expect(service.declaration('AdMobAdsService'), isNotNull);
        for (final code in const [
          'ConsentInformation',
          'ConsentForm',
          'MobileAds.instance.initialize()',
          'ConsentInformation.instance.canRequestAds()',
          '_liveAds',
          '_bannerSize',
        ]) {
          expect(text, contains(code), reason: code);
        }
        for (final path in _codeOf(agentNote)
            .where((code) => code.contains('/') && code.contains('.'))) {
          if (path.startsWith('plugins.')) continue;
          expect(app.files.keys, contains(path), reason: path);
        }
      });
    });

    test('has a README that leads to the page of the module', () {
      expect(
        File('README.md').readAsStringSync(),
        contains('(https://doc.saymyframe.com/modules/admob)'),
      );
    });
  });
}

/// The names of the cases of the module that the contract harness builds:
/// with each subset of the roles that the ads role uses. The settings
/// screen requires the router, so it comes with the router alone.
const List<String> _cases = [
  'admob with router, settings_screen, localization',
  'admob with router, settings_screen',
  'admob with router, localization',
  'admob with router',
  'admob with localization',
  'admob',
];
