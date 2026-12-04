# Generate a Flutter app with ads of Google AdMob

`admob` is the module of the [SMF CLI](https://pub.dev/packages/smf_flutter_cli) that shows ads of Google AdMob. Choose it with `-m`, with a main navigation for the banner and a settings screen for the entry "Privacy":

```bash
dart pub global activate smf_flutter_cli
smf create my_app -m admob,bottom_tabs,settings --no-input
```

The module adds google_mobile_ads to the `pubspec.yaml` of the app, and `lib/core/ads/admob_ads_service.dart`, which asks Google for the ads and for the consent of the user. The rest of the app uses `appAds` of the ads role, in `lib/core/ads/app_ads.dart`. The main navigation shows the banner on every destination. Show an interstitial ad at a natural break, such as between two levels of a game:

```dart
Future<void> finishLevel(Level level) async {
  await saveLevel(level);
  await appAds.showInterstitialIfDue();
}
```

The call shows an ad only when one is due: never in the first minute of a launch, never within three minutes of the last one, and never in the onboarding or a sign-in.

Until you put the App IDs of your apps in AdMob into `AndroidManifest.xml` and `Info.plist`, and the IDs of your ad units into `.env`, the app shows Google's test ads. The README of the app tells how.

The documentation has more on [the admob module](https://doc.saymyframe.com/modules/admob).
