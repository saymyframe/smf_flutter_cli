// A test that continuous integration runs in the apps with the admob module:
// what each call of the service of the module sends to the platform side of
// google_mobile_ads, on Android and on iOS. UMP is asked before the Google
// Mobile Ads SDK starts, which starts only once UMP allows ads, and no ad
// loads before; a debug build asks UMP for the consent form of the European
// Economic Area only on the test device of .env; a banner is the large
// anchored adaptive banner of its width, with the height that Google told
// before; Google's test units unless the build has live ads, which take the
// units of .env; an interstitial ad shows once, until it expires, and the
// user closes it; and a failure answers no ad or what UMP kept, reaches no
// handler of the errors of the app, and only the privacy options throw.
//
// It uses the service of the module, AdMobAdsService, over the mocks of the
// module, and leaves what every provider of the ads role does to the tests
// of the role. Each expectation gives its reason.
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:{{app_name}}/core/ads/admob_ads_service.dart';
import 'package:{{app_name}}/core/ads/ads_service.dart';
import 'package:{{app_name}}/core/env/app_env.dart';

import '../admob_mocks.dart';

/// Google's test units, by platform.
const _testBanner = {
  TargetPlatform.android: 'ca-app-pub-3940256099942544/9214589741',
  TargetPlatform.iOS: 'ca-app-pub-3940256099942544/2435281174',
};
const _testInterstitial = {
  TargetPlatform.android: 'ca-app-pub-3940256099942544/1033173712',
  TargetPlatform.iOS: 'ca-app-pub-3940256099942544/4411468910',
};

/// The ad units of .env, by platform, which the tests of the module give
/// values, but for the interstitial ad of iOS.
final _liveBanner = {
  TargetPlatform.android: AppEnv.admobAndroidBanner,
  TargetPlatform.iOS: AppEnv.admobIosBanner,
};
final _liveInterstitial = {
  TargetPlatform.android: AppEnv.admobAndroidInterstitial,
  TargetPlatform.iOS: AppEnv.admobIosInterstitial,
};

