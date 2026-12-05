import 'dart:async';

import 'package:flutter/foundation.dart';

import 'ads_service.dart';

/// How often the app shows an interstitial ad: never when it starts, never
/// after each action of the user, and only where the code of the app calls
/// `appAds.showInterstitialIfDue()`, at a natural break, such as between two
/// levels of a game. Change the numbers here.
abstract final class AdsPolicy {
  /// No interstitial ad in this time after the first frame of a launch of
  /// the app.
  static const Duration quietAfterStart = Duration(minutes: 1);

  /// No interstitial ad in this time after the last one.
  static const Duration between = Duration(minutes: 3);

  /// Of this many calls of `appAds.showInterstitialIfDue()` while the app
  /// shows ads, since the last interstitial ad, only the last may show one:
  /// never one at each call.
  static const int callsPerInterstitial = 2;
}

/// The ads of the app: whether it shows ads, the consent form and the
/// privacy options of the provider, and the interstitial ads, which show
/// only where the code of the app calls [AppAdsController.showInterstitialIfDue].
final AppAdsController appAds = AppAdsController();

/// Shows the ads of the provider of the ads once its consent framework
/// allows them, and none while the app is ad-free. The app has one,
/// [appAds].
///
/// At each start it reads what the consent framework kept, and asks it
/// again without holding the first frame. The consent form shows once a
/// launch, after the first frame, once the framework answered, and only
/// outside the flows of the guards of the routes, such as an onboarding or a
/// sign-in. No ad is requested, and the SDK of the provider does not start,
/// before the framework allows ads. Nothing here throws.
final class AppAdsController {
  /// Creates the controller, which reads the time from [now]. A test creates
  /// one with a clock of its own, and starts it with a service of its own.
  AppAdsController({this._now = DateTime.now});

  final DateTime Function() _now;

  final ValueNotifier<bool> _canRequestAds = ValueNotifier(false);
  final ValueNotifier<bool> _privacyOptionsRequired = ValueNotifier(false);
  final ValueNotifier<bool> _adFree = ValueNotifier(false);
  final ValueNotifier<bool> _showsAds = ValueNotifier(false);

  /// The service of the provider, once the controller has started.
  AdsService? _service;

  /// What tells whether the app is ad-free, such as premium access.
  List<ValueListenable<bool>> _adFreeSources = const [];

  /// Counts the starts, so that what an earlier start asked for changes
  /// nothing once it comes.
  int _starts = 0;

  /// Whether the consent framework answered at this start.
  bool _updated = false;

  /// The start of the SDK of the provider, once it began at this start.
  Future<void>? _sdk;

  /// Whether the SDK of the provider started at this start.
  bool _sdkStarted = false;

  /// The time of the first frame of the app, once it showed.
  DateTime? _firstFrame;

  /// Whether the consent form was asked for at this start, and whether it
  /// shows now.
  bool _formAsked = false;
  bool _formShowing = false;

  /// The next interstitial ad, loaded or on its way, if any.
  Future<AdsInterstitial?>? _interstitial;

  /// Whether a call of [showInterstitialIfDue] is on its way.
  bool _interstitialCall = false;

  /// The calls of [showInterstitialIfDue] while the app showed ads, since
  /// the last interstitial ad.
  int _calls = 0;

  /// The time of the last interstitial ad, if one showed.
  DateTime? _lastShown;

  /// Whether the consent framework of the provider allows ads: the user
  /// answered the consent form, or needs none. It tells nothing of what the
  /// user chose, who may have allowed limited ads only.
  ValueListenable<bool> get canRequestAds => _canRequestAds;

  /// Whether the app must offer the privacy options, which
  /// [showPrivacyOptions] opens: while it holds, a control of the app, such
  /// as an entry of the settings screen, lets the user open them.
  ValueListenable<bool> get privacyOptionsRequired => _privacyOptionsRequired;

  /// Whether the app shows no ads to this user, while a source of the app
  /// holds, such as premium access.
  ValueListenable<bool> get adFree => _adFree;

  /// Whether the app shows ads: the consent framework allows them, the SDK of
  /// the provider started, and the app is not ad-free. `AppBannerAd` shows a
  /// banner only while it holds.
  ValueListenable<bool> get showsAds => _showsAds;

