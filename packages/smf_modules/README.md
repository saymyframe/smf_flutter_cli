# smf_modules

The modules that the [SMF CLI](https://pub.dev/packages/smf_flutter_cli) offers, each a package of its own on pub.dev:

| Package | Module (`-m`) |
| --- | --- |
| `smf_flutter_core` | `flutter_core`, the Flutter project that every app starts from |
| `smf_go_router` | `go_router`, routes and navigation with go_router |
| `smf_bottom_tabs` | `bottom_tabs`, tabs in a bar at the bottom |
| `smf_home_flutter` | `home`, a start screen |
| `smf_settings` | `settings`, a settings screen |
| `smf_onboarding` | `onboarding`, the onboarding of the first launch |
| `smf_material_theme` | `material_theme`, a light and a dark Material 3 theme |
| `smf_launcher_icons` | `launcher_icons`, the app icon with flutter_launcher_icons |
| `smf_native_splash` | `native_splash`, the splash screen with flutter_native_splash |
| `smf_bloc`, `smf_riverpod` | `bloc` and `riverpod`, state management |
| `smf_gen_l10n` | `gen_l10n`, localization with gen-l10n of Flutter |
| `smf_get_it` | `get_it`, dependency injection |
| `smf_event_bus` | `event_bus`, events |
| `smf_shared_preferences` | `shared_preferences`, the settings that the app remembers |
| `smf_dart_define` | `dart_define`, the values of `.env` with `--dart-define-from-file` |
| `smf_local_notifications` | `local_notifications`, notifications |
| `smf_firebase_core` | `firebase_core`, Firebase |
| `smf_firebase_crashlytics` | `firebase_crashlytics`, crash reporting |
| `smf_sentry` | `sentry`, crash reporting with Sentry |
| `smf_firebase_analytics` | `firebase_analytics`, analytics |
| `smf_posthog` | `posthog`, analytics with PostHog |
| `smf_firebase_messaging` | `firebase_messaging`, push messages |
| `smf_firebase_auth` | `firebase_auth`, sign-in |
| `smf_google_sign_in` | `google_sign_in`, Google sign-in on Android and iOS |
| `smf_apple_sign_in` | `apple_sign_in`, Sign in with Apple on iOS |
| `smf_sign_in` | `sign_in`, the screens of sign-in and of the account |
| `smf_dio` | `dio`, REST requests with dio |
| `smf_revenuecat` | `revenuecat`, premium access sold with RevenueCat |
| `smf_paywall` | `paywall`, the paywall and the screen of the subscription |
| `smf_admob` | `admob`, ads of Google AdMob with the consent of its User Messaging Platform |
| `smf_in_app_review` | `in_app_review`, the review dialog of the App Store and Google Play |
| `smf_email_feedback` | `email_feedback`, feedback by email from the mail app of the device |
| `smf_firebase_remote_config` | `firebase_remote_config`, remote config with Firebase Remote Config |
| `smf_update_required` | `update_required`, the screen "Update required" for a version below the lowest one in remote config |
| `smf_github_actions` | `github_actions`, CI on GitHub Actions |

`smf_contribution_engine` is not a module: it patches existing Dart files, and the modules do not use it.

`smf create` puts what the modules generate into an app, so you never add these packages to an app yourself. See the [modules](https://doc.saymyframe.com/modules) in the documentation.
