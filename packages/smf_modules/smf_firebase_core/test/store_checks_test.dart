// The checks of the module in the checks of a build of the app for a store:
// each stops the build while tool/configure_firebase.dart has not configured
// the flavor for a release, whose app would show the screen of a failed start.
//
// Xcode runs the check of an archive for the App Store with /bin/sh from the
// first build phase of the app, and CI without a Mac runs it by hand, so the
// tests run it on macOS and on Linux; Windows has no /bin/sh. Only Gradle runs
// the check of an app bundle for Google Play: the test here reads its condition
// and judges it on the files of an app, and test/store_checks_test.dart of
// smf_contracts sees it stop an app bundle in CI.
@TestOn('vm')
library;

import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_firebase_core/smf_firebase_core.dart';
import 'package:smf_firebase_core/src/readme.dart';
import 'package:smf_flutter_core/smf_flutter_core.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';

import 'support/flutterfire.dart';

/// The flavor whose builds go to a store.
const AppFlavor _release = AppEntryRole.releaseFlavor;

/// The command that configures Firebase for it, as the messages give it.
final _command = 'dart tool/configure_firebase.dart ${_release.name}';

/// `GoogleService-Info.plist` of an iOS app with the bundle id [bundleId], as
/// Firebase gives it, without a bundle id when that is `null`.
String _servicePlist(String? bundleId) => '''
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>API_KEY</key>
	<string>a-key</string>
	<key>GCM_SENDER_ID</key>
	<string>1234567890</string>
	<key>PLIST_VERSION</key>
	<string>1</string>
${bundleId == null ? '' : '	<key>BUNDLE_ID</key>\n	<string>$bundleId</string>\n'}	<key>PROJECT_ID</key>
	<string>my-project</string>
	<key>IS_ADS_ENABLED</key>
	<false></false>
	<key>GOOGLE_APP_ID</key>
	<string>1:1234567890:ios:abcdef</string>
</dict>
</plist>''';

