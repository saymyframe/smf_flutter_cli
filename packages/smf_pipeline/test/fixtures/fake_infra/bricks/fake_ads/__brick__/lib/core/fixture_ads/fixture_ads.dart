import 'package:flutter/widgets.dart';

import '../ads/ads_service.dart';

/// Waits for the answer of the device, which takes a moment, as with a
/// provider that asks it: a turn of the event loop. So a test makes the
/// calls of the ads in real time, as it runs the start-up of the app.
Future<void> _answer() => Future<void>.delayed(Duration.zero);

/// Whether the user consented to ads, which the device keeps from one start
/// of the app to the next.
bool _consented = false;

/// The height of a banner of the fixture, in logical pixels.
const double _bannerHeight = 50;

/// Creates the ads of the fixture, with the app. It asks the user nothing.
AdsService createFixtureAds() => const FixtureAds._();

/// The ads of a device of the European Economic Area, as the mocks of the
/// platform side of every provider of the role have it: a first launch
/// finds that the user needs to consent, so no ads are allowed and the
/// privacy options are required. The consent form shows when it is asked
/// for, the user consents, and ads are allowed, which the next start of the
/// app keeps. A banner of any width loads with that width and a height of
/// 50, which the fixture tells before the load. An interstitial ad loads and
/// shows, and the user closes it a moment later. The privacy options open,
/// and the user closes them.
///
/// No call loads an ad while the user has not consented.
final class FixtureAds implements AdsService {
  const FixtureAds._();

  /// What the consent framework of the device says.
  AdsConsent get _consent =>
      AdsConsent(canRequestAds: _consented, privacyOptionsRequired: true);

  @override
  Future<AdsConsent> consent() async {
    await _answer();
    return _consent;
  }

  @override
  Future<AdsConsent> updateConsent() async {
    await _answer();
    return _consent;
  }

  /// Shows the consent form while the user has not consented, which the
  /// user answers with a yes a moment later.
  @override
  Future<AdsConsent> showConsentFormIfRequired() async {
    await _answer();
    _consented = true;
    return _consent;
  }

  @override
  Future<AdsConsent> showPrivacyOptions() async {
    await _answer();
    return _consent;
  }

  @override
  Future<void> start() => _answer();

  @override
  Future<double?> bannerHeight(int width) async {
    await _answer();
    return _bannerHeight;
  }

  @override
  Future<AdsBanner?> loadBanner(int width) async {
    await _answer();
    if (!_consented) return null;
    return _FixtureBanner(width);
  }

  @override
  Future<AdsInterstitial?> loadInterstitial() async {
    await _answer();
    if (!_consented) return null;
    return const _FixtureInterstitial();
  }
}

/// A banner of the fixture: a grey box that a screen reader calls "Test ad".
final class _FixtureBanner implements AdsBanner {
  _FixtureBanner(this._width);

  final int _width;

  @override
  Size get size => Size(_width.toDouble(), _bannerHeight);

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Test ad',
        container: true,
        child: const ColoredBox(color: Color(0xFFE0E0E0)),
      );

  @override
  void dispose() {}
}

/// An interstitial ad of the fixture, which the user closes a moment after
/// it showed.
final class _FixtureInterstitial implements AdsInterstitial {
  const _FixtureInterstitial();

  @override
  Future<bool> show() async {
    await _answer();
    return true;
  }

  @override
  void dispose() {}
}