/// The UMP request of [call], a call of requestConsentInfoUpdate.
ConsentRequestParameters _parametersOf(MethodCall call) =>
    (call.arguments as Map<Object?, Object?>)['params']!
        as ConsentRequestParameters;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MockAdMob device;

  /// Has the user consent, and starts [service] once UMP allows ads.
  Future<void> consentAndStart(AdMobAdsService service) async {
    await service.updateConsent();
    await service.showConsentFormIfRequired();
    await service.start();
  }

  for (final platform in const [TargetPlatform.android, TargetPlatform.iOS]) {
    group('on ${platform.name}', () {
      final errors = <Object>[];
      FlutterExceptionHandler? onError;
      bool Function(Object, StackTrace)? onPlatformError;

      setUp(() {
        debugDefaultTargetPlatformOverride = platform;
        device = mockAdMob();
        errors.clear();
        onError = FlutterError.onError;
        onPlatformError = PlatformDispatcher.instance.onError;
        FlutterError.onError = (details) => errors.add(details.exception);
        PlatformDispatcher.instance.onError = (error, stackTrace) {
          errors.add(error);
          return true;
        };
      });

      tearDown(() {
        FlutterError.onError = onError;
        PlatformDispatcher.instance.onError = onPlatformError;
        debugDefaultTargetPlatformOverride = null;
        expect(
          errors,
          isEmpty,
          reason: 'No call of the service reaches a handler of the errors of '
              'the app.',
        );
      });

      test(
          'asks UMP before it starts the SDK, which it starts once UMP allows '
          'ads, and loads no ad before', () async {
        final service = AdMobAdsService();

        await service.start();
        final banner = await service.loadBanner(360);
        final interstitial = await service.loadInterstitial();
        expect(
          device.methods,
          isNot(anyOf(
            contains('MobileAds#initialize'),
            contains('loadBannerAd'),
            contains('loadInterstitialAd'),
          )),
          reason: 'Before UMP allows ads, the service starts no SDK and '
              'requests no ad.',
        );
        expect([banner, interstitial], [isNull, isNull]);

        expect(
          await service.consent(),
          const AdsConsent(canRequestAds: false, privacyOptionsRequired: false),
          reason: 'A first launch allows no ads before UMP was asked.',
        );
        expect(
          await service.updateConsent(),
          const AdsConsent(canRequestAds: false, privacyOptionsRequired: true),
          reason: 'In the European Economic Area, the user needs to consent '
              'and the privacy options are required.',
        );
        expect(
          await service.showConsentFormIfRequired(),
          const AdsConsent(canRequestAds: true, privacyOptionsRequired: true),
          reason: 'Once the user consented, UMP allows ads.',
        );
        expect(device.forms, 1);
        await service.start();
        await service.start();
        expect(
          [
            for (final method in device.methods)
              if (method == 'MobileAds#initialize' ||
                  method == 'ConsentInformation#requestConsentInfoUpdate' ||
                  method ==
                      'UserMessagingPlatform#loadAndShowConsentFormIfRequired')
                method,
          ],
          [
            'ConsentInformation#requestConsentInfoUpdate',
            'UserMessagingPlatform#loadAndShowConsentFormIfRequired',
            'MobileAds#initialize',
          ],
          reason: 'The SDK starts once, after UMP was asked and allowed ads.',
        );
        expect(
          await AdMobAdsService().showConsentFormIfRequired(),
          const AdsConsent(canRequestAds: true, privacyOptionsRequired: true),
          reason: 'A user who consented sees no form again.',
        );
        expect(device.forms, 1);
      });

      test(
          'needs no consent outside the European Economic Area, where UMP '
          'allows ads once it was asked', () async {
        device.inEea = false;
        final service = AdMobAdsService();

        expect(
          await service.updateConsent(),
          const AdsConsent(canRequestAds: true, privacyOptionsRequired: false),
        );
        expect(
          await service.showConsentFormIfRequired(),
          const AdsConsent(canRequestAds: true, privacyOptionsRequired: false),
        );
        expect(device.forms, 0, reason: 'No form shows where none is needed.');
      });

      test(
          'asks UMP for the consent form of the European Economic Area only '
          'on the test device of .env, in a debug build', () async {
        await createAdMobAdsService().updateConsent();
        await AdMobAdsService().updateConsent();
        await AdMobAdsService(consentTestDevice: '').updateConsent();
        final requests = [
          for (final call in device.calls)
            if (call.method == 'ConsentInformation#requestConsentInfoUpdate')
              _parametersOf(call).consentDebugSettings,
        ];

        expect(AppEnv.admobConsentTestDevice, isNotNull);
        expect(
          requests,
          [
            ConsentDebugSettings(
              debugGeography: DebugGeography.debugGeographyEea,
              testIdentifiers: [AppEnv.admobConsentTestDevice!],
            ),
            null,
            null,
          ],
          reason: 'The service of the app asks for the form of the European '
              'Economic Area on the device of ADMOB_CONSENT_TEST_DEVICE, and '
              'a service without a test device asks for none.',
        );
      });

      test(
          'loads the large anchored adaptive banner of the width, with the '
          'height that Google told, from the test unit of the platform',
          () async {
        final service = AdMobAdsService();
        await consentAndStart(service);

        final height = await service.bannerHeight(360);
        final banner = await service.loadBanner(360);
        expect(height, MockAdMob.heightFor(360).toDouble());
        expect(banner, isNotNull, reason: 'A banner loads.');
        expect(
          banner!.size,
          Size(360, MockAdMob.heightFor(360).toDouble()),
          reason: 'The banner is as wide as its room and as high as Google '
              'told before the load.',
        );
        final loaded = device.loaded.single;
        expect(loaded.kind, 'banner');
        expect(
          loaded.unit,
          _testBanner[platform],
          reason: 'A build without live ads takes the test unit of Google.',
        );
        final size = loaded.size! as AnchoredAdaptiveBannerAdSize;
        expect(
          (size.isLarge, size.width),
          (true, 360),
          reason: 'The banner is the large anchored adaptive banner.',
        );
        banner.dispose();
        await Future<void>.delayed(Duration.zero);
        expect(device.disposed, [loaded.id]);
      });

      test(
          'takes the ad units of .env only in a build with live ads, and '
          'none while .env has no value', () async {
        final live = AdMobAdsService(live: true);
        await consentAndStart(live);

        final banner = await live.loadBanner(320);
        final printed = <String>[];
        final before = debugPrint;
        debugPrint = (message, {wrapWidth}) => printed.add('$message');
        final AdsInterstitial? interstitial;
        final AdsInterstitial? second;
        try {
          interstitial = await live.loadInterstitial();
          second = await live.loadInterstitial();
        } finally {
          debugPrint = before;
        }
        expect(_liveBanner[platform], isNotNull);
        expect(
          [for (final ad in device.loaded) ad.unit],
          [
            _liveBanner[platform],
            if (_liveInterstitial[platform] case final unit?) ...[unit, unit],
          ],
          reason: 'A build with live ads takes the ad units of the app in '
              '.env, and requests no ad of a unit without a value.',
        );
        expect(banner, isNotNull);
        if (_liveInterstitial[platform] == null) {
          expect([interstitial, second], [isNull, isNull]);
          expect(
            printed,
            [
              'No ad of AdMob shows: ADMOB_IOS_INTERSTITIAL in .env has no '
                  'value. Copy the ID of the ad unit of the app in AdMob '
                  'there: see the section AdMob of README.md.',
            ],
            reason: 'A build with live ads names the key without a value '
                'once.',
          );
        } else {
          expect([interstitial, second], [isNotNull, isNotNull]);
          expect(printed, isEmpty);
        }
        banner?.dispose();
        interstitial?.dispose();
        second?.dispose();

        final withTestUnits = AdMobAdsService();
        await withTestUnits.start();
        await withTestUnits.loadBanner(320);
        await withTestUnits.loadInterstitial();
        expect(
          [for (final ad in device.loaded.skip(device.loaded.length - 2)) ad],
          [
            isA<MockAd>()
                .having((ad) => ad.unit, 'unit', _testBanner[platform]),
            isA<MockAd>()
                .having((ad) => ad.unit, 'unit', _testInterstitial[platform]),
          ],
          reason: 'A build without live ads takes the test units of Google.',
        );
      });

      test(
          'shows an interstitial ad once, which completes once the user '
          'closed it, and not once it expired', () async {
        var now = DateTime(2026, 12, 4, 12);
        final service = AdMobAdsService(now: () => now);
        await consentAndStart(service);

        final interstitial = await service.loadInterstitial();
        expect(interstitial, isNotNull, reason: 'An interstitial ad loads.');
        expect(device.loaded.single.unit, _testInterstitial[platform]);
        expect(
          await interstitial!.show(),
          isTrue,
          reason: 'The show completes once the user closed the ad.',
        );
        expect(
          await interstitial.show(),
          isFalse,
          reason: 'An ad shows once.',
        );
        interstitial.dispose();

        final old = await service.loadInterstitial();
        now = now.add(const Duration(minutes: 55));
        expect(
          await old!.show(),
          isFalse,
          reason: 'AdMob lets an interstitial ad expire an hour after its '
              'load, so the app shows none 55 minutes after.',
        );
        expect(
          [
            for (final method in device.methods)
              if (method == 'showAdWithoutView') method,
          ],
          ['showAdWithoutView'],
          reason: 'Only the first ad reached the platform to show.',
        );
        old.dispose();
      });

      test(
          'answers no ad, or what UMP kept, when the platform fails, and only '
          'the privacy options throw', () async {
        final service = AdMobAdsService();
        device.updateErrors.add(PlatformException(code: '2', message: 'down'));
        expect(
          await service.updateConsent(),
          const AdsConsent(canRequestAds: false, privacyOptionsRequired: false),
          reason: 'A failed update answers what UMP kept.',
        );
        await service.updateConsent();
        device.nextFormError = FormError(errorCode: 5, message: 'no form');
        expect(
          await service.showConsentFormIfRequired(),
          const AdsConsent(canRequestAds: false, privacyOptionsRequired: true),
          reason: 'A form that did not show answers what UMP kept.',
        );
        await consentAndStart(service);

        device.nextLoadError = MockLoadError(
          platform == TargetPlatform.iOS ? 1 : 3,
          'No fill.',
        );
        expect(await service.loadBanner(360), isNull);
        expect(
          service.lastLoadError?.code,
          platform == TargetPlatform.iOS ? 1 : 3,
          reason: 'The service keeps the error of the last load that failed.',
        );
        device.nextLoadError = MockLoadError(0, 'Internal error.');
        expect(await service.loadInterstitial(), isNull);
        expect(service.lastLoadError?.message, 'Internal error.');

        final interstitial = await service.loadInterstitial();
        device.nextShowError = MockAdError(1, 'Already used.');
        expect(
          await interstitial!.show(),
          isFalse,
          reason: 'An ad that the platform did not show completes with '
              'false.',
        );
        interstitial.dispose();

        expect(
          await service.showPrivacyOptions(),
          const AdsConsent(canRequestAds: true, privacyOptionsRequired: true),
        );
        expect(device.privacyOptions, 1);
        device.nextFormError = FormError(errorCode: 3, message: 'Not now.');
        await expectLater(
          service.showPrivacyOptions(),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              'The privacy options of UMP did not show: Not now. (code 3)',
            ),
          ),
          reason: 'Privacy options that did not show throw, so that the app '
              'says so.',
        );
      });
    });
  }

  for (final platform in const [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
        'shows a banner in the native view of google_mobile_ads on '
        '${platform.name}', (tester) async {
      debugDefaultTargetPlatformOverride = platform;
      try {
        device = mockAdMob();
        AdsBanner? banner;
        await tester.runAsync(() async {
          final service = AdMobAdsService();
          await consentAndStart(service);
          banner = await service.loadBanner(320);
        });
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: SizedBox.fromSize(
                size: banner!.size,
                child: Builder(builder: banner!.build),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.byType(AdWidget), findsOneWidget);
        expect(
          device.views,
          isNotEmpty,
          reason: 'The banner mounts the native view of the ad.',
        );
        await tester.pumpWidget(const SizedBox());
        banner!.dispose();
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }
}
