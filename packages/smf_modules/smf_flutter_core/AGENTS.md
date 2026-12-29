# smf_flutter_core

The guide of the module `flutter_core` for AI coding agents. What holds for every package is in the [root guide](../../../AGENTS.md).

It provides the app entry role and uses the router role and the localization role. The contract of each, with its tests in running apps: [app entry](../../smf_contracts/doc/roles/app_entry.md), [router](../../smf_contracts/doc/roles/router.md), [localization](../../smf_contracts/doc/roles/localization.md).

## The module

| Package | Module (`-m`) | What it is |
| --- | --- | --- |
| `smf_flutter_core` | `flutter_core` | Provides the app entry, which every app has exactly one of (`FlutterCoreModule`, bricks `bricks/flutter_core` and `bricks/flutter_core_fallback`). Its projects have the three native flavors of the role as plain text, and run the checks of a build for a store of `prod` at the end of the Gradle file of the app and in `ios/Runner/store_checks.sh`, which the first build phase of the Runner target runs. The Gradle file signs the release builds of `prod` with the upload key that `android/key.properties` names. `signingConfig` stands in `defaultConfig`, the debug key, and in `prod`, the upload key when there is one, and nowhere in `buildTypes`: that of a build type would win over that of the flavor. `test/native_projects_test.dart` checks this. Its fallback start screen names the app and tells its developer where the first screen goes. Only an app that no route starts has the screen (`RouterRole.noStartRoute`). The second brick holds the screen and its widget test, and the module gives the localization role the two texts of the screen under the same condition. Its checks of the machine (`lib/src/flutter_bugs.dart`) read the version of Flutter with `flutter --version --machine`, once in a run, and warn without stopping, also with `--strict`, of a Flutter 3.44 that is known to break the builds of its projects: before 3.44.5, the second release build for Android ships the Dart code of the first, and, on a Mac whose `xcodebuild -version` is Xcode 27 or later, before 3.44.8 the builds for the iOS simulator fail at `lipo -verify_arch`. |
