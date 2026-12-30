// A throwaway upload key for an app that a test or a job of CI signs, and the
// file of the app that names it (AppEntryRole.uploadKeyFile). As a program,
// dart test/throwaway_upload_key.dart gives the app in SMF_SIGNED_APP such a
// key, so that CI signs a release build of the app that it makes afterwards;
// upload_key_test.dart and release_bundle_test.dart then look at what signed
// it. The program makes the key and leaves the rest to the script of the app
// with which CI writes the upload key for a release
// (CiRole.writeUploadKeyFile), so a real build shows that Gradle signs with
// what that script writes. The key lives in a temporary directory, that of the
// job in CI, and in the app, and its password only in the file of the app:
// neither the arguments of a command nor the output has it.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:smf_contracts/smf_contracts.dart';

import 'role_support.dart';

/// Makes an upload key with keytool in [directory], and names it in the
/// [AppEntryRole.uploadKeyFile] of the app at [app], which has none yet. The
/// file gets [password] in place of that of the key when it is given, and
/// [keyPassword] in place of the password of the key alone.
///
/// Returns the password of the key.
Future<String> writeUploadKey(
  String app, {
  required Directory directory,
  String? password,
  String? keyPassword,
}) async {
  final file = File('$app/${AppEntryRole.uploadKeyFile}');
  if (file.existsSync()) {
    throw StateError('${file.path} is there already, with a key of its own.');
  }
  final (:store, password: ofKey) = await _makeKey(directory);
  final values = {
    AppEntryRole.storeFileProperty: store,
    AppEntryRole.storePasswordProperty: password ?? ofKey,
    AppEntryRole.keyAliasProperty: AppEntryRole.uploadKeyAlias,
    AppEntryRole.keyPasswordProperty: keyPassword ?? password ?? ofKey,
  };
  file.writeAsStringSync(
    [
      for (final MapEntry(:key, :value) in values.entries) '$key=$value\n',
    ].join(),
  );
  return ofKey;
}

/// Makes an upload key with keytool in [directory], and returns the path of its
/// keystore and the password of both.
Future<({String store, String password})> _makeKey(Directory directory) async {
  final random = Random.secure();
  final password = [
    for (var i = 0; i < 16; i++)
      random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
  // The form of a path that the file of the app takes on Windows too.
  final store =
      File('${directory.absolute.path}/upload.jks').path.replaceAll(r'\', '/');
  final made = await runKeytool(
    [
      '-genkeypair',
      '-keystore',
      store,
      '-alias',
      AppEntryRole.uploadKeyAlias,
      '-keyalg',
      'RSA',
      '-keysize',
      '2048',
      '-validity',
      '10000',
      '-dname',
      'CN=Throwaway upload key',
    ],
    password: password,
  );
  if (made.exitCode != 0) {
    throw StateError('keytool made no key:\n${made.stdout}\n${made.stderr}');
  }
  return (store: store, password: password);
}

/// Makes an upload key with keytool in [directory], and gives it to the app at
/// [app] as CI does for a release: with [CiRole.writeUploadKeyFile] of the app,
/// which reads the keystore and its password from the variables that the
/// command of the role names.
Future<void> giveUploadKey(String app, {required Directory directory}) async {
  final command = ciRole
      .pipelineIn(inputOf(ciRole))
      .release
      .stores
      .expand((store) => store.build)
      .firstWhere(
        (command) => command.command.endsWith(CiRole.writeUploadKeyFile),
      );
  // The two that the command lists, in its order.
  final [keystore, ofKeystore] = command.variables;
  final (:store, :password) = await _makeKey(directory);
  final result = await Process.run(
    'bash',
    ['-c', command.command],
    workingDirectory: app,
    environment: {
      keystore.name: base64.encode(File(store).readAsBytesSync()),
      ofKeystore.name: password,
    },
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
  if (result.exitCode != 0) {
    throw StateError(
      '${command.command} failed:\n${result.stdout}\n${result.stderr}',
    );
  }
}

/// The values of [AppEntryRole.uploadKeyFile] of the app at [app] by their
/// names, as Java reads them in a file with a `name=value` on each line and no
/// escape but `\uXXXX`, which is what [CiRole.writeUploadKeyFile] writes.
Map<String, String> uploadKeyOf(String app) => {
      for (final line
          in File('$app/${AppEntryRole.uploadKeyFile}').readAsLinesSync())
        line.substring(0, line.indexOf('=')):
            line.substring(line.indexOf('=') + 1).replaceAllMapped(
                  RegExp(r'\\u([0-9a-f]{4})'),
                  (code) => String.fromCharCode(int.parse(code[1]!, radix: 16)),
                ),
    };

/// The SHA-256 of the certificate that signs with the upload key of the app at
/// [app], in lower-case letters and digits, as keytool reads it in the keystore
/// that the app names.
Future<String> certificateOfUploadKey(String app) async {
  final key = uploadKeyOf(app);
  final listed = await runKeytool(
    [
      '-list',
      '-v',
      '-keystore',
      key[AppEntryRole.storeFileProperty]!,
      '-alias',
      key[AppEntryRole.keyAliasProperty]!,
    ],
    password: key[AppEntryRole.storePasswordProperty],
  );
  return certificatesIn('${listed.stdout}').singleOrNull ??
      (throw StateError(
        'keytool lists no upload key:\n${listed.stdout}\n${listed.stderr}',
      ));
}

/// The SHA-256 of each certificate in [output] of keytool, in lower-case
/// letters and digits, the form of apksigner.
Set<String> certificatesIn(String output) => {
      for (final digest
          in RegExp(r'SHA256:\s*((?:[0-9A-F]{2}:){31}[0-9A-F]{2})')
              .allMatches(output))
        digest[1]!.replaceAll(':', '').toLowerCase(),
    };

/// Runs keytool, that of `JAVA_HOME` when it is set, with [arguments], and with
/// the [password] of the keystore that they name, if they name one. The
/// password reaches it through a variable of the process, since the arguments
/// of a process are for every user of the machine to read.
Future<ProcessResult> runKeytool(
  List<String> arguments, {
  String? password,
}) {
  final home = Platform.environment['JAVA_HOME'];
  return Process.run(
    home == null || home.isEmpty ? 'keytool' : '$home/bin/keytool',
    [
      ...arguments,
      if (password != null) ...['-storepass:env', 'SMF_KEY_PASSWORD'],
    ],
    environment: {if (password != null) 'SMF_KEY_PASSWORD': password},
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
}

Future<void> main() async {
  final app = Platform.environment['SMF_SIGNED_APP'];
  if (app == null) {
    stderr.writeln('Needs an app in SMF_SIGNED_APP.');
    exitCode = 64;
    return;
  }
  final temporary = Platform.environment['RUNNER_TEMP'];
  final directory =
      await (temporary == null ? Directory.systemTemp : Directory(temporary))
          .createTemp('smf_upload_key_');
  await giveUploadKey(app, directory: directory);
  stdout.writeln(
    'Gave $app a throwaway upload key in ${AppEntryRole.uploadKeyFile}, with '
    '${CiRole.writeUploadKeyFile}.',
  );
}
