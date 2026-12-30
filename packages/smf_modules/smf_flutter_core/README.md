# smf_flutter_core

The SMF module that creates the Flutter app every SMF app starts from. It provides the app entry role of SMF, which every app has exactly one provider of:

- the Android and iOS projects of `flutter create`, with the flavors `dev`, `staging` and `prod` as plain text, which install next to each other on a device;
- the signing of a release for Google Play: the Android project signs the release builds of `prod` with your upload key, once `android/key.properties` names it, and an app bundle of `prod` without one stops before anything compiles, with what to do;
- `lib/main.dart`, whose `main()` awaits `bootstrap()` and runs the root widget inside the wrappers of other modules, or, when `bootstrap()` throws, shows the screen of a failed start instead;
- `lib/bootstrap.dart`, where modules put their start-up code, phase by phase;
- `lib/app.dart`, the root `MaterialApp`, which becomes `MaterialApp.router` when the app has a router;
- the fallback start screen with a widget test, which only an app that no route starts gets;
- `pubspec.yaml` with the dependencies of all modules, and `analysis_options.yaml`, which leaves `build/` out of the analysis.

The fallback start screen is for the developer of the app, who sees it until the app has a screen to start on. It shows a cell with a symbol and a number, both made from the name of the app. Below the cell are the name of the app, a hint that the app has no start screen yet, and the path of the file of the screen. A tap on the path copies it. An app with a feature whose route can start the app gets neither the screen nor its test nor its texts.

The hint and the word that the screen says after a copy are in English and in Ukrainian. With a module for the languages of the app, such as `gen_l10n`, the screen reads them from the texts of the app. Without one they are in English.

