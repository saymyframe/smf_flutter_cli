// A throwaway upload key for an app that a test or a job of CI signs, and the
// file of the app that names it (AppEntryRole.uploadKeyFile). As a program,
// dart test/throwaway_upload_key.dart gives the app in SMF_SIGNED_APP such a
// key, so that CI signs a release build of the app that it makes afterwards;
// upload_key_test.dart then looks at what signed it. The key lives in a
// temporary directory, that of the job in CI, and its password only there and
// in the file of the app: neither the arguments of a command nor the output
// has it.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:smf_contracts/smf_contracts.dart';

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
  final random = Random.secure();
  final ofKey = [
    for (var i = 0; i < 16; i++)
      random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
  // The form of a path that the file takes on Windows too.
  final store =
      File('${directory.absolute.path}/upload.jks').path.replaceAll(r'\', '/');
  final made = await runKeytool(
    [
      '-genkeypair',
      '-keystore',
      store,
      '-alias',
      'upload',
      '-keyalg',
      'RSA',
      '-keysize',
      '2048',
      '-validity',
      '10000',
      '-dname',
      'CN=Throwaway upload key',
    ],
    password: ofKey,
  );
  if (made.exitCode != 0) {
    throw StateError('keytool made no key:\n${made.stdout}\n${made.stderr}');
  }
  final values = {
    AppEntryRole.storeFileProperty: store,
    AppEntryRole.storePasswordProperty: password ?? ofKey,
    AppEntryRole.keyAliasProperty: 'upload',
    AppEntryRole.keyPasswordProperty: keyPassword ?? password ?? ofKey,
  };
  file.writeAsStringSync(
    [
      for (final MapEntry(:key, :value) in values.entries) '$key=$value\n',
    ].join(),
  );
  return ofKey;
}

/// Runs keytool, that of `JAVA_HOME` when it is set, with [arguments], which
/// name a keystore that [password] opens. The password reaches it through a
/// variable of the process, since the arguments of a process are for every
/// user of the machine to read.
Future<ProcessResult> runKeytool(
  List<String> arguments, {
  required String password,
}) {
  final home = Platform.environment['JAVA_HOME'];
  return Process.run(
    home == null || home.isEmpty ? 'keytool' : '$home/bin/keytool',
    [...arguments, '-storepass:env', 'SMF_KEY_PASSWORD'],
    environment: {'SMF_KEY_PASSWORD': password},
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
  await writeUploadKey(app, directory: directory);
  stdout.writeln(
    'Gave $app a throwaway upload key in ${AppEntryRole.uploadKeyFile}.',
  );
}
