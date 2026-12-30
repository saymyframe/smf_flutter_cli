import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_firebase_core/src/configure.dart';
import 'package:smf_firebase_core/src/readme.dart';

/// The name of the flavor whose builds go to a store.
final String _flavor = AppEntryRole.releaseFlavor.name;

/// The command that configures Firebase for that flavor.
final String _command = configureCommandOf(AppEntryRole.releaseFlavor);

/// What the placeholder of the options of that flavor says on Android, and only
/// the placeholder: flutterfire writes the options in place of it.
final String androidPlaceholderError = _placeholderErrorOn('android');

/// What the placeholder of the options of that flavor says on iOS, as
/// [androidPlaceholderError] on Android.
final String iosPlaceholderError = _placeholderErrorOn('ios');

String _placeholderErrorOn(String platform) =>
    'is not configured for the flavor $_flavor on $platform';

/// The check of an app bundle for Google Play: it stops while
/// `google-services.json` of the flavor for a release is missing, a file that
/// only [configureScriptPath] has flutterfire write, or while the options of
/// the flavor, without which the app stops at its start, are still those of
/// the placeholder ([androidPlaceholderError]).
///
/// flutterfire writes the options last, after the file and the Gradle files,
/// so a run that fails in between leaves the file without them. So does a
/// commit of the file alone, in a checkout such as that of CI. A file of the
/// options that is not there is for the compiler to report, if the app still
/// reads it.
///
/// Gradle runs the check while it configures the app, so before any task. Once
/// one flavor is configured, the app has the Google services plugin, whose
/// task stops for want of `google-services.json`, but names no script. Before
/// that, the app has no such plugin, and nothing else stops the build.
final String androidStoreCheck = '''
    // Firebase: only $configureScriptPath writes the file, for $_flavor, and
    // then the options, in place of an error that says that there are none.
    if (!file("src/$_flavor/google-services.json").exists() ||
        file("../../lib/firebase_options_$_flavor.dart").run { exists() && readText().contains("$androidPlaceholderError") }) {
        throw GradleException("Firebase is not configured for $_flavor on Android: android/app/src/$_flavor/google-services.json is missing, or lib/firebase_options_$_flavor.dart has no options for Android. Run $_command and commit what it writes: see the section $readmeHeading of README.md.")
    }''';

/// The `Info.plist` of the app, as the Xcode project names it.
final String _infoPlist = AppEntryRole.infoPlistFile.replaceFirst('ios/', '');

/// The check of an archive for the App Store: it stops while
/// `GoogleService-Info.plist` of the flavor for a release is missing, while the
/// options of the flavor are still those of the placeholder
/// ([iosPlaceholderError]), for the reasons of [androidStoreCheck], or while
/// the file is for an iOS app with another bundle id than that of the flavor in
/// the Xcode project.
///
/// Only a Mac writes the file: elsewhere [configureScriptPath] writes the
/// options, with which the app starts, but not the file, which a service may
/// need, such as one that reads the id of its client there.
///
/// The id of the flavor is that of the app in the build configuration of the
/// archive, the one with [AppEntryRole.infoPlistFile]; the target of the tests
/// has another. Xcode writes the name of a configuration after its settings,
/// so the check keeps those that it needs until the name comes. It compares
/// only an id that the project has as text: one with a build setting in it,
/// such as `$(APP_ID)`, or from an `.xcconfig` file is known to Xcode alone,
/// and such an app may be ready. It uses tools that Linux has too, since the
/// checks also run there (see [AppEntryRole.iosStoreChecks]).
final String iosStoreCheck = '''
  # Firebase: only $configureScriptPath writes the file, for $_flavor, and
  # on a Mac alone. It has the bundle id of the Firebase app of $_flavor.
  firebase_plist="\$SRCROOT/flavors/$_flavor/GoogleService-Info.plist"
  if [ ! -f "\$firebase_plist" ]; then
    echo "error: Firebase is not configured for $_flavor on iOS: ios/flavors/$_flavor/GoogleService-Info.plist is missing. Run $_command on a Mac, since no other system writes that file, and commit what it writes: see the section $readmeHeading of README.md."
    exit 1
  fi
  # flutterfire writes the options last, in place of an error that says that
  # there are none.
  firebase_options="\$SRCROOT/../lib/firebase_options_$_flavor.dart"
  if [ -f "\$firebase_options" ] && grep -qF "$iosPlaceholderError" "\$firebase_options"; then
    echo "error: Firebase is not configured for $_flavor on iOS: lib/firebase_options_$_flavor.dart has no options for iOS. Run $_command on a Mac, and commit what it writes: see the section $readmeHeading of README.md."
    exit 1
  fi
  firebase_id=\$(tr -d '[:space:]' < "\$firebase_plist" |
    sed -n 's|.*<key>BUNDLE_ID</key><string>\\([^<]*\\)</string>.*|\\1|p')
  # The id of the app. It stays empty, and is not compared, when only Xcode can
  # tell it: from a build setting such as \$(APP_ID) or an .xcconfig file.
  firebase_app_id=\$(sed -n '
      /isa = XCBuildConfiguration;/h
      \\|INFOPLIST_FILE = "\\{0,1\\}$_infoPlist"\\{0,1\\};|H
      /PRODUCT_BUNDLE_IDENTIFIER = /H
      /name = "${AppEntryRole.iosStoreBuildConfiguration}";/{
        g
        /INFOPLIST_FILE/!d
        s/.*PRODUCT_BUNDLE_IDENTIFIER = "\\{0,1\\}\\([^\$";]*\\)"\\{0,1\\};.*/\\1/p
      }' "\$SRCROOT/Runner.xcodeproj/project.pbxproj")
  if [ -n "\$firebase_app_id" ] && [ "\$firebase_app_id" != "\$firebase_id" ]; then
    echo "error: ios/flavors/$_flavor/GoogleService-Info.plist is for the bundle id \\"\$firebase_id\\", which is not that of $_flavor in the Xcode project. Write the id of the Xcode project for $_flavor at the top of $configureScriptPath too, run $_command on a Mac, and commit what changed: see the section $readmeHeading of README.md."
    exit 1
  fi''';
