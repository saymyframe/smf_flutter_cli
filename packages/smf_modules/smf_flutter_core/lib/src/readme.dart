/// The section of the README of the app on where its flavors are in the
/// native projects, for a developer who renames, adds or removes one.
const flavorProjectsSection = '''
In the native projects, each flavor is in two places, so change both when you rename, add or remove one:

- Android: `productFlavors` in `android/app/build.gradle.kts`, with its id suffix and its name on the device.
- iOS: `ios/Runner.xcodeproj/xcshareddata/xcschemes/<flavor>.xcscheme`, and the build configurations `Debug-<flavor>`, `Profile-<flavor>` and `Release-<flavor>` in each configuration list of `ios/Runner.xcodeproj/project.pbxproj`. The name of a flavor has no hyphen, since Flutter splits the name of a configuration on it.

A build for a store of `prod` first runs the checks that modules add, which stop it while the app is not ready to ship, and so names `prod` in two more places: `bundleProdRelease`, the app bundle for Google Play, at the end of `android/app/build.gradle.kts`, and `Release-prod`, the configuration of an archive for the App Store, in `ios/Runner/store_checks.sh`. A release APK and an archive that Xcode does not sign run no check.

In Xcode, select the scheme of a flavor, not `Runner`. The scheme of a flavor builds that flavor, with its id, its name and its `appFlavor`. `Runner` builds the id and the name of `prod`, and takes `appFlavor` from `ios/Flutter/Generated.xcconfig`, which has one only after a `flutter` command that builds or runs the iOS app with a flavor. `flutter build ios --config-only --flavor <flavor>` gives that file a flavor.

On Android, a release build is signed with the debug key until `android/app/build.gradle.kts` has a signing config of yours, and a store refuses such a build. [Sign the app](https://docs.flutter.dev/deployment/android#sign-the-app) tells how.''';
