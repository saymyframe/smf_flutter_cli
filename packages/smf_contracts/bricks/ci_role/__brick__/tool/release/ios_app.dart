// The iOS app, as the scripts of a release read it from the files of the app.
// They read them as text, so that the check of a release needs no Mac.
import 'dart:convert';
import 'dart:io';

import 'release_tools.dart';

/// The build configuration of Xcode that a release builds, that of the flavor
/// `prod`. When you rename the flavor, change its name here too.
const _configuration = 'Release-prod';

const _project = 'ios/Runner.xcodeproj/project.pbxproj';

/// What the app tells about itself to Apple.
const infoPlist = 'ios/Runner/Info.plist';

/// What the app asks Apple to allow, such as push messages: Xcode signs the app
/// with it.
const entitlements = 'ios/Runner/Runner.entitlements';

const _storeChecks = 'ios/Runner/store_checks.sh';

/// The id of the app at Apple, that of the flavor `prod`.
String bundleId() {
  final settings = _settingsOfApp();
  if (settings == null) {
    throw Problem(
      'The script found no build configuration `$_configuration` of the app in '
      '$_project, and that is the one that a release builds. If you renamed '
      'the flavor, the section Continuous integration of README.md names the '
      'scripts that need the new name too.',
    );
  }
  final id = _settingOf('PRODUCT_BUNDLE_IDENTIFIER', settings) ?? '';
  if (id.isEmpty || id.contains(r'$')) {
    throw Problem(
      'The script found no `PRODUCT_BUNDLE_IDENTIFIER = <the id of the app>;` '
      'in the build configuration `$_configuration` in $_project, so it does '
      'not know which app to release.',
    );
  }
  if ('$id.'.startsWith('com.example.')) {
    throw Problem(
      'The id of the app, `$id`, is under `com.example`, which Apple gives to '
      'nobody. Give the app an id of your own, which you cannot change after '
      'its first release: see the section Signing of README.md.',
    );
  }
  return id;
}

/// The build settings of the app for a release, or `null` without any. The
/// project and its tests have a build configuration of the same name, but only
/// that of the app has [infoPlist].
String? _settingsOfApp() {
  final file = File(_project);
  final project = withoutComments(
    file.existsSync() ? file.readAsStringSync() : '',
  );
  final start = RegExp(r'\{(?=\s*isa\s*=\s*"?XCBuildConfiguration\b)');
  for (final object in start.allMatches(project)) {
    final configuration = blockAfter(start, project.substring(object.start));
    if (configuration == null) continue;
    final settings =
        blockAfter(RegExp(r'\bbuildSettings\s*=\s*\{'), configuration) ?? '';
    final name = _settingOf('name', configuration.replaceFirst(settings, ''));
    final plist = _settingOf('INFOPLIST_FILE', settings) ?? '';
    if (name == _configuration && 'ios/$plist' == infoPlist) return settings;
  }
  return null;
}

/// The value that [settings] of an Xcode project give [name]. Xcode puts a name
/// or a value into quotes when it has an unusual character.
String? _settingOf(String name, String settings) => RegExp(
  '(?:^|[\\s;])"?$name"?\\s*=\\s*"?([^";]*)"?\\s*;',
).firstMatch(settings)?[1]?.trim();

/// The version of the next build: that in [infoPlist], or for a variable there,
/// as in a new app, what Flutter gives to Xcode. That is the part of `version`
/// in pubspec.yaml before the `+`, in at least three numbers.
String version() {
  final fixed = valueOf('CFBundleShortVersionString', propertyList(infoPlist));
  if (fixed != null && !fixed.contains(r'$')) return fixed;
  final version = RegExp(
    r'''^version:\s*["']?([^\s"'+]+)''',
    multiLine: true,
  ).firstMatch(File('pubspec.yaml').readAsStringSync())?[1];
  final numbers = (version ?? '1.0.0')
      .replaceAll(RegExp(r'[^\d.]'), '')
      .split('.')
      .where((number) => number.isNotEmpty)
      .toList();
  while (numbers.length < 3) {
    numbers.add('0');
  }
  return numbers.join('.');
}

