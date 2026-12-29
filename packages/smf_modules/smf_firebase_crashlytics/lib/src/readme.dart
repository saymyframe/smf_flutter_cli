import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_firebase_core/smf_firebase_core.dart';
import 'package:smf_firebase_crashlytics/src/crashlytics_phase.dart';

/// The heading of the section of the module in the README of the app.
const readmeHeading = 'Crashlytics';

/// The section of the module in the README of the app, after the section of
/// firebase_core, which tells how to configure a flavor: the build phase for
/// Crashlytics that flutterfire adds, what a build in CI may lose, what an app
/// needs that an older flutterfire configured, the script that fixes the phase
/// after each flavor, and what a flavor that is not configured fails with on
/// macOS.
const readmeSection = '''
The app reports its errors to [Firebase Crashlytics](https://firebase.google.com/docs/crashlytics) through `firebase_crashlytics` once Firebase is configured. On macOS, `${FirebaseCoreModule.configureScript}` has flutterfire add a build phase to the Xcode project that uploads the debug symbols of the app with the upload script of Crashlytics.

The build only checks the settings of that upload: the upload itself runs in the background, and its errors are not in the output of the build. A machine of CI may stop it at the end of the job. So after the first release from CI, look in the Firebase console, in the tab **dSYMs** of Crashlytics, whether debug symbols are missing. If they are, download the archive of that build while your host still has it, unpack it until you have `Runner.xcarchive`, make a zip file of `Runner.xcarchive/dSYMs`, and [upload the file in that tab](https://firebase.google.com/docs/crashlytics/ios/get-deobfuscated-reports).

An app that an older flutterfire_cli configured keeps the phase of that version, which has a bug: that of 1.4.1 may run while Xcode still writes the debug symbols, which then never reach Crashlytics, without an error, and that of 1.4.0 does not find the upload script where Flutter puts the Swift packages of the app, so with Swift Package Manager `flutter run` and `flutter build ios` fail in it. To get the new phase, activate the flutterfire_cli of the section Firebase and run `dart ${FirebaseCoreModule.configureScript} <flavor> --project=<id>` again on a Mac, then commit `${AppEntryRole.xcodeProjectFile}`. One flavor is enough, since all of them share the phase. The script warns as long as the phase is that of an older version.

`flutter build ipa` needs one more change on macOS. The phase looks for the upload script in the build directory of Xcode, which is `build/ios` for `flutter run` and `flutter build ios` but not for the archive of `flutter build ipa`. flutterfire writes the phase again in each of its runs, so `${FirebaseCoreModule.configureScript}` ends each flavor with `$crashlyticsPhaseFixScript`, which points the phase at `build/ios/SourcePackages`. After running `flutterfire configure` yourself on macOS, run that script in the directory of the app:

```bash
$crashlyticsPhaseFixCommand
```

The phase looks up the build configuration in `firebase.json`. So on macOS, once one flavor is configured, a build of a flavor that is not fails in the phase with `FirebaseJsonException: Please run "flutterfire configure"`. Run `dart ${FirebaseCoreModule.configureScript} <flavor> --project=<id>` for that flavor.
''';
