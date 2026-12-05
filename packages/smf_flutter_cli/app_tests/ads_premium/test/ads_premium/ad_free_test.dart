// A test that continuous integration runs in the apps with the ads role and
// the purchases role, whichever modules provide them: a user with premium
// access sees no ads. Once the user bought a plan through appPurchases, or
// the mocks of a module bought one before the start, appAds is ad-free:
// the app shows no ads, a banner takes no room, and no interstitial ad
// shows.
//
// It knows only the two roles, and takes its helpers from the test of the
// ads role, which runs in every app that this test runs in. The app starts
// once, with main(). Each expectation gives its reason.
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/ads/app_ads.dart';
import 'package:{{app_name}}/core/purchases/app_purchases.dart';

import '../ads_role/ads_role.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'a user with premium access sees no ads',
    (tester) async {
      await startApp(tester);
      if (!appPurchases.hasPremium.value) {
        await inRealTime(tester, 'a purchase', () async {
          final plans = await appPurchases.plans();
          await appPurchases.purchase(plans.first);
        });
      }
      await showFrames(tester);
      expect(
        appPurchases.hasPremium.value,
        isTrue,
        reason: 'The user bought a plan.',
      );
      expect(
        appAds.adFree.value,
        isTrue,
        reason: 'The app is ad-free while the user has premium access.',
      );
      expect(appAds.showsAds.value, isFalse);
      await showBannerPage(tester);
      await showFrames(tester);
      expect(
        tester.getSize(pageBanner).height,
        0,
        reason: 'A banner takes no room while the user has premium access.',
      );
      late final bool shown;
      await inRealTime(tester, 'an interstitial ad', () async {
        await appAds.showInterstitialIfDue();
        shown = await appAds.showInterstitialIfDue();
      });
      expect(
        shown,
        isFalse,
        reason: 'No interstitial ad shows while the user has premium access.',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
