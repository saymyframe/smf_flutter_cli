part of '../ci.dart';

/// The keystore of the developer, for a build that Google Play takes. Its file
/// has bytes, and a value of every host is a text, so it travels in base64.
const _uploadKeystore = CiVariable._(
  'ANDROID_UPLOAD_KEYSTORE',
  'The keystore with your upload key, under the alias '
      '${AppEntryRole.uploadKeyAlias}, in base64',
  secret: true,
);

/// The one password of [_uploadKeystore].
const _uploadKeystorePassword = CiVariable._(
  'ANDROID_UPLOAD_KEYSTORE_PASSWORD',
  'The password of the keystore, which opens the upload key in it too',
  secret: true,
);

/// The key of the account that sends the app to Google Play.
const _googlePlayServiceAccount = CiVariable._(
  'GOOGLE_PLAY_SERVICE_ACCOUNT',
  'The JSON key of the service account that sends the app to Google Play',
  secret: true,
);

/// The key of the account that signs the app for TestFlight and sends it there.
///
/// Apple signs for a key with the role Admin alone, and only a team key can ask
/// for that, so there is no narrower key for a release without a certificate.
/// The developer has to know what such a key can do where they set it, so its
/// description says it.
const _appleApiKey = CiVariable._(
  'APPLE_API_KEY',
  'The text of the .p8 file of a team key for App Store Connect with the role '
      'Admin. Whoever has this key can change every app of your team, and add '
      'and remove its users',
  secret: true,
);

/// The values that name [_appleApiKey] and the team to Apple. None is a secret:
/// they open nothing without the key.
const _appleAccount = [
  CiVariable._(
    'APPLE_API_KEY_ID',
    'The key ID of your key for App Store Connect, which the name of its .p8 '
        'file has too',
  ),
  CiVariable._(
    'APPLE_API_ISSUER_ID',
    'The issuer ID of your team, which App Store Connect shows above its team '
        'keys',
  ),
  CiVariable._(
    'APPLE_TEAM_ID',
    'The Team ID in the membership details of your Apple Developer account, '
        'ten letters and digits',
  ),
];

/// The number of a build for a store: the year, the day of the year, the hour
/// and the minute of its start in UTC, such as `263631215` for 12:15 on
/// 2026-12-29.
///
/// A store takes a number for one build of a version only, and Google Play for
/// one app bundle of the app, also when the release with it failed. So a build
/// that runs again needs another one. This number grows with the clock. It asks
/// the developer for no setting and does not start again when the app moves to
/// another host, as the number of a run does. It stays below 2100000000, the
/// largest that Google Play takes.
const _buildNumber = r'$(date -u +%y%j%H%M)';

/// The command that builds [target] of the app of [environment] for a store,
/// with [arguments], the tool arguments of the env role as words of the shell.
String _storeBuildOf(
  String target, {
  required String environment,
  required String arguments,
}) {
  final command = 'flutter build $target --flavor $environment '
      '--build-number $_buildNumber';
  return arguments.isEmpty ? command : '$command $arguments';
}

/// The release of the environment [environment] to the internal track of Google
/// Play, whose build runs [prepare] first and builds with [arguments], the tool
/// arguments of the env role as words of the shell.
CiStoreRelease _googlePlayRelease({
  required String environment,
  required List<CiCommand> prepare,
  required String arguments,
}) {
  const id = 'google_play';
  final artifact = 'build/app/outputs/bundle/${environment}Release/'
      'app-$environment-release.aab';
  return CiStoreRelease._(
    id: id,
    title: 'Google Play',
    needsXcode: false,
    check: const CiCommand._(
      'Check the setup for Google Play',
      'dart ${CiRole.checkReleaseFile} $id',
      variables: [
        _uploadKeystore,
        _uploadKeystorePassword,
        _googlePlayServiceAccount,
      ],
    ),
    build: [
      ...prepare,
      const CiCommand._(
        'Write the upload key',
        'dart ${CiRole.writeUploadKeyFile}',
        variables: [_uploadKeystore, _uploadKeystorePassword],
      ),
      CiCommand._(
        'Build the app bundle',
        _storeBuildOf(
          'appbundle --release',
          environment: environment,
          arguments: arguments,
        ),
      ),
    ],
    artifact: artifact,
    publish: const [
      CiCommand._(
        'Send the app bundle to Google Play',
        'dart ${CiRole.uploadToGooglePlayFile}',
        variables: [_googlePlayServiceAccount],
      ),
    ],
    readme: 'Your upload key signs the app bundle, `$artifact`, and the last '
        'command sends it to the internal track. Google may send changes that '
        'nobody has sent for review yet along with the release, also those of '
        'another track or of the store listing, so look in Play Console, under '
        '**Publishing overview**, before you start one. Google Play takes each '
        'build number for one app bundle only, even when the release with it '
        'failed, and no lower one later: once you have released from CI, the '
        'app cannot go back to 1, 2 and 3.',
  );
}

