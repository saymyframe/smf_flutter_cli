// The platform side of google_mobile_ads for the tests that continuous
// integration runs in the apps with the admob module: Google AdMob, its User
// Messaging Platform (UMP) and the device, in memory, as the ads role asks of
// the mocks of every provider. A first launch finds that the user needs to
// consent, as in the European Economic Area: UMP allows no ads, and once it
// was asked, the privacy options are required. The consent form shows when
// it is asked for, the user consents, and UMP allows ads, which the next
// start of the app keeps, since the device keeps it. A banner of any width
// loads, with the height that Google tells for the width. An interstitial ad
// loads and shows, and the user closes it. The privacy options open, and the
// user closes them. The matrix sets it up before the tests of every module of
// such an app (MatrixAppTest.mocks), so that any of them may run the
// start-up of the app, which starts the ads.
//
// google_mobile_ads has no mocks for tests, so this answers the messages of
// the package to the platform on its two method channels, in the codecs of
// the package, which its main library does not export, so this imports them
// from src/. A version of the package that changes its messages breaks these
// tests. The answers of the platform, such as an ad that loaded, come a turn
// of the event loop after the call, as on a device, through the same
// channel. It also answers the channel of the platform views of Flutter, so
// that the widget of a banner, AdWidget, mounts in a test.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// The codec of the messages of the ads, which the package does not export.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart'
    show AdMessageCodec;
// The codec of the messages of UMP, which the package does not export.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ump/user_messaging_codec.dart';

/// The method channel of the ads of the package.
final _ads = MethodChannel(
  'plugins.flutter.io/google_mobile_ads',
  StandardMethodCodec(AdMessageCodec()),
);

/// The method channel of UMP of the package.
final _ump = MethodChannel(
  'plugins.flutter.io/google_mobile_ads/ump',
  StandardMethodCodec(UserMessagingCodec()),
);

/// A load error of the platform: [LoadAdError] has a constructor for the
/// package alone, which a class of its own may call.
final class MockLoadError extends LoadAdError {
  /// The load error of the platform with [code] and [message].
  MockLoadError(int code, String message)
      : super(code, 'com.google.android.gms.ads', message, null);
}

/// An error of the platform while it shows an ad.
final class MockAdError extends AdError {
  /// The error of the platform with [code] and [message].
  MockAdError(int code, String message)
      : super(code, 'com.google.android.gms.ads', message);
}

/// An ad that the app loaded: its id on the channel, its kind, its ad unit
/// and, for a banner, its size.
typedef MockAd = ({int id, String kind, String unit, AdSize? size});

/// Google AdMob, UMP and the device in memory; see [mockAdMob].
final class MockAdMob {
  MockAdMob._();

  /// Whether the device is in the European Economic Area, where UMP asks for
  /// consent; outside it, UMP allows ads once it was asked.
  bool inEea = true;

  /// Whether UMP was asked on this install, which the device keeps.
  bool asked = false;

  /// Whether the user answered the consent form, which the device keeps.
  bool consented = false;

  /// The consent forms that showed, and the privacy options that opened.
  int forms = 0;
  int privacyOptions = 0;

  /// Whether the Google Mobile Ads SDK was initialized.
  bool initialized = false;

  /// The calls that reached the platform side, of the ads and of UMP, in
  /// their order, without those of the platform views.
  final List<MethodCall> calls = [];

  /// The ads that the app loaded, in their order.
  final List<MockAd> loaded = [];

  /// The ads that the app freed, by their ids.
  final List<int> disposed = [];

  /// What the next load of an ad fails with, if anything, as the platform
  /// tells it, such as no fill.
  MockLoadError? nextLoadError;

  /// What the next interstitial ad that shows fails with, if anything.
  MockAdError? nextShowError;

  /// What the next updates of UMP fail with, one each in their order, such
  /// as failures of the network while the device has none yet.
  final List<PlatformException> updateErrors = [];

  /// The methods of UMP whose calls wait for their completer here, as on a
  /// device that leaves them unanswered for a while; a test completes it.
  final Map<String, Completer<void>> holds = {};

  /// What the next consent form, or the next privacy options, fail with, if
  /// anything.
  FormError? nextFormError;

  /// The views of banners that mounted, by their ids, and those that went.
  final List<int> views = [];
  final List<int> viewsDisposed = [];

  /// The names of the methods of [calls].
  List<String> get methods => [for (final call in calls) call.method];

  /// The height that Google tells for a large anchored adaptive banner of
  /// [width]: about a third of the width, as on a phone, where a banner 411
  /// wide is 128 high.
  static int heightFor(int width) => (width * 128 / 411).round();

  bool get _iOS => defaultTargetPlatform == TargetPlatform.iOS;

  /// The status of the consent, as the platform codes it.
  int get _consentStatus {
    // unknown, required, notRequired, obtained
    final status = !asked
        ? 0
        : consented
            ? 3
            : inEea
                ? 1
                : 2;
    // Android codes required as 2 and notRequired as 1.
    if (!_iOS && (status == 1 || status == 2)) return 3 - status;
    return status;
  }

  bool get _canRequestAds => consented || (asked && !inEea);

  /// The status of the privacy options, as the platform codes it:
  /// notRequired, required, unknown.
  int get _privacyStatus => !asked
      ? 2
      : inEea
          ? 1
          : 0;