The app runs on iOS 15 or newer. For iOS builds with Xcode 27, use Flutter 3.47 or newer: Flutter 3.44 builds for the simulator only from 3.44.8 on, and keeps a plugin that installs with CocoaPods at the iOS version that the plugin asks for, which Xcode 27 refuses below 15. See [troubleshooting](https://doc.saymyframe.com/guides/troubleshooting#ios-builds-with-xcode-27).

## Use with the SMF CLI

Every app needs a module that provides the app entry role. While this is the only one, `smf create` adds it to every app by itself.

You don't add this package to an app yourself: `smf create` of the [SMF CLI](https://pub.dev/packages/smf_flutter_cli) puts what the module generates into the app.

SMF generates apps for Flutter 3.44 or newer and Dart 3.12 or newer. It is tested on macOS, Linux and Windows.

## Known bugs of Flutter 3.44

Two bugs of early patch releases of Flutter 3.44 break the builds of the app. Before it generates the app, `smf create` reads the version of its `flutter`, and on a Mac with an affected Flutter the version of Xcode (`xcodebuild -version`). It warns of each bug that the machine has and goes on, also with `--strict`. `--explain` lists the two checks under `Machine`.

- **Flutter 3.44.0 to 3.44.4.** A second release build for Android, such as `flutter build apk --release`, of an app with flavors, which every SMF app is, ships the `libapp.so` of the first build: its Dart code and its values of `.env`. Update Flutter to 3.44.5 or later, or run `flutter clean` before each release build. Flutter fixed it in [flutter/flutter#188119](https://github.com/flutter/flutter/pull/188119), and 3.44.5 has the fix ([flutter/flutter#188516](https://github.com/flutter/flutter/pull/188516)).
- **Flutter 3.44.0 to 3.44.7 with Xcode 27 or later.** `flutter build ios --simulator`, and every debug build for the simulator, stop at `lipo -verify_arch arm64 x86_64` with "requires exactly one input file". Update Flutter to 3.44.8 or later. Flutter fixed it in [flutter/flutter#188625](https://github.com/flutter/flutter/pull/188625), and 3.44.8 has the fix ([flutter/flutter#189792](https://github.com/flutter/flutter/pull/189792)).

A pre-release counts by its three numbers: `3.44.3-0.0.pre-12`, a commit of the stable branch after 3.44.2, counts as 3.44.3.

## Updating the Flutter template

The files in `bricks/flutter_core/__brick__` are those that `flutter create --platforms=android,ios --org com.example --no-pub my_app` writes with Flutter 3.44.9, with these changes:

- The names and ids come from the app. `CFBundleName` is its name in Pascal case. The Android namespace, application id and Kotlin package path, and the iOS bundle id are variables of the brick.
- `android:label` is the placeholder `${appName}` and `CFBundleDisplayName` is `$(APP_DISPLAY_NAME)`, so each flavor has a name of its own on the device, the name of the app in title case with `Dev` or `Staging` after it, and without either for `prod`.
- The Gradle file of the app has `flavorDimensions` and `productFlavors` after `defaultConfig`, with the id suffix and the name of each flavor.
- The Gradle file of the app reads the upload key from `android/key.properties`, with two imports at its top, and has `signingConfigs` before `productFlavors`. `defaultConfig` signs with the debug key and `prod` with the upload key. The `buildTypes` block, whose debug key for `release` would win over the key of the flavor, is gone with its TODO.
- The Gradle file of the app ends with the checks of a build for Google Play, and `ios/Runner/store_checks.sh`, which the first build phase of the Runner target runs, holds those of an archive for the App Store.
- `project.pbxproj` has the setting `APP_DISPLAY_NAME` on the three plain configurations of the Runner target, and nine more build configurations in each of its three configuration lists. They are copies of the plain ones, whose object ids start with `F1A5`, unlike those of `flutter create`.
- `xcshareddata/xcschemes/` has a scheme for each flavor, a copy of `Runner.xcscheme` with the names of the configurations replaced, including its pre-action.
- `IPHONEOS_DEPLOYMENT_TARGET`, in each build configuration of `project.pbxproj`, is the tag of the minimum iOS version, and the project has no `DEVELOPMENT_TEAM`.
- The Android manifest, `Info.plist` and the Gradle files hold the tags of the native sockets of the app entry role, each alone on its line. The Gradle file of the app has a `dependencies` block for the dependencies of the modules, before the checks of a build for Google Play. `flutter create` does not write that block, and it stays empty when no module adds one. The file also has the two tags of core library desugaring, the switch in `compileOptions` and the library in `dependencies`. A tag that gets nothing leaves no line, so an app without a module that needs desugaring has the `compileOptions` of `flutter create`.
- The `.gitignore` at the root of the app ends with the tag of the patterns that the modules keep out of git, on a line of its own. A tag that gets nothing leaves no line, so an app without such a pattern has the `.gitignore` of `flutter create`.
- `ios/Runner/AppDelegate.swift` holds two tags. The tag of the code that runs before the launch of the app finishes is in `application(_:didFinishLaunchingWithOptions:)`, before `return super.application(...)`. The tag of the code that needs the engine of the app, such as a method channel, is in `didInitializeImplicitFlutterEngine(_:)`, after `GeneratedPluginRegistrant.register(with:)`. Without such code the file is the one of `flutter create`.
- `ios/Runner/Runner.entitlements` belongs to the brick. It holds the tag of the entitlements of the app and is empty when no module adds any. Every build configuration of the Runner target signs with it (`CODE_SIGN_ENTITLEMENTS`), and the Runner group of `project.pbxproj` refers to it, the way Xcode does when it adds a capability.
- The Gradle wrapper takes Gradle 9.5.0, and `settings.gradle.kts` the Android Gradle plugin 9.3.1 and the Kotlin Gradle plugin 2.4.20: those of the template of Flutter 3.50, later than those of Flutter 3.44.9. Flutter 3.50 warns on every build of a project with older ones that their support will soon be dropped, and Flutter 3.44 builds with these too.
- `lib/`, `test/`, `pubspec.yaml`, `README.md` and `analysis_options.yaml` are SMF's own.

`gradlew`, `gradle-wrapper.jar`, `local.properties`, `.idea/` and the `.iml` files are left out: Flutter writes the Gradle wrapper when it builds the app, and the rest belongs to one machine.

To move to a newer Flutter:

1. Run `flutter create` as above with it.
2. Copy every file it writes over those of the brick, but for the files that SMF owns or leaves out. The files to copy include `.metadata`, which names the commit of Flutter, and both `.gitignore` files.
3. Make the changes above again. Bring every setting of a plain build configuration into its flavored copies, and every change of `Runner.xcscheme` into the schemes of the flavors: `test/native_projects_test.dart` names any that differs.
4. Compare `pubspec.yaml` and `analysis_options.yaml` of the new app with the brick's. Their SDK constraint, the version of `flutter_lints` and the lints follow Flutter's template, but no test compares these files. The brick's `analysis_options.yaml` keeps leaving `build/` out.
5. Update the minimum Flutter and iOS versions of `FlutterCoreModule`, and the Flutter of the CI workflow with the SHA-256 of its archive.
6. Bundle the bricks with `melos bootstrap`.

`test/flutter_create_test.dart` takes the flavors out of the brick and compares the rest with the app of `flutter create`, allowing only the changes above, and fails when Flutter asks for a later iOS, Gradle, Android Gradle plugin or Kotlin Gradle plugin than the brick. It runs when `SMF_FLUTTER_CREATE_APP` names that app, as the CI job `Brick of flutter_core` does with the Flutter it pins:

```bash
flutter create --platforms=android,ios --org com.example --no-pub my_app
SMF_FLUTTER_CREATE_APP=$PWD/my_app dart test test/flutter_create_test.dart
```

`test/native_projects_test.dart` holds the brick to the Gradle, the Android Gradle plugin and the Kotlin Gradle plugin that the newest Flutter of the apps builds with without a warning. When a new Flutter warns about one of them, take the versions of its template, once an app with every module builds with them on the oldest Flutter of the apps too, and update the versions of that test.

## Documentation

- [The flutter_core module](https://doc.saymyframe.com/modules/flutter-core)
- [The generated app](https://doc.saymyframe.com/getting-started/generated-app)
