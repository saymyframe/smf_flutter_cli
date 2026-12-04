// A test that continuous integration runs in the apps with the admob module:
// the probe of the module, which the start check runs on a device. After the
// start-up of the app, on a first launch in the European Economic Area, it
// finds nothing wrong and loads nothing, since the user has to answer the
// consent form first. Once UMP allows ads, it loads a test banner through the
// service of the module, and takes a failure of the network or no ad to fill
// for no problem, by the codes of each platform, but reports any other code,
// a banner that failed without an error, and UMP that does not answer in
// time. It loads nothing while the app is ad-free.
//
// It uses the mocks of the module, and the helpers of the test of the ads
// role, which runs in every app with the module. Each expectation gives its
// reason.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/ads/admob_ads_service.dart';
import 'package:{{app_name}}/core/ads/app_ads.dart';

import '../../integration_test/admob/probe.dart';
import '../admob_mocks.dart';
import '../ads_role/ads_role.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  const timeout = Timeout(Duration(minutes: 2));

  /// What the probe finds with [ads] and a service with Google's test
  /// units, in real time.
  Future<List<String>> problemsWith(
    WidgetTester tester,
    AppAdsController ads, {
    Duration wait = admobWait,
  }) async {
    late final List<String> problems;
    await inRealTime(tester, 'the probe', () async {
      problems = await problemsOfAdMob(
        ads,
        AdMobAdsService(live: false),
        wait: wait,
      );
    });
    return problems;
  }

  testWidgets(
    'the probe finds nothing wrong after the start-up, and loads nothing '
    'before the user answered the consent form',
    (tester) async {
      await startUp(tester);
      final device = mockAdMob()..asked = true;
      late final List<String> problems;
      await inRealTime(tester, 'the probe', () async {
        problems = await probeAdMob(() async {});
      });
      expect(problems, isEmpty, reason: 'The ads of the app are as they are.');
      expect(
        device.loaded,
        isEmpty,
        reason: 'No ad loads before the user answered the consent form.',
      );
    },
    timeout: timeout,
  );

  for (final (platform, passing, failing) in const [
    (TargetPlatform.android, [2, 3], [0, 1]),
    (TargetPlatform.iOS, [1, 2], [0, 3]),
  ]) {
    testWidgets(
      'on ${platform.name}, the probe loads a test banner once UMP allows '
      'ads, and takes the codes $passing of a failed load for no problem, '
      'and not $failing',
      (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        try {
          await startUp(tester);
          final device = mockAdMob()
            ..asked = true
            ..consented = true;
          expect(
            await problemsWith(tester, AppAdsController()),
            isEmpty,
            reason: 'A test banner loads once UMP allows ads.',
          );
          expect(
            [for (final ad in device.loaded) ad.kind],
            ['banner'],
            reason: 'The probe loads a banner through the service.',
          );
          for (final code in passing) {
            device.nextLoadError = MockLoadError(code, 'No ad.');
            expect(
              await problemsWith(tester, AppAdsController()),
              isEmpty,
              reason: 'The code $code on ${platform.name} is a failure of the '
                  'network or no ad to fill, which a device of CI may get.',
            );
          }
          for (final code in failing) {
            device.nextLoadError = MockLoadError(code, 'Bad request.');
            expect(
              await problemsWith(tester, AppAdsController()),
              [
                'The test banner failed to load with the code $code: Bad '
                    'request.'
              ],
              reason: 'Any other code tells of a problem of the app.',
            );
          }
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
      timeout: timeout,
    );
  }

  testWidgets(
    'the probe reports UMP that does not answer in time, and loads nothing '
    'while the app is ad-free',
    (tester) async {
      await startUp(tester);
      final device = mockAdMob();
      expect(
        await problemsWith(
          tester,
          AppAdsController(),
          wait: const Duration(milliseconds: 300),
        ),
        [
          'UMP, the consent framework of Google, did not answer within 300 '
              'ms whether the user needs to consent.',
        ],
        reason: 'The probe waits for UMP, and says so when it does not '
            'answer.',
      );

      device
        ..asked = true
        ..consented = true;
      final adFree = AppAdsController();
      await inRealTime(
        tester,
        'an ad-free start',
        () => adFree.start(ScriptedAds(), adFree: [ValueNotifier(true)]),
      );
      expect(await problemsWith(tester, adFree), isEmpty);
      expect(
        device.loaded,
        isEmpty,
        reason: 'An app that is ad-free loads no ad.',
      );
    },
    timeout: timeout,
  );
}
