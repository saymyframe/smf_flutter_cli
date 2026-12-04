// A test that continuous integration runs in the apps with the ads role,
// whichever module provides it: the service of the provider, under the
// convention of the mocks of every provider, on a first launch in the
// European Economic Area. The consent framework allows no ad before the
// user answered the consent form, and the provider loads none; once the
// user consented, ads are allowed and the privacy options are required, a
// banner of the width loads with the height that the provider told before,
// an interstitial ad shows and the user closes it, and the privacy options
// open and close.
//
// It knows only the role. The start-up of the app runs once, with
// bootstrap(), which starts the ads and shows no first frame, so no consent
// form shows on its own. The tests of the file run in their order, on one
// launch of the app. Each expectation gives its reason, which a provider of
// the role with a known bug fails the test with (brokenProviders of the
// fixture registry).
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/ads/ads_service.dart';
import 'package:{{app_name}}/core/ads/app_ads.dart';

import 'ads_role.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  const timeout = Timeout(Duration(minutes: 2));

  testWidgets(
    'a first launch allows no ad before the consent form',
    (tester) async {
      await startUp(tester);
      final service = createAdsService();
      late final AdsConsent kept;
      late final AdsConsent asked;
      await inRealTime(tester, 'consent()', () async {
        kept = await service.consent();
        asked = await service.updateConsent();
      });
      expect(
        kept.canRequestAds,
        isFalse,
        reason: 'the provider allowed ads before the user answered the '
            'consent form, on a first launch',
      );
      expect(
        asked.canRequestAds,
        isFalse,
        reason: 'the provider allowed ads before the user answered the '
            'consent form, once it asked its consent framework',
      );
      expect(
        asked.privacyOptionsRequired,
        isTrue,
        reason: 'The privacy options are required in the European Economic '
            'Area.',
      );
    },
    timeout: timeout,
  );

  testWidgets(
    'the provider loads no ad before the consent form',
    (tester) async {
      await startUp(tester);
      final service = createAdsService();
      AdsBanner? banner;
      AdsInterstitial? interstitial;
      await inRealTime(tester, 'a load', () async {
        banner = await service.loadBanner(360);
        interstitial = await service.loadInterstitial();
      });
      expect(banner, isNull, reason: 'a banner loaded before consent');
      expect(
        interstitial,
        isNull,
        reason: 'an interstitial ad loaded before consent',
      );
    },
    timeout: timeout,
  );

  testWidgets(
    'once the user consented, a banner of the width loads with the height '
    'that the provider told, an interstitial ad shows, and the privacy '
    'options open',
    (tester) async {
      await startUp(tester);
      final service = createAdsService();
      late final AdsConsent answered;
      double? height;
      AdsBanner? banner;
      AdsInterstitial? interstitial;
      bool? shown;
      late final AdsConsent options;
      await inRealTime(tester, 'the ads', () async {
        answered = await service.showConsentFormIfRequired();
        await service.start();
        height = await service.bannerHeight(360);
        banner = await service.loadBanner(360);
        interstitial = await service.loadInterstitial();
        shown = await interstitial?.show();
        interstitial?.dispose();
        options = await service.showPrivacyOptions();
      });
      expect(
        answered,
        const AdsConsent(canRequestAds: true, privacyOptionsRequired: true),
        reason: 'Once the user consented, ads are allowed, and the privacy '
            'options are required.',
      );
      expect(
        height,
        greaterThan(0),
        reason: 'The provider tells the height of a banner before it loads.',
      );
      expect(banner, isNotNull, reason: 'A banner loads.');
      expect(
        banner!.size.width,
        lessThanOrEqualTo(360),
        reason: 'A banner is no wider than its strip.',
      );
      expect(
        banner!.size.height,
        height,
        reason: 'A banner is as high as the provider told before.',
      );
      banner!.dispose();
      expect(interstitial, isNotNull, reason: 'An interstitial ad loads.');
      expect(
        shown,
        isTrue,
        reason: 'An interstitial ad shows, and completes once the user '
            'closed it.',
      );
      expect(
        options.canRequestAds,
        isTrue,
        reason: 'The privacy options open, and the user closes them.',
      );
    },
    timeout: timeout,
  );
}
