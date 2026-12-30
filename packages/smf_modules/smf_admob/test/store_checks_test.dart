// The check of the module in the checks of an archive of the iOS app for the
// App Store, which Xcode runs with /bin/sh from the first build phase of the
// app, and CI without a Mac by hand: it stops an archive of the flavor for a
// release that Xcode signs while Info.plist has Google's sample App ID, and no
// other build. Windows has no /bin/sh.
@TestOn('!windows')
library;

import 'dart:io';

import 'package:smf_admob/smf_admob.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_dart_define/smf_dart_define.dart';
import 'package:smf_flutter_core/smf_flutter_core.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';

void main() {
  late Directory root;
  late String infoPlist;

  setUpAll(() async {
    final result = await ContractHarness(
      ModuleRegistry(const [
        FlutterCoreModule(),
        DartDefineModule(),
        AdMobModule(),
      ]),
    ).check(const ContractCase('admob', requested: [AdMobModule.id]));
    expect(result.errors, isEmpty);
    final files = result.app!.files;
    root = Directory.systemTemp.createTempSync('smf_admob_store_checks_');
    for (final path in [
      AppEntryRole.iosStoreChecksFile,
      AppEntryRole.infoPlistFile,
    ]) {
      File('${root.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync(files[path]!.text);
    }
    infoPlist = files[AppEntryRole.infoPlistFile]!.text;
  });

  tearDownAll(() => root.deleteSync(recursive: true));

  /// Runs the checks with [shell], as Xcode runs them for a build in
  /// [configuration], with [action], and with code signing allowed unless
  /// [signed] is `false`, on an Info.plist with [appId] in place of the sample
  /// App ID, or on [plist], and with [path] as the `PATH` when it is given.
  Future<ProcessResult> runChecks({
    String configuration = 'Release-prod',
    String action = 'install',
    bool signed = true,
    String appId = AdMobModule.iosSampleAppId,
    String? plist,
    List<String> shell = const ['/bin/sh'],
    String? path,
  }) {
    File('${root.path}/${AppEntryRole.infoPlistFile}').writeAsStringSync(
      plist ?? infoPlist.replaceAll(AdMobModule.iosSampleAppId, appId),
    );
    return Process.run(
      shell.first,
      [...shell.skip(1), '${root.path}/${AppEntryRole.iosStoreChecksFile}'],
      environment: {
        'SRCROOT': '${root.path}/ios',
        'CONFIGURATION': configuration,
        'ACTION': action,
        'CODE_SIGNING_ALLOWED': signed ? 'YES' : 'NO',
        if (path != null) 'PATH': path,
      },
    );
  }

  /// The Info.plist of the app with [entry] in place of the key of the App ID
  /// and its value.
  String plistWith(String entry) {
    final sample = RegExp(
      '<key>${AdMobModule.iosAppIdKey}</key>\\s*'
      '<string>${AdMobModule.iosSampleAppId}</string>',
    );
    expect(sample.allMatches(infoPlist), hasLength(1));
    return infoPlist.replaceFirst(sample, entry);
  }

  test(
      'stops an archive of the flavor for a release that Xcode signs while '
      "Info.plist has Google's sample App ID", () async {
    final result = await runChecks();

    expect(result.exitCode, 1);
    expect(
      '${result.stdout}',
      "error: The AdMob App ID in ios/Runner/Info.plist is Google's sample, "
          'which shows no ads of yours. Put the App ID of your iOS app in '
          'AdMob there: see the section AdMob of README.md.\n',
    );
  });

  test(
      'uses only tools that Linux has too, which it finds on the PATH, not '
      'PlistBuddy of macOS', () async {
    // The tools of POSIX alone, each where this machine has it.
    final bin = Directory('${root.path}/bin')..createSync();
    addTearDown(() => bin.deleteSync(recursive: true));
    for (final tool in const ['cat', 'grep', 'sed', 'tr']) {
      final found = ['/usr/bin/$tool', '/bin/$tool']
          .firstWhere((file) => File(file).existsSync());
      Link('${bin.path}/$tool').createSync(found);
    }
    // A restricted bash runs no command by a path, such as
    // /usr/libexec/PlistBuddy.
    final result = await runChecks(
      shell: const ['/bin/bash', '-r'],
      path: bin.path,
    );

    expect(result.stderr, isEmpty);
    expect(result.exitCode, 1);
    expect(result.stdout, startsWith('error: The AdMob App ID in '));
  });

  test('reads the value of the key, on its line too, and no comment', () async {
    const key = '<key>${AdMobModule.iosAppIdKey}</key>';
    const sample = '<string>${AdMobModule.iosSampleAppId}</string>';
    const own = '<string>ca-app-pub-1234567890123456~1234567890</string>';
    for (final (name, entry, exitCode) in [
      ('the key and the value on one line', '$key$sample', 1),
      ('a comment between them', '$key<!-- mine: $own -->\n\t$sample', 1),
      ('the sample in a comment', '<!-- $key$sample -->\n\t$key$own', 0),
      (
        'the sample in a comment of two lines between them',
        '$key\n\t<!-- was\n\t$sample -->\n\t$own',
        0,
      ),
      ('the sample under another key', '<key>Other</key>$sample$key$own', 0),
      ('no key', '', 0),
    ]) {
      final result = await runChecks(plist: plistWith(entry));

      expect(result.exitCode, exitCode, reason: name);
      expect(result.stderr, isEmpty, reason: name);
    }
  });

  test(
      'lets an archive with the App ID of the app through, and every other '
      'build with the sample App ID', () async {
    for (final (name, run) in [
      (
        'the App ID of the app',
        () => runChecks(appId: 'ca-app-pub-1234567890123456~1234567890'),
      ),
      ('an archive that Xcode does not sign', () => runChecks(signed: false)),
      (
        'a build of another flavor',
        () => runChecks(configuration: 'Release-dev')
      ),
      ('a build that is no archive', () => runChecks(action: 'build')),
    ]) {
      final result = await run();
      expect(
        (result.exitCode, '${result.stdout}', '${result.stderr}'),
        (0, '', ''),
        reason: name,
      );
    }
  });
}
