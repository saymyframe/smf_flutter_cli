// A test that continuous integration runs in the apps of the fixture
// modules with every module that have the fixture gates and the second
// fixture feature, whichever modules provide the router and the ads role:
// neither the consent form of the ads nor an interstitial ad shows while
// the user is in the flow of a guard of the routes, as the ads role says.
// While a gate does not allow, its flow keeps the user, and so does the
// target of a guard that stands for a condition while it is open over a
// page, which the router tells the listener of the screen that the template
// of the role gives it. Once the user is out of every flow, the consent
// form shows, after the router told of the screen, and an interstitial ad
// that is due shows.
//
// It is a test of the ads role and of the router role: the template of the
// ads role knows the guards only through what the router role publishes,
// and the router has to tell the listeners of the screen of the target of
// the guard. It uses what the tests of the ads role, of router_screens, of
// router_guards and of router_conditions share, which every app that it
// applies to has: appAds over a service of the tests whose consent form is
// required, a controller of the test with an interstitial ad that is due,
// and the gates and the badge of the fixture, which the test closes and
// opens. Each expectation gives its reason.
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/ads/app_ads.dart';
import 'package:{{app_name}}/core/router/navigation.dart';
import 'package:{{app_name}}/features/fake_gate/fixture_gates.dart';

import 'ads_role/ads_role.dart' hide startApp;
import 'conditions.dart';
import 'guards.dart';
import 'screens.dart';

/// Whether [service] showed the consent form.
bool _formShown(ScriptedAds service) =>
    service.calls.contains('showConsentFormIfRequired');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'no consent form and no interstitial ad shows while a gate does not '
    'allow, nor while the target of a guard of a condition is open over a '
    'page, and both show out of every flow',
    (tester) async {
      await startApp(tester);
      expect(
        heard(),
        [startScreen],
        reason: 'With guards that allow, the app starts on its start screen.',
      );
      var clock = DateTime.now().toUtc();
      final ads = AppAdsController(now: () => clock);
      final interstitials = ScriptedAds(kept: consented);
      await inRealTime(tester, 'a controller of the test', () async {
        await ads.start(interstitials);
        ads.noteFirstFrame();
        // The SDK starts, and the first call loads an interstitial ad.
        for (var turn = 0; turn < 10; turn++) {
          await Future<void>.delayed(Duration.zero);
        }
        await ads.showInterstitialIfDue();
      });
      clock = clock.add(const Duration(hours: 1));

      // A gate that does not allow.
      fixtureGate.value = false;
      await tester.pumpAndSettle();
      expect(
        heard(),
        [gateScreen],
        reason: 'While a gate does not allow, the router shows its target.',
      );
      final whileGateCloses = ScriptedAds();
      await inRealTime(
        tester,
        'a start of the ads',
        () => appAds.start(whileGateCloses),
      );
      await showFrames(tester);
      final formWhileGateCloses = _formShown(whileGateCloses);
      late final bool adWhileGateCloses;
      await inRealTime(tester, 'an interstitial ad', () async {
        adWhileGateCloses = await ads.showInterstitialIfDue();
      });
      fixtureGate.value = true;
      await tester.pumpAndSettle();
      await showFrames(tester);
      final formOnceGateAllows = _formShown(whileGateCloses);

      // The target of the guard of the badge, open over a page.
      final below = await toDetails(tester, 1);
      await takeBadge(tester);
      pushed(below.nav.fakeSecond.members());
      await tester.pumpAndSettle();
      expect(
        heard(),
        [gateScreen],
        reason: 'A request for a route whose condition does not hold opens '
            'the target of its guard over the page.',
      );
      final inTheFlow = ScriptedAds();
      await inRealTime(
        tester,
        'a start of the ads',
        () => appAds.start(inTheFlow),
      );
      await showFrames(tester);
      final formInTheFlow = _formShown(inTheFlow);
      late final bool adInTheFlow;
      await inRealTime(tester, 'an interstitial ad', () async {
        adInTheFlow = await ads.showInterstitialIfDue();
      });

      // Back out of the flow.
      await back(tester);
      expect(
        heard(),
        [detailsScreen(1)],
        reason: 'Back from the target of a guard of a condition returns to '
            'the page below it.',
      );
      await showFrames(tester);
      final formOutOfEveryFlow = _formShown(inTheFlow);
      late final bool adOutOfEveryFlow;
      await inRealTime(tester, 'an interstitial ad', () async {
        adOutOfEveryFlow = await ads.showInterstitialIfDue();
      });
      await giveBadge(tester);

      expect(
        formWhileGateCloses,
        isFalse,
        reason: 'No consent form shows while a gate of the routes does not '
            'allow: the user is in its flow.',
      );
      expect(
        adWhileGateCloses,
        isFalse,
        reason: 'No interstitial ad shows while a gate of the routes does '
            'not allow: the user is in its flow.',
      );
      expect(
        formOnceGateAllows,
        isTrue,
        reason: 'Once the gate allows, the router tells of the screen that '
            'the app starts on, and the consent form shows.',
      );
      expect(
        formInTheFlow,
        isFalse,
        reason: 'No consent form shows while the target of a guard of a '
            'condition is open over a page: the user is in its flow.',
      );
      expect(
        adInTheFlow,
        isFalse,
        reason: 'No interstitial ad shows while the target of a guard of a '
            'condition is open over a page: the user is in its flow.',
      );
      expect(
        formOutOfEveryFlow,
        isTrue,
        reason: 'Once the user is out of every flow of a guard, the router '
            'tells of the page below, and the consent form shows.',
      );
      expect(
        adOutOfEveryFlow,
        isTrue,
        reason: 'Once the user is out of every flow of a guard, an '
            'interstitial ad that is due shows.',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
