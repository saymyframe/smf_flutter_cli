# smf_firebase_analytics

The guide of the module `firebase_analytics` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the analytics role and uses the DI role and the router role. The contract of each, with its tests in running apps: [analytics](../../smf_contracts/doc/roles/analytics.md), [DI](../../smf_contracts/doc/roles/di.md), [router](../../smf_contracts/doc/roles/router.md). It depends on [`firebase_core`](../smf_firebase_core/AGENTS.md).

Its app test `screen_views` is among the tests of the router role in [router.md](../../smf_contracts/doc/roles/router.md), and what its app test checks of the collection of analytics in [analytics.md](../../smf_contracts/doc/roles/analytics.md).

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_firebase_analytics` | `firebase_analytics` | Provides the analytics role with Firebase Analytics (several providers too); depends on `smf_firebase_core` and logs each screen the user sees through a listener of the router, also a page route with a name that code shows on the navigator at the root of the app, under that name. In an app with a router, it turns off the screen views that Firebase Analytics logs itself, one for the activity of Flutter on Android and its view controller on iOS, with `google_analytics_automatic_screen_reporting_enabled` in the manifest of Android and `FirebaseAutomaticScreenReportingEnabled` in `Info.plist`. Firebase Analytics starts before any Dart code runs and keeps the setting of collection on the device itself, so in an app generated with `--analytics-collection=off` the render hook of its provider writes `firebase_analytics_collection_enabled` false in the manifest of Android and `FIREBASE_ANALYTICS_COLLECTION_ENABLED` false in `Info.plist` (`FirebaseAnalyticsModule.androidCollectionKey` and `iosCollectionKey`), and an app with `on` has neither. A Firebase project that `flutterfire configure` creates has no Google Analytics, so every app of the module lists the step by hand `FirebaseAnalyticsModule.googleAnalyticsStep` (`firebase_analytics.google_analytics`). Its section of the README of the app, `Firebase Analytics`, tells that the step repeats for each Firebase project of the flavors of the app, names those two native lines, which change together with `analyticsCollectedFromFirstStart`, and tells that the declaration of the advertising ID of Play Console applies, since the SDK adds `com.google.android.gms.permission.AD_ID`. |
