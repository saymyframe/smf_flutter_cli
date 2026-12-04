// The probe of the admob module, which the start check runs on a device once
// the first screen of the app settled, the only place where the platform
// side of google_mobile_ads is the real one: in the debug start of CI, and in
// its release start, where R8 shrank the Android app. It waits for UMP, the
// consent framework of Google, to answer, and once UMP allows ads, it loads a
// test banner through the service of the module, as the banner of the app
// loads, so that the start goes through the code that a release build may
// break.
//
// It uses no test framework. It loads only Google's test ads, also in a
// release build of the flavor for a store, and shows no consent form. It
// takes four seconds at most, so that it and the probe of the ads role, which
// takes as long at most, take eight.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:{{app_name}}/core/ads/admob_ads_service.dart';
import 'package:{{app_name}}/core/ads/ads_service.dart';
import 'package:{{app_name}}/core/ads/app_ads.dart';

/// How long the probe waits for UMP and for a banner, in all.
const Duration admobWait = Duration(seconds: 4);

/// The probe of the start check: what is wrong with the ads of AdMob on the
/// device. It waits for no screen, so it leaves [settle] out.
Future<List<String>> probeAdMob(Future<void> Function() settle) =>
    problemsOfAdMob(appAds, AdMobAdsService(live: false));

/// The codes of a failed load that tell nothing of the app, by platform: a
/// failure of the network and no ad to fill, which a device of CI may get.
/// Android codes them 2 and 3, and iOS 2 and 1.
Set<int> passingLoadCodes(TargetPlatform platform) =>
    platform == TargetPlatform.iOS ? const {1, 2} : const {2, 3};

/// What is wrong with the ads of AdMob, through [service], which takes
/// Google's test units, while [ads] are the ads of the app: UMP does not tell
/// within [wait] whether the user needs to consent, or allows no ads while it
/// needs no consent; or, once UMP allows ads and the app is not ad-free, the
/// banner fails to load with a code that is no failure of the network and no
/// lack of an ad, or without telling why.
///
/// Where the user still has to answer the consent form, as in the European
/// Economic Area, nothing may load, so the probe loads nothing. A load that
/// does not end within [wait] is no problem either, as on a slow network.
Future<List<String>> problemsOfAdMob(
  AppAdsController ads,
  AdMobAdsService service, {
  Duration wait = admobWait,
}) async {
  final deadline = DateTime.now().add(wait);
  Duration left() {
    final rest = deadline.difference(DateTime.now());
    return rest.isNegative ? Duration.zero : rest;
  }

  final noAnswer = 'UMP, the consent framework of Google, did not answer '
      'within ${wait.inMilliseconds} ms whether the user needs to consent.';
  ConsentStatus status;
  while (true) {
    try {
      status = await ConsentInformation.instance.getConsentStatus().timeout(
            left(),
          );
    } on TimeoutException {
      return [noAnswer];
    } on Object catch (error) {
      return ['UMP failed to tell the status of the consent: $error'];
    }
    if (status != ConsentStatus.unknown) break;
    if (left() == Duration.zero) return [noAnswer];
    await Future<void>.delayed(const Duration(milliseconds: 100));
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
