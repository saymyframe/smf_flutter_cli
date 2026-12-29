// Signs the app in build/ios/archive.tar and sends it to TestFlight, with the
// key for App Store Connect of APPLE_API_KEY:
//
//   dart tool/release/upload_to_testflight.dart
//
// It needs a Mac with Xcode, but no certificate and no provisioning profile:
// Xcode asks Apple with the key to sign the app. The script then looks into the
// signed app, since Xcode may leave out what the app asks for and say nothing.
import 'dart:convert';
import 'dart:io';

import 'app_store_connect.dart';
import 'ios_app.dart';
import 'release_tools.dart';

/// What the build made: the archive of Xcode, packed into one file.
const _packed = 'build/ios/archive.tar';

/// Where the script puts its files. Each run starts with an empty one.
const _work = 'build/ios/testflight';

/// Where the script unpacks [_packed]. The code of every package of the app ran
/// in the build, so nothing else is in there: a link of the archive must not
/// stand where the script writes a file of its own.
const _unpacked = '$_work/archive';

Future<void> main() => runScript(() async {
  if (!File(_packed).existsSync()) {
    throw Problem(
      'There is no $_packed. Archive the app first: the section Continuous '
      'integration of README.md has the commands.',
    );
  }
  final key = (text: appleKeyText(), id: appleKeyId(), issuer: appleIssuerId());
  final team = appleTeamId();

  final id = bundleId();
  final archive = await _unpack();
  final plist = await _infoPlistOf(archive.app);
  // The key opens every app of the team, and the build made the archive. So
  // this repository says which app gets the upload, and not the archive.
  for (final built in {
    archive.bundleId,
    valueOf('CFBundleIdentifier', plist),
  }) {
    if (built == id) continue;
    throw Problem(
      'The build made an app with the id `$built`, and the app of this '
      'repository has the id `$id`, so nothing was sent. Look for what changes '
      'the id in the build: the code of a package can do it too.',
    );
  }
  final answered = usesOwnEncryption(plist) != null;
  // The upload needs the number, and a key that Apple does not take shows here,
  // before Xcode starts.
  final number = await _numberOf(id, key);
  final asked = await _signForExport(archive.app);
  await _withKeyFile(key, (keyFile) async {
    final package = await _export(archive.path, team, key, keyFile);
    await _checkSignature(package, asked);
    await _upload(package, archive, id, number, key, keyFile);
  });

  report(
    'Build ${archive.build} of version ${archive.version} is in App Store '
    'Connect. Apple looks at it now, which takes some minutes or longer, and '
    'writes you a mail when it finds a problem. After that, your testers get '
    'it in the app TestFlight. For the first release, make a group for '
    'internal testing in App Store Connect, under TestFlight, and add them to '
    'it.',
  );
  if (!answered) {
    report(
      'Testers do not get this build until you answer the encryption question '
      'in App Store Connect.',
    );
  }
});

/// The archive of Xcode at [path], its one app, and what it tells of the app.
typedef _Archive = ({
  String path,
  String app,
  String bundleId,
  String version,
  String build,
});

/// Unpacks the archive of the build.
Future<_Archive> _unpack() async {
  final work = Directory(_work);
  if (work.existsSync()) work.deleteSync(recursive: true);
  Directory(_unpacked).createSync(recursive: true);
  await _tool('Could not unpack $_packed', 'tar', [
    '-xf', _packed, '-C', _unpacked, //
  ]);

  final path = _onlyOne('.xcarchive', _unpacked, _packed);
  final app = _onlyOne('.app', '$path/Products/Applications', _packed);
  final extensions = Directory('$app/PlugIns');
  if (extensions.existsSync() && extensions.listSync().isNotEmpty) {
    throw Problem(
      'The app has an app extension, such as a widget, which needs an App ID '
      'and a signature with entitlements of its own. This script signs only '
      'the app: teach tool/release/upload_to_testflight.dart to sign the '
      'extension before the app.',
    );
  }
  final plist = propertyList('$path/Info.plist');
  return (
    path: path,
    app: app,
    bundleId: valueOf('CFBundleIdentifier', plist) ?? '',
    version: valueOf('CFBundleShortVersionString', plist) ?? '',
    build: valueOf('CFBundleVersion', plist) ?? '',
  );
}

/// The one entry of [directory] whose name ends with [ending], which is there
/// because of [source].
String _onlyOne(String ending, String directory, String source) {
  final found = [
    if (Directory(directory).existsSync())
      for (final entry in Directory(directory).listSync())
        if (entry.path.endsWith(ending)) entry.path,
  ];
  if (found.length == 1) return found.single;
  throw Problem(
    '$source gave ${found.length} files with the ending `$ending`, and the '
    'script sends an app only when there is exactly one.',
  );
}

