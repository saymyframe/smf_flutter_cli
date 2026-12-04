// What the tests of the ads role share, in the apps with the role,
// whichever module provides it: the start-up of the app, which runs once for
// the tests of a file, what runs a call in real time, a service of the
// tests, which scripts what a provider answers, and a page that shows a
// banner at the bottom of the screen.
//
// It knows only the role.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/bootstrap.dart';
import 'package:{{app_name}}/core/ads/ads_service.dart';
import 'package:{{app_name}}/core/ads/app_banner_ad.dart';
import 'package:{{app_name}}/main.dart' as app;

/// What the consent framework of a first launch in the European Economic
/// Area says before it is asked: no ads.
const AdsConsent noAds = AdsConsent(
  canRequestAds: false,
  privacyOptionsRequired: false,
);

/// What the consent framework says once it is asked, on a first launch in
/// the European Economic Area: the user needs to consent.
const AdsConsent needsConsent = AdsConsent(
  canRequestAds: false,
  privacyOptionsRequired: true,
);

/// What the consent framework says once the user consented.
const AdsConsent consented = AdsConsent(
  canRequestAds: true,
  privacyOptionsRequired: true,
);

/// Runs [action], which [what] names, in real time, as on a device, so that
/// what it waits for, such as the platform side of the provider, does not
/// wait for the fake time of the test. An error of [action] fails the
/// test, which tester.runAsync would only report to the handler of the
/// errors of Flutter.
Future<void> inRealTime(
  WidgetTester tester,
  String what,
  Future<void> Function() action,
) async {
  Object? error;
  StackTrace? stackTrace;
  await tester.runAsync(() async {
    try {
      await action();
    } on Object catch (thrown, stack) {
      error = thrown;
      stackTrace = stack;
    }
  });
  if (error != null) fail('$what threw $error\n$stackTrace');
}

/// The problem of the start-up of the app, which runs once for the tests of
/// a file: `null` before it runs, and empty if it passed.
String? _startUpProblem;

/// Runs the start-up of the app, bootstrap(), as main() runs it before the
/// first frame, in real time, unless a test of the file ran it already, and
/// fails the test if it failed. The handlers of errors that the start-up
/// installs, such as those of crash reporting, and the builder of the widget
/// of an error go back to those of the test once it returns.
Future<void> startUp(WidgetTester tester) async {
  if (_startUpProblem == null) {
    final onError = FlutterError.onError;
    final onPlatformError = PlatformDispatcher.instance.onError;
    final errorWidgetBuilder = ErrorWidget.builder;
    try {
      _startUpProblem = '';
      await inRealTime(tester, 'bootstrap()', bootstrap);
    } on TestFailure catch (failure) {
      _startUpProblem = failure.message ?? 'bootstrap() failed';
    } finally {
      FlutterError.onError = onError;
      PlatformDispatcher.instance.onError = onPlatformError;
      ErrorWidget.builder = errorWidgetBuilder;
    }
  }
  if (_startUpProblem case final problem? when problem.isNotEmpty) {
    fail(problem);
  }
}

/// Starts the app as on a device, with what its main() puts around it, and
/// waits for its first screen. A test file that calls it calls it once.
///
/// main() runs in real time, so a start-up that waits for a timer or for
/// input and output, as that of a module may, does not keep the fake time of
/// the test waiting forever. An error of main() fails the test, which
/// tester.runAsync would only report to the handler of the errors of
/// Flutter. The handlers of errors that the start-up installs and the
/// builder of the widget of an error go back to those of the test once
/// main() returns.
Future<void> startApp(WidgetTester tester) async {
  final onError = FlutterError.onError;
  final onPlatformError = PlatformDispatcher.instance.onError;
  final errorWidgetBuilder = ErrorWidget.builder;
  try {
    await inRealTime(tester, 'main()', app.main);
  } finally {
    FlutterError.onError = onError;
    PlatformDispatcher.instance.onError = onPlatformError;
    ErrorWidget.builder = errorWidgetBuilder;
  }
  await tester.pumpAndSettle();
}

