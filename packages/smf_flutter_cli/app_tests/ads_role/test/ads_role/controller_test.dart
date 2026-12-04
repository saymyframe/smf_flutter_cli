// A test that continuous integration runs in the apps with the ads role,
// whichever module provides it: controllers of the test, each with a clock
// of its own and a service of the test that scripts what a provider
// answers. No SDK starts, no ad loads and no consent form shows before the
// consent framework allows ads; no form shows before the first frame or
// while the app is ad-free; the SDK starts once; an interstitial ad shows
// as AdsPolicy says, one at a time; the ad-free state stops the banners and
// the interstitial ads and drops the next one; and a failure of the service
// counts as no ads.
//
// It knows only the role. It runs the start-up of the app once, as main()
// runs it, since a guard of the routes that the mocks of a module open for
// the tests of the app, such as a sign-in whose mocks sign an account up,
// allows only once the app started, and a controller shows no consent form
// and no interstitial ad in the flow of a guard. Each expectation gives its
// reason.
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/bootstrap.dart';
import 'package:{{app_name}}/core/ads/app_ads.dart';

import 'ads_role.dart';

/// Lets what is on its way happen: a few turns of the event loop.
Future<void> _settle() async {
  for (var turn = 0; turn < 10; turn++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The handlers of errors that the start-up installs, such as those of
  // crash reporting, and the builder of the widget of an error go back to
  // those of the tests once it returns.
  setUpAll(() async {
    final onError = FlutterError.onError;
    final onPlatformError = PlatformDispatcher.instance.onError;
    final errorWidgetBuilder = ErrorWidget.builder;
    try {
      await bootstrap();
    } finally {
      FlutterError.onError = onError;
      PlatformDispatcher.instance.onError = onPlatformError;
      ErrorWidget.builder = errorWidgetBuilder;
    }
  });

  /// The time of the clock of the controllers of the tests.
  var clock = DateTime.utc(2026, 1, 1, 12);

  /// A controller of the tests, at the time of [clock].
  AppAdsController controller() => AppAdsController(now: () => clock);

  test(
      'no SDK starts, no ad loads and no consent form shows before the '
      'consent framework allows ads, nor a form before the first frame',
      () async {
    final service = ScriptedAds();
    final ads = controller();
    await ads.start(service);
    await _settle();
    expect(
      await ads.loadBanner(360),
      isNull,
      reason: 'No banner loads before the consent framework allows ads.',
    );
    expect(await ads.showInterstitialIfDue(), isFalse);
    expect(
      service.calls,
      ['consent', 'updateConsent'],
      reason: 'The start reads what the consent framework kept and asks it '
          'again, and requests no ad, starts no SDK and shows no consent '
          'form before the first frame.',
    );
    expect(ads.privacyOptionsRequired.value, isTrue);

    ads.noteFirstFrame();
    await _settle();
    expect(
      service.calls.skip(2),
      ['showConsentFormIfRequired', 'start'],
      reason: 'Once the first frame showed, the consent form shows, and the '
          'SDK starts once the user consented.',
    );
    expect(ads.canRequestAds.value, isTrue);
    expect(ads.showsAds.value, isTrue);

    ads.noteFirstFrame();
    await _settle();
    expect(
      service.calls,
      hasLength(4),
      reason: 'The consent form shows once a launch, and the SDK starts '
          'once.',
    );
  });

  test(
      'no consent form shows while the app is ad-free, and it shows once '
      'the app is no longer', () async {
    final service = ScriptedAds();
    final free = ValueNotifier(true);
    final ads = controller();
    await ads.start(service, adFree: [free]);
    ads.noteFirstFrame();
    await _settle();
    expect(ads.adFree.value, isTrue);
    expect(
      service.calls,
      isNot(contains('showConsentFormIfRequired')),
      reason: 'The app asks for no consent to ads that the user does not '
          'get.',
    );

    free.value = false;
    await _settle();
    expect(
      service.calls,
      containsAllInOrder(['showConsentFormIfRequired', 'start']),
      reason: 'Once the app is no longer ad-free, the consent form shows.',
    );
    expect(ads.showsAds.value, isTrue);
  });

  test(
      'an interstitial ad shows as AdsPolicy says, one at a time, and the '
      'ad-free state stops the banners and the interstitial ads and drops '
      'the next one', () async {
    final service = ScriptedAds(kept: consented);
    final free = ValueNotifier(false);
    final ads = controller();
    await ads.start(service, adFree: [free]);
    ads.noteFirstFrame();
    await _settle();
    service.calls.clear();

    expect(await ads.showInterstitialIfDue(), isFalse);
    await _settle();
    expect(
      service.calls,
      ['loadInterstitial'],
      reason: 'The first call loads the interstitial ad that a later call '
          'shows.',
    );
    expect(
      await ads.showInterstitialIfDue(),
      isFalse,
      reason: 'No interstitial ad shows in the first minute after the first '
          'frame (AdsPolicy.quietAfterStart).',
    );
    clock = clock.add(AdsPolicy.quietAfterStart);
    final first = ads.showInterstitialIfDue();
    expect(
      await ads.showInterstitialIfDue(),
      isFalse,
      reason: 'A call while another is on its way shows nothing.',
    );
    expect(await first, isTrue, reason: 'An interstitial ad is due.');
    expect(
      await ads.showInterstitialIfDue(),
      isFalse,
      reason: 'At most one call of AdsPolicy.callsPerInterstitial shows an '
          'ad.',
    );
    expect(
      await ads.showInterstitialIfDue(),
      isFalse,
      reason: 'No interstitial ad shows within AdsPolicy.between of the last '
          'one.',
    );
    clock = clock.add(AdsPolicy.between);
    await _settle();

    free.value = true;
    await _settle();
    expect(ads.showsAds.value, isFalse);
    expect(
      service.calls.last,
      'dispose interstitial',
      reason: 'The ad-free state drops the next interstitial ad.',
    );
    expect(await ads.loadBanner(360), isNull);
    expect(
      await ads.showInterstitialIfDue(),
      isFalse,
      reason: 'No interstitial ad shows while the app is ad-free.',
    );
  });

  test('a failure of the service counts as no ads, and as false', () async {
    final service = ScriptedAds(kept: consented)
      ..failing.addAll({'start', 'showPrivacyOptions'});
    final ads = controller();
    await ads.start(service);
    await _settle();
    expect(
      ads.showsAds.value,
      isFalse,
      reason: 'An SDK that did not start shows no ads.',
    );
    expect(await ads.showPrivacyOptions(), isFalse);
    expect(
      await AppAdsController().showPrivacyOptions(),
      isFalse,
      reason: 'A controller that has not started opens nothing.',
    );
  });
}
