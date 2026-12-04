import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ads_service.dart';

/// Whether this build shows the ads of the app, from its ad units in `.env`:
/// only a release build of the flavor for a store, `{{release_flavor}}`. Every other
/// build, a debug or profile build and a release build of another flavor,
/// shows Google's test ads, since such a build goes to testers, whose clicks
/// on the ads of the app would count as invalid traffic.
///
/// `kReleaseMode` and `appFlavor` are constants, so a build has only the ad
/// units that it takes.
const bool _liveAds = kReleaseMode && appFlavor == '{{release_flavor}}';

/// How long the app shows an interstitial ad after it loaded: AdMob lets an
/// interstitial ad expire an hour after its load.
const Duration _interstitialLife = Duration(minutes: 55);

/// Returns the ads of the app on AdMob, created with the app. It asks the
/// user nothing, and starts nothing.
///
/// A debug build shows the consent form of the European Economic Area on
/// the device that `ADMOB_CONSENT_TEST_DEVICE` of `.env` names, which only a
/// debug build reads.
AdsService createAdMobAdsService() => AdMobAdsService(
      consentTestDevice: kDebugMode
          ? {
              {
                {env_admob_consent_test_device}
              }
            }
          : null,
    );

/// What an ad unit shows.
enum _Format { banner, interstitial }

/// The ads of the app on Google AdMob, with google_mobile_ads, and the
/// consent of the user through Google's User Messaging Platform (UMP).
///
/// It requests no ad, and does not initialize the Google Mobile Ads SDK,
/// while UMP does not allow ads. On iOS, the consent form of UMP shows the
/// question of App Tracking Transparency itself, once the IDFA message of
/// the app is published in AdMob.
///
/// A banner is a large anchored adaptive banner, as wide as its room and as
/// high as Google decides for that width: [_bannerSize] is the one line that
/// picks the size.
///
/// No call throws but [showPrivacyOptions]: a failure answers as no ad or
/// as what UMP kept, and a debug build prints it.
final class AdMobAdsService implements AdsService {
  /// Creates the ads, which take the ad units of the app in `.env` when
  /// `live`, as only a release build of the flavor for a store does, and
  /// Google's test units otherwise. `consentTestDevice` is the device on
  /// which UMP shows the consent form of the European Economic Area, for a
  /// debug build, and `now` the clock with which an interstitial ad
  /// expires. A test creates one with values of its own.
  AdMobAdsService({
    this._live = _liveAds,
    this._consentTestDevice,
    this._now = DateTime.now,
  });

  final bool _live;
  final String? _consentTestDevice;
  final DateTime Function() _now;

  /// The start of the SDK while it is on its way.
  Future<void>? _starting;

  /// Whether the SDK started.
  bool _started = false;

  /// The keys of `.env` without a value that a hint named already.
  final Set<String> _toldKeys = {};

  LoadAdError? _lastLoadError;

  /// The error of the last load of an ad that failed, if any, which the
  /// probe of the start check reads: a load answers only `null`. Its code is
  /// that of the platform: on Android 2 is a failure of the network and 3 no
  /// ad to fill, and on iOS 1 is no ad and 2 a failure of the network.
  LoadAdError? get lastLoadError => _lastLoadError;

  @override
  Future<AdsConsent> consent() async {
    try {
      final information = ConsentInformation.instance;
      final canRequestAds = await information.canRequestAds();
      final privacyOptions =
          await information.getPrivacyOptionsRequirementStatus();
      return AdsConsent(
        canRequestAds: canRequestAds,
        privacyOptionsRequired:
            privacyOptions == PrivacyOptionsRequirementStatus.required,
      );
    } on Object catch (error) {
      _tell('The consent of the user could not be read from UMP: $error');
      return const AdsConsent(
        canRequestAds: false,
        privacyOptionsRequired: false,
      );
    }
  }