  /// Shows an interstitial ad when one is due, and does nothing otherwise.
  /// Call it at a natural break of the app, such as between two levels of a
  /// game:
  ///
  /// ```dart
  /// await saveLevel(level);
  /// await appAds.showInterstitialIfDue();
  /// ```
  ///
  /// Never call it when the app starts or the user leaves it. An ad is due
  /// as [AdsPolicy] says: not in [AdsPolicy.quietAfterStart] after the first
  /// frame of the launch, nor in [AdsPolicy.between] after the last one,
  /// only at one call of [AdsPolicy.callsPerInterstitial], while the app
  /// shows ads ([showsAds]) and no consent form, and never in the flow of a
  /// guard of the routes, such as an onboarding or a sign-in.
  ///
  /// It completes with `true` once the user closed the ad, and with `false`
  /// when no ad showed. A call while another is on its way completes with
  /// `false`. It never throws. The first call loads the ad that a later
  /// call shows.
  Future<bool> showInterstitialIfDue() async {
    if (_interstitialCall) return false;
    _interstitialCall = true;
    try {
      return await _showIfDue();
    } on Object catch (error) {
      _tell('The interstitial ad did not show: $error');
      return false;
    } finally {
      _interstitialCall = false;
    }
  }

  /// Shows the privacy options of the consent framework, through which the
  /// user changes what the consent form asked, and completes with `true`
  /// once the user closed them, or with `false` when they could not open,
  /// such as before the start. Never throws.
  Future<bool> showPrivacyOptions() async {
    final service = _service;
    if (service == null) return false;
    final start = _starts;
    try {
      _take(start, await service.showPrivacyOptions());
      return true;
    } on Object catch (error) {
      _tell('The privacy options of the ads did not open: $error');
      return false;
    }
  }

  /// The height of a banner of [width] logical pixels, told without
  /// requesting an ad, while the app shows ads, or `null`; for `AppBannerAd`.
  Future<double?> bannerHeight(int width) async {
    final service = _service;
    if (service == null || !_showsAds.value) return null;
    return _safely<double?>(
      'tell the height of a banner',
      () => service.bannerHeight(width),
    );
  }

  /// Loads a banner of [width] logical pixels while the app shows ads, or
  /// returns `null`; for `AppBannerAd`.
  Future<AdsBanner?> loadBanner(int width) async {
    final service = _service;
    if (service == null || !_showsAds.value) return null;
    final start = _starts;
    final banner = await _safely(
      'load a banner',
      () => service.loadBanner(width),
    );
    if (start != _starts || !_showsAds.value) {
      banner?.dispose();
      return null;
    }
    return banner;
  }

  /// Starts with [service]: takes what its consent framework kept, follows
  /// [adFree], whose sources make the app ad-free while any of them holds,
  /// and asks the consent framework again without waiting for it.
  ///
  /// `initAds()` calls it in `bootstrap()`. It may be called again, with
  /// the service that the app has from then on: `initAds()` does so in a
  /// test of the next launch of the app, and a test gives it a service of
  /// its own.
  Future<void> start(
    AdsService service, {
    List<ValueListenable<bool>> adFree = const [],
  }) async {
    final start = ++_starts;
    for (final source in _adFreeSources) {
      source.removeListener(_followAdFree);
    }
    _service = service;
    _adFreeSources = [...adFree];
    for (final source in _adFreeSources) {
      source.addListener(_followAdFree);
    }
    _updated = false;
    _sdk = null;
    _sdkStarted = false;
    _formAsked = false;
    _formShowing = false;
    _dropInterstitial();
    _calls = 0;
    _lastShown = null;
    _showsAds.value = false;
    _adFree.value = _anyAdFree();
    final kept = await _safely(
      'read the consent that was kept',
      service.consent,
    );
    _take(
      start,
      kept ??
          const AdsConsent(canRequestAds: false, privacyOptionsRequired: false),
    );
    if (start == _starts) unawaited(_update(start, service));
  }

  /// Notes that the app showed its first frame, which `AdsStart` tells: no
  /// consent form shows before it, and [AdsPolicy.quietAfterStart] runs
  /// from it.
  void noteFirstFrame() {
    _firstFrame ??= _now();
    _checkForm();
  }

  /// Asks the consent framework of [service] again, at [start].
  Future<void> _update(int start, AdsService service) async {
    final consent = await _safely(
      'ask the consent framework',
      service.updateConsent,
    );
    if (start != _starts) return;
    _updated = true;
    if (consent != null) {
      _take(start, consent);
    } else {
      _checkForm();
    }
  }

  /// Takes [consent], which the service gave at [start], unless the
  /// controller started again since.
  void _take(int start, AdsConsent consent) {
    if (start != _starts) return;
    _canRequestAds.value = consent.canRequestAds;
    _privacyOptionsRequired.value = consent.privacyOptionsRequired;
    _follow();
  }

  /// Follows the sources of [adFree].
  void _followAdFree() {
    _adFree.value = _anyAdFree();
    _follow();
  }

