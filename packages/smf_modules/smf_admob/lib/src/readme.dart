import 'package:smf_admob/src/admob_module.dart';
import 'package:smf_contracts/smf_contracts.dart';

/// The heading of the section of the module in the README of the app.
const readmeHeading = 'AdMob';

/// The name of the file with the service of the module.
const serviceFileName = 'admob_ads_service.dart';

/// The path in the app of the file with the service of the module.
const serviceFile = 'lib/core/ads/$serviceFileName';

/// The issue of google_mobile_ads whose crash the keep rule of the module
/// prevents: a release build of Android stops at its start once R8 shrank
/// the code that WorkManager creates its database with.
const keepRuleIssue =
    'https://github.com/googleads/googleads-mobile-flutter/issues/1532';

/// The page of Google with the SKAdNetwork identifiers of its buyers.
const skAdNetworksPage =
    'https://developers.google.com/admob/ios/3p-skadnetworks';

/// The page of Google on the message of AdMob that asks for consent in the
/// European Economic Area, the United Kingdom and Switzerland.
const europeanMessagePage = 'https://support.google.com/admob/answer/10113207';

/// The page of Google on the message of AdMob that explains the question of
/// App Tracking Transparency before iOS asks it.
const idfaMessagePage = 'https://support.google.com/admob/answer/10115027';

/// The flavor whose release build shows the ads of the app.
final String _release = AppEntryRole.releaseFlavor.name;

/// The file of the values of the app.
const String _env = EnvRole.dotEnvFile;

/// The names of the keys of the module in `.env`.
final String _androidBanner = AdMobModule.androidBannerKey.name;
final String _iosBanner = AdMobModule.iosBannerKey.name;
final String _androidInterstitial = AdMobModule.androidInterstitialKey.name;
final String _iosInterstitial = AdMobModule.iosInterstitialKey.name;
final String _testDevice = AdMobModule.consentTestDeviceKey.name;

/// The section of the module in the README of the app, next to the sections
/// of the ads role and of the values in `.env`: the App IDs and the stop of
/// a build for a store while they are Google's samples, the ad units and
/// which builds take them, the size of the banner, the consent form and how
/// to see it, the question of App Tracking Transparency, what the consent
/// covers, app-ads.txt, the SKAdNetwork identifiers and the keep rule of
/// R8.
final String readmeSection = '''
The app shows ads with [Google AdMob](https://admob.google.com) and [google_mobile_ads](https://pub.dev/packages/google_mobile_ads): `$serviceFile` implements the ads of the app on it (see the section ${AdsRole.readmeHeading}). The consent of the user goes through the User Messaging Platform (UMP) of Google.

The App IDs of the app in AdMob are in `${AppEntryRole.androidManifestFile}` (`${AdMobModule.androidAppIdKey}`, for every flavor) and in `${AppEntryRole.infoPlistFile}` (`${AdMobModule.iosAppIdKey}`). The app has Google's sample App IDs there, with which it shows test ads: without an App ID, the Google Mobile Ads SDK stops the app at its start. Put the App IDs of your Android app and of your iOS app in AdMob there. While a sample App ID is there, an app bundle of the flavor `$_release` for Google Play, and an archive of `$_release` that Xcode signs, stop with an error that says so. A release APK of `$_release` still builds, with test ads, so an APK that you send to another store than Google Play is not stopped: check its App ID yourself.

The IDs of the ad units of the app go into `$_env`: `$_androidBanner` and `$_iosBanner` for the banner, and `$_androidInterstitial` and `$_iosInterstitial` for the interstitial ad. Only a release build of `$_release` takes them. Every other build, a debug or profile build and a release build of another flavor, shows Google's test ads, since such a build goes to testers, whose clicks on the ads of the app would count as invalid traffic and may limit the ads of your account. A release build of `$_release` whose ad unit has no value shows no ad, and prints which key to fill in. The ad unit IDs are no secret: anyone can read them in the app.

The banner is the large anchored adaptive banner of Google, as wide as its room, as high as Google decides for that width: about 128 dp on a phone. For another size, change the line of `_bannerSize` in `$serviceFile`, such as to `AdSize.banner`, the standard banner of 320 by 50.

UMP shows the consent form in the European Economic Area, the United Kingdom and Switzerland, once you published the European regulations message (GDPR) of the app in AdMob, under Privacy & messaging ([Create a European regulations message]($europeanMessagePage)). With Google's sample App ID, the form is that of Google's test publisher. To see the form of the European Economic Area in a debug build:

1. On an Android emulator or device, run the app once and find in its log the line `Use new ConsentDebugSettings.Builder().addTestDeviceHashedId("...")`. Put the ID between the quotes into `$_testDevice` in `$_env`.
2. On an iOS simulator, which is a test device of UMP itself, put any value into `$_testDevice`.

Only a debug build reads `$_testDevice`. Once the user answered the form, the next start finds the answer: to see the form again, uninstall the app.

On iOS, the consent form of UMP asks the question of App Tracking Transparency itself, once you published the IDFA explainer message of the app in AdMob, under Privacy & messaging ([About IDFA explainer messages]($idfaMessagePage)). iOS shows the purpose of `NSUserTrackingUsageDescription` of `${AppEntryRole.infoPlistFile}` in that question, in each language of the app (see `${AppEntryRole.infoPlistTextsFile}`). App Review looks for that question in an app with the key: publish the IDFA explainer message, or take the key out.

The consent of UMP covers the ads of Google. It does not turn analytics or crash reporting off: in an app with analytics that needs the consent of the user, turn the collection of analytics on and off yourself, as the section of the analytics tells. The SDK delays its app measurement until it is initialized (`com.google.android.gms.ads.DELAY_APP_MEASUREMENT_INIT` in the manifest and `GADDelayAppMeasurementInit` in `Info.plist`), and the app initializes it only once UMP allows ads.

Publish `app-ads.txt` on the website of the app with the line `google.com, pub-0000000000000000, DIRECT, f08c47fec0942fa0`, where the number is the ID of your publisher in AdMob.

`SKAdNetworkItems` in `${AppEntryRole.infoPlistFile}` has the SKAdNetwork identifiers of Google and of the third-party buyers of its ads ([the list of Google]($skAdNetworksPage)), with which iOS lets them count the installs that their ads bring. Add a new identifier there.

The Android app has a keep rule of R8 in `${AppEntryRole.androidKeepRulesFile}`. Without it, a release build stops at its start: google_mobile_ads brings WorkManager, which creates its database by reflection, which R8 removes ([googleads-mobile-flutter#1532]($keepRuleIssue)). The app has no mediation of other ad networks.
''';
