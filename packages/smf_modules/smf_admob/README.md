# smf_admob

The SMF module of ads with [Google AdMob](https://admob.google.com) and [google_mobile_ads](https://pub.dev/packages/google_mobile_ads). It provides the ads role of SMF: the app shows a banner at the bottom of the main navigation, and an interstitial ad where its code calls `appAds.showInterstitialIfDue()`, without knowing the package behind it.

The role decides when ads show, and this module asks Google for them. What holds with this provider, as with any other:

- The app asks for consent with Google's User Messaging Platform (UMP), which shows its form in the European Economic Area, the United Kingdom and Switzerland. On iOS the form asks the question of App Tracking Transparency itself. The app requests no ad, and does not initialize the Google Mobile Ads SDK, before UMP allows ads.
- The banner is the large anchored adaptive banner of Google. The app keeps its room while it loads, so the screen does not move under the finger of the user.
- Only a release build of the flavor `prod` shows the ads of the app, from the ad unit IDs in `.env`. Every other build shows Google's test ads, since it goes to testers.
- In an app with a settings screen, the entry "Privacy" opens the privacy options of UMP while UMP asks for them.

The app starts with Google's sample App IDs in `AndroidManifest.xml` and `Info.plist`, without which the SDK stops the app at its start. An app bundle of `prod` for Google Play and an archive of `prod` that Xcode signs stop while they are there. The README of a generated app tells where the real IDs go, how to see the consent form of the European Economic Area in a debug build, and what to publish in AdMob.

The module also delays the app measurement of the SDK until the SDK is initialized, lists the SKAdNetwork identifiers of Google and its buyers in `Info.plist`, and keeps for R8 the class that WorkManager creates by reflection, without which a release build of Android stops at its start ([googleads-mobile-flutter#1532](https://github.com/googleads/googleads-mobile-flutter/issues/1532)).

## Use with the SMF CLI

```bash
smf create my_app -m admob
```

You don't add this package to an app yourself: `smf create` of the [SMF CLI](https://pub.dev/packages/smf_flutter_cli) puts what the module generates into the app.

SMF generates apps for Flutter 3.44 or newer and Dart 3.12 or newer. It is tested on macOS, Linux and Windows.

## Documentation

- [The admob module](https://doc.saymyframe.com/modules/admob)