  /// Puts the device back on a first launch of a new install.
  void reset() {
    asked = false;
    consented = false;
  }

  Future<Object?> _answerUmp(MethodCall call) async {
    calls.add(call);
    if (holds[call.method] case final hold?) await hold.future;
    switch (call.method) {
      case 'ConsentInformation#requestConsentInfoUpdate':
        if (updateErrors.isNotEmpty) throw updateErrors.removeAt(0);
        asked = true;
        return null;
      case 'ConsentInformation#getConsentStatus':
        return _consentStatus;
      case 'ConsentInformation#canRequestAds':
        return _canRequestAds;
      case 'ConsentInformation#getPrivacyOptionsRequirementStatus':
        return _privacyStatus;
      case 'ConsentInformation#isConsentFormAvailable':
        return asked && inEea;
      case 'ConsentInformation#reset':
        reset();
        return null;
      case 'UserMessagingPlatform#loadAndShowConsentFormIfRequired':
        if (nextFormError case final error?) {
          nextFormError = null;
          return error;
        }
        if (asked && inEea && !consented) {
          forms++;
          consented = true;
        }
        return null;
      case 'UserMessagingPlatform#showPrivacyOptionsForm':
        if (nextFormError case final error?) {
          nextFormError = null;
          return error;
        }
        privacyOptions++;
        return null;
    }
    throw MissingPluginException('No answer for ${call.method}');
  }

  Future<Object?> _answerAds(MethodCall call) async {
    calls.add(call);
    final arguments = call.arguments;
    switch (call.method) {
      // What the package sends the platform the first time that the app
      // reads MobileAds.instance.
      case '_init':
        return null;
      case 'MobileAds#initialize':
        initialized = true;
        return InitializationStatus(const {});
      case 'AdSize#getLargeAnchoredAdaptiveBannerAdSize':
        return heightFor((arguments as Map<Object?, Object?>)['width']! as int);
      case 'loadBannerAd' || 'loadInterstitialAd':
        final map = arguments as Map<Object?, Object?>;
        final id = map['adId']! as int;
        loaded.add((
          id: id,
          kind: call.method == 'loadBannerAd' ? 'banner' : 'interstitial',
          unit: map['adUnitId']! as String,
          size: map['size'] as AdSize?,
        ));
        final error = nextLoadError;
        nextLoadError = null;
        _tell(
          id,
          error == null
              ? const {'eventName': 'onAdLoaded', 'responseInfo': null}
              : {'eventName': 'onAdFailedToLoad', 'loadAdError': error},
        );
        return null;
      case 'showAdWithoutView':
        final id = (arguments as Map<Object?, Object?>)['adId']! as int;
        final error = nextShowError;
        nextShowError = null;
        if (error != null) {
          _tell(id, {
            'eventName': _iOS
                ? 'didFailToPresentFullScreenContentWithError'
                : 'onFailedToShowFullScreenContent',
            'error': error,
          });
        } else {
          _tell(id, {
            'eventName': _iOS
                ? 'adWillPresentFullScreenContent'
                : 'onAdShowedFullScreenContent',
          });
          _tell(id, {
            'eventName': _iOS
                ? 'adDidDismissFullScreenContent'
                : 'onAdDismissedFullScreenContent',
          });
        }
        return null;
      case 'disposeAd':
        disposed.add((arguments as Map<Object?, Object?>)['adId']! as int);
        return null;
    }
    throw MissingPluginException('No answer for ${call.method}');
  }

  /// Tells the package of an event of the ad [id] a turn of the event loop
  /// later, as the platform does.
  void _tell(int id, Map<String, Object?> event) {
    unawaited(
      Future<void>.delayed(Duration.zero, () async {
        await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage(
          _ads.name,
          _ads.codec.encodeMethodCall(
            MethodCall('onAdEvent', {'adId': id, ...event}),
          ),
          (_) {},
        );
      }),
    );
  }

  /// Answers the channel of the platform views of Flutter, with which the
  /// widget of a banner mounts its native view: on Android a view drawn
  /// into a texture, and on iOS a view of UIKit.
  Future<Object?> _answerViews(MethodCall call) async {
    switch (call.method) {
      case 'create':
        final id = (call.arguments as Map<Object?, Object?>)['id']! as int;
        views.add(id);
        return _iOS ? null : id;
      case 'resize':
        final map = call.arguments as Map<Object?, Object?>;
        return {'width': map['width'], 'height': map['height']};
      case 'dispose':
        final arguments = call.arguments;
        viewsDisposed.add(
          arguments is Map ? arguments['id']! as int : arguments! as int,
        );
        return null;
    }
    return null;
  }

  void _install() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger
      ..setMockMethodCallHandler(_ads, _answerAds)
      ..setMockMethodCallHandler(_ump, _answerUmp)
      ..setMockMethodCallHandler(SystemChannels.platform_views, _answerViews);
  }
}

/// Answers the platform side of google_mobile_ads as Google AdMob, UMP and a
/// device on a first launch in the European Economic Area, and returns it: a
/// test reads there what reached the platform side, and scripts what the
/// platform answers.
///
/// The binding of the tests must be initialized first. A test file that
/// calls it for a device of its own does so before it asks the ads of the
/// app for anything.
MockAdMob mockAdMob() => MockAdMob._().._install();
