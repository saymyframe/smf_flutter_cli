// The probe of the admob module, which the start check runs on a device once
// the first screen of the app settled, the only place where the platform
// side of google_mobile_ads is the real one: in the debug start of CI, and in
// its release start, where R8 shrank the Android app. It reads from UMP, the
// consent framework of Google, whether the user needs to consent, and once
// UMP allows ads, it loads a test banner through the service of the module,
// as the banner of the app loads, so that the start goes through the code
// that a release build may break.
//
// UMP knows whether the user needs to consent only once an update reached
// Google, and a device of CI has its network only a while after the start
// of the app: an iOS simulator fails the TLS handshake of the update that the
// app makes when it starts, or leaves it unanswered, and an Android emulator
// resolves no host. So while UMP does not know, the probe asks it itself,
// again after an update that UMP fails for the network, for at most 15
// seconds of the minute that the probes share, and finds no problem when no
// update reached Google in that time. An update that UMP fails with another
// code is a problem.
//
// It uses no test framework. It loads only Google's test ads, also in a
// release build of the flavor for a store, and shows no consent form.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:{{app_name}}/core/ads/admob_ads_service.dart';
import 'package:{{app_name}}/core/ads/ads_service.dart';
import 'package:{{app_name}}/core/ads/app_ads.dart';

/// How long the probe waits for UMP to tell the status of the consent, and
/// for a banner once UMP allows ads.
const Duration admobWait = Duration(seconds: 4);

/// How long the probe waits for an update of UMP that reaches Google, in
/// all: the probes of the start check share a minute, and a device of CI may
/// have its network only a while after the start of the app.
const Duration consentUpdateTimeout = Duration(seconds: 15);

/// How long the probe waits before it asks UMP again after an update that
/// UMP failed for the network.
const Duration consentRetryInterval = Duration(seconds: 2);

/// The probe of the start check: what is wrong with the ads of AdMob on the
/// device. It waits for no screen, so it leaves [settle] out.
Future<List<String>> probeAdMob(Future<void> Function() settle) =>
    problemsOfAdMob(appAds, AdMobAdsService(live: false));

/// The codes of a failed load that tell nothing of the app, by platform: a
/// failure of the network and no ad to fill, which a device of CI may get.
/// Android codes them 2 and 3, and iOS 2 and 1.
Set<int> passingLoadCodes(TargetPlatform platform) =>
    platform == TargetPlatform.iOS ? const {1, 2} : const {2, 3};

/// The codes of an update of UMP that did not reach Google, by platform:
/// Android codes a failure of the network 2 and a timeout 4, and iOS a
/// failure of the network 3, also a TLS handshake that failed.
Set<int> networkUpdateCodes(TargetPlatform platform) =>
    platform == TargetPlatform.iOS ? const {3} : const {2, 4};