/// Shows frames for two seconds of the fake time of the test, and lets the
/// event loop turn in real time between them, enough for the calls of a
/// provider that take a turn each, without waiting for the screen to
/// settle.
Future<void> showFrames(WidgetTester tester) async {
  for (var frame = 0; frame < 20; frame++) {
    await tester.runAsync(() async {
      for (var turn = 0; turn < 5; turn++) {
        await Future<void>.delayed(Duration.zero);
      }
    });
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The key of the widget of a banner of [ScriptedAds].
const Key scriptedBannerKey = ValueKey('a banner of the test');

/// A service of the tests, which a test gives a controller to script what a
/// provider answers: what the consent framework kept, answers once it is
/// asked and once the user answered the consent form, the height of a
/// banner and whether an ad fills. A test holds the consent form or a
/// banner until it completes the completer of [heldForm] or [heldBanner].
/// It notes each call that reaches it, and a call of a name in [failing]
/// throws.
class ScriptedAds implements AdsService {
  /// Creates the service of a device whose consent framework kept [kept].
  ScriptedAds({this.kept = noAds});

  /// What the consent framework kept, which the calls change as on a
  /// device.
  AdsConsent kept;

  /// What the consent framework answers once it is asked, while the user
  /// has not consented.
  AdsConsent asked = needsConsent;

  /// What the consent framework answers once the user answered the form.
  AdsConsent answered = consented;

  /// The height of a banner, or `null` when the provider cannot tell it.
  double? height = 50;

  /// The size of a banner that loads, if not its width and [height].
  Size? bannerSize;

  /// Whether an ad fills a load.
  bool fills = true;

  /// Whether an interstitial ad shows.
  bool shows = true;

  /// Holds the consent form until it completes. A test sets it in real
  /// time, since a future of the fake time of the test completes only when
  /// that time goes on.
  Completer<void>? heldForm;

  /// Holds the load of a banner until it completes.
  Completer<void>? heldBanner;

  /// The calls that throw, by their names.
  final Set<String> failing = {};

  /// The calls that reached the service, in their order, such as `consent`,
  /// `start` and `loadBanner 360`.
  final List<String> calls = [];

  /// The banners that loaded and are not freed yet.
  final List<AdsBanner> banners = [];

  Future<void> _enter(String call) async {
    calls.add(call);
    if (failing.contains(call.split(' ').first)) {
      throw StateError('The provider failed to $call.');
    }
  }

  @override
  Future<AdsConsent> consent() async {
    await _enter('consent');
    return kept;
  }

  @override
  Future<AdsConsent> updateConsent() async {
    await _enter('updateConsent');
    if (!kept.canRequestAds) kept = asked;
    return kept;
  }

  @override
  Future<AdsConsent> showConsentFormIfRequired() async {
    await _enter('showConsentFormIfRequired');
    await heldForm?.future;
    if (!kept.canRequestAds) kept = answered;
    return kept;
  }

  @override
  Future<AdsConsent> showPrivacyOptions() async {
    await _enter('showPrivacyOptions');
    return kept;
  }

  @override
  Future<void> start() => _enter('start');

  @override
  Future<double?> bannerHeight(int width) async {
    await _enter('bannerHeight $width');
    return height;
  }

  @override
  Future<AdsBanner?> loadBanner(int width) async {
    await _enter('loadBanner $width');
    await heldBanner?.future;
    if (!fills) return null;
    final banner = _ScriptedBanner(
      this,
      bannerSize ?? Size(width.toDouble(), height ?? 50),
    );
    banners.add(banner);
    return banner;
  }

  @override
  Future<AdsInterstitial?> loadInterstitial() async {
    await _enter('loadInterstitial');
    return fills ? _ScriptedInterstitial(this) : null;
  }
}

final class _ScriptedBanner implements AdsBanner {
  _ScriptedBanner(this._ads, this.size);

  final ScriptedAds _ads;

  @override
  final Size size;

  @override
  Widget build(BuildContext context) => const ColoredBox(
        key: scriptedBannerKey,
        color: Color(0xFF808080),
      );

  @override
  void dispose() => _ads.banners.remove(this);
}

final class _ScriptedInterstitial implements AdsInterstitial {
  _ScriptedInterstitial(this._ads);

  final ScriptedAds _ads;

  @override
  Future<bool> show() async {
    await _ads._enter('show');
    return _ads.shows;
  }

  @override
  void dispose() => _ads.calls.add('dispose interstitial');
}

/// The name of the page of [showBannerPage].
const String bannerPage = 'ads_role.banner';

/// The key of the page of [showBannerPage].
const Key bannerPageKey = ValueKey('the page of a banner of the test');

/// Pushes a page on the navigator at the root of the app that shows a
/// banner at the bottom of the screen, as a screen of the app puts one, and
/// shows its first frame. The page fills the screen, and the banner has the
/// insets of the device in its MediaQuery.
Future<void> showBannerPage(WidgetTester tester) async {
  final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
  unawaited(
    navigator.push(
      PageRouteBuilder<void>(
        settings: const RouteSettings(name: bannerPage),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const ColoredBox(
          key: bannerPageKey,
          color: Color(0xFFFFFFFF),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: AppBannerAd(),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

/// The banner of the page of [showBannerPage].
Finder get pageBanner => find.descendant(
      of: find.byKey(bannerPageKey),
      matching: find.byType(AppBannerAd),
    );
