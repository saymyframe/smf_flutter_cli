// A test that continuous integration runs in the apps with the ads role,
// whichever module provides it: the probe of the role, which the start
// check runs on a device. After the start-up, with the service of the
// provider, it finds nothing wrong. It reports a controller that does not
// tell whether the consent framework allows ads as the framework does, and
// a service that does not tell in time what the framework kept, or fails
// to.
//
// It knows only the role. The start-up of the app runs once, with
// bootstrap(). Each expectation gives its reason.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/ads/ads_service.dart';
import 'package:{{app_name}}/core/ads/app_ads.dart';

import '../../integration_test/ads_role/probe.dart';
import 'ads_role.dart';

/// A service of a provider whose [consent] never completes, or throws if
/// [fails], and which tells nothing else.
final class _Silent extends ScriptedAds {
  _Silent({this.fails = false});

  /// Whether [consent] throws rather than never completing.
  final bool fails;

  @override
  Future<AdsConsent> consent() => fails
      ? Future.error(StateError('No framework'))
      : Completer<AdsConsent>().future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  const timeout = Timeout(Duration(minutes: 2));

  /// The problems that the probe finds with [ads] and [service], with a
  /// short wait, in real time.
  Future<List<String>> problemsWith(
    WidgetTester tester,
    AppAdsController ads,
    AdsService service,
  ) async {
    late final List<String> problems;
    await inRealTime(tester, 'the probe', () async {
      problems = await problemsOfAds(
        ads,
        service,
        wait: const Duration(milliseconds: 300),
      );
    });
    return problems;
  }

  testWidgets(
    'the probe finds nothing wrong after the start-up, with the provider',
    (tester) async {
      await startUp(tester);
      late final List<String> problems;
      await inRealTime(tester, 'the probe', () async {
        problems = await probeAds(() async {});
      });
      expect(problems, isEmpty, reason: 'The ads of the app are as they are.');
    },
    timeout: timeout,
  );

  testWidgets(
    'the probe reports a controller that does not tell what the consent '
    'framework tells, and a service that does not tell what it kept',
    (tester) async {
      await startUp(tester);
      expect(
        await problemsWith(
          tester,
          AppAdsController(),
          ScriptedAds(kept: consented),
        ),
        [
          'appAds tells that the consent framework does not allow ads, but the '
              'framework allows them.',
        ],
        reason: 'A controller that never took the consent of the framework '
            'is reported.',
      );
      expect(
        await problemsWith(tester, AppAdsController(), _Silent()),
        [
          'The service of the provider did not tell within 300 ms what the '
              'consent framework kept.',
        ],
        reason: 'A service that does not tell in time is reported.',
      );
      expect(
        await problemsWith(tester, AppAdsController(), _Silent(fails: true)),
        [
          'The service of the provider failed to tell what the consent '
              'framework kept: Bad state: No framework',
        ],
        reason: 'A service that fails to tell is reported.',
      );
    },
    timeout: timeout,
  );
}
