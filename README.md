[![pub package](https://img.shields.io/pub/v/smf_flutter_cli.svg)](https://pub.dev/packages/smf_flutter_cli)
[![Quality Gate Status](https://sonarcloud.io/api/project_badges/measure?project=saymyframe_smf_flutter_cli&metric=alert_status)](https://sonarcloud.io/summary/new_code?id=saymyframe_smf_flutter_cli)
[![Coverage](https://sonarcloud.io/api/project_badges/measure?project=saymyframe_smf_flutter_cli&metric=coverage)](https://sonarcloud.io/component_measures?id=saymyframe_smf_flutter_cli&metric=coverage)
[![license](https://img.shields.io/badge/license-Apache%202.0-blue.svg)](LICENSE)
[![Join us on Discord](https://img.shields.io/badge/Join%20us-Discord-5865F2?logo=discord&logoColor=white)](https://saymyframe.com/discord)

# SMF Flutter CLI

<!-- github.com/saymyframe shows the blocks between the profile-sync markers too: a workflow of saymyframe/.github copies them into its profile/README.md once a day. Keep their links absolute. -->

<!-- profile-sync:intro:start -->

Say My Frame (SMF) generates Flutter apps from independent modules. You pick what the app needs, such as a router, tabs at the bottom, sign-in, dependency injection, a state manager, Firebase or a start screen, and `smf create` generates a Flutter project in which these parts already work together. The project does not depend on SMF at run time, so its code is yours from the first commit.

![smf create in a terminal: it asks for the app name and the modules, among them the paywall, the screen that asks for an update, Google sign-in, Sign in with Apple, the onboarding, the notifications, the REST client, feedback by email, the app icon, the splash screen and GitHub Actions, adds the modules that the chosen ones need, such as go_router, the settings screen, Firebase Authentication, RevenueCat, remote config and the review dialog of the stores, asks who may use the app without an account, makes the app icon and the splash screen, and generates a Flutter app with an onboarding, a start screen, sign-in with email, Google and Apple, a paywall, a screen that asks for an update, tabs at the bottom, a theme, two languages, notifications, feedback by email, get_it, BLoC, dio and a CI workflow](https://doc.saymyframe.com/demo/0.12/smf_create.gif)

With the modules `onboarding`, `sign_in`, `google_sign_in`, `apple_sign_in`, `paywall`, `home`, `bottom_tabs`, `material_theme`, `gen_l10n` and `local_notifications`, the app opens on an onboarding that asks how the user heard about the app, asks for the permission to show notifications and offers premium access, and then asks the user to sign in with Google, with Apple on iOS or with an email address. It has a start screen, an account screen, a paywall with the plans of a RevenueCat offering, a settings screen with the subscription, a theme mode, a language and the notifications, and a light and a dark theme:

![The app that smf create generates, on a phone: the sign-in with Google, Apple and an email address, the start screen, the settings with Rate the app and Write to us, and the paywall in the dark theme and in Ukrainian](https://doc.saymyframe.com/demo/0.11/app_look.png)

`sign_in` needs a Firebase project for its accounts, and `paywall` a RevenueCat project for its plans. The other modules of this app need neither.

SMF generates apps for Flutter 3.44 or newer and Dart 3.12 or newer. It is tested on macOS, Linux and Windows.

The documentation is at [doc.saymyframe.com](https://doc.saymyframe.com).

<!-- profile-sync:intro:end -->

## Install

```bash
dart pub global activate smf_flutter_cli
smf --version
```

`smf create` uses the Flutter SDK of the `flutter` on your `PATH`.

## Create an app

In a terminal, `smf create` asks for what the command line does not give: the name of the app, its organization and its modules. Enter keeps the start screen `home`, which is selected already, and takes the first module of a role that takes one:

```bash
smf create
```

With the modules on the command line and `--no-input`, it asks nothing:

```bash
smf create my_app --org com.example -m home,bottom_tabs,get_it,bloc --no-input
```

`smf create` adds the modules that the chosen ones need, such as `go_router` for the start screen of `home`. The main options:

| Option | What it does |
| --- | --- |
| `-m`, `--modules` | The modules, separated by commas. The modules of every `-m` add up. |
| `--org` | The organization in reverse domain notation, `com.example` by default. It becomes a part of the id of the app, and no store takes an app under `com.example`, so name your own for an app that you will release. |
| `-o`, `--output` | The directory in which the app's directory is created. |
| `--no-input` | Ask nothing; everything comes from the options. |
| `--explain` | Print what would be generated and whether the machine is ready, then stop. It makes no choices, so `--strict` does not stop it on a warning that only a choice reports, such as an app without a route to start on. |
| `--strict` | Stop instead of leaving out a module that cannot work in the app, and stop on a warning about what the app is made of, such as a destination that no main navigation leads to. |
| `--skip-external-setup` | Never install tools, log in or configure external services. |
| `--on-conflict` | What to do when the app's directory exists and is not empty: `prompt`, `replace`, `copy` or `cancel`. |
| `--start` | The full path of the screen the app starts on, such as `/home`. |
| `--locales` | The languages of the app among those that the texts of its modules are in, such as `en,uk`. All of them by default. |
| `--auth-mode` | Who may use the app without an account: nobody (`required`, the default), everyone (`guest`), or everyone as an anonymous user (`anonymous`). |
| `--analytics-collection` | Whether the app collects analytics from its first start (`on`, the default), or nothing until its code turns collection on, for example once the user has agreed (`off`). |

Every other option with a value is given once: a second value, even the same one, is a wrong command line. A flag given twice takes the last.

`smf create` exits with 0 on success, 1 when generation failed, 64 for a wrong command line, 70 for an unexpected error and 130 when you cancel it. The [reference of `smf create`](https://doc.saymyframe.com/guides/smf-create) has the details.

Every app has the native flavors `dev`, `staging` and `prod`, which install next to each other on a device. `flutter run` builds `dev`, and a build for a store names its flavor, as in `flutter build appbundle --flavor prod`. That build needs an upload key of yours, and the section "Signing" of the README of the app has the command that makes it. See [Flavors](https://doc.saymyframe.com/guides/flavors).

## Modules

<!-- profile-sync:modules:start -->

| Module | What it adds to the app |
| --- | --- |
| [`flutter_core`](https://doc.saymyframe.com/modules/flutter-core) | The Flutter project for Android and iOS, `main()`, the start-up, the root widget, and the screen that an app shows while it has no screen to start on. Every app has it. |
| [`go_router`](https://doc.saymyframe.com/modules/go-router) | Routes and a typed navigation facade, with go_router. |
| [`bottom_tabs`](https://doc.saymyframe.com/modules/bottom-tabs) | The main navigation as tabs in a bar at the bottom. |
| [`home`](https://doc.saymyframe.com/modules/home) | A start screen that welcomes the developer of the app, with the name of the app and the next steps. |
| [`settings`](https://doc.saymyframe.com/modules/settings) | A settings screen with the settings of the modules of the app in one group, a row for each. |
| [`onboarding`](https://doc.saymyframe.com/modules/onboarding) | An onboarding that a new user goes through on the first launch, before every other screen. It asks a question whose answer the app remembers, and you can add your own. Other modules can add steps to it, such as a page that asks for the permission to show notifications. |
| [`material_theme`](https://doc.saymyframe.com/modules/material-theme) | A light and a dark Material 3 theme with a palette and a bundled font, and the theme mode that the user selects, which the app remembers. |
| [`launcher_icons`](https://doc.saymyframe.com/modules/launcher-icons) | The app icon on iOS and Android, an adaptive icon with a themed variant on Android, made with flutter_launcher_icons from two images in the app that you replace. |
| [`native_splash`](https://doc.saymyframe.com/modules/native-splash) | A splash screen for the light and the dark mode, made with flutter_native_splash from two images in the app that you replace. |
| [`bloc`](https://doc.saymyframe.com/modules/bloc) | State management with flutter_bloc. |
| [`riverpod`](https://doc.saymyframe.com/modules/riverpod) | State management with flutter_riverpod. |
| [`gen_l10n`](https://doc.saymyframe.com/modules/gen-l10n) | Localization with gen-l10n of Flutter: the texts of the modules in ARB files, one for each language of the app. |
| [`get_it`](https://doc.saymyframe.com/modules/get-it) | Dependency injection: the services of the modules, registered in get_it. |
| [`event_bus`](https://doc.saymyframe.com/modules/event-bus) | Events between parts of the app that do not know each other, with event_bus. |
| [`shared_preferences`](https://doc.saymyframe.com/modules/shared-preferences) | The settings of the app that are no secret, such as the theme mode, remembered between its launches with shared_preferences. |
| [`dart_define`](https://doc.saymyframe.com/modules/dart-define) | The values that you fill in after generation, such as the public key of a service, in `.env`, which the app reads with `--dart-define-from-file`. |
| [`local_notifications`](https://doc.saymyframe.com/modules/local-notifications) | Notifications with flutter_local_notifications: a notification now or at about a time to come, the permission to show them, and the taps on them. |
| [`firebase_core`](https://doc.saymyframe.com/modules/firebase-core) | Firebase for each flavor, set up with the script `tool/configure_firebase.dart` of the app after generation. |
| [`firebase_crashlytics`](https://doc.saymyframe.com/modules/firebase-crashlytics) | Crash reporting with Firebase Crashlytics. |
| [`sentry`](https://doc.saymyframe.com/modules/sentry) | Crash reporting with Sentry: the errors of the app and its native crashes, with the flavor of the build as the environment, and the DSN in `.env`. |
| [`firebase_analytics`](https://doc.saymyframe.com/modules/firebase-analytics) | Analytics with Firebase Analytics and, with a router, a screen view for each screen the user sees. |
| [`posthog`](https://doc.saymyframe.com/modules/posthog) | Analytics with PostHog: the events of the app with the flavor of the build and, with a router, a screen event for each screen the user sees. The project token and the host go into `.env`. |
| [`firebase_messaging`](https://doc.saymyframe.com/modules/firebase-messaging) | Push messages with Firebase Cloud Messaging: the address of the device for a backend, the messages that arrive and the taps on them. |
| [`firebase_auth`](https://doc.saymyframe.com/modules/firebase-auth) | Sign-in with Firebase Authentication: an email address and a password, or an anonymous user. The sign-in methods are enabled in the Firebase project after generation. |
| [`google_sign_in`](https://doc.saymyframe.com/modules/google-sign-in) | Google sign-in on Android and iOS, a way to sign in next to email for the provider of sign-in, such as `firebase_auth`. |
| [`apple_sign_in`](https://doc.saymyframe.com/modules/apple-sign-in) | Sign in with Apple on iOS, a way to sign in next to email for the provider of sign-in, such as `firebase_auth`. |
| [`sign_in`](https://doc.saymyframe.com/modules/sign-in) | Screens of sign-in, sign-up and password reset with an email address and a password, with a button for each way to sign in of the app, and the screen of the account with its entry on the settings screen, with BLoC or with Riverpod. |
| [`dio`](https://doc.saymyframe.com/modules/dio) | A REST client with dio: a path joins the address in `.env`, a call fails only with a reason of a closed set, the token of the user goes only to that address, and `GET` and `HEAD` repeat by themselves. |
| [`revenuecat`](https://doc.saymyframe.com/modules/revenuecat) | Purchases with RevenueCat: premium access that the user buys with a plan of the default offering, and restores. |
| [`paywall`](https://doc.saymyframe.com/modules/paywall) | A paywall in three looks, which remote config can switch, that sells premium access with the plans of the purchases of the app, the screen of the subscription with its row on the settings screen, and a step of the onboarding, with BLoC or with Riverpod. |
| [`admob`](https://doc.saymyframe.com/modules/admob) | Ads of Google AdMob: a banner at the bottom of the main navigation and interstitial ads at the natural breaks of the app, once the user answered Google's consent form, none for a user with premium access, and "Privacy" on the settings screen. Test ads in every build but a release of `prod`. |
| [`in_app_review`](https://doc.saymyframe.com/modules/in-app-review) | The review dialog of the App Store and Google Play wherever the code of the app asks for it and a review is due, and the entry "Rate the app" on the settings screen, which opens the page of the app in its store. |
| [`email_feedback`](https://doc.saymyframe.com/modules/email-feedback) | "Write to us" on the settings screen: a new mail to you in the mail app of the device, with the version of the app and the device, and a sheet with the address to copy where no mail app opens it. |
| [`firebase_remote_config`](https://doc.saymyframe.com/modules/firebase-remote-config) | Remote config with Firebase Remote Config: values that the Firebase project changes without a new version of the app, each with a default of the app. The start of the app never waits for a fetch, and a value that you publish reaches the app while it runs. |
| [`update_required`](https://doc.saymyframe.com/modules/update-required) | The screen "Update required" in place of the app while its version is below the lowest version in remote config, with a button to its store page. It offers no way into the app until the user has opened the store, and then lets the user in for this launch, so a version set too early locks nobody out. |
| [`github_actions`](https://doc.saymyframe.com/modules/github-actions) | CI on GitHub Actions: the format check, `flutter analyze` and `flutter test` on each push, and from the Actions tab a release APK for an environment, or a release to the internal track of Google Play, to TestFlight or to both. |

A module knows only the modules it depends on. A screen needs *a* router, not go_router, and analytics follows the screens of whichever router the app has. SMF calls these shared parts roles: a module that needs a role works with every module that provides it, and CI generates apps from many combinations of modules and checks each with `flutter analyze`. You can also write modules of your own; see [Extending SMF](https://doc.saymyframe.com/extending).

<!-- profile-sync:modules:end -->

## Contributing

The repository is a Dart workspace managed with Melos, with a package for the module model (`smf_contracts`), the generation pipeline (`smf_pipeline`), each module and the CLI. How it is organized, how its generated apps are tested and what its CI runs is at [doc.saymyframe.com/contributing](https://doc.saymyframe.com/contributing), and how to write a module at [doc.saymyframe.com/extending](https://doc.saymyframe.com/extending). [CONTRIBUTING.md](CONTRIBUTING.md) describes how to set it up and run its checks, and [AGENTS.md](AGENTS.md) has its layout and rules in the form for coding agents.

## Support

- Discord: [saymyframe.com/discord](https://saymyframe.com/discord)
- Issues: [GitHub Issues](https://github.com/saymyframe/smf_flutter_cli/issues)
- Email: support@saymyframe.com

## License

Apache License 2.0; see [LICENSE](LICENSE). "Say My Frame" and "SMF Flutter CLI" are trademarks; see [TRADEMARKS.md](TRADEMARKS.md).
