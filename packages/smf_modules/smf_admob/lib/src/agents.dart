import 'package:smf_admob/src/admob_module.dart';
import 'package:smf_admob/src/readme.dart';
import 'package:smf_contracts/smf_contracts.dart';

/// The note of the module in the guide for coding agents of the app, in the
/// section of the ads role: which file is on google_mobile_ads, the order of
/// the consent and the start of the SDK, which builds take the ad units of
/// the app, the App IDs and the keep rule that the app must keep, where the
/// size of the banner is, and what a test of the app needs in place of the
/// platform side of the package.
final String agentNote = '''
With `google_mobile_ads`:

- `AdMobAdsService` in `$serviceFile` implements `AdsService` of `${AdsRole.serviceFile}` on google_mobile_ads, with the consent of Google's User Messaging Platform (`ConsentInformation`, `ConsentForm`). In `lib/`, only that file imports the package: other code shows ads through `appAds` and `AppBannerAd`.
- It calls `MobileAds.instance.initialize()` only once `ConsentInformation.instance.canRequestAds()` holds, and requests no ad before. Keep that order: Google asks for it.
- Only a release build of the flavor `${AppEntryRole.releaseFlavor.name}` takes the ad units of `${EnvRole.dotEnvFile}` (`_liveAds`), and every other build takes Google's test units. Keep it so: clicks on the ads of the app from a build of a tester count as invalid traffic.
- `${AdMobModule.androidAppIdKey}` in `${AppEntryRole.androidManifestFile}` and `${AdMobModule.iosAppIdKey}` in `${AppEntryRole.infoPlistFile}` hold Google's sample App IDs until the developer puts in those of the app. Never take them out: the SDK stops an app without an App ID at its start. A build of `${AppEntryRole.releaseFlavor.name}` for a store stops while a sample App ID is there.
- The banner is the large anchored adaptive banner: `_bannerSize` in `$serviceFile` picks the size.
- Keep the keep rule of `${AppEntryRole.androidKeepRulesFile}`: without it, a release build of Android stops at its start.
- The package has no platform side for tests. A test that runs `${AppEntryRole.bootstrap.name}()` answers the method channels `plugins.flutter.io/google_mobile_ads` and `plugins.flutter.io/google_mobile_ads/ump` itself, with `setMockMethodCallHandler` of `TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger`.
''';
