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

/// The title of the step by hand in which the developer sets up a release to
/// Google Play. The scripts of a release name it, so that a problem leads to
/// its guide.
const _googlePlayStep =
    'Before releasing to Google Play from CI, set up the release';

/// The number of a build for a store: the year, the day of the year, the hour
/// and the minute of its start in UTC, such as `263631215` for 12:15 on
/// 2026-12-29.
///
/// A store refuses a number that it has seen, also when the release with it
/// failed, so a build that runs again needs another one. This number grows with
/// the clock. It asks the developer for no setting and does not start again
/// when the app moves to another host, as the number of a run does. It stays
/// below 2100000000, the largest that Google Play takes.
const _buildNumber = r'$(date -u +%y%j%H%M)';

/// The release of the environment [environment] to the internal track of Google
/// Play, whose build runs [prepare] first and builds with [arguments], the tool
/// arguments of the env role as words of the shell.
CiStoreRelease _googlePlayRelease({
  required String environment,
  required List<CiCommand> prepare,
  required String arguments,
}) {
  const id = 'google_play';
  final command = 'flutter build appbundle --release --flavor $environment '
      '--build-number $_buildNumber';
  return CiStoreRelease._(
    id: id,
    title: 'Google Play',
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
        arguments.isEmpty ? command : '$command $arguments',
      ),
    ],
    artifact: 'build/app/outputs/bundle/${environment}Release/'
        'app-$environment-release.aab',
    publish: const [
      CiCommand._(
        'Send the app bundle to Google Play',
        'dart ${CiRole.uploadToGooglePlayFile}',
        variables: [_googlePlayServiceAccount],
      ),
    ],
  );
}
