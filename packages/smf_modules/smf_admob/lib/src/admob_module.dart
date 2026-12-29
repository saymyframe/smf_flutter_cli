import 'package:smf_admob/bundles/admob_bundle.dart';
import 'package:smf_admob/src/agents.dart';
import 'package:smf_admob/src/readme.dart';
import 'package:smf_admob/src/sk_ad_networks.dart';
import 'package:smf_contracts/smf_contracts.dart';

/// The module that shows ads with [Google AdMob](https://admob.google.com)
/// and google_mobile_ads, and so provides the ads role: a banner and
/// interstitial ads, and the consent of the user through Google's User
/// Messaging Platform (UMP).
///
/// The template of the role generates `AdsService`, the interface of the
/// service of a provider, `appAds`, which shows the ads once the consent
/// framework allows them, and `AppBannerAd`. This module adds
/// `google_mobile_ads` to the dependencies of the app and implements the
/// service in [serviceFile]:
/// - it asks UMP for the consent of the user, and shows its form and its
///   privacy options, which on iOS ask the question of App Tracking
///   Transparency themselves;
/// - it initializes the Google Mobile Ads SDK only once UMP allows ads, and
///   requests no ad before;
/// - a banner is the large anchored adaptive banner, whose height the
///   service tells before it loads;
/// - only a release build of [AppEntryRole.releaseFlavor] takes the ad
///   units of the app in `.env`, [androidBannerKey], [iosBannerKey],
///   [androidInterstitialKey] and [iosInterstitialKey]; every other build
///   takes Google's test units, since such a build goes to testers.
///
/// The SDK stops an app without an App ID at its start, so the module puts
/// Google's sample App IDs into the manifest of the Android app,
/// [androidAppIdKey], and into `Info.plist`, [iosAppIdKey], which the
/// developer replaces. An app bundle of the flavor for a release, and an
/// archive of it that Xcode signs, stop while a sample App ID is there. The
/// module also delays the app measurement of the SDK until the SDK is
/// initialized, gives `Info.plist` the SKAdNetwork identifiers of Google and
/// of its buyers and the purpose of App Tracking Transparency, in each
/// language of the app ([trackingPurpose]), and keeps for R8 the class that
/// WorkManager, which the SDK brings, creates by reflection.
final class AdMobModule extends SmfModule {
  /// Creates the module.
  const AdMobModule();

  /// The id of the module.
  static const id = ModuleId('admob');

  /// The name of the meta-data of the Android manifest with the App ID of
  /// the app in AdMob.
  static const androidAppIdKey = 'com.google.android.gms.ads.APPLICATION_ID';

  /// The key of `Info.plist` with the App ID of the app in AdMob.
  static const iosAppIdKey = 'GADApplicationIdentifier';

  /// Google's sample App ID of an Android app, with which the app shows
  /// test ads until the developer puts the App ID of the app there.
  static const androidSampleAppId = 'ca-app-pub-3940256099942544~3347511713';

  /// Google's sample App ID of an iOS app.
  static const iosSampleAppId = 'ca-app-pub-3940256099942544~1458002511';

  /// What every sample App ID of Google starts with, which the checks of a
  /// build for a store look for: the ID of Google's test publisher.
  static const samplePublisher = 'ca-app-pub-3940256099942544~';

  /// The name of the meta-data of the Android manifest that delays the app
  /// measurement of the SDK until the SDK is initialized.
  static const androidDelayMeasurementKey =
      'com.google.android.gms.ads.DELAY_APP_MEASUREMENT_INIT';

  /// The key of `Info.plist` that delays the app measurement of the SDK
  /// until the SDK is initialized.
  static const iosDelayMeasurementKey = 'GADDelayAppMeasurementInit';

  /// The SKAdNetwork identifiers of Google and of the third-party buyers of
  /// its ads, which `SKAdNetworkItems` of `Info.plist` lists in their order,
  /// Google's own first.
  static const List<String> skAdNetworkIdentifiers = skAdNetworks;

  /// The key of `Info.plist` whose purpose iOS shows in the question of App
  /// Tracking Transparency.
  static const trackingPurposeKey = 'NSUserTrackingUsageDescription';

  /// The purpose of App Tracking Transparency, which iOS shows when the
  /// consent form of UMP asks whether the app may track the user.
  static const trackingPurpose = LocalizedText(
    'trackingPurpose',
    en: 'This lets the app show you ads that suit you better.',
    translations: {
      'uk': 'Так застосунок зможе показувати вам рекламу, яка краще вам '
          'підходить.',
    },
  );

  /// The rule of R8 that keeps the class with which WorkManager, which the
  /// SDK brings, creates its database by reflection.
  static const keepRule = AndroidKeepRule(
    '-keep class androidx.work.impl.WorkDatabase_Impl { <init>(); }',
    comment: 'google_mobile_ads: WorkManager creates its database by '
        'reflection; googleads/googleads-mobile-flutter#1532',
  );

  /// The key of the ad unit of the banner of the Android app.
  static const androidBannerKey = EnvKey(
    'ADMOB_ANDROID_BANNER',
    description: 'The ID of the banner ad unit of the Android app in AdMob',
  );

  /// The key of the ad unit of the banner of the iOS app.
  static const iosBannerKey = EnvKey(
    'ADMOB_IOS_BANNER',
    description: 'The ID of the banner ad unit of the iOS app in AdMob',
  );

  /// The key of the ad unit of the interstitial ad of the Android app.
  static const androidInterstitialKey = EnvKey(
    'ADMOB_ANDROID_INTERSTITIAL',
    description: 'The ID of the interstitial ad unit of the Android app in '
        'AdMob',
  );

