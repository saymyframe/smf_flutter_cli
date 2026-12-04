// The check of the module in the checks of an archive of the iOS app for the
// App Store, which Xcode runs with /bin/sh from the first build phase of the
// app: it stops an archive of the flavor for a release that Xcode signs while
// Info.plist has Google's sample App ID, and no other build. It reads
// Info.plist with PlistBuddy, which only macOS has.
@TestOn('mac-os')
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

  /// Runs the checks as Xcode runs them for a build in [configuration], with
  /// [action], and with code signing allowed unless [signed] is `false`, on
  /// an Info.plist with [appId] in place of the sample App ID.
  Future<ProcessResult> runChecks({
    String configuration = 'Release-prod',
    String action = 'install',
    bool signed = true,
    String appId = AdMobModule.iosSampleAppId,
  }) {
    File('${root.path}/${AppEntryRole.infoPlistFile}').writeAsStringSync(
      infoPlist.replaceAll(AdMobModule.iosSampleAppId, appId),
    );
    return Process.run(
      '/bin/sh',
      ['${root.path}/${AppEntryRole.iosStoreChecksFile}'],
      environment: {
        'SRCROOT': '${root.path}/ios',
        'CONFIGURATION': configuration,
        'ACTION': action,
        'CODE_SIGNING_ALLOWED': signed ? 'YES' : 'NO',
      },
    );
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