  @override
  Future<AdsConsent> updateConsent() async {
    final device = _consentTestDevice;
    final parameters = ConsentRequestParameters(
      consentDebugSettings: device == null || device.isEmpty
          ? null
          : ConsentDebugSettings(
              debugGeography: DebugGeography.debugGeographyEea,
              testIdentifiers: [device],
            ),
    );
    final answered = Completer<void>();
    void done() {
      if (!answered.isCompleted) answered.complete();
    }

    // The plugin asks UMP in a function that returns nothing, so an error
    // that it does not pass to the listener reaches the zone that called it.
    runZonedGuarded(
      () => ConsentInformation.instance.requestConsentInfoUpdate(
        parameters,
        done,
        (error) {
          _tell('UMP did not tell whether the user needs to consent: '
              '${error.message} (code ${error.errorCode})');
          done();
        },
      ),
      (error, _) {
        _tell('UMP did not tell whether the user needs to consent: $error');
        done();
      },
    );
    await answered.future;
    return consent();
  }

  @override
  Future<AdsConsent> showConsentFormIfRequired() async {
    try {
      FormError? failure;
      await ConsentForm.loadAndShowConsentFormIfRequired(
        (error) => failure = error,
      );
      if (failure case final error?) {
        _tell('The consent form of UMP did not show: ${error.message} '
            '(code ${error.errorCode})');
      }
    } on Object catch (error) {
      _tell('The consent form of UMP did not show: $error');
    }
    return consent();
  }

  @override
  Future<AdsConsent> showPrivacyOptions() async {
    FormError? failure;
    await ConsentForm.showPrivacyOptionsForm((error) => failure = error);
    if (failure case final error?) {
      throw StateError(
        'The privacy options of UMP did not show: ${error.message} '
        '(code ${error.errorCode})',
      );
    }
    return consent();
  }

  /// Initializes the Google Mobile Ads SDK, once UMP allows ads, as Google
  /// asks; before that it does nothing.
  @override
  Future<void> start() {
    if (_started) return Future.value();
    return _starting ??= () async {
      try {
        if (!await _canRequestAds()) return;
        await MobileAds.instance.initialize();
        _started = true;
      } on Object catch (error) {
        _tell('The Google Mobile Ads SDK did not start: $error');
      } finally {
        _starting = null;
      }
    }();
  }

  @override
  Future<double?> bannerHeight(int width) async =>
      (await _bannerSizeFor(width))?.height.toDouble();

