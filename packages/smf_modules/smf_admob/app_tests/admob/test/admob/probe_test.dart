// A test that continuous integration runs in the apps with the admob module:
// the probe of the module, which the start check runs on a device. After the
// start-up of the app, on a first launch in the European Economic Area, it
// finds nothing wrong and loads nothing, since the user has to answer the
// consent form first. Once UMP allows ads, it loads a test banner through the
// service of the module, and takes a failure of the network or no ad to fill
// for no problem, by the codes of each platform, but reports any other code,
// a banner that failed without an error, and UMP that does not tell the
// status of the consent in time. While UMP does not know whether the user
// needs to consent, the probe asks it again after an update that UMP fails
// for the network, as on a device of CI whose network comes up a while after
// the start of the app, reports an update that fails with another code, and
// finds nothing when no update reaches Google in its time. It loads nothing
// while the app is ad-free.
//
// It uses the mocks of the module, and the helpers of the test of the ads
// role, which runs in every app with the module. Each expectation gives its
// reason.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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
    Duration timeout = consentUpdateTimeout,
    Duration interval = const Duration(milliseconds: 100),
  }) async {
    late final List<String> problems;
    await inRealTime(tester, 'the probe', () async {
      problems = await problemsOfAdMob(
        ads,
        AdMobAdsService(live: false),
        wait: wait,
        timeout: timeout,
        interval: interval,
      );
    });
    return problems;
  }

  /// What the probe prints while [action] runs.
  Future<List<String>> printedBy(Future<void> Function() action) async {
    final printed = <String>[];
    final print = debugPrint;
    debugPrint = (message, {wrapWidth}) => printed.add(message ?? '');
    try {
      await action();
    } finally {
      debugPrint = print;
    }
    return printed;
  }

  /// How many updates of UMP reached [device].
  int updatesOf(MockAdMob device) => [
        for (final method in device.methods)
          if (method == 'ConsentInformation#requestConsentInfoUpdate') method,
      ].length;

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

  for (final (platform, network, other) in const [
    (TargetPlatform.android, [2, 4], 1),
    (TargetPlatform.iOS, [3], 1),
  ]) {
    testWidgets(
      'on ${platform.name}, while UMP does not know whether the user needs '
      'to consent, the probe asks it again after an update that UMP fails '
      'for the network, with the codes $network, and loads a test banner '
      'once an update reached Google',
      (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        try {
          await startUp(tester);
          final device = mockAdMob()..inEea = false;
          device.updateErrors.addAll([
            for (final code in network)
              PlatformException(
                code: '$code',
                message: 'A TLS error caused the secure connection to fail.',
              ),
          ]);
          expect(
            await problemsWith(tester, AppAdsController()),
            isEmpty,
            reason: 'A device of CI has its network only a while after the '
                'start of the app, so an update that UMP fails for the '
                'network tells nothing of the app, and the probe asks UMP '
                'again.',
          );
          expect(
            updatesOf(device),
            network.length + 1,
            reason: 'The probe asks UMP once more after each update that '
                'failed for the network, until one reaches Google.',
          );
          expect(
            [for (final ad in device.loaded) ad.kind],
            ['banner'],
            reason: 'Once an update reached Google outside the European '
                'Economic Area, UMP allows ads, and the probe loads a test '
                'banner.',
          );

          final failing = mockAdMob();
          failing.updateErrors.add(
            PlatformException(code: '$other', message: 'Internal error.'),
          );
          expect(
            await problemsWith(tester, AppAdsController()),
            [
              'UMP failed to tell whether the user needs to consent: '
                  'Internal error. (code $other)',
            ],
            reason: 'An update that UMP fails with a code that is no '
                'failure of the network tells of a problem of the app.',
          );
          expect(
            updatesOf(failing),
            1,
            reason: 'The probe does not ask UMP again after such an update.',
          );
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
      timeout: timeout,
    );
  }

  testWidgets(
    'the probe finds nothing, prints why and loads nothing when no update '
    'reaches Google in its time, failed for the network or unanswered',
    (tester) async {
      await startUp(tester);
      final down = mockAdMob()..inEea = false;
      down.updateErrors.addAll([
        for (var i = 0; i < 100; i++)
          PlatformException(code: '2', message: 'No network.'),
      ]);
      late List<String> problems;
      var printed = await printedBy(() async {
        problems = await problemsWith(
          tester,
          AppAdsController(),
          timeout: const Duration(milliseconds: 600),
        );
      });
      expect(problems, isEmpty, reason: 'No update reached Google.');
      expect(
        updatesOf(down),
        greaterThan(1),
        reason: 'The probe asked UMP again within its time.',
      );
      expect(
        printed.last,
        allOf(
          contains('no update reached UMP in 600 ms'),
          contains('for the network: No network. (code 2)'),
        ),
        reason: 'The log tells why the probe found nothing.',
      );
      expect(down.loaded, isEmpty, reason: 'UMP allows no ads yet.');

      final silent = mockAdMob()..inEea = false;
      final hold = Completer<void>();
      silent.holds['ConsentInformation#requestConsentInfoUpdate'] = hold;
      printed = await printedBy(() async {
        problems = await problemsWith(
          tester,
          AppAdsController(),
          timeout: const Duration(milliseconds: 300),
        );
      });
      hold.complete();
      expect(problems, isEmpty, reason: 'No update reached Google.');
      expect(
        printed.last,
        contains('UMP left its last update unanswered.'),
        reason: 'The log tells why the probe found nothing.',
      );
      expect(silent.loaded, isEmpty, reason: 'UMP allows no ads yet.');
    },
    timeout: timeout,
  );

  testWidgets(
    'the probe reports UMP that does not tell the status of the consent in '
    'time, and loads nothing while the app is ad-free',
    (tester) async {
      await startUp(tester);
      final device = mockAdMob();
      final hold = Completer<void>();
      device.holds['ConsentInformation#getConsentStatus'] = hold;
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
      hold.complete();
      device.holds.clear();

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
