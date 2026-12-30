// The checks of a build for a store that fake_sockets gives the app entry
// role, in the app of every fixture: the script of the iOS app, which the
// shell runs, stops an archive for the App Store while the file of the
// fixture does not say ready, and the Gradle file of the app has the check
// of the app bundle for Google Play, which only a build of Gradle runs. The
// script runs with /bin/sh, which Windows lacks.
@TestOn('posix')
library;

import 'dart:io';

import 'package:fake_infra/fake_infra.dart';
import 'package:fixture_registry/fixture_registry.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';

void main() {
  late Map<String, String> texts;
  late Directory root;

  setUpAll(() async {
    final result = await ContractHarness(ModuleRegistry(fixtureModules()))
        .check(ContractCase('every fixture', requested: everyFixture()));
    expect(result.errors.map((issue) => '$issue'), isEmpty);
    texts = result.app!.texts;
  });

  setUp(() {
    root = Directory.systemTemp.createTempSync('fixture_store_checks_');
    for (final path in [
      AppEntryRole.iosStoreChecksFile,
      AppEntryRole.infoPlistFile,
      FakeSocketsModule.shipFile,
    ]) {
      File('${root.path}/$path')
        ..createSync(recursive: true)
        ..writeAsStringSync(texts[path]!);
    }
  });

  tearDown(() => root.deleteSync(recursive: true));

  /// Runs the script of the app as Xcode does in an archive for the App
  /// Store that it signs.
  ProcessResult archive() => Process.runSync(
        '/bin/sh',
        ['${root.path}/${AppEntryRole.iosStoreChecksFile}'],
        environment: {
          'PATH': Platform.environment['PATH'] ?? '/usr/bin:/bin',
          'SRCROOT': '${root.path}/ios',
          'CONFIGURATION': AppEntryRole.iosStoreBuildConfiguration,
          'ACTION': 'install',
          'CODE_SIGNING_ALLOWED': 'YES',
        },
        includeParentEnvironment: false,
      );

  test(
      'the check of the fixture passes an archive for the App Store while its '
      'file says ready, and stops it otherwise', () {
    expect(texts[FakeSocketsModule.shipFile], 'ready\n');
    final passed = archive();
    expect(passed.exitCode, 0, reason: '${passed.stdout}${passed.stderr}');

    File('${root.path}/${FakeSocketsModule.shipFile}')
        .writeAsStringSync('not yet\n');
    final stopped = archive();
    expect(stopped.exitCode, 1);
    expect(stopped.stdout, 'error: ${FakeSocketsModule.notReadyMessage}\n');
  });

  test(
      'the Gradle file of the app has the check of the fixture in its block, '
      'after that of the id of the app and before those of the upload key', () {
    const message = FakeSocketsModule.notReadyMessage;
    final gradle = texts[AppEntryRole.gradleAppFile]!;
    final block = gradle.substring(
      gradle.indexOf('"${AppEntryRole.androidStoreBuildTask}" }) {\n'),
    );
    final at = block.indexOf(
      '    // The fixture: ${FakeSocketsModule.shipFile} says whether the app is '
      'ready to ship.\n'
      '    if (file("../../${FakeSocketsModule.shipFile}").readText().trim() '
      '!= "ready") {\n'
      '        throw GradleException("$message")\n'
      '    }\n',
    );

    expect(at, isNot(-1), reason: block);
    expect(at, greaterThan(block.indexOf('"${AppIdentity.exampleOrg}.')));
    expect(at, lessThan(block.indexOf('(${AppEntryRole.storeFileProperty})')));
  });
}
