// A test of the layout role that continuous integration runs in the apps
// of the fixture modules with a layout whose modules give the main
// navigation a strip, such as the second fixture feature does, whichever
// module provides the layout: on every destination, the layout shows the
// strip of the role, AppShellStrip, once, as wide as the main navigation,
// below the screen of the destination and above its bar, if it has one.
// It gives the strip in its MediaQuery the part of the inset of the device
// at the bottom that the strip covers: none above a bar that takes that
// inset, and all of it at the bottom of the main navigation. So a widget of
// the strip that shows something, which keeps itself above the inset of
// its MediaQuery, shows above the inset, and a strip with nothing to show
// adds no band. The test selects each destination of the app with
// onSelect of AppShell, as the layout does when the user selects it, so
// it depends neither on the router nor on how the layout shows the
// destinations. Each expectation gives its reason, which a provider of the
// role with a known bug fails the test with (brokenProviders of the
// fixture registry).
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/layout/app_shell.dart';
import 'package:{{app_name}}/core/layout/destination.dart';
import 'package:{{app_name}}/core/layout/shell_strip.dart';
import 'package:{{app_name}}/main.dart' as app;

/// The size of the screen of the device of the test, in logical pixels.
const _screen = Size(390, 844);

/// The inset of the device at the bottom, in logical pixels, as the home
/// indicator of an iPhone takes it.
const _inset = 34.0;

/// Starts the app as on a device, with what its main() puts around it, and
/// waits for its first screen.
///
/// main() runs in real time, so a start-up that waits for a timer or for
/// input and output, as that of a module may, does not keep the fake time of
/// the test waiting forever. An error of main() fails the test. The handlers
/// of errors that the start-up installs and the builder of the widget of an
/// error go back to those of the test once main() returns, so that
/// flutter_test reports the errors of the frames that follow.
Future<void> _startApp(WidgetTester tester) async {
  final onError = FlutterError.onError;
  final onPlatformError = PlatformDispatcher.instance.onError;
  final errorWidgetBuilder = ErrorWidget.builder;
  Object? error;
  StackTrace? stackTrace;
  try {
    await tester.runAsync(() async {
      try {
        await app.main();
      } on Object catch (thrown, stack) {
        error = thrown;
        stackTrace = stack;
      }
    });
  } finally {
    FlutterError.onError = onError;
    PlatformDispatcher.instance.onError = onPlatformError;
    ErrorWidget.builder = errorWidgetBuilder;
  }
  if (error != null) fail('main() threw $error\n$stackTrace');
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'the strip shows on every destination, below its screen and above the '
    'inset of the device',
    (tester) async {
      const ratio = 3.0;
      tester.view
        ..devicePixelRatio = ratio
        ..physicalSize = _screen * ratio
        ..padding = const FakeViewPadding(bottom: _inset * ratio)
        ..viewPadding = const FakeViewPadding(bottom: _inset * ratio);
      addTearDown(tester.view.reset);

      await _startApp(tester);
      expect(
        find.byType(AppShell),
        findsOneWidget,
        reason: 'The app starts in its main navigation.',
      );
      expect(
        appDestinations,
        isNotEmpty,
        reason: 'The main navigation has destinations.',
      );

      for (var index = 0; index < appDestinations.length; index++) {
        tester.widget<AppShell>(find.byType(AppShell)).onSelect(index);
        await tester.pumpAndSettle();
        final strips = find.descendant(
          of: find.byType(AppShell),
          matching: find.byType(AppShellStrip),
        );
        expect(
          strips,
          findsOneWidget,
          reason: 'The main navigation shows the strip once on destination '
              '$index.',
        );

        final strip = tester.getRect(strips);
        final padding = MediaQuery.paddingOf(tester.element(strips)).bottom;
        expect(
          (strip.left, strip.right),
          (0.0, _screen.width),
          reason: 'The strip is as wide as the main navigation on destination '
              '$index.',
        );
        expect(
          strip.bottom,
          lessThanOrEqualTo(_screen.height),
          reason: 'The strip is on the screen on destination $index.',
        );
        expect(
          padding,
          moreOrLessEquals(
            math.max(0, strip.bottom - (_screen.height - _inset)),
          ),
          reason: 'The strip gets in its MediaQuery the part of the inset of '
              'the device at the bottom that it covers, so that what it shows '
              'keeps above the inset, on destination $index.',
        );
        expect(
          strip.height - padding,
          greaterThan(0),
          reason: 'The strip shows what the app gives it on destination '
              '$index.',
        );

        // The navigators of the destination that the user sees, below the
        // main navigation: the screen of the destination is in them.
        final navigators = find.descendant(
          of: find.byType(AppShell),
          matching: find.byType(Navigator),
        );
        expect(
          navigators,
          findsWidgets,
          reason: 'The screen of destination $index is in a navigator of '
              'its branch.',
        );
        for (final navigator in navigators.evaluate()) {
          expect(
            tester
                .getRect(
                  find.byElementPredicate(
                    (element) => identical(element, navigator),
                  ),
                )
                .bottom,
            lessThanOrEqualTo(strip.top + precisionErrorTolerance),
            reason: 'The screen of destination $index ends where the strip '
                'starts.',
          );
        }
      }
    },
    // A widget test fails after ten minutes by default; a test that hangs
    // fails sooner.
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
