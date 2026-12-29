import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_firebase_core/smf_firebase_core.dart';
import 'package:smf_firebase_crashlytics/smf_firebase_crashlytics.dart';
import 'package:smf_firebase_crashlytics/src/crashlytics_phase.dart';
import 'package:smf_flutter_core/smf_flutter_core.dart';
import 'package:smf_pipeline/smf_pipeline.dart';
import 'package:smf_pipeline/testing.dart';
import 'package:test/test.dart';

import 'support/crashlytics_phases.dart';

void main() {
  group('the build phase for Crashlytics that the tests repeat', () {
    test(
        'is that of the flutterfire_cli that the README of the app activates, '
        'and of the lowest that it accepts', () async {
      const modules = [
        FlutterCoreModule(),
        FirebaseCoreModule(),
        FirebaseCrashlyticsModule(),
      ];
      final result = await ContractHarness(ModuleRegistry(modules)).check(
        const ContractCase(
          'crashlytics',
          requested: [FirebaseCrashlyticsModule.id],
        ),
      );
      final readme = result.app!.texts[AppEntryRole.readmeFile]!;
      final (:activated, :lowest) = flutterfireVersionsOf(readme);

      for (final version in {activated, lowest}) {
        expect(
          crashlyticsPhases.keys,
          contains(version),
          reason: 'Compare lib/src/firebase/firebase_apple_writes.dart of '
              'flutterfire_cli $version with the phases of '
              'test/support/crashlytics_phases.dart, and add its phase.',
        );
      }
    });

    for (final version in ['1.4.1', '1.5.0']) {
      test(
          'of $version looks for the upload script in the build directory of '
          'Xcode, which the script of the module changes', () {
        final phase = crashlyticsPhases[version]!;

        expect(
          crashlyticsScriptInBuildDirectory.allMatches(phase),
          hasLength(2),
        );
        expect(phase, isNot(contains(crashlyticsScriptInApp)));
      });
    }

    test(
        'of 1.5.0 has the debug symbols that it uploads as its inputs, which '
        'that of 1.4.1 lacks, and the same script', () {
      expect(crashlyticsPhaseInputs('1.4.1'), isEmpty);
      expect(crashlyticsPhaseInputs('1.5.0'), [
        r'${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}',
        r'${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}/Contents/Info.plist',
        r'${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}/Contents/Resources/DWARF/${EXECUTABLE_NAME}',
        r'$(TARGET_BUILD_DIR)/$(EXECUTABLE_PATH)',
      ]);
      expect(
        crashlyticsPhaseScript('1.5.0'),
        crashlyticsPhaseScript('1.4.1'),
      );
    });

    test('of 1.4.0 does not, so the script leaves it as it is', () {
      expect(
        crashlyticsPhases['1.4.0'],
        isNot(contains(crashlyticsScriptInBuildDirectory)),
      );
    });
  });
}
