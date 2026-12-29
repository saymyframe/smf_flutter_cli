import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_firebase_core/src/configure.dart';
import 'package:smf_firebase_core/src/readme.dart';

/// The name of the flavor whose builds go to a store.
final String _flavor = AppEntryRole.releaseFlavor.name;

/// The command that configures Firebase for that flavor.
final String _command = configureCommandOf(AppEntryRole.releaseFlavor);

/// What the placeholder of the options of that flavor says on Android, and only
/// the placeholder: flutterfire writes the options in place of it.
final String androidPlaceholderError =
    'is not configured for the flavor $_flavor on android';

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

/// The check of an archive for the App Store: it stops while
/// `GoogleService-Info.plist` of the flavor for a release is missing, or is
/// for an iOS app with another bundle id than that of the flavor in the Xcode
/// project.
///
/// Only a Mac writes the file: elsewhere [configureScriptPath] writes the
/// options, with which the app starts, but not the file, which a service may
/// need, such as one that reads the id of its client there.
///
/// The ids of the flavor are those of the targets in the build configuration
/// of the archive. Xcode writes the name of a configuration after its
/// settings, so the check keeps the last id that it read until the name comes.
/// It uses tools that Linux has too, since the checks also run there (see
/// [AppEntryRole.iosStoreChecks]).
final String iosStoreCheck = '''
  # Firebase: only $configureScriptPath writes the file, for $_flavor, and
  # on a Mac alone. It has the bundle id of the Firebase app of $_flavor.
  firebase_plist="\$SRCROOT/flavors/$_flavor/GoogleService-Info.plist"
  if [ ! -f "\$firebase_plist" ]; then
    echo "error: Firebase is not configured for $_flavor on iOS: ios/flavors/$_flavor/GoogleService-Info.plist is missing. Run $_command on a Mac, since no other system writes that file, and commit it: see the section $readmeHeading of README.md."
    exit 1
  fi
  firebase_id=\$(tr -d '[:space:]' < "\$firebase_plist" |
    sed -n 's|.*<key>BUNDLE_ID</key><string>\\([^<]*\\)</string>.*|\\1|p')
  if ! sed -n '
      /isa = XCBuildConfiguration;/h
      /PRODUCT_BUNDLE_IDENTIFIER = /h
      /name = "${AppEntryRole.iosStoreBuildConfiguration}";/{g;p;}' "\$SRCROOT/Runner.xcodeproj/project.pbxproj" |
    tr -d '[:blank:]"' | grep -qxF "PRODUCT_BUNDLE_IDENTIFIER=\$firebase_id;"; then
    echo "error: ios/flavors/$_flavor/GoogleService-Info.plist is for the bundle id \\"\$firebase_id\\", which is not that of $_flavor in the Xcode project. Write the id of the Xcode project for $_flavor at the top of $configureScriptPath too, and run $_command on a Mac: see the section $readmeHeading of README.md."
    exit 1
  fi''';