/// What is wrong with the ads of AdMob, through [service], which takes
/// Google's test units, while [ads] are the ads of the app: UMP does not tell
/// the status of the consent within [wait], fails an update with a code that
/// is no failure of the network, or allows no ads while it needs no consent;
/// or, once UMP allows ads and the app is not ad-free, the banner fails to
/// load with a code that is no failure of the network and no lack of an ad,
/// or without telling why.
///
/// While UMP does not know whether the user needs to consent, the probe asks
/// it, again every [interval] after an update that UMP fails for the
/// network, for at most [timeout] in all, and when no update reached Google
/// in that time, failed for the network or unanswered, it finds nothing and
/// prints why. Where the user still has to answer the consent form, as in
/// the European Economic Area, nothing may load, so the probe loads nothing.
/// A load that does not end within [wait] is no problem either, as on a slow
/// network.
Future<List<String>> problemsOfAdMob(
  AppAdsController ads,
  AdMobAdsService service, {
  Duration wait = admobWait,
  Duration timeout = consentUpdateTimeout,
  Duration interval = consentRetryInterval,
}) async {
  final noAnswer = 'UMP, the consent framework of Google, did not answer '
      'within ${wait.inMilliseconds} ms whether the user needs to consent.';
  ConsentStatus status;
  try {
    status = await ConsentInformation.instance.getConsentStatus().timeout(
          wait,
        );
  } on TimeoutException {
    return [noAnswer];
  } on Object catch (error) {
    return ['UMP failed to tell the status of the consent: $error'];
  }
  final until = DateTime.now().add(timeout);
  var why = 'it made no update.';
  while (status == ConsentStatus.unknown) {
    final left = until.difference(DateTime.now());
    if (left <= Duration.zero) break;
    final Object? failure;
    try {
      failure = await _updateConsent().timeout(left);
    } on TimeoutException {
      why = 'UMP left its last update unanswered.';
      break;
    }
    if (failure is FormError &&
        networkUpdateCodes(defaultTargetPlatform).contains(failure.errorCode)) {
      why = 'UMP failed its last update for the network: ${failure.message} '
          '(code ${failure.errorCode})';
      if (until.difference(DateTime.now()) <= interval) break;
      debugPrint('The probe of admob asks UMP again in '
          '${interval.inMilliseconds} ms, since $why');
      await Future<void>.delayed(interval);
      continue;
    }
    if (failure != null) {
      final what = failure is FormError
          ? '${failure.message} (code ${failure.errorCode})'
          : '$failure';
      return ['UMP failed to tell whether the user needs to consent: $what'];
    }
    try {
      status = await ConsentInformation.instance.getConsentStatus().timeout(
            wait,
          );
    } on TimeoutException {
      return [noAnswer];
    } on Object catch (error) {
      return ['UMP failed to tell the status of the consent: $error'];
    }
    if (status == ConsentStatus.unknown) {
      return [
        'UMP ended an update, but does not tell whether the user needs to '
            'consent.',
      ];
    }
  }
  if (status == ConsentStatus.unknown) {
    debugPrint('The probe of admob finds nothing of the ads: no update '
        'reached UMP in ${timeout.inMilliseconds} ms, as on a device whose '
        'network is not up yet, since $why');
    return const [];
  }
  if (status == ConsentStatus.required) {
    debugPrint('AdMob: the user has to answer the consent form first, so the '
        'probe loads no banner.');
    return const [];
  }
  final consent = await service.consent();
  if (!consent.canRequestAds) {
    return [
      'UMP tells that the consent is ${status.name}, but allows no ads.',
    ];
  }
  if (ads.adFree.value) return const [];
  final deadline = DateTime.now().add(wait);
  Duration left() {
    final rest = deadline.difference(DateTime.now());
    return rest.isNegative ? Duration.zero : rest;
  }

  final AdsBanner? banner;
  try {
    await service.start().timeout(left());
    banner = await service.loadBanner(360).timeout(left());
  } on TimeoutException {
    debugPrint('AdMob: no test banner loaded within ${wait.inMilliseconds} '
        'ms, as on a slow network.');
    return const [];
  }
  if (banner != null) {
    banner.dispose();
    return const [];
  }
  final error = service.lastLoadError;
  if (error == null) {
    return [
      'No test banner loaded, and the platform told no error: the Google '
          'Mobile Ads SDK did not start, or Google told no size of a banner.',
    ];
  }
  if (passingLoadCodes(defaultTargetPlatform).contains(error.code)) {
    debugPrint('AdMob: the test banner did not load, with the code '
        '${error.code}: ${error.message}');
    return const [];
  }
  return [
    'The test banner failed to load with the code ${error.code}: '
        '${error.message}',
  ];
}

/// Asks UMP whether the user needs to consent, as the app asks when it
/// starts, and completes with how the update failed, a [FormError] or
/// another error, or with `null` once it reached Google.
Future<Object?> _updateConsent() {
  final answered = Completer<Object?>();
  void answer(Object? failure) {
    if (!answered.isCompleted) answered.complete(failure);
  }

  // The plugin asks UMP in a function that returns nothing, so an error that
  // it does not pass to the listener reaches the zone that called it.
  runZonedGuarded(
    () => ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => answer(null),
      answer,
    ),
    (error, _) => answer(error),
  );
  return answered.future;
}