  /// Whether a source of [adFree] holds.
  bool _anyAdFree() => _adFreeSources.any((source) => source.value);

  /// Starts the SDK once the consent framework allows ads and the app is not
  /// ad-free, shows ads while both hold, drops the next interstitial ad while
  /// the app is ad-free, and looks whether the consent form is due.
  void _follow() {
    final allowed = _canRequestAds.value && !_adFree.value;
    if (allowed) _startSdk();
    _showsAds.value = allowed && _sdkStarted;
    if (_adFree.value) _dropInterstitial();
    _checkForm();
  }

  /// Starts the SDK of the provider, once a start of the controller.
  void _startSdk() {
    if (_sdk != null) return;
    final service = _service!;
    final start = _starts;
    _sdk = () async {
      try {
        await service.start();
      } on Object catch (error) {
        _tell('The SDK of the provider of the ads did not start: $error');
        return;
      }
      if (start != _starts) return;
      _sdkStarted = true;
      _follow();
    }();
  }

  /// Shows the consent form, once a start, when the first frame showed, the
  /// consent framework answered, the app is not ad-free and the user is in
  /// no flow of a guard of the routes. The router tells [appAds] of each
  /// screen that the user sees, so it looks again then.
  void _checkForm() {
    final service = _service;
    if (service == null ||
        _formAsked ||
        !_updated ||
        _firstFrame == null ||
        _adFree.value ||
        _inAGuardFlow()) {
      return;
    }
    _formAsked = true;
    _formShowing = true;
    final start = _starts;
    unawaited(() async {
      final consent = await _safely(
        'show the consent form',
        service.showConsentFormIfRequired,
      );
      if (start != _starts) return;
      _formShowing = false;
      if (consent != null) _take(start, consent);
    }());
  }

  /// Shows the next interstitial ad if one is due; see
  /// [showInterstitialIfDue].
  Future<bool> _showIfDue() async {
    final service = _service;
    if (service == null || !_showsAds.value) return false;
    _calls++;
    final loading = _interstitial ??= _loadInterstitial(service);
    if (!_isDue()) return false;
    final interstitial = await loading;
    if (!identical(_interstitial, loading)) return false;
    if (interstitial == null) {
      _interstitial = null;
      return false;
    }
    if (!_isDue()) return false;
    _interstitial = null;
    final start = _starts;
    final bool shown;
    try {
      shown = await interstitial.show();
    } finally {
      interstitial.dispose();
    }
    if (start != _starts) return shown;
    if (shown) {
      _calls = 0;
      _lastShown = _now();
    }
    if (_showsAds.value) _interstitial ??= _loadInterstitial(service);
    return shown;
  }

  /// Whether an interstitial ad is due now, as [AdsPolicy] says. A time of
  /// the last ad that is to come, as after the clock of the device went
  /// back, counts as recent.
  bool _isDue() {
    final firstFrame = _firstFrame;
    final last = _lastShown;
    final now = _now();
    return _showsAds.value &&
        !_formShowing &&
        firstFrame != null &&
        now.difference(firstFrame) >= AdsPolicy.quietAfterStart &&
        (last == null || now.difference(last) >= AdsPolicy.between) &&
        _calls >= AdsPolicy.callsPerInterstitial &&
        !_inAGuardFlow();
  }

  /// Loads an interstitial ad through [service], or returns `null`.
  Future<AdsInterstitial?> _loadInterstitial(AdsService service) async {
    final start = _starts;
    final interstitial = await _safely(
      'load an interstitial ad',
      service.loadInterstitial,
    );
    if (start != _starts || !_showsAds.value) {
      interstitial?.dispose();
      return null;
    }
    return interstitial;
  }

  /// Drops the next interstitial ad, and frees it once it loaded.
  void _dropInterstitial() {
    final dropped = _interstitial;
    _interstitial = null;
    unawaited(dropped?.then((interstitial) => interstitial?.dispose()));
  }

  /// What [call] of the service completes with, or `null` once it failed,
  /// which [what] names in debug mode.
  static Future<T?> _safely<T>(String what, Future<T> Function() call) async {
    try {
      return await call();
    } on Object catch (error) {
      _tell('The ads could not $what: $error');
      return null;
    }
  }

  /// Prints [message] in debug mode, for the developer of the app.
  static void _tell(String message) {
    if (kDebugMode) debugPrint(message);
  }
}

/// Returns the service of the provider of the ads, which [initAds] created:
/// `bootstrap()` awaits it, and there is none to return before that.
///
/// The code of the app does not call it: it uses [appAds].
AdsService createAdsService() => _adsService;

{{{guard_flows}}}

{{{smf_ads__implementations}}}
