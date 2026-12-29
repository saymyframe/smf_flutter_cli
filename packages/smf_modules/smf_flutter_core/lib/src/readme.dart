/// The section of the README of the app on where its flavors are in the
/// native projects, for a developer who renames, adds or removes one.
const flavorProjectsSection = '''
In the native projects, each flavor is in two places, so change both when you rename, add or remove one:

- Android: `productFlavors` in `android/app/build.gradle.kts`, with its id suffix and its name on the device.
- iOS: `ios/Runner.xcodeproj/xcshareddata/xcschemes/<flavor>.xcscheme`, and the build configurations `Debug-<flavor>`, `Profile-<flavor>` and `Release-<flavor>` in each configuration list of `ios/Runner.xcodeproj/project.pbxproj`. The name of a flavor has no hyphen, since Flutter splits the name of a configuration on it.

A build for a store of `prod` first runs checks, which stop it while the app is not ready to ship, and so names `prod` in three more places. Two are in the block at the end of `android/app/build.gradle.kts`: `bundleProdRelease`, the app bundle for Google Play, and `getByName("prod")`, the flavor whose id it checks. The third is `Release-prod`, the configuration of an archive for the App Store, in `ios/Runner/store_checks.sh`. A release APK and an archive that Xcode does not sign run no check.

`productFlavors` also gives `prod` alone the upload key, which signs what goes to Google Play. Every other flavor, and `prod` until you have such a key, takes the debug key from `defaultConfig`. The section "Signing" tells more.

In Xcode, select the scheme of a flavor, not `Runner`. The scheme of a flavor builds that flavor, with its id, its name and its `appFlavor`. `Runner` builds the id and the name of `prod`, and takes `appFlavor` from `ios/Flutter/Generated.xcconfig`, which has one only after a `flutter` command that builds or runs the iOS app with a flavor. `flutter build ios --config-only --flavor <flavor>` gives that file a flavor.''';
