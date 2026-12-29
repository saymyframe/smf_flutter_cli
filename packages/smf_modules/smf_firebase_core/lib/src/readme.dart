import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_firebase_core/src/configure.dart';
import 'package:smf_firebase_core/src/preflight/flutterfire_cli.dart';
import 'package:smf_firebase_core/src/preflight/xcode_project_tools.dart';

/// The heading of the section of the module in the README of the app.
const readmeHeading = 'Firebase';

/// The name of the flavor whose builds go to a store.
final String _release = AppEntryRole.releaseFlavor.name;

/// The section of the module in the README of the app.
final String readmeSection = '''
The app uses [Firebase](https://firebase.google.com/docs/flutter/setup) through `firebase_core`: `bootstrap()` initializes it with `firebaseOptionsOfFlavor` of `lib/firebase_options_of_flavor.dart`, which takes the options of the flavor of the build from `lib/firebase_options_<flavor>.dart`. A flavor may have a Firebase project of its own or share one. Until a flavor is configured, its options are a placeholder, and a build of it stops at start-up with an `UnsupportedError` that gives the command below. A debug build shows that error on the screen of a failed start.

`smf create` offers to configure `${AppEntryRole.defaultFlavor.name}`, and otherwise leaves the command for later. To configure a flavor, or to configure it again, such as for another project or on another machine, run in the directory of the app:

```bash
dart pub global activate flutterfire_cli $flutterfireVersion
firebase login
dart $configureScriptPath staging --project=<id>
```

Use this script rather than `flutterfire configure`, which writes one configuration that every flavor then shares: `ios/Runner/GoogleService-Info.plist` goes into the resources of every flavor, and `android/app/google-services.json` is what the Google services plugin takes for any variant without a file of its own. It registers the Android and iOS apps of the flavor in the project and writes its options, `android/app/src/<flavor>/google-services.json`, `firebase.json` and, on macOS, `ios/flavors/<flavor>/GoogleService-Info.plist`. flutterfire also changes the Gradle files and, on macOS, the Xcode project, so commit every file that the run wrote or changed: once the app is in git, `git status` shows them. Elsewhere the script leaves the Xcode project and that plist as they were, so run it again on a Mac for iOS. There, flutterfire says that it left `GoogleService-Info.plist` in "Copy Bundle Resources" for the build configurations that have no such file of their own, like `Debug`. Ignore it unless you ran `flutterfire configure` yourself, which adds that entry. In a terminal you may leave `--project` out, and flutterfire then asks. Other arguments, such as `--account=<email>`, go to flutterfire. The ids of each flavor are at the top of the script: if you change them in the projects, change them there too.

A new or renamed flavor also goes into `_flavors` at the top of `$configureScriptPath`, with its ids and its Xcode build configurations, and into the `switch` of `lib/firebase_options_of_flavor.dart`, with the import of its options, `lib/firebase_options_<flavor>.dart`, which the script writes when you configure the flavor. If you rename `$_release`, change it in the checks of Firebase for a store too, at the end of `${AppEntryRole.gradleAppFile}` and in `${AppEntryRole.iosStoreChecksFile}`.

Once one flavor is configured, a build of a flavor that is not fails on Android, with `File google-services.json is missing`. On iOS it builds and stops at start-up, unless a build phase that flutterfire adds for a Firebase package fails the build there first.

A build of `$_release` for a store stops before that, with the command to run, until `$_release` is configured: an app bundle for Google Play while `android/app/src/$_release/google-services.json` is missing or `lib/firebase_options_$_release.dart` has no options for Android, and an archive that Xcode signs while `ios/flavors/$_release/GoogleService-Info.plist` is missing or is for another bundle id than that of `$_release` in the Xcode project, or `lib/firebase_options_$_release.dart` has no options for iOS. The script writes the file for iOS only on a Mac. A release APK of `$_release` runs no such check.

In Xcode, select the scheme of a flavor. It builds that flavor, whatever `ios/Flutter/Generated.xcconfig` says. The scheme `Runner` takes the flavor from that file, which has none after a fresh `flutter pub get`, so `appFlavor` is `null` there and `firebaseOptionsOfFlavor` throws an `UnsupportedError`. `flutter build ios --config-only --flavor <flavor>` gives the file a flavor.

The script changes the Xcode project only on macOS, and adds a build phase that runs `flutterfire` from `~/.pub-cache/bin`. So every Mac that builds the app for iOS needs the FlutterFire CLI activated, flutterfire_cli $minimumFlutterfireVersion or a later 1.x; if `dart pub global list` shows one already, skip its activation above. If `smf create` gave the app CI, that CI activates $flutterfireVersion itself before it builds the app for iOS. flutterfire needs the [Firebase CLI](https://firebase.google.com/docs/cli). On macOS it also needs Ruby and its gem xcodeproj $minimumXcodeprojVersion or newer, with which it changes the Xcode project, and the script checks them before it runs flutterfire: install the gem with `gem install xcodeproj`, with a Ruby version manager or, for the Ruby of macOS, with sudo.
''';
