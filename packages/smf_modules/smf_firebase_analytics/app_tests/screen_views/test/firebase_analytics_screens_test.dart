// A test that continuous integration runs in the apps with Firebase
// Analytics and a router, on the real Firebase packages, whose platform
// side answers without a Firebase project: the app logs its first screen
// once, with the name of its route only, `{{start_screen}}`, and a page
// route with a name that code shows on the navigator at the root of the
// app, past the router, as a step of an onboarding shows a screen of its
// own, under that name. A screen view reaches Firebase Analytics only once
// it answered the event that the app logged before, which then has the
// screen on which the app logged it. The matrix sets up the mocks of the
// platform side of every module of the app before the tests, those of
// Firebase among them, so the start-up runs whatever other modules the app
// has.
//
// It starts the app through what every app has, whichever module provides
// its entry: main() in lib/main.dart (AppEntryRole.mainFile), which runs
// bootstrap() and then runApp() with what the modules put around the root
// widget, such as the scope of the providers of Riverpod. main() runs in
// real time, outside the fake time of the widget test: the start-up of any
// module of the app may wait for a timer or for real I/O, which fake time
// never lets finish, or leave a timer running, which a widget test takes
// for a timer that the test left.
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/analytics/firebase_analytics_service.dart';
import 'package:{{app_name}}/main.dart' as app;

import 'firebase_analytics_mocks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Before the test below starts the app, which initializes Firebase.
  test(
      'without Firebase, as in a widget test that shows the router alone, the '
      'listener of the screen throws to the router, which prints the error',
      () {
    expect(
      () => logFirebaseScreenView('home.home', '/home'),
      throwsA(isA<FirebaseException>()),
    );
  });

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
      'the first screen is logged once, with the name of its route, a page '
      'route with a name on the root navigator under its name, and each '
      'after the event that the app logged before it', (tester) async {
    // The start-up of the app may replace the handlers of the errors, as
    // that of an app that reports crashes sends the errors of Flutter and
    // those that nothing catches to its crash reporters, which this test
    // does not look at, and the widget that shows the errors of a build. The
    // test takes them back once main() returns, so that flutter_test reports
    // the errors of the frames that follow, and an expectation that fails,
    // as in any test, and finds its own widget of the errors. An error of
    // bootstrap() reaches FlutterError.onError through main(), which fails
    // the test too.
    final onError = FlutterError.onError;
    final onPlatformError = PlatformDispatcher.instance.onError;
    final errorWidgetBuilder = ErrorWidget.builder;
    // runAsync hands an error of main() to FlutterError.onError, which the
    // start-up may have replaced with a handler that reports it only to
    // the crash reporters, so the test catches the error itself.
    (Object, StackTrace)? failed;
    try {
      await tester.runAsync(() async {
        try {
          await app.main();
        } catch (error, stackTrace) {
          failed = (error, stackTrace);
        }
      });
    } finally {
      FlutterError.onError = onError;
      PlatformDispatcher.instance.onError = onPlatformError;
      ErrorWidget.builder = errorWidgetBuilder;
    }
    if (failed case (final error, final stackTrace)) {
      Error.throwWithStackTrace(error, stackTrace);
    }
    await tester.pumpAndSettle();
    // Building every widget of the app again shows the same screen, which
    // is not logged again.
    final reassembled = tester.binding.reassembleApplication();
    await tester.pumpAndSettle();
    await reassembled;

    expect(screenViews, [
      {'screen_name': '{{start_screen}}'},
    ]);

    // A page route with a name on the navigator at the root of the app is a
    // screen that the user sees, and the screen below it is again once it
    // closes.
    final root = tester.state<NavigatorState>(find.byType(Navigator).first);
    void showPast() => unawaited(
          root.push(
            PageRouteBuilder<void>(
              settings: const RouteSettings(name: 'screen_views.past'),
              pageBuilder: (context, animation, secondaryAnimation) =>
                  const SizedBox(),
            ),
          ),
        );
    showPast();
    await tester.pumpAndSettle();
    root.pop();
    await tester.pumpAndSettle();
    expect(screenViews, [
      {'screen_name': '{{start_screen}}'},
      {'screen_name': 'screen_views.past'},
      {'screen_name': '{{start_screen}}'},
    ]);

    // Firebase Analytics gives an event the screen that it knows when it
    // gets the event, so the view of the next screen waits for the answer
    // to an event that is on its way.
    analyticsCalls.clear();
    final answer = holdAnalyticsAnswers();
    final logged = createFirebaseAnalyticsService().logEvent('smf_test');
    showPast();
    await tester.pumpAndSettle();
    const event = [
      'logEvent',
      {'eventName': 'smf_test', 'parameters': null},
    ];
    expect(
      analyticsCalls,
      [event],
      reason: 'On Android each call runs on a thread of a pool, so the '
          'screen view could overtake the event.',
    );
    // The platform side refuses the screen view that waits.
    final refusal = holdAnalyticsAnswers();
    answer.complete();
    await tester.pumpAndSettle();
    await logged;
    expect(analyticsCalls, [
      event,
      [
        'logEvent',
        {
          'eventName': 'screen_view',
          'parameters': {'screen_name': 'screen_views.past'},
        },
      ],
    ]);

    // Nothing waits for a screen view, so its error is printed: the test
    // would fail with one that nothing catches. The next one is logged.
    final printed = <String?>[];
    final print = debugPrint;
    debugPrint = (message, {wrapWidth}) => printed.add(message);
    try {
      answerAnalyticsAtOnce();
      refusal.completeError(
        PlatformException(code: 'firebase_analytics', message: 'refused'),
      );
      root.pop();
      await tester.pumpAndSettle();
    } finally {
      debugPrint = print;
    }
    expect(
      printed,
      contains(allOf(startsWith('Firebase Analytics: '), contains('refused'))),
    );
    expect(screenViews, [
      {'screen_name': 'screen_views.past'},
      {'screen_name': '{{start_screen}}'},
    ]);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