  /// The key of the ad unit of the interstitial ad of the iOS app.
  static const iosInterstitialKey = EnvKey(
    'ADMOB_IOS_INTERSTITIAL',
    description: 'The ID of the interstitial ad unit of the iOS app in AdMob',
  );

  /// The key of the device on which a debug build shows the consent form of
  /// the European Economic Area.
  static const consentTestDeviceKey = EnvKey(
    'ADMOB_CONSENT_TEST_DEVICE',
    description: 'Debug builds only: the ID of a test device of UMP, which '
        'shows the consent form of the EEA',
  );

  /// The keys of the module, in the order of `.env`.
  static const List<EnvKey> keys = [
    androidBannerKey,
    iosBannerKey,
    androidInterstitialKey,
    iosInterstitialKey,
    consentTestDeviceKey,
  ];

  /// The step by hand in which the developer puts the App IDs of the apps
  /// in AdMob into the native files of the app, in place of Google's sample
  /// App IDs.
  static const appIdsStep = ManualStep(
    ManualStepId(id, 'app_ids'),
    'Put the App IDs of your AdMob apps into AndroidManifest.xml and '
    'Info.plist',
  );

  /// The step by hand in which the developer copies the IDs of the ad units
  /// of the apps in AdMob into `.env`.
  static const adUnitsStep = ManualStep(
    ManualStepId(id, 'ad_units'),
    'Copy the IDs of your AdMob ad units into .env',
  );

  /// The step by hand in which the developer publishes the messages of UMP
  /// in AdMob: the consent form of the European regulations and the message
  /// before the question of App Tracking Transparency.
  static const privacyMessagesStep = ManualStep(
    ManualStepId(id, 'privacy_messages'),
    'Publish the GDPR and IDFA messages in AdMob Privacy & messaging',
  );

  /// The check of an app bundle for Google Play: it stops while the
  /// manifest of the app has Google's sample App ID.
  static const androidStoreCheck = '''
    // AdMob: Google's sample App ID is still in the manifest of the app.
    if (file("src/main/AndroidManifest.xml").readText().contains("$samplePublisher")) {
        throw GradleException("The AdMob App ID in android/app/src/main/AndroidManifest.xml is Google's sample, which shows no ads of yours. Put the App ID of your Android app in AdMob there: see the section $readmeHeading of README.md.")
    }''';

  /// The check of an archive for the App Store: it stops while `Info.plist`
  /// has Google's sample App ID as the value of [iosAppIdKey].
  ///
  /// It reads the file with tools that Linux has too, since the checks also
  /// run there (see [AppEntryRole.iosStoreChecks]): it puts each tag on a line
  /// of its own, drops the comments, and joins the rest without its spaces, so
  /// that the value follows its key wherever the two stand.
  static const iosStoreCheck = '''
  # AdMob: Google's sample App ID is still in Info.plist, whose comments and
  # spaces do not count.
  if tr -d '\\r\\n' < "\$SRCROOT/Runner/Info.plist" | tr '>' '\\n' |
    sed -e '/<!--.*--\$/d' -e '/<!--/,/--\$/d' | tr -d '[:space:]' |
    grep -q '$iosAppIdKey</key<string$samplePublisher'; then
    echo "error: The AdMob App ID in ios/Runner/Info.plist is Google's sample, which shows no ads of yours. Put the App ID of your iOS app in AdMob there: see the section $readmeHeading of README.md."
    exit 1
  fi''';

  static const _file = ImportRef.app('core/ads/$serviceFileName');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'Ads of Google AdMob with google_mobile_ads',
        kind: ModuleKinds.infrastructure,
        requires: {envRole},
        providers: [RoleProvider.plain(adsRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(
          admobBundle,
          vars: {
            ...envRole.varsOf(id, keys),
            'release_flavor': AppEntryRole.releaseFlavor.name,
            'readme_heading': readmeHeading,
          },
        ),
        const PubspecContribution.hosted('google_mobile_ads', '^9.2.0'),
        adsRole.data(
          const AdsImplementation(
            type: TypeRef('AdMobAdsService', import: _file),
            create: FactoryRef('createAdMobAdsService', import: _file),
          ),
        ),
        for (final key in keys) envRole.data(key),
        AppEntryRole.androidManifestApplicationMeta.entry(
          androidAppIdKey,
          const AndroidMetaData.value(androidSampleAppId),
        ),
        AppEntryRole.androidManifestApplicationMeta.entry(
          androidDelayMeasurementKey,
          const AndroidMetaData.value('true'),
        ),
        AppEntryRole.infoPlist.entry(
          iosAppIdKey,
          const PlistString(iosSampleAppId),
        ),
        AppEntryRole.infoPlist.entry(
          iosDelayMeasurementKey,
          const PlistBoolean(true),
        ),
        AppEntryRole.infoPlist.entry(
          'SKAdNetworkItems',
          PlistDictionaryArray([
            for (final network in skAdNetworkIdentifiers)
              {'SKAdNetworkIdentifier': network},
          ]),
        ),
        ...LocalizationRole.infoPlistText(trackingPurposeKey, trackingPurpose),
        appEntryRole.data(keepRule),
        const SocketContribution.code(
          AppEntryRole.androidStoreChecks,
          Fragment(androidStoreCheck),
        ),
        const SocketContribution.code(
          AppEntryRole.iosStoreChecks,
          Fragment(iosStoreCheck),
        ),
        appIdsStep,
        adUnitsStep,
        privacyMessagesStep,
        AppEntryRole.readmeSections.entry(readmeHeading, readmeSection),
        AppEntryRole.agentSections.entry(
          adsRole.description,
          AgentNote(agentNote),
        ),
      ];
}