/// The number of the app [bundleId] in App Store Connect. Without it, the
/// upload would look for the app itself, and could take another one of the team
/// whose id starts the same.
Future<String> _numberOf(String bundleId, AppleKey key) async {
  try {
    return await withRepeats(() => AppStoreConnect(key).numberOf(bundleId));
  } on Problem catch (problem) {
    throw Problem('${problem.text} $_onlyAgain');
  }
}

/// The end of a problem before the upload that a new build would not solve.
const _onlyAgain =
    'Nothing was sent. Once this is solved, repeat only the upload: it takes '
    'the same archive again.';

/// Signs [app] for the export, which reads in the signature of the archived app
/// what the app asks Apple for, and returns the keys of that.
///
/// The build signed nothing, and the export of such an app would leave out push
/// messages and Sign in with Apple without a word. This signature has no
/// certificate behind it, and the export replaces it. It covers the libraries
/// of the app, so they get theirs first, and they ask Apple for nothing.
Future<Set<String>> _signForExport(String app) async {
  Future<void> sign(String path, {List<String> options = const []}) => _tool(
    'Could not sign ${path.split('/').last} for the export',
    'codesign',
    ['--force', '--sign', '-', ...options, path],
  );

  final asked = keysOf(entitlementsOfApp());
  final libraries = Directory('$app/Frameworks');
  if (libraries.existsSync()) {
    for (final library in libraries.listSync()) {
      await sign(library.path);
    }
  }
  await sign(
    app,
    options: asked.isEmpty ? const [] : ['--entitlements', entitlements],
  );
  return asked;
}

/// Has Xcode sign the app in [archive] for the App Store, for [team], and
/// returns the file for the upload.
Future<String> _export(
  String archive,
  String team,
  AppleKey key,
  String keyFile,
) async {
  // Without the last option, Xcode may change the build number.
  File('$_work/options.plist').writeAsStringSync('''
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>app-store-connect</string>
	<key>teamID</key>
	<string>$team</string>
	<key>signingStyle</key>
	<string>automatic</string>
	<key>manageAppVersionAndBuildNumber</key>
	<false/>
</dict>
</plist>
''');
  say('Xcode asks Apple to sign the app, which may take some minutes.');
  final export = await _run('xcodebuild', [
    '-exportArchive', '-archivePath', archive, //
    '-exportPath', '$_work/export',
    '-exportOptionsPlist', '$_work/options.plist',
    '-allowProvisioningUpdates',
    '-authenticationKeyPath', keyFile,
    '-authenticationKeyID', key.id,
    '-authenticationKeyIssuerID', key.issuer,
  ], show: true);
  if (export.exitCode != 0) {
    final words = _wordsAfter(
      RegExp('error: (exportArchive:? )?'),
      export.text,
    );
    throw Problem(
      'Xcode did not sign the app$words (exit code ${export.exitCode}). The log '
      'has all that it said.${adviceFor(export.text)} $_onlyAgain',
    );
  }
  return _onlyOne('.ipa', '$_work/export', 'The export');
}

/// Checks that the app in [package] has a signature that Apple takes, and
/// everything that the app [asked] for.
Future<void> _checkSignature(String package, Set<String> asked) async {
  const unpacked = '$_work/package';
  await _tool(
    'Could not unpack the signed app',
    'unzip',
    ['-q', package, '-d', unpacked],
  );
  final app = _onlyOne('.app', '$unpacked/Payload', 'The export');
  await _tool(
    'The signature of the app is not right, and nothing was sent',
    'codesign',
    ['--verify', '--strict', '--verbose=2', app],
    advice: accentInName,
  );
  final signed = await _tool(
    'Could not read what the signed app asks Apple for',
    'codesign',
    ['--display', '--entitlements', '-', '--xml', app],
  );
  final lost = asked.difference(keysOf(signed));
  if (lost.isNotEmpty) {
    throw Problem(
      'The signed app lacks ${lost.map((key) => '`$key`').join(' and ')} of '
      '$entitlements, so a part of the app would not work, and nothing was '
      'sent. Look at developer.apple.com/account, under Identifiers, whether '
      'the App ID has the capability for it. $testFlightSetup',
    );
  }
  const push = 'aps-environment';
  if (asked.contains(push) && valueOf(push, signed) != 'production') {
    throw Problem(
      'The signed app has `${valueOf(push, signed)}` as its `$push` and not '
      '`production`, so no push message would reach a tester, and nothing was '
      'sent.',
    );
  }
}

