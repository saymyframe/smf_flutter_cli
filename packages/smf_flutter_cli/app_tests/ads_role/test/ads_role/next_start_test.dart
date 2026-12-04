// A test that continuous integration runs in the apps with the ads role,
// whichever module provides it: the next start of the app, initAds()
// again, after the user consented on the first launch, allows ads at once,
// from what the consent framework of the provider kept, before it asks the
// framework again.
//
// It knows only the role. The start-up of the app runs once, with
// bootstrap(), which shows no first frame, so no consent form shows on its
// own. Each expectation gives its reason.
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/ads/ads_service.dart';
import 'package:{{app_name}}/core/ads/app_ads.dart';

import 'ads_role.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'the next start allows ads at once once the user consented',
    (tester) async {
      await startUp(tester);
      late final AdsConsent kept;
      await inRealTime(tester, 'the consent and the next start', () async {
        await createAdsService().showConsentFormIfRequired();
        await initAds();
        kept = await createAdsService().consent();
      });
      expect(
        appAds.canRequestAds.value,
        isTrue,
        reason: 'The next start reads what the consent framework kept, '
            'without the network, and allows ads at once.',
      );
      expect(
        kept.canRequestAds,
        isTrue,
        reason: 'The service of the next start has what the consent '
            'framework kept.',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
