// Which key signed the release APKs of a generated app with an upload key: that
// of the flavor for a release has the certificate of the key that the app
// names in AppEntryRole.uploadKeyFile, and that of any other flavor has the
// one of the Android debug key. Only the APK shows it, since Gradle decides
// between the signing configs of a build type, of a flavor and of the default
// config. It builds nothing: a job of CI gives the app a throwaway key with
// throwaway_upload_key.dart, through the script of the app that writes the
// upload key in CI, before it builds and starts the app as a release app, and
// runs this test after it. So it runs only with that app in
// SMF_SIGNED_APP, as CI gives it with .github/scripts/each_app.sh --env
// SMF_SIGNED_APP, and needs the Android SDK, whose apksigner reads the APK, and
// keytool.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:test/test.dart';

import 'throwaway_upload_key.dart';

/// The certificate of each signer in [output] of
/// `apksigner verify --print-certs`: its name and the SHA-256 of it, which
/// each signature scheme of the APK may name again.
Set<({String name, String sha256})> _signersIn(String output) {
  final names = RegExp('certificate DN: (.*)').allMatches(output);
  final digests = RegExp('certificate SHA-256 digest: ([0-9a-f]{64})')
      .allMatches(output)
      .toList();
  return {
    for (final (index, name) in names.indexed)
      (name: name[1]!.trim(), sha256: digests[index][1]!),
  };
}

/// The newest apksigner of the Android SDK at [sdk].
String _apksignerOf(String sdk) {
  List<int> versionOf(Directory tools) => [
        for (final part in tools.uri.pathSegments
            .lastWhere((segment) => segment.isNotEmpty)
            .split(RegExp('[.-]')))
          int.tryParse(part) ?? -1,
      ];
  final versions = [
    for (final tools in Directory('$sdk/build-tools').listSync())
      if (tools is Directory && File('${tools.path}/apksigner').existsSync())
        tools,
  ]..sort((a, b) {
      final (left, right) = (versionOf(a), versionOf(b));
      for (var i = 0; i < left.length && i < right.length; i++) {
        if (left[i] != right[i]) return left[i].compareTo(right[i]);
      }
      return left.length.compareTo(right.length);
    });
  return '${versions.last.path}/apksigner';
}

void main() {
  test('reads the certificates that the tools print', () {
    const digest =
        '7e1a4b6c7e1a4b6c7e1a4b6c7e1a4b6c7e1a4b6c7e1a4b6c7e1a4b6c7e1a4b6c';
    const signer = 'Signer #1 certificate DN: CN=Android Debug, O=Android\n'
        'Signer #1 certificate SHA-256 digest: $digest\n'
        'Signer #1 certificate SHA-1 digest: 7e1a4b6c\n';
    final colons = RegExp('..')
        .allMatches(digest.toUpperCase())
        .map((byte) => byte[0])
        .join(':');

    expect(_signersIn('$signer$signer'), {
      (name: 'CN=Android Debug, O=Android', sha256: digest),
    });
    expect(certificatesIn('\t SHA1: 7E:1A\n\t SHA256: $colons\n'), {digest});
    expect(certificatesIn('keystore password was incorrect'), isEmpty);
  });

  test('reads the file of the upload key as Java does', () {
    final app = Directory.systemTemp.createTempSync('smf_upload_key_');
    addTearDown(() => app.deleteSync(recursive: true));
    File('${app.path}/${AppEntryRole.uploadKeyFile}')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        'storeFile=/SMF\\u0020apps/upload.jks\nstorePassword=a\\u003db=c\n',
      );

    expect(uploadKeyOf(app.path), {
      'storeFile': '/SMF apps/upload.jks',
      'storePassword': 'a=b=c',
    });
  });

  final app = Platform.environment['SMF_SIGNED_APP'];

  test(
    'the upload key signed the release APK of the flavor for a release, and '
    'the debug key that of any other flavor',
    () async {
      final sdk = Platform.environment['ANDROID_HOME'] ??
          Platform.environment['ANDROID_SDK_ROOT'];
      expect(sdk, isNotNull, reason: 'The Android SDK has apksigner.');
      final upload = await certificateOfUploadKey(app!);

      final apksigner = _apksignerOf(sdk!);
      final signers = <String, Set<({String name, String sha256})>>{};
      for (final flavor in AppEntryRole.flavors) {
        final apk = '$app/build/app/outputs/flutter-apk/'
            'app-${flavor.name}-release.apk';
        if (!File(apk).existsSync()) continue;
        final result = await Process.run(
          apksigner,
          ['verify', '--print-certs', apk],
          stdoutEncoding: utf8,
          stderrEncoding: utf8,
        );
        expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
        signers[flavor.name] = _signersIn('${result.stdout}');
      }

      final release = AppEntryRole.releaseFlavor.name;
      expect(
        signers.keys,
        contains(release),
        reason: 'The app has a release APK of $release.',
      );
      expect(
        signers.remove(release)!.map((signer) => signer.sha256),
        [upload],
        reason: 'The upload key signs a release of $release.',
      );
      for (final MapEntry(key: flavor, value: ofFlavor) in signers.entries) {
        expect(
          ofFlavor.map((signer) => signer.name),
          [contains('CN=Android Debug')],
          reason: 'The debug key signs a release of $flavor.',
        );
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
    skip: app == null
        ? 'Needs an app in SMF_SIGNED_APP with a throwaway upload key and a '
            'release APK, and the Android SDK.'
        : false,
  );
}
