import 'package:flutter/widgets.dart';

/// What the consent framework of the provider of the ads says of this user:
/// at a start of the app, and after each form that the user answered.
@immutable
final class AdsConsent {
  /// Creates what the consent framework says.
  const AdsConsent({
    required this.canRequestAds,
    required this.privacyOptionsRequired,
  });

  /// Whether the app may request ads: the user answered the consent form,
  /// or needs none, as outside the regions that ask for one. It tells
  /// nothing of what the user chose, who may have allowed limited ads only.
  final bool canRequestAds;

  /// Whether the app must offer the privacy options, through which the user
  /// changes what the consent form asked.
  final bool privacyOptionsRequired;

  @override
  bool operator ==(Object other) =>
      other is AdsConsent &&
      other.canRequestAds == canRequestAds &&
      other.privacyOptionsRequired == privacyOptionsRequired;

  @override
  int get hashCode => Object.hash(canRequestAds, privacyOptionsRequired);

  @override
  String toString() => 'AdsConsent(canRequestAds: $canRequestAds, '
      'privacyOptionsRequired: $privacyOptionsRequired)';
}

/// The ads of a provider: what the provider of the ads role implements.
/// The code of the app uses `appAds` of `app_ads.dart`, which calls it.
///
/// No call requests an ad, nor starts the SDK of the provider, while the
/// consent framework of the provider does not allow ads, and no call throws
/// but [showPrivacyOptions].
abstract interface class AdsService {
  /// What the consent framework kept from an earlier start of the app,
  /// read without the network: on a first launch, no ads.
  Future<AdsConsent> consent();

  /// Asks the consent framework whether this user needs to consent, as the
  /// app does at each start. On a failure, such as without the network, it
  /// answers as [consent].
  Future<AdsConsent> updateConsent();

  /// Shows the consent form when the consent framework requires one, with
  /// whatever the provider shows with it, and completes once the user
  /// closed it, or at once when the framework requires none.
  Future<AdsConsent> showConsentFormIfRequired();

  /// Shows the privacy options, through which the user changes what the
  /// consent form asked, and completes once the user closed them. Throws
  /// when they cannot show.
  Future<AdsConsent> showPrivacyOptions();

  /// Starts the SDK of the provider. `appAds` calls it once a start of the
  /// app, once the consent framework allows ads.
  Future<void> start();

  /// The height of a banner that [loadBanner] loads for [width], told
  /// without requesting an ad, so that the app keeps the room of the banner
  /// while it loads, or `null` when the provider cannot tell.
  Future<double?> bannerHeight(int width);

  /// Loads a banner for a strip at the bottom of the screen, [width]
  /// logical pixels wide, or returns `null`: no ad fills it, the load
  /// failed, or the consent framework does not allow ads.
  Future<AdsBanner?> loadBanner(int width);

  /// Loads an interstitial ad, or returns `null`, as [loadBanner] does.
  Future<AdsInterstitial?> loadInterstitial();
}

/// A banner that [AdsService.loadBanner] loaded.
abstract interface class AdsBanner {
  /// The size of the banner, in logical pixels.
  Size get size;

  /// The widget that shows the banner, in a box of its [size].
  Widget build(BuildContext context);

  /// Frees the banner, which shows no more.
  void dispose();
}

/// An interstitial ad that [AdsService.loadInterstitial] loaded.
abstract interface class AdsInterstitial {
  /// Shows the ad over the app, and completes with `true` once the user
  /// closed it, or with `false` when it could not show, such as an ad that
  /// expired.
  Future<bool> show();

  /// Frees the ad.
  void dispose();
}
