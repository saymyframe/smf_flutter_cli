// The build phase for Crashlytics that `flutterfire configure` adds on macOS
// with the gem xcodeproj, repeated with the Ruby of the machine and its gem
// on the Xcode project of an app of SMF with Crashlytics, and the fix of the
// phase; without the gem, the tests are skipped.
@TestOn('mac-os')
library;

import 'dart:convert';
import 'dart:io';

import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_firebase_core/smf_firebase_core.dart';
import 'package:smf_firebase_crashlytics/smf_firebase_crashlytics.dart';
import 'package:smf_firebase_crashlytics/src/crashlytics_phase.dart';
import 'package:smf_flutter_core/smf_flutter_core.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';

import 'support/crashlytics_phases.dart';
import 'support/ruby.dart';

void main() {
  final ruby = rubyOnPath();
  final xcodeproj = ruby == null ? null : xcodeprojVersion(ruby);
  late String project;
  late String fixScript;
  late Directory app;
  late File file;

  setUpAll(() async {
    const modules = [
      FlutterCoreModule(),
      FirebaseCoreModule(),
      FirebaseCrashlyticsModule(),
    ];
    final result = await ContractHarness(ModuleRegistry(modules)).check(
      ContractCase(
        'crashlytics',
        requested: [for (final module in modules) module.descriptor.id],
      ),
    );
    project = result.app!.texts[AppEntryRole.xcodeProjectFile]!;
    fixScript = result.app!.texts[crashlyticsPhaseFixScript]!;
  });

  setUp(() {
    app = Directory.systemTemp.createTempSync('smf_xcodeproj_');
    file = File('${app.path}/${AppEntryRole.xcodeProjectFile}')
      ..createSync(recursive: true)
      ..writeAsStringSync(project);
  });

  tearDown(() => app.deleteSync(recursive: true));

  group(
    'with the gem xcodeproj $xcodeproj of the machine',
    () {
      test(
          'flutterfire_cli 1.5.0 adds its phase for Crashlytics to the Xcode '
          'project of an app of SMF as the tests of the module repeat it, last '
          'in the target Runner', () {
        addCrashlyticsPhase(ruby!, app.path, '1.5.0');

        final saved = file.readAsStringSync();
        final phase = RegExp(
          r'\t\t([0-9A-F]{24}) /\* FlutterFire: "flutterfire '
          r'upload-crashlytics-symbols" \*/ = \{.*?\n\t\t\};\n',
          dotAll: true,
        ).firstMatch(saved)!;
        final id = phase[1]!;
        final anyId = RegExp('[0-9A-F]{24}');
        expect(
          phase[0]!.replaceAll(id, '<id>'),
          crashlyticsPhases['1.5.0']!.replaceAll(anyId, '<id>'),
        );
        expect(
          saved,
          contains(
            '/* Thin Binary */,\n'
            '\t\t\t\t$id /* $crashlyticsPhaseName */,\n'
            '\t\t\t);',
          ),
        );
      });

      /// Runs the script of the app that fixes the phase, which must find
      /// something to fix.
      void fix() {
        File('${app.path}/$crashlyticsPhaseFixScript')
          ..createSync(recursive: true)
          ..writeAsStringSync(fixScript);
        final result = Process.runSync(
          Platform.resolvedExecutable,
          [crashlyticsPhaseFixScript],
          workingDirectory: app.path,
          stdoutEncoding: utf8,
          stderrEncoding: utf8,
        );
        expect(result.exitCode, 0, reason: '${result.stderr}');
        expect(
          result.stdout,
          'Fixed the Crashlytics phase in ${AppEntryRole.xcodeProjectFile}\n',
        );
      }

      /// Checks that the gem reads the phase of flutterfire_cli 1.5.0 in the
      /// project, with the path of the upload script replaced, its inputs, and
      /// no phase after it.
      void expectFixedPhase() {
        final phase = crashlyticsPhaseIn(ruby!, app.path);
        expect(
          phase.script,
          crashlyticsPhaseScript('1.5.0').replaceAll(
            crashlyticsScriptInBuildDirectory,
            crashlyticsScriptInApp,
          ),
        );
        expect(phase.inputs, crashlyticsPhaseInputs('1.5.0'));
        expect(phase.after, isEmpty);
      }

      test(
          'the fix points the phase that flutterfire_cli 1.5.0 adds at the '
          'upload script in the app, and leaves its inputs and its place', () {
        addBundleServiceFilePhase(ruby!, app.path);
        addCrashlyticsPhase(ruby, app.path, '1.5.0');

        fix();

        expectFixedPhase();
      });

      test(
          'flutterfire_cli 1.5.0 and the fix after it turn the fixed phase of '
          'an app that 1.4.1 configured before into the one of a new app', () {
        addCrashlyticsPhase(ruby!, app.path, '1.4.1');
        fix();
        final old = crashlyticsPhaseIn(ruby, app.path);
        expect(old.inputs, isEmpty);

        // Each run adds the phase for GoogleService-Info.plist again, after
        // the phase for Crashlytics of the run before it.
        addBundleServiceFilePhase(ruby, app.path);
        expect(
          crashlyticsPhaseIn(ruby, app.path).after,
          [bundleServiceFilePhaseName],
        );
        addCrashlyticsPhase(ruby, app.path, '1.5.0');
        fix();

        expectFixedPhase();
        expect(
          '/* $crashlyticsPhaseName */ = {'.allMatches(file.readAsStringSync()),
          hasLength(1),
        );
      });
    },
    skip: xcodeproj == null ? 'The gem xcodeproj is not installed.' : null,
  );
}