  @override
  Future<AdsBanner?> loadBanner(int width) async {
    if (!_started || !await _canRequestAds()) return null;
    final unit = _unitOf(_Format.banner);
    final size = await _bannerSizeFor(width);
    if (unit == null || size == null) return null;
    final loaded = Completer<bool>();
    final ad = BannerAd(
      adUnitId: unit,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (!loaded.isCompleted) loaded.complete(true);
        },
        onAdFailedToLoad: (_, error) {
          _failed('A banner', error);
          if (!loaded.isCompleted) loaded.complete(false);
        },
      ),
    );
    try {
      await ad.load();
    } on Object catch (error) {
      _tell('A banner of AdMob did not load: $error');
      _quietly(ad.dispose());
      return null;
    }
    if (!await loaded.future) {
      _quietly(ad.dispose());
      return null;
    }
    return _AdMobBanner(
      ad,
      Size(size.width.toDouble(), size.height.toDouble()),
    );
  }

  @override
  Future<AdsInterstitial?> loadInterstitial() async {
    if (!_started || !await _canRequestAds()) return null;
    final unit = _unitOf(_Format.interstitial);
    if (unit == null) return null;
    final loaded = Completer<InterstitialAd?>();
    try {
      await InterstitialAd.load(
        adUnitId: unit,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            if (!loaded.isCompleted) loaded.complete(ad);
          },
          onAdFailedToLoad: (error) {
            _failed('An interstitial ad', error);
            if (!loaded.isCompleted) loaded.complete(null);
          },
        ),
      );
    } on Object catch (error) {
      _tell('An interstitial ad of AdMob did not load: $error');
      return null;
    }
    final ad = await loaded.future;
    return ad == null ? null : _AdMobInterstitial(ad, _now(), _now);
  }

  /// The size of a banner [width] logical pixels wide, which Google tells
  /// without requesting an ad, or `null`.
  Future<AdSize?> _bannerSizeFor(int width) async {
    if (width <= 0) return null;
    try {
      return await _bannerSize(width);
    } on Object catch (error) {
      _tell('AdMob did not tell the size of a banner: $error');
      return null;
    }
  }

  /// The size of the banners of the app, [width] logical pixels wide: the
  /// large anchored adaptive banner. For another size, change this line,
  /// such as to `AdSize.banner`, the standard banner of 320 by 50.
  Future<AdSize?> _bannerSize(int width) async =>
      AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);

  /// Whether UMP allows ads, and `false` when it does not tell.
  Future<bool> _canRequestAds() async {
    try {
      return await ConsentInformation.instance.canRequestAds();
    } on Object catch (error) {
      _tell('UMP did not tell whether the app may request ads: $error');
      return false;
    }
  }

  /// The ad unit of [format] on the platform that the app runs on: in a
  /// build with live ads, that of the app in `.env`, or `null` while `.env`
  /// has none; in any other build, Google's test unit.
  String? _unitOf(_Format format) {
    final iOS = defaultTargetPlatform == TargetPlatform.iOS;
    if (!_live) {
      return switch ((format, iOS)) {
        (_Format.banner, false) => 'ca-app-pub-3940256099942544/9214589741',
        (_Format.banner, true) => 'ca-app-pub-3940256099942544/2435281174',
        (_Format.interstitial, false) =>
          'ca-app-pub-3940256099942544/1033173712',
        (_Format.interstitial, true) =>
          'ca-app-pub-3940256099942544/4411468910',
      };
    }
    final (key, unit) = switch ((format, iOS)) {
      (_Format.banner, false) => (
          'ADMOB_ANDROID_BANNER',
          {
            {
              {env_admob_android_banner}
            }
          },
        ),
      (_Format.banner, true) => (
          'ADMOB_IOS_BANNER',
          {
            {
              {env_admob_ios_banner}
            }
          },
        ),
      (_Format.interstitial, false) => (
          'ADMOB_ANDROID_INTERSTITIAL',
          {
            {
              {env_admob_android_interstitial}
            }
          },
        ),
      (_Format.interstitial, true) => (
          'ADMOB_IOS_INTERSTITIAL',
          {
            {
              {env_admob_ios_interstitial}
            }
          },
        ),
    };
    if (unit == null && _toldKeys.add(key)) {
      // A build with live ads is a release build, so this prints there too.
      debugPrint(
        'No ad of AdMob shows: $key in .env has no value. Copy the ID of the '
        'ad unit of the app in AdMob there: see the section {{readme_heading}} of '
        'README.md.',
      );
    }
    return unit;
  }

  /// Notes that [what] did not load, with [error].
  void _failed(String what, LoadAdError error) {
    _lastLoadError = error;
    _tell('$what of AdMob did not load: ${error.message} '
        '(code ${error.code})');
  }
}

/// A banner of AdMob that loaded.
final class _AdMobBanner implements AdsBanner {
  _AdMobBanner(this._ad, this.size);

  final BannerAd _ad;

  @override
  final Size size;

  @override
  Widget build(BuildContext context) => AdWidget(ad: _ad);

  @override
  void dispose() => _quietly(_ad.dispose());
}

/// An interstitial ad of AdMob that loaded at [_loadedAt], which shows once.
final class _AdMobInterstitial implements AdsInterstitial {
  _AdMobInterstitial(this._ad, this._loadedAt, this._now);

  final InterstitialAd _ad;
  final DateTime _loadedAt;
  final DateTime Function() _now;
  bool _shown = false;

  @override
  Future<bool> show() async {
    if (_shown || !_now().isBefore(_loadedAt.add(_interstitialLife))) {
      return false;
    }
    _shown = true;
    final closed = Completer<bool>();
    _ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) {
        if (!closed.isCompleted) closed.complete(true);
      },
      onAdFailedToShowFullScreenContent: (_, error) {
        _tell('An interstitial ad of AdMob did not show: ${error.message} '
            '(code ${error.code})');
        if (!closed.isCompleted) closed.complete(false);
      },
    );
    try {
      await _ad.show();
    } on Object catch (error) {
      _tell('An interstitial ad of AdMob did not show: $error');
      return false;
    }
    return closed.future;
  }

  @override
  void dispose() => _quietly(_ad.dispose());
}

/// Lets [future] run on, and drops what it fails with, such as a call that
/// frees an ad on a platform without the plugin.
void _quietly(Future<void> future) =>
    unawaited(future.catchError((Object _) {}));

/// Prints [message] in debug mode, for the developer of the app.
void _tell(String message) {
  if (kDebugMode) debugPrint(message);
}
