// A test that continuous integration runs in the apps with the ads role
// that start in a main navigation, whichever modules provide the ads and
// the layout: the strip of the main navigation shows the banner of the app,
// and once the user consented, the banner of the provider, on its mocks.
// The test gives appAds no source of ad-free, so that the banner shows
// whatever the mocks of a module bought.
//
// It knows only the role. The matrix writes the strip of the main
// navigation for it (of_app.dart), and the test is skipped in an app that
// does not start in one. The app starts once, with main(). Each
// expectation gives its reason.
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/ads/app_ads.dart';
import 'package:{{app_name}}/core/ads/app_banner_ad.dart';

import 'ads_role.dart';
import 'of_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'the strip of the main navigation shows the banner of the provider',
    (tester) async {
      await startApp(tester);
      await inRealTime(
        tester,
        'a start of the ads',
        () => appAds.start(createAdsService()),
      );
      await showFrames(tester);
      final strip = shellStrip!;
      final banner = find.descendant(
        of: strip,
        matching: find.byType(AppBannerAd),
      );
      expect(
        banner,
        findsOneWidget,
        reason: 'The strip of the main navigation shows the banner of the '
            'app.',
      );
      expect(
        appAds.showsAds.value,
        isTrue,
        reason: 'The app shows ads once the user consented.',
      );
      expect(
        tester.getSize(banner).height,
        greaterThan(0),
        reason: 'The strip shows the banner of the provider once the user '
            'consented.',
      );
      final stripRect = tester.getRect(strip);
      final bannerRect = tester.getRect(banner);
      expect(
        stripRect.top <= bannerRect.top &&
            bannerRect.bottom <= stripRect.bottom,
        isTrue,
        reason: 'The banner is inside the strip.',
      );
    },
    skip: shellStrip == null,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
