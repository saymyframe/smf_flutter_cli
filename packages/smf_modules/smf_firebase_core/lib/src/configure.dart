import 'package:smf_contracts/smf_contracts.dart';

/// The path of the script of the app that configures Firebase for a flavor;
/// see `FirebaseCoreModule.configureScript`.
const configureScriptPath = 'tool/configure_firebase.dart';

/// The command that configures Firebase for [flavor], as the developer of the
/// app types it in its directory.
String configureCommandOf(AppFlavor flavor) =>
    'dart $configureScriptPath ${flavor.name} --project=<id>';

/// The flavors of the app with [identity] as the code of a constant map of
/// the script [configureScriptPath]: for each flavor of the role, by its name,
/// its id on each platform, `null` for a platform that the app does not have,
/// and its Xcode build configurations.
///
/// flutterfire would otherwise read the ids from the files of the app
/// (`lib/src/flutter_app.dart` of flutterfire_cli 1.4.1): the first
/// `PRODUCT_BUNDLE_IDENTIFIER` of the Xcode project and the `applicationId` of
/// the Android project, which are those of one flavor at most, and it would
/// register every flavor under them.
String flavorIdsCode(AppIdentity identity) {
  final platforms = identity.platforms;
  String idCode(String platform, String id) =>
      platforms.contains(platform) ? "'$id'" : 'null';

  String flavorCode(AppFlavor flavor) {
    final android = idCode('android', flavor.applicationIdIn(identity));
    final ios = idCode('ios', flavor.bundleIdIn(identity));
    final configurations = _listCode(flavor.xcodeConfigurations);
    return "'${flavor.name}': "
        '(android: $android, ios: $ios, configurations: $configurations)';
  }

  return '{${AppEntryRole.flavors.map(flavorCode).join(', ')}}';
}

/// The code of a constant list of [items].
String _listCode(List<String> items) =>
    "[${items.map((item) => "'$item'").join(', ')}]";

/// The Android application ids that flutterfire_cli 1.4.1 takes with
/// `--android-package-name`, as `validateAndroidPackageName` of its
/// `lib/src/common/utils.dart` checks them: no underscore in the first part,
/// among others. The script [configureScriptPath] stops at any other id, and
/// the module refuses an app with one before it is generated.
const androidIdPattern = r'^[a-zA-Z][a-zA-Z0-9]*(\.[a-zA-Z_][a-zA-Z0-9_]*)+$';

/// The iOS bundle ids that flutterfire_cli 1.4.1 takes with
/// `--ios-bundle-id`, as `validateAppBundleId` of the same file checks them:
/// each part starts and ends with a letter or a digit, and has at most 63
/// characters. As for [androidIdPattern], the script stops at any other id,
/// and the module refuses an app with one.
const iosIdPattern =
    r'^([a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?|([a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?(\.[a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?)+))$';

/// The problems of the ids of the flavors of the app with [identity] that
/// flutterfire refuses, on the platforms of the app: one for each platform,
/// with its first such id and what to do.
///
/// The ids come from the org and the name of the app, which `smf create`
/// takes before it knows the modules of the app, so only this module can
/// tell that flutterfire refuses them.
List<SmfIssue> refusedIdsOf(AppIdentity identity) {
  final platforms = identity.platforms;
  final android = platforms.contains('android')
      ? _firstRefused(
          [for (final f in AppEntryRole.flavors) f.applicationIdIn(identity)],
          androidIdPattern,
        )
      : null;
  final ios = platforms.contains('ios')
      ? _firstRefused(
          [for (final f in AppEntryRole.flavors) f.bundleIdIn(identity)],
          iosIdPattern,
        )
      : null;
  return [
    if (android != null)
      // Lenient mode tells why it leaves the module out with the message
      // alone, so the message says what to do.
      SmfIssue(
        'flutterfire, which configures Firebase, takes no Android application '
        'id like $android: its first part has only letters and digits and '
        'starts with a letter, and each other part has only letters, digits '
        'and underscores and does not start with a digit. Use another org.',
      ),
    if (ios != null)
      SmfIssue(
        'flutterfire, which configures Firebase, takes no iOS bundle id like '
        '$ios: each of its parts starts and ends with a letter or a digit and '
        'has at most 63 characters. Use another org, or a shorter name of the '
        'app.',
      ),
  ];
}

/// The first of [ids] that [pattern] does not match, or `null`.
String? _firstRefused(List<String> ids, String pattern) {
  final matcher = RegExp(pattern);
  return ids.where((id) => !matcher.hasMatch(id)).firstOrNull;
}