/// Whether the version [a] is higher than [b], number by number.
bool isHigher(String a, String b) {
  final numbers = [
    for (final version in [a, b])
      [for (final number in version.split('.')) int.tryParse(number) ?? 0],
  ];
  final [ofA, ofB] = numbers;
  for (var i = 0; i < ofA.length || i < ofB.length; i++) {
    final difference = (ofA.elementAtOrNull(i) ?? 0).compareTo(
      ofB.elementAtOrNull(i) ?? 0,
    );
    if (difference != 0) return difference > 0;
  }
  return false;
}

/// The property list at [path], a file of the app, without its comments. A file
/// that is missing has nothing in it.
String propertyList(String path) {
  final file = File(path);
  return (file.existsSync() ? file.readAsStringSync() : '').replaceAll(
    RegExp('<!--.*?-->', dotAll: true),
    '',
  );
}

/// The property list with the [entitlements] of the app.
String entitlementsOfApp() {
  final plist = propertyList(entitlements);
  if (plist.contains(r'$(')) {
    throw Problem(
      '$entitlements has a variable of Xcode, `\$(...)`, which nothing gives a '
      'value when a script signs the app. Write the value itself there, with '
      r'your Team ID and a dot in place of `$(AppIdentifierPrefix)`.',
    );
  }
  return plist;
}

/// The keys of [plist], a property list.
Set<String> keysOf(String plist) => {
  for (final key in RegExp('<key>([^<]*)</key>').allMatches(plist))
    key[1]!.trim(),
};

/// The text that [plist] has for [key], or `true` or `false`.
String? valueOf(String key, String plist) {
  final value = RegExp(
    '<key>\\s*${RegExp.escape(key)}\\s*</key>'
    r'\s*(?:<(true|false)\s*/>|<string>([^<]*)</string>)',
  ).firstMatch(plist);
  return value?[1] ?? value?[2]?.trim();
}

/// What the app says about encryption that is not exempt: `false`, `true`, or
/// `null` when [plist], its Info.plist, does not say it.
bool? usesOwnEncryption(String plist) =>
    switch (valueOf('ITSAppUsesNonExemptEncryption', plist)?.toLowerCase()) {
      null => null,
      'true' || 'yes' => true,
      _ => false,
    };

/// Whether [plist] has the code that Apple gives for such encryption.
bool hasEncryptionCode(String plist) =>
    (valueOf('ITSEncryptionExportComplianceCode', plist) ?? '').isNotEmpty;

/// What the checks that the app has for a build for the App Store find, such as
/// a missing id of a service. Xcode runs them in each build that it signs, but
/// the build of a release signs nothing.
Future<List<String>> storeProblems() async {
  if (!File(_storeChecks).existsSync()) return const [];
  if (Platform.isWindows) throw Fault(notOnWindows);
  final checks = await Process.run(
    '/bin/sh',
    [_storeChecks],
    environment: {
      'PATH': Platform.environment['PATH'] ?? '',
      'CONFIGURATION': _configuration,
      'ACTION': 'install',
      'CODE_SIGNING_ALLOWED': 'YES',
      'SRCROOT': '${Directory.current.path}/ios',
    },
    // So the checks do not get the key.
    includeParentEnvironment: false,
  );
  if (checks.exitCode == 0) return const [];
  final errors = [
    for (final line in LineSplitter.split('${checks.stdout}\n${checks.stderr}'))
      if (line.startsWith('error: ')) line.substring('error: '.length),
  ];
  if (errors.isEmpty) {
    throw Fault(
      '$_storeChecks ended with exit code ${checks.exitCode} and did not say '
      'why. The command at its top runs it alone.',
    );
  }
  return [
    for (final error in errors)
      '$error This comes from $_storeChecks, which stops at its first problem, '
          'so another one may follow.',
  ];
}