/// Sends [package], the app of [archive] with the id [bundleId], to the app
/// [number] of App Store Connect.
///
/// The line `UPLOAD SUCCEEDED` alone tells whether App Store Connect has the
/// app. altool prints lines with ERROR also when it does, has ended with 0
/// after a refusal, and has crashed after an upload that worked.
Future<void> _upload(
  String package,
  _Archive archive,
  String bundleId,
  String number,
  AppleKey key,
  String keyFile,
) async {
  say('Sending the app to App Store Connect.');
  final upload = await _run(
    'xcrun',
    [
      'altool', '--upload-package', package, //
      '--platform', 'ios',
      '--apple-id', number,
      '--bundle-id', bundleId,
      '--bundle-version', archive.build,
      '--bundle-short-version-string', archive.version,
      '--api-key', key.id,
      '--api-issuer', key.issuer,
    ],
    // There altool looks for the file AuthKey_<key ID>.p8.
    environment: {'API_PRIVATE_KEYS_DIR': File(keyFile).parent.path},
    show: true,
  );
  if (upload.text.contains('UPLOAD SUCCEEDED')) {
    if (upload.exitCode != 0) {
      say(
        'altool ended with exit code ${upload.exitCode} after that. The upload '
        'counts all the same: App Store Connect would not take the build again.',
      );
    }
    return;
  }
  final words = _wordsAfter(
    RegExp(r'ERROR: (\[[^\]]*\] )?(?!.*CDUploaderStateInfoResumeFilePath)'),
    upload.text,
  );
  throw Problem(
    'App Store Connect did not take the app$words (exit code '
    '${upload.exitCode} of altool). The log has all that altool said.'
    '${adviceFor(upload.text)}',
  );
}

/// The Info.plist of [app], which Xcode writes in a binary form.
Future<String> _infoPlistOf(String app) => _tool(
  'Could not read the Info.plist of the app',
  'plutil',
  ['-convert', 'xml1', '-o', '-', '$app/Info.plist'],
);

/// What stands after [start] on the lines of [text], each once and in quotes,
/// after a colon, or nothing without such a line.
String _wordsAfter(RegExp start, String text) {
  final words = {
    for (final line in LineSplitter.split(text))
      if (start.firstMatch(line) case final match?)
        '"${line.substring(match.end).trim()}"',
  };
  return words.isEmpty ? '' : ': ${words.join(', ')}';
}

/// The output of a tool and its errors, line by line, and its exit code.
typedef _Outcome = ({int exitCode, String text});

/// The tool that runs at the moment.
Process? _running;

/// Runs [tool] with [arguments], and with [environment] on top of that of the
/// script. With [show], the log gets its lines as they come.
Future<_Outcome> _run(
  String tool,
  List<String> arguments, {
  Map<String, String> environment = const {},
  bool show = false,
}) async {
  final Process process;
  try {
    process = await Process.start(tool, arguments, environment: environment);
  } on ProcessException {
    throw Fault(
      '$tool did not start. The upload to TestFlight needs a Mac with Xcode.',
    );
  }
  _running = process;
  process.stdin.close().ignore();
  final text = StringBuffer();
  await Future.wait([
    for (final output in [process.stdout, process.stderr])
      output
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter())
          .forEach((line) {
            text.writeln(line);
            if (show) say(line);
          }),
  ]);
  _running = null;
  return (exitCode: await process.exitCode, text: '$text');
}

/// Runs [tool] with [arguments] and returns what it prints. When it fails, the
/// developer reads [failure], what the tool said, and [advice].
Future<String> _tool(
  String failure,
  String tool,
  List<String> arguments, {
  String advice = '',
}) async {
  final (:exitCode, :text) = await _run(tool, arguments);
  if (exitCode == 0) return text;
  throw Problem(
    '$failure: "${text.trim()}" (exit code $exitCode).'
    '${advice.isEmpty ? '' : ' $advice'}',
  );
}

/// Runs [work] with the path of a file that has the text of [key], which Xcode
/// and altool read, and that no other user of the machine can read.
///
/// The file goes away at the end, also when [work] fails, and when somebody
/// stops the script, as Ctrl-C does or a host that cancels the run.
Future<void> _withKeyFile(
  AppleKey key,
  Future<void> Function(String keyFile) work,
) async {
  final directory = Directory.systemTemp.createTempSync('release_');
  final stops = [
    for (final signal in const [
      ProcessSignal.sigint,
      ProcessSignal.sigterm,
      ProcessSignal.sighup,
    ])
      signal.watch().listen((_) {
        directory.deleteSync(recursive: true);
        _running?.kill();
        say(
          'The script was stopped. If it was sending the app already, look '
          'under TestFlight in App Store Connect whether the build is there.',
        );
        exit(1);
      }),
  ];
  try {
    final keyFile = '${directory.path}/AuthKey_${key.id}.p8';
    writeForOwnerAlone(keyFile, utf8.encode(key.text));
    await work(keyFile);
  } finally {
    for (final stop in stops) {
      stop.cancel().ignore();
    }
    directory.deleteSync(recursive: true);
  }
}
