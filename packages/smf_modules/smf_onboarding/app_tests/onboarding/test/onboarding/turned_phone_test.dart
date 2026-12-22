// A test that continuous integration runs in the apps with the onboarding
// module: the user turns the phone while the pages of the onboarding turn.
// The pages go on to the page that Next leads to, whatever the width that
// they had when it was tapped, also for a phone that turns there and back
// and in an app that asks for less motion, and the button, the marks and
// what the user sees agree. A page that rests stays the page that the user
// sees, and so does one that the user swiped to. What happens when the phone
// turns while the action of a step shows a screen of its own over the
// onboarding is for a test of the onboarding screen role. The test starts
// the app once, since the start-up of an app may not run twice, and each
// expectation gives its reason.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_screen.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_status.dart';

import '../onboarding_mocks.dart';
import 'app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The app starts as its first launch finds it: the mocks of the module
  // do not finish the onboarding for the tests of this file.
  onboardingIsUnderTest = true;

  final onboarding = find.byType(OnboardingScreen);
  final pages = find.descendant(
    of: onboarding,
    matching: find.byType(PageView),
  );
  final button = find.descendant(
    of: onboarding,
    matching: find.byType(FilledButton),
  );

  const portrait = Size(400, 800);
  const landscape = Size(800, 400);

  /// Where the pages are, in pages: a whole number once they rest.
  double pageOf(WidgetTester tester) =>
      tester.widget<PageView>(pages).controller!.page!;

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
    'the pages go on to the page that Next leads to when the phone turns '
    'while they turn, and stay on the page that they rest on',
    (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = portrait;
      await startApp(tester);

      for (final lessMotion in [false, true]) {
        final where = lessMotion ? ' in an app that asks for less motion' : '';
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: lessMotion);
        for (final sizes in [
          [portrait, landscape],
          [landscape, portrait],
          [portrait, landscape, portrait],
          [landscape, portrait, landscape],
        ]) {
          for (final before in [
            Duration.zero,
            const Duration(milliseconds: 60),
            const Duration(milliseconds: 300),
          ]) {
            tester.view.physicalSize = sizes.first;
            await inRealTime(
              tester,
              'complete() of the status of the onboarding',
              onboardingStatus.complete,
            );
            await tester.pumpAndSettle();
            await restartOnboarding(tester);
            await tester.tap(button);
            await tester.pumpAndSettle();
            expect(pageOf(tester), 1);
            await tester.tap(button);
            for (final size in sizes.skip(1)) {
              if (before > Duration.zero) {
                await tester.pump();
                await tester.pump(before);
              }
              tester.view.physicalSize = size;
              await tester.pump();
            }
            await tester.pumpAndSettle();
            expect(
              pageOf(tester),
              2,
              reason: 'Next leads from the second page to the third one when '
                  'the phone turns through $sizes, $before after the tap'
                  '$where.',
            );
          }
        }

        // A turn of the phone alone turns no page.
        for (final size in [portrait, landscape, portrait]) {
          tester.view.physicalSize = size;
          await tester.pumpAndSettle();
          expect(
            pageOf(tester),
            2,
            reason: 'A page that rests stays when the phone turns$where.',
          );
        }

        // Nor does it take the user back to a page that Next led to before a
        // swipe led on from it.
        await tester.fling(pages, const Offset(300, 0), 1000);
        await tester.pumpAndSettle();
        expect(pageOf(tester), 1);
        tester.view.physicalSize = landscape;
        await tester.pumpAndSettle();
        expect(
          pageOf(tester),
          1,
          reason: 'The page that the user swiped to stays when the phone '
              'turns$where.',
        );

        // A user who takes hold of the pages while Next turns them, and takes
        // them back, stays on the page before.
        if (!lessMotion) {
          tester.view.physicalSize = portrait;
          await tester.pumpAndSettle();
          await tester.tap(button);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 20));
          await tester.fling(pages, const Offset(80, 0), 1000);
          await tester.pump();
          tester.view.physicalSize = landscape;
          await tester.pumpAndSettle();
          expect(
            pageOf(tester),
            1,
            reason: 'Pages that the user took back from Next stay on their '
                'page when the phone turns.',
          );
        }
      }
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
