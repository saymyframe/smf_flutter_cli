// The probe of the purchases role, whichever module provides it, which the
// start check runs on a device once the first screen of the app settled,
// the only place where the platform side of the provider is the real one,
// and which the test of the role runs too (provider_test.dart): the access
// that the app shows is the one that the service of the provider gives for
// the user of the app.
//
// It uses no test framework. It only reads: it buys nothing, restores
// nothing and identifies no user, so the store account of the device and
// the purchases of the app stay as they are. A provider that is not set up,
// such as one without its keys, or a store that does not answer, as on a
// device without the store, fails the call with a reason that the role
// passes over too: that is no problem while the app shows no premium
// access. Nor is a call that the provider does not answer within 10
// seconds, as one that waits for a network that a device of CI has only a
// while after the start of the app: the start check gives its probes 60
// seconds in all. Any other failure reaches the start check, which reports
// it.
import 'dart:async';

import 'package:{{app_name}}/core/purchases/app_purchases.dart';
import 'package:{{app_name}}/core/purchases/purchases_service.dart';

/// How long the probe waits for the service of the provider.
const Duration _wait = Duration(seconds: 10);

/// The reasons of a failure of the service that tell of the setup of the
/// provider or of the store, not of the app: the controller of the role says
/// nothing of them either.
const Set<PurchasesFailureReason> _passing = {
  PurchasesFailureReason.notConfigured,
  PurchasesFailureReason.network,
  PurchasesFailureReason.unavailable,
  PurchasesFailureReason.storeProblem,
};

/// The probe of the start check: what is wrong with the purchases of the
/// app as the start-up left them, with the service of the provider. It
/// waits for no screen, so it leaves [settle] out.
Future<List<String>> probePurchases(Future<void> Function() settle) =>
    problemsOfPurchases(createPurchasesService());

/// What is wrong with the purchases of the app as the start-up left them:
/// whether the access that the app shows is the one that [service] gives
/// for the user of the app, which the probe waits for at most [wait].
Future<List<String>> problemsOfPurchases(
  PurchasesService service, {
  Duration wait = _wait,
}) async {
  final shown = appPurchases.value;
  final AppAccess answer;
  try {
    answer = await service.access().timeout(wait);
  } on PurchasesFailure catch (failure) {
    if (!_passing.contains(failure.reason)) rethrow;
    return [
      if (shown is PremiumAccess)
        'The app shows premium access, but the service of the provider '
            'fails with ${failure.reason.name}.',
    ];
  } on TimeoutException {
    return [
      if (shown is PremiumAccess)
        'The app shows premium access, but the service of the provider '
            'gives no access within ${_timeOf(wait)}.',
    ];
  }
  return [
    if (answer != shown)
      'The access of the app is not the one that the service of the provider '
          'gives for the user of the app.',
  ];
}

/// [duration] in seconds or in milliseconds.
String _timeOf(Duration duration) => duration.inMilliseconds % 1000 == 0
    ? '${duration.inSeconds} s'
    : '${duration.inMilliseconds} ms';
