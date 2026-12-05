// A test that continuous integration runs in the apps with the ads role,
// whichever module provides it: AppBannerAd, at the bottom of a page that
// the test pushes on the navigator at the root of the app, over appAds
// started with a service of the test. It takes no room before the app shows
// ads, keeps the room of a banner while the banner loads, so that the
// screen does not move under the finger of the user when the banner comes,
// shows the banner as wide as its room without the insets of the device at
// its sides and above the inset at the bottom, and takes no room again
// while the app is ad-free or when no ad fills it.
//
// It knows only the role. The app starts once, with main(), on a phone with
// insets at its sides and at its bottom. Each expectation gives its reason.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/ads/app_ads.dart';

import 'ads_role.dart';

/// The size of the screen of the phone of the test, in logical pixels.
const _screen = Size(390, 844);

/// The insets of the phone at its sides, as in landscape on a phone with a
/// notch, and at its bottom, as the home indicator of an iPhone takes it.
const _side = 20.0;
const _bottom = 34.0;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'AppBannerAd keeps the room of a banner while it loads, shows it above '
    'the insets, and takes no room without a banner',
    (tester) async {
      const ratio = 3.0;
      const insets = FakeViewPadding(
        left: _side * ratio,
        right: _side * ratio,
        bottom: _bottom * ratio,
      );
      tester.view
        ..devicePixelRatio = ratio
        ..physicalSize = _screen * ratio
        ..padding = insets
        ..viewPadding = insets;
      addTearDown(tester.view.reset);
      await startApp(tester);

      final service = ScriptedAds();
      final free = ValueNotifier(false);
      await inRealTime(tester, 'a start of the ads', () async {
        service
          ..heldForm = Completer<void>()
          ..heldBanner = Completer<void>();
        await appAds.start(service, adFree: [free]);
      });
      await showBannerPage(tester);
      await showFrames(tester);
      expect(
        tester.getSize(pageBanner).height,
        0,
        reason: 'AppBannerAd takes no room before the user answered the '
            'consent form.',
      );

      await tester.runAsync(() async => service.heldForm!.complete());
      await showFrames(tester);
      final width = _screen.width - 2 * _side;
      expect(
        service.calls,
        contains('bannerHeight ${width.toInt()}'),
        reason: 'AppBannerAd asks for a banner as wide as its room without '
            'the insets of the device at its sides.',
      );
      expect(
        tester.getSize(pageBanner).height,
        50 + _bottom,
        reason: 'While a banner loads, AppBannerAd keeps the room of the '
            'banner, above the inset of the device at the bottom.',
      );
      expect(find.byKey(scriptedBannerKey), findsNothing);

      await tester.runAsync(() async => service.heldBanner!.complete());
      await showFrames(tester);
      final banner = find.descendant(
        of: pageBanner,
        matching: find.byKey(scriptedBannerKey),
      );
      expect(banner, findsOneWidget, reason: 'The banner shows once loaded.');
      expect(
        tester.getRect(banner),
        Rect.fromLTWH(_side, _screen.height - _bottom - 50, width, 50),
        reason: 'The banner is as wide as its room without the insets of the '
            'device at its sides, and above the inset at the bottom.',
      );

      free.value = true;
      await showFrames(tester);
      expect(
        tester.getSize(pageBanner).height,
        0,
        reason: 'AppBannerAd takes no room while the app is ad-free.',
      );
      expect(
        service.banners,
        isEmpty,
        reason: 'A banner is freed once the app is ad-free.',
      );

      final before = service.calls.length;
      service.fills = false;
      free.value = false;
      await showFrames(tester);
      expect(
        service.calls.skip(before),
        contains('loadBanner ${width.toInt()}'),
        reason: 'A banner loads again once the app shows ads again.',
      );
      expect(
        tester.getSize(pageBanner).height,
        0,
        reason: 'AppBannerAd takes no room when no ad fills its banner.',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
