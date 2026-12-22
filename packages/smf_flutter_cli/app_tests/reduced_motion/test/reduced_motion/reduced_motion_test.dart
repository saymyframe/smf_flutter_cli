// A test that continuous integration runs in the apps with every module,
// whichever module provides the app entry: a user who asked the device for
// less motion gets it in the whole app. Flutter tells of "Remove animations"
// of Android in MediaQuery.disableAnimationsOf(context), which the code of
// the app asks, and never of Reduce Motion of iOS there: before 3.50 it has
// that one only in AccessibilityFeatures.reduceMotion, and since then in
// MediaQuery.reduceMotionOf(context) too. The template of the app entry role
// puts a widget around the root of the app that makes the first answer for
// both,
// and a provider of the role whose root hides that answer from the screens
// fails this test with the reason of its expectation (brokenProviders of the
// fixture registry).
//
// The app starts once, with main() of lib/main.dart, since the start-up of an
// app may not run twice, with the mocks of the platform side of every module
// of the app, which the matrix sets up before the tests of each test file
// (flutter_test_config.dart).
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/app/failed_start.dart';
import 'package:{{app_name}}/main.dart' as app;

/// Reduce Motion of iOS, as Flutter tells of it.
const _reduceMotion = FakeAccessibilityFeatures(reduceMotion: true);

/// "Remove animations" of Android, as Flutter tells of it.
const _removeAnimations = FakeAccessibilityFeatures(disableAnimations: true);

/// A device whose user asked for nothing.
const _nothing = FakeAccessibilityFeatures();

/// Starts the app as on a device, with what its main() puts around it, and
/// waits for its first screen.
///
/// main() runs in real time, so a start-up that waits for a timer or for
/// input and output, as that of a module may, does not keep the fake time of
/// the test waiting forever. An error of main() fails the test, which
/// tester.runAsync would only report to the handler of the errors of
/// Flutter. The handlers of errors that the start-up installs, such as those
/// of crash reporting, and the builder of the widget of an error go back to
/// those of the test once main() returns, so that flutter_test reports an
/// expectation that fails as in any test.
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

/// Whether the widgets at [finder] are asked for less motion, as the code of
/// an app asks.
bool _lessMotionAt(WidgetTester tester, Finder finder) =>
    MediaQuery.disableAnimationsOf(tester.element(finder));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  const timeout = Timeout(Duration(minutes: 2));

  testWidgets(
    'Reduce Motion of iOS asks for less motion in the whole app, from its '
    'start and when the user changes it while the app runs, as "Remove '
    'animations" of Android does',
    (tester) async {
      final device = tester.platformDispatcher
        ..accessibilityFeaturesTestValue = _reduceMotion;
      addTearDown(device.clearAccessibilityFeaturesTestValue);
      await _startApp(tester);

      // The navigator at the root of the app, which shows the screens and
      // what opens over them.
      final root = find
          .descendant(
            of: find.byType(MaterialApp).first,
            matching: find.byType(Navigator),
          )
          .first;
      final navigator = tester.state<NavigatorState>(root);

      expect(
        _lessMotionAt(tester, root),
        isTrue,
        reason: 'An app that starts with Reduce Motion of iOS on asks its '
            'screens for less motion.',
      );

      // The user changes the setting while the app runs.
      device.accessibilityFeaturesTestValue = _nothing;
      await tester.pumpAndSettle();
      expect(
        _lessMotionAt(tester, root),
        isFalse,
        reason: 'The app moves again once the user turned Reduce Motion off.',
      );
      device.accessibilityFeaturesTestValue = _reduceMotion;
      await tester.pumpAndSettle();
      expect(
        _lessMotionAt(tester, root),
        isTrue,
        reason: 'The app follows Reduce Motion that the user turns on while '
            'the app runs.',
      );

      // What opens over the screens: a page, a dialog and a sheet.
      final above = <String, Route<void> Function(Widget)>{
        'A page': (child) => MaterialPageRoute<void>(builder: (_) => child),
        'A dialog': (child) => DialogRoute<void>(
              context: navigator.context,
              builder: (_) => Dialog(child: child),
            ),
        'A sheet': (child) => ModalBottomSheetRoute<void>(
              isScrollControlled: false,
              builder: (_) => child,
            ),
      };
      for (final MapEntry(key: name, value: routeOf) in above.entries) {
        final content = find.byKey(ValueKey(name));
        navigator.push(routeOf(SizedBox(key: ValueKey(name), height: 100)));
        await tester.pumpAndSettle();
        expect(
          _lessMotionAt(tester, content),
          isTrue,
          reason: '$name over the screens of the app gets Reduce Motion too.',
        );
        navigator.pop();
        await tester.pumpAndSettle();
        expect(content, findsNothing);
      }

      device.accessibilityFeaturesTestValue = _removeAnimations;
      await tester.pumpAndSettle();
      expect(
        _lessMotionAt(tester, root),
        isTrue,
        reason: '"Remove animations" of Android asks for less motion, as '
            'Flutter has it.',
      );
    },
    timeout: timeout,
  );

  testWidgets(
    'the screen of a failed start gets Reduce Motion of iOS too',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = _reduceMotion;
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(
        FailedStartApp(
          error: StateError('the start-up of the test failed'),
          stackTrace: StackTrace.empty,
        ),
      );

      expect(
        _lessMotionAt(tester, find.byType(Scaffold)),
        isTrue,
        reason: 'The screen of a failed start asks for less motion with '
            'Reduce Motion of iOS on.',
      );
    },
    timeout: timeout,
  );
}
