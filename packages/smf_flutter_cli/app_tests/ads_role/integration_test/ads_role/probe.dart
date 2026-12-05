// The probe of the ads role, whichever module provides it, which the start
// check runs on a device once the first screen of the app settled, the only
// place where the platform side of the provider is the real one, and which
// the test of the role runs too (probe_test.dart): appAds tells whether the
// consent framework allows ads as the framework itself tells it, once
// appAds took its answer, and the service of the provider tells what the
// framework kept within four seconds.
//
// It uses no test framework. It only reads: it shows no consent form,
// requests no ad and starts no SDK.
import 'dart:async';

import 'package:{{app_name}}/core/ads/ads_service.dart';
import 'package:{{app_name}}/core/ads/app_ads.dart';

/// How long the probe waits for appAds to tell what the consent framework
/// tells, as the start of the app asks the framework without waiting for
/// it, and for the service of the provider to tell what the framework kept.
const Duration consentWait = Duration(seconds: 4);

/// The probe of the start check: what is wrong with the ads of the app as
/// the start-up left them. It waits for no screen, so it leaves [settle]
/// out.
Future<List<String>> probeAds(Future<void> Function() settle) =>
    problemsOfAds(appAds, createAdsService());

/// What is wrong with [ads] and [service], the service of the provider:
/// the service does not tell within [wait] what the consent framework kept,
/// or fails to; or [ads] does not tell within [wait] whether the framework
/// allows ads as the framework tells it.
Future<List<String>> problemsOfAds(
  AppAdsController ads,
  AdsService service, {
  Duration wait = consentWait,
}) async {
  final deadline = DateTime.now().add(wait);
  while (true) {
    final AdsConsent consent;
    try {
      consent = await service.consent().timeout(
            deadline.difference(DateTime.now()),
          );
    } on TimeoutException {
      return [
        'The service of the provider did not tell within '
            '${wait.inMilliseconds} ms what the consent framework kept.',
      ];
    } on Object catch (error) {
      return [
        'The service of the provider failed to tell what the consent '
            'framework kept: $error',
      ];
    }
    final told = ads.canRequestAds.value;
    if (told == consent.canRequestAds) return const [];
    if (!DateTime.now().isBefore(deadline)) {
      return [
        'appAds tells that the consent framework '
            '${told ? 'allows' : 'does not allow'} ads, but the framework '
            '${consent.canRequestAds ? 'allows' : 'does not allow'} them.',
      ];
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
}