/// What the README of the app says of [tools], the Dart tools that the build of
/// the iOS app runs, by package with their versions; empty without one.
String _readmeOf(Map<String, String> tools) {
  if (tools.isEmpty) return '';
  final names = [for (final package in tools.keys) '`$package`'].join(', ');
  return 'CI also installs what the build of the iOS app runs and '
      '`flutter pub get` does not bring: $names. When you use another version '
      'on your Mac, change the command of CI too.\n\n';
}

/// The release of the environment [environment] to TestFlight, whose build runs
/// [prepare] first, installs [tools], the versions of the Dart tools of the app
/// by package, and builds with [arguments], the tool arguments of the env role
/// as words of the shell.
///
/// The build signs nothing, so it needs no certificate, no provisioning profile
/// and no key of the developer. `flutter build ipa` could not take that key,
/// and it succeeds also when Xcode did not sign the app. The upload signs the
/// app, in a copy of the repository where no code of a package has run.
CiStoreRelease _testFlightRelease({
  required String environment,
  required List<CiCommand> prepare,
  required Map<String, String> tools,
  required String arguments,
}) {
  const id = 'testflight';
  // Where `flutter build ipa` writes the archive of Xcode, a directory.
  const archive = 'build/ios/archive';
  const artifact = '$archive.tar';
  const account = [_appleApiKey, ..._appleAccount];
  return CiStoreRelease._(
    id: id,
    title: 'TestFlight',
    needsXcode: true,
    check: const CiCommand._(
      'Check the setup for TestFlight',
      'dart ${CiRole.checkReleaseFile} $id',
      variables: account,
    ),
    build: [
      ...prepare,
      for (final MapEntry(key: package, value: version) in tools.entries)
        CiCommand._(
          'Install $package',
          'dart pub global activate $package $version',
        ),
      CiCommand._(
        'Archive the iOS app',
        _storeBuildOf(
          'ipa --release --no-codesign',
          environment: environment,
          arguments: arguments,
        ),
      ),
      // One file, since a host may keep neither the rights of a file nor a
      // link, and the frameworks of the app have both.
      const CiCommand._(
        'Pack the archive into one file',
        'tar -C $archive -cf $artifact .',
      ),
    ],
    artifact: artifact,
    publish: const [
      CiCommand._(
        'Sign the app and send it to TestFlight',
        'dart ${CiRole.uploadToTestFlightFile}',
        variables: account,
      ),
    ],
    readme: '${_readmeOf(tools)}'
        'The build signs nothing. The last command signs the app in '
        '`$artifact` with your key of App Store Connect, so you make no '
        'certificate and no provisioning profile, and sends it to TestFlight. '
        'Say in `ios/Runner/Info.plist`, with the key '
        '`ITSAppUsesNonExemptEncryption`, whether the app uses encryption that '
        'is not exempt, which is a legal statement of yours. Without it, App '
        'Store Connect asks you for each build, and no tester gets the build '
        'before you answer. Once Apple has approved a version for the App '
        'Store, raise `version` in `pubspec.yaml` before the next release, '
        'since Apple takes no more builds of that version.',
  );
}
