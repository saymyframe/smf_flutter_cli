// Writes your upload key for a build in CI, from the secrets
// ANDROID_UPLOAD_KEYSTORE and ANDROID_UPLOAD_KEYSTORE_PASSWORD:
//
//   dart tool/release/write_upload_key.dart
//
// The Gradle file of the app reads android/key.properties, there and on your
// machine alike. Git ignores that file and the keystore. The script never
// replaces either of them: they may be the only copy of a key.
import 'dart:convert';
import 'dart:io';

import 'release_tools.dart';

const _properties = 'android/key.properties';
const _keystore = 'android/upload-keystore.jks';

/// The alias of the key in the keystore, the same for every app, so that CI
/// needs no value for it.
const _alias = 'upload';

Future<void> main() => runScript(() async {
  for (final path in [_properties, _keystore]) {
    if (File(path).existsSync()) {
      throw Problem(
        '$path is there already, and this script never replaces an upload key. '
        'It is for a fresh copy of the repository, as CI has it.',
      );
    }
  }
  final bytes = uploadKeystore();
  final password = uploadKeystorePassword();

  _writeForOwnerAlone(_keystore, bytes);
  final values = {
    'storeFile': File(_keystore).absolute.path,
    'storePassword': password,
    'keyAlias': _alias,
    'keyPassword': password,
  };
  _writeForOwnerAlone(
    _properties,
    utf8.encode(
      [
        for (final MapEntry(key: name, :value) in values.entries)
          '$name=${_escaped(value)}\n',
      ].join(),
    ),
  );
  report(
    'Wrote $_properties. CI expects the upload key under the alias `$_alias`, '
    'and one password for the keystore and the key. $googlePlaySetup',
  );
});

/// Writes [bytes] into a new file at [path] that no other user of the machine
/// can read, since the file has the key or its password and stays after the
/// build. So it has its rights before it has the bytes. On Windows, a file has
/// the rights of its directory.
void _writeForOwnerAlone(String path, List<int> bytes) {
  final file = File(path)..createSync();
  if (!Platform.isWindows &&
      Process.runSync('chmod', ['600', path]).exitCode != 0) {
    file.deleteSync();
    throw Fault(
      'Could not write $path, since `chmod 600` failed for it, and others on '
      'this machine could read the file.',
    );
  }
  file.writeAsBytesSync(bytes);
}

/// [value] as a properties file of Java reads it back, where a backslash, a
/// space at the start and a letter outside ASCII would read as something else.
String _escaped(String value) =>
    value.replaceAllMapped(RegExp('[^A-Za-z0-9/._-]'), (character) {
      final code = character[0]!.codeUnitAt(0).toRadixString(16);
      return '\\u${code.padLeft(4, '0')}';
    });