void main() {
  final identity = ContractHarness.defaultContext.appIdentity;
  final releaseId = _release.bundleIdIn(identity);
  late Map<String, String> texts;
  late Directory root;

  setUpAll(() async {
    final result = await ContractHarness(
      ModuleRegistry(const [FlutterCoreModule(), FirebaseCoreModule()]),
    ).check(
      const ContractCase('firebase', requested: [FirebaseCoreModule.id]),
    );
    expect(result.errors.map((issue) => '$issue'), isEmpty);
    texts = result.app!.texts;
  });

  /// Writes [text] into the file at [path] of the app at [root].
  void write(String path, String text) => File('${root.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  setUp(() {
    root = Directory.systemTemp.createTempSync('firebase_store_checks_');
    for (final path in [
      AppEntryRole.iosStoreChecksFile,
      AppEntryRole.infoPlistFile,
      AppEntryRole.xcodeProjectFile,
    ]) {
      write(path, texts[path]!);
    }
  });

  tearDown(() => root.deleteSync(recursive: true));

  /// The file of [flavor] that the script of the app has flutterfire write
  /// with [option], such as `android-out`, or `out` for the options.
  String outputOf(String option, AppFlavor flavor) {
    final outputs = RegExp("'--$option=([^']+)'")
        .allMatches(texts[FirebaseCoreModule.configureScript]!);
    expect(outputs, hasLength(1), reason: option);
    return outputs.single[1]!.replaceAll(r'$flavor', flavor.name);
  }

  test(
      'an app bundle of the flavor for a release stops until flutterfire wrote '
      'both the file of that flavor for Android, which only the script has it '
      'write, and the options for Android', () {
    final gradle = texts[AppEntryRole.gradleAppFile]!;
    final block = gradle
        .substring(gradle.indexOf('"${AppEntryRole.androidStoreBuildTask}"'));
    final checks = RegExp(
      r'if \(!file\("([^"]+)"\)\.exists\(\)(.*?)\) \{\n\s*'
      r'throw GradleException\("([^"\\$]+)"\)\s*\}',
      dotAll: true,
    ).allMatches(block);
    expect(checks, hasLength(1));
    final [file!, orElse!, message!] = checks.single.groups([1, 2, 3]);

    // Gradle resolves a path from the directory of its file.
    String pathOf(String file) => Uri.file('/${AppEntryRole.gradleAppFile}')
        .resolve(file)
        .path
        .substring(1);
    final path = pathOf(file);
    expect(path, outputOf('android-out', _release));
    expect(texts.keys, isNot(contains(path)));

    // What stops the build with the file there: a text in another file.
    final placeholder = RegExp(
      r'^ \|\|\s*file\("([^"]+)"\)'
      r'\.run \{ exists\(\) && readText\(\)\.contains\("([^"\\$]+)"\) \}$',
    ).firstMatch(orElse);
    final options = outputOf('out', _release);
    if (placeholder != null) expect(pathOf(placeholder[1]!), options);

    /// Whether the check stops the build of the app at [root], as Gradle
    /// would judge it.
    bool stops() {
      if (!File('${root.path}/$path').existsSync()) return true;
      if (placeholder == null) return false;
      final read = File('${root.path}/${pathOf(placeholder[1]!)}');
      return read.existsSync() &&
          read.readAsStringSync().contains(placeholder[2]!);
    }

    final unconfigured = texts[options]!;
    write(options, unconfigured);
    expect(stops(), isTrue, reason: 'a new app');

    // flutterfire writes the options last, so a run that fails leaves this,
    // and so does a commit without them.
    write(path, '{}');
    expect(stops(), isTrue, reason: 'the options are a placeholder');
    for (final (platforms, stopped) in [
      (['ios'], true),
      (['android'], false),
      (['android', 'ios'], false),
    ]) {
      write(
        options,
        fillOptions(unconfigured, 'project', platforms: platforms),
      );
      expect(stops(), stopped, reason: 'the options are for $platforms');
    }
    // The developer has the options elsewhere, which only the compiler judges.
    File('${root.path}/$options').deleteSync();
    expect(stops(), isFalse, reason: 'no file of the options');

    expect(
      message,
      allOf(
        contains('$path is missing'),
        contains('$options has no options for Android'),
        contains('Run $_command '),
        endsWith('see the section $readmeHeading of README.md.'),
      ),
    );
  });

  group(
    'an archive for the App Store',
    () {
      /// Gives the app what flutterfire writes for [flavor] on a Mac:
      /// `GoogleService-Info.plist` for the iOS app with [bundleId], where the
      /// script has flutterfire write it, and then the options, for each of
      /// [platforms].
      void configure(
        AppFlavor flavor,
        String? bundleId, {
        List<String> platforms = const ['android', 'ios'],
      }) {
        write(outputOf('ios-out', flavor), _servicePlist(bundleId));
        final options = outputOf('out', flavor);
        write(
          options,
          fillOptions(texts[options]!, 'project', platforms: platforms),
        );
      }

      /// Runs the checks with [shell], as Xcode runs them for a build in
      /// [configuration], with [action], and with code signing allowed unless
      /// [signed] is `false`, and with [path] as the `PATH` when it is given.
      Future<ProcessResult> runChecks({
        String? configuration,
        String action = 'install',
        bool signed = true,
        List<String> shell = const ['/bin/sh'],
        String? path,
      }) =>
          Process.run(
            shell.first,
            [
              ...shell.skip(1),
              '${root.path}/${AppEntryRole.iosStoreChecksFile}',
            ],
            environment: {
              'SRCROOT': '${root.path}/ios',
              'CONFIGURATION':
                  configuration ?? AppEntryRole.iosStoreBuildConfiguration,
              'ACTION': action,
              'CODE_SIGNING_ALLOWED': signed ? 'YES' : 'NO',
              if (path != null) 'PATH': path,
            },
          );

      /// That [result] is of an archive that passed the checks.
      void expectPassed(ProcessResult result, String name) => expect(
            (result.exitCode, '${result.stdout}', '${result.stderr}'),
            (0, '', ''),
            reason: name,
          );

      /// That [result] is of an archive that stopped with one line, an error
      /// of Xcode that says [what] and to run the script on a Mac.
      void expectStopped(ProcessResult result, Matcher what, String name) {
        expect(result.exitCode, 1, reason: '$name: ${result.stderr}');
        expect(result.stderr, isEmpty, reason: name);
        expect(
          result.stdout,
          allOf(
            matches(RegExp(r'^error: [^\n]+\n$')),
            what,
            contains(RegExp('[Rr]un ${RegExp.escape(_command)} ')),
            contains(' on a Mac'),
            endsWith('see the section $readmeHeading of README.md.\n'),
          ),
          reason: name,
        );
      }

      /// That the file of the flavor for a release is missing, and that the
      /// commit needs all that the script writes: the build phase that copies
      /// the file into the app is in the Xcode project.
      Matcher missing() => allOf(
            contains('${outputOf('ios-out', _release)} is missing'),
            contains('and commit what it writes: '),
          );

      /// That the file of the flavor for a release has [bundleId], which is
      /// not that of the app, and that the commit needs the script too, which
      /// the developer changes by hand.
      Matcher isFor(String bundleId) => allOf(
            contains('is for the bundle id "$bundleId", which is not that of'),
            contains(' on a Mac, and commit what changed: '),
          );

      test(
          'stops while the flavor for a release is not configured, also when '
          'another one is', () async {
        expectStopped(await runChecks(), missing(), 'no flavor');

        const other = AppEntryRole.defaultFlavor;
        configure(other, other.bundleIdIn(identity));
        expectStopped(await runChecks(), missing(), other.name);
      });

      test(
          'stops while the options of the flavor for a release have none for '
          'iOS, with its file there', () async {
        // flutterfire writes the options last, so a run that fails leaves the
        // placeholder, and so does a commit of the file alone.
        final options = outputOf('out', _release);
        final noOptions = contains('$options has no options for iOS');
        configure(_release, releaseId);
        write(options, texts[options]!);
        expectStopped(await runChecks(), noOptions, 'a placeholder');
        configure(_release, releaseId, platforms: ['android']);
        expectStopped(await runChecks(), noOptions, 'only for Android');

        configure(_release, releaseId, platforms: ['ios']);
        expectPassed(await runChecks(), 'only for iOS');
        // The developer has the options elsewhere, which only the compiler
        // judges.
        File('${root.path}/$options').deleteSync();
        expectPassed(await runChecks(), 'no file of the options');
      });

      test('passes once the flavor for a release is configured', () async {
        configure(_release, releaseId);

        expectPassed(await runChecks(), 'as the app has its id');

        // Xcode writes an id with a hyphen in quotes, and one without in none.
        final id = RegExp('(PRODUCT_BUNDLE_IDENTIFIER = )"?([^";]+)"?;');
        for (final quote in ['"', '']) {
          write(
            AppEntryRole.xcodeProjectFile,
            texts[AppEntryRole.xcodeProjectFile]!.replaceAllMapped(
              id,
              (setting) => '${setting[1]}$quote${setting[2]}$quote;',
            ),
          );
          expectPassed(await runChecks(), 'the id between "$quote"');
        }
      });

      test(
          'stops when the file of the flavor for a release is for another '
          'iOS app than that of the flavor in the Xcode project', () async {
        for (final (name, bundleId) in [
          (
            'the app of another flavor',
            AppEntryRole.defaultFlavor.bundleIdIn(identity),
          ),
          ('an id that starts with that of the app', '${releaseId}s'),
          (
            'an id that the one of the app starts with',
            releaseId.substring(0, releaseId.length - 1),
          ),
          ('an id with other signs', releaseId.replaceAll('.', '-')),
          ('the tests of the app', '$releaseId.RunnerTests'),
        ]) {
          configure(_release, bundleId);
          expectStopped(await runChecks(), isFor(bundleId), name);
        }

        configure(_release, null);
        expectStopped(await runChecks(), isFor(''), 'no bundle id');

        // The developer changed the id of the app in the Xcode project alone.
        configure(_release, releaseId);
        write(
          AppEntryRole.xcodeProjectFile,
          texts[AppEntryRole.xcodeProjectFile]!
              .replaceAll(releaseId, 'com.acme.shop'),
        );
        expectStopped(await runChecks(), isFor(releaseId), 'a new id');
        configure(_release, 'com.acme.shop');
        expectPassed(await runChecks(), 'the new id in both');
      });

      test(
          'passes with any file of the flavor for a release when only Xcode '
          'can tell the id of the app, not the text of its project', () async {
        final project = texts[AppEntryRole.xcodeProjectFile]!;
        final setting = RegExp(
          r'\n\s*PRODUCT_BUNDLE_IDENTIFIER = "?'
          '${RegExp.escape(releaseId)}"?;',
        );
        expect(project, contains(setting));
        configure(_release, 'com.acme.shop');
        expectStopped(await runChecks(), isFor('com.acme.shop'), 'as text');

        for (final (name, line) in [
          ('a build setting', r'"$(APP_ID)"'),
          ('a build setting in braces', r'"${APP_ID}"'),
          ('a part of it is a build setting', r'"com.acme.$(APP_NAME)"'),
          // The tests of the app still have theirs in the project.
          ('no setting, as with an .xcconfig file', null),
        ]) {
          write(
            AppEntryRole.xcodeProjectFile,
            project.replaceAll(
              setting,
              line == null
                  ? ''
                  : '\n\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = $line;',
            ),
          );
          expectPassed(await runChecks(), name);
        }

        File('${root.path}/${outputOf('ios-out', _release)}').deleteSync();
        expectStopped(await runChecks(), missing(), 'no file');
      });

      test(
          'uses only tools that Linux has too, which it finds on the PATH, '
          'not those of macOS', () async {
        // The tools of POSIX alone, each where this machine has it.
        final bin = Directory('${root.path}/bin')..createSync();
        for (final tool in const ['grep', 'sed', 'tr']) {
          final found = ['/usr/bin/$tool', '/bin/$tool']
              .firstWhere((file) => File(file).existsSync());
          Link('${bin.path}/$tool').createSync(found);
        }
        // A restricted bash runs no command by a path, such as
        // /usr/libexec/PlistBuddy.
        Future<ProcessResult> restricted() => runChecks(
              shell: const ['/bin/bash', '-r'],
              path: bin.path,
            );

        expectStopped(await restricted(), missing(), 'not configured');
        configure(_release, 'com.acme.shop');
        expectStopped(await restricted(), isFor('com.acme.shop'), 'other');
        configure(_release, releaseId);
        expectPassed(await restricted(), 'configured');
      });

      test('lets every other build through without the file', () async {
        for (final (name, run) in [
          (
            'an archive that Xcode does not sign',
            () => runChecks(signed: false),
          ),
          (
            'a build of another flavor',
            () => runChecks(
                  configuration: 'Release-${AppEntryRole.defaultFlavor.name}',
                ),
          ),
          ('a build that is no archive', () => runChecks(action: 'build')),
        ]) {
          expectPassed(await run(), name);
        }
      });
    },
    testOn: '!windows',
  );
}
