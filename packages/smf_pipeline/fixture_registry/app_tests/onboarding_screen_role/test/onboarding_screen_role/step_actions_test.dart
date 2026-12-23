// A test that continuous integration runs in the apps of the fixture
// modules whose modules give the onboarding screen role steps, whichever
// module provides the role: the button of the action of a step calls the
// action once, with the context of the onboarding screen, also for two
// taps before the next frame, takes no tap on the buttons of the step
// until the future of the action completes, also none on later right after
// the one on the action, and then shows the next page, also when the action
// fails. A tap on it while the pages still turn to
// the page of the step calls nothing. The error of such
// an action reaches the handlers of the errors of the app: the provider
// leaves it uncaught or reports it with FlutterError.reportError. The
// button of later shows the next page without the action. A screen that the
// action shows over the onboarding, with a route without a page on the
// navigator at the root of the app, stays there across frames, and, in an
// app with the fixture gates, while the guards of the routes notify, also
// when a guard of a condition stops and starts allowing (OnboardingScreenRole
// and RouterRole.guardedNavigation). The onboarding goes on to the page after
// the step also when the user turned the phone while that screen covered it,
// or turns the phone while the next page comes in, whatever the size of the
// phone and the insets of its cut-out. The page that the user sees is then
// the one that a screen reader finds, and the one whose button takes the next
// tap.
//
// It uses the step `ask` of the fixture steps, whose action notes each call
// in fixtureStepCalls, fails when fixtureAskFails, and otherwise shows
// FixtureAskScreen over the app until the screen is closed, unless
// fixtureAskOpensScreen is false, and then waits for fixtureAskHold, and the step `confirm`, which comes after it, whose
// action notes its call and waits for fixtureConfirmHold. The
// matrix writes guards_of_app.dart next to this file: in an app with the
// fixture gates, keepOnGate() keeps the user on the target of a gate, as an
// onboarding keeps a new user on it, and notifyGuards() has the guards
// notify. In another app both do nothing, so the test only checks there
// that the screen stays across frames. The app starts once, since the
// start-up of an app runs once in a test file. Each expectation gives its
// reason, which a provider of the role with a known bug fails the test with
// (brokenProviders of the fixture registry).
import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show CloseButton;
import 'package:flutter/semantics.dart' show SemanticsNode;
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/fixture_steps/fixture_steps.dart';

import 'guards_of_app.dart';
import 'of_app.dart';
import 'steps.dart';

/// Which of the steps [ask] and [confirm] the onboarding screen shows in
/// [language] once its pages rest: those whose title a screen reader finds as
/// a heading, which it does not for a title that is transparent, those whose
/// title it finds in any text, such as one that tells the place of the page,
/// and those whose button of the action takes a tap.
Map<String, List<String>> _stepsOnScreen(String language) {
  List<String> where(bool Function(StepTexts texts) shows) => [
        for (final step in [ask, confirm])
          if (shows(textsOf(step, language))) appSteps[step].name,
      ];
  bool finds(bool Function(SemanticsNode node) matches) =>
      find.semantics.byPredicate(matches).evaluate().isNotEmpty;
  return {
    'heading': where(
      (texts) => finds(
        (node) => node.headingLevel > 0 && node.label == texts.title,
      ),
    ),
    'text': where((texts) => finds((node) => node.label.contains(texts.title))),
    'button': where(
      (texts) =>
          shown(find.text(texts.action)).hitTestable().evaluate().isNotEmpty,
    ),
  };
}

/// What [_stepsOnScreen] returns while the page of the step at [index] shows.
Map<String, List<String>> _only(int index) => {
      for (final what in ['heading', 'text', 'button'])
        what: [appSteps[index].name],
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
    'the action of a step runs once, with the context of the screen, takes '
    'no tap until its future completes and then shows the next page, also '
    'when it fails, a screen that it shows stays while the guards notify, '
    'and later shows the next page without it',
    (tester) async {
      final language = stepLanguages.first;
      final texts = textsOf(ask, language);
      addTearDown(() {
        fixtureAskHold = null;
        fixtureConfirmHold = null;
        fixtureAskFails = false;
        fixtureAskOpensScreen = true;
        fixtureStepCalls.clear();
        keepOnGate(keep: false);
      });
      await startApp(tester);
      // In an app with the fixture gates, the onboarding over the target of
      // a gate that does not allow, as an onboarding that keeps a new user
      // on it with a guard of the routes.
      keepOnGate(keep: true);
      await tester.pumpAndSettle();

      // The action shows a screen of its own, and once that screen is
      // closed, waits for what the test holds it back with.
      final hold = fixtureAskHold = Completer<void>();
      await showNewScreen(tester);
      await swipeToStep(tester, ask, language);
      final action = tester.getCenter(shown(find.text(texts.action)));
      final later = tester.getCenter(shown(find.text(texts.later!)));
      fixtureStepCalls.clear();
      await tester.tapAt(action);
      await pumpFor(tester, const Duration(seconds: 2));
      expect(
        fixtureStepCalls,
        ['ask'],
        reason: 'A tap on the button of the action of a step calls the '
            'action once.',
      );
      final askScreen = find.byType(FixtureAskScreen);
      expect(
        askScreen,
        findsOneWidget,
        reason: 'The action of a step gets the context of the onboarding '
            'screen, with which it shows a screen of its own over the '
            'onboarding, on the navigator at the root of the app.',
      );

      // In an app with the fixture gates, the guards of the routes notify
      // while that screen shows. Frames go by in every app.
      await notifyGuards(
        () => pumpFor(tester, const Duration(milliseconds: 500)),
      );
      await pumpFor(tester, const Duration(milliseconds: 500));
      expect(
        fixtureAskRoute?.isCurrent,
        isTrue,
        reason: 'A route without a page that the action of a step pushes on '
            'the navigator at the root of the app stays on top while the '
            'guards of the routes notify, also when a guard of a condition '
            'stops and starts allowing.',
      );
      expect(
        askScreen,
        findsOneWidget,
        reason: 'The screen that the action of a step shows over the '
            'onboarding stays while the guards of the routes notify.',
      );
      await tester.tap(
        find.descendant(of: askScreen, matching: find.byType(CloseButton)),
      );
      await pumpFor(tester, const Duration(seconds: 2));
      expect(
        askScreen,
        findsNothing,
        reason: 'The screen that the action of a step showed closes.',
      );
      expect(
        stepShown(tester, language),
        ask,
        reason: 'Below the screen that the action of a step showed, the '
            'onboarding stays on the step, also once the guards of the routes '
            'notified, and the step stays while the future of the action does '
            'not complete.',
      );
      await tester.tapAt(action);
      await tester.tapAt(later);
      await pumpFor(tester, const Duration(seconds: 1));
      expect(
        fixtureStepCalls,
        ['ask'],
        reason: 'While the future of the action of a step does not complete, '
            'the button of the action takes no tap.',
      );
      expect(
        stepShown(tester, language),
        ask,
        reason: 'While the future of the action of a step does not complete, '
            'neither its action nor its later shows the next page.',
      );
      hold.complete();
      // Frames for a while rather than until the screen settles: a provider
      // whose button keeps spinning fails the expectation below, with its
      // reason, rather than time out.
      await pumpFor(tester, const Duration(seconds: 2));
      expect(
        stepShown(tester, language),
        confirm,
        reason: 'Once the future of the action of a step completes, the '
            'onboarding shows the next page, the next step.',
      );
      expect(
        fixtureStepCalls,
        ['ask'],
        reason: 'The onboarding calls no action of the next step for it.',
      );
      await closeScreen(tester);
      keepOnGate(keep: false);
      await tester.pumpAndSettle();

      // Later goes on without the action.
      fixtureAskHold = null;
      await showNewScreen(tester);
      await swipeToStep(tester, ask, language);
      fixtureStepCalls.clear();
      await tester.tap(shown(find.text(texts.later!)));
      await tester.pumpAndSettle();
      expect(
        stepShown(tester, language),
        confirm,
        reason: 'The button of later shows the next page.',
      );
      expect(
        fixtureStepCalls,
        isEmpty,
        reason: 'The button of later shows the next page without calling '
            'the action of the step.',
      );
      await closeScreen(tester);

      // Two taps on the button of the action of confirm before the next
      // frame, as a double tap may come on a busy device, or with two
      // fingers. Its action shows no screen of its own, which would take
      // the second tap away from the onboarding: first it waits for what
      // the test holds it back with, and then it completes at once, so the
      // second tap comes while it runs, and once the onboarding goes on.
      for (final held in [true, false]) {
        await showNewScreen(tester);
        await swipeToStep(tester, confirm, language);
        final confirmHold =
            fixtureConfirmHold = held ? Completer<void>() : null;
        fixtureStepCalls.clear();
        final at = tester.getCenter(
          shown(find.text(textsOf(confirm, language).action)),
        );
        await tester.tapAt(at);
        await tester.tapAt(at);
        confirmHold?.complete();
        await pumpFor(tester, const Duration(seconds: 2));
        expect(
          fixtureStepCalls,
          ['confirm'],
          reason: 'Two taps on the button of the action of a step before the '
              'next frame call the action once, '
              '${held ? 'while it runs' : 'also when it completes at once'}.',
        );
        await closeScreen(tester);
      }
      fixtureConfirmHold = null;

      // A tap on the button of the action and one on later before the next
      // frame. The action shows no screen here either, as one that has the
      // system ask for a permission: the app knows nothing of that dialog, so
      // nothing but the onboarding stops the second tap.
      fixtureAskOpensScreen = false;
      final answer = fixtureAskHold = Completer<void>();
      await showNewScreen(tester);
      await swipeToStep(tester, ask, language);
      fixtureStepCalls.clear();
      final both = [
        for (final label in [texts.action, texts.later!])
          tester.getCenter(shown(find.text(label))),
      ];
      for (final at in both) {
        await tester.tapAt(at);
      }
      await pumpFor(tester, const Duration(seconds: 1));
      expect(
        stepShown(tester, language),
        ask,
        reason: 'A tap on later right after one on the action of a step, '
            'before the next frame, does not show the next page while the '
            'action runs.',
      );
      answer.complete();
      await pumpFor(tester, const Duration(seconds: 2));
      expect(
        stepShown(tester, language),
        confirm,
        reason: 'After a tap on the action of a step and one on its later '
            'before the next frame, the onboarding goes on once: it shows the '
            'page after the step and not the one after that.',
      );
      expect(fixtureStepCalls, ['ask']);
      await closeScreen(tester);
      fixtureAskHold = null;
      fixtureAskOpensScreen = true;

      // A tap on the button of the action while the pages still turn to the
      // page of its step, as the second tap of a double tap on a button that
      // turns them comes: the user has not read the page yet. The swipe goes
      // to the page of the step from the page before it, and the tap comes
      // a frame after the finger left, wherever the screen shows the button
      // of the action then.
      await showNewScreen(tester);
      await swipeToStep(tester, ask, language);
      final width = tester.getSize(onboarding).width;
      await tester.drag(onboarding, Offset(width * 0.7, 0));
      await tester.pumpAndSettle();
      fixtureStepCalls.clear();
      await tester.drag(onboarding, Offset(-width * 0.7, 0));
      await tester.pump();
      final turning = shown(find.text(texts.action));
      if (turning.evaluate().isNotEmpty) {
        await tester.tapAt(tester.getCenter(turning.first));
      }
      await pumpFor(tester, const Duration(seconds: 2));
      expect(
        fixtureStepCalls,
        isEmpty,
        reason: 'A tap on the button of the action of a step while the pages '
            'still turn to the page of the step calls no action.',
      );
      expect(
        stepShown(tester, language),
        ask,
        reason: 'After a tap on the button of the action of a step while the '
            'pages turn to its page, the onboarding shows the page of the '
            'step.',
      );
      await closeScreen(tester);

      // The user turns the phone while the screen of the action covers the
      // onboarding, which has its new size only once that screen closes, or
      // while the next page comes in. In an app that asks for less motion
      // too. The onboarding goes on to the page after the step, not to one
      // that is as many pixels away as that page was before the turn.
      //
      // The insets of a cut-out are at both sides of a phone on its side. An
      // onboarding that is covered gets them while it still has the width of
      // the upright phone, which may leave its pages no width at all: then
      // they do not scroll to the next page, they are only laid out on it.
      const phones = [
        (name: 'a phone without a cut-out', size: Size(400, 800), cutout: 0.0),
        (name: 'an iPhone SE', size: Size(375, 667), cutout: 0.0),
        (name: 'an iPhone 13 mini', size: Size(375, 812), cutout: 50.0),
        (name: 'an iPhone 14', size: Size(390, 844), cutout: 47.0),
        (name: 'an iPhone 16', size: Size(393, 852), cutout: 59.0),
        (name: 'an iPhone 17', size: Size(402, 874), cutout: 62.0),
        (name: 'an iPhone Air', size: Size(420, 912), cutout: 68.0),
        (name: 'an iPhone 16 Plus', size: Size(430, 932), cutout: 59.0),
        (name: 'an iPhone 17 Pro Max', size: Size(440, 956), cutout: 62.0),
      ];
      const upright = false;
      const onItsSide = true;
      final semantics = tester.ensureSemantics();
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      for (final lessMotion in [false, true]) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: lessMotion);
        for (final (:name, :size, :cutout) in phones) {
          void turn(bool side) {
            final insets = side
                ? FakeViewPadding(left: cutout, right: cutout, bottom: 20)
                : FakeViewPadding(top: cutout, bottom: 34);
            tester.view
              ..physicalSize = side ? size.flipped : size
              ..padding = insets
              ..viewPadding = insets;
          }

          for (final (from, covered, comingIn) in [
            (upright, [onItsSide], <bool>[]),
            (onItsSide, [upright], <bool>[]),
            (upright, [onItsSide, upright], <bool>[]),
            (upright, <bool>[], [onItsSide]),
            (onItsSide, <bool>[], [upright]),
            (upright, <bool>[], [onItsSide, upright]),
            (upright, [onItsSide], [upright]),
          ]) {
            turn(from);
            await showNewScreen(tester);
            await swipeToStep(tester, ask, language);
            await tester.tap(shown(find.text(texts.action)));
            await pumpFor(tester, const Duration(seconds: 1));
            expect(askScreen, findsOneWidget);
            for (final side in covered) {
              turn(side);
              await pumpFor(tester, const Duration(milliseconds: 200));
            }
            await tester.tap(
              find.descendant(
                of: askScreen,
                matching: find.byType(CloseButton),
              ),
            );
            for (final side in comingIn) {
              await pumpFor(tester, const Duration(milliseconds: 100));
              turn(side);
            }
            await pumpFor(tester, const Duration(seconds: 2));

            String named(bool side) => side ? 'on its side' : 'upright';
            final where = 'on $name that was ${named(from)}, then '
                '${covered.map(named)} while that screen showed and '
                '${comingIn.map(named)} while the page came in'
                '${lessMotion ? ', in an app that asks for less motion' : ''}';
            expect(
              stepShown(tester, language),
              confirm,
              reason: 'Once the screen that the action of a step showed '
                  'closes, the onboarding shows the page after the step, also '
                  'when the phone turned: $where.',
            );
            expect(
              _stepsOnScreen(language),
              _only(confirm),
              reason: 'After a turn of the phone, the title that the screen '
                  'shows, what a screen reader says and the button of the '
                  'action are those of the page after the step: $where.',
            );
            // Back and on again, as the user turns the pages: what the
            // screen keeps of the page that it showed last must be right.
            final width = tester.getSize(onboarding).width;
            for (final (step, to) in [(ask, 0.7), (confirm, -0.7)]) {
              await tester.drag(onboarding, Offset(width * to, 0));
              await tester.pumpAndSettle();
              expect(
                _stepsOnScreen(language),
                _only(step),
                reason: 'After a turn of the phone and a swipe, the title '
                    'that the screen shows, what a screen reader says and '
                    'the button of the action are those of the page that the '
                    'user swiped to: $where.',
              );
            }
            fixtureStepCalls.clear();
            await tester.tap(
              shown(find.text(textsOf(confirm, language).action)),
            );
            await tester.pump();
            expect(
              fixtureStepCalls,
              ['confirm'],
              reason: 'After a turn of the phone, a tap on the button of the '
                  'action calls that of the page that shows: $where.',
            );
            await closeScreen(tester);
          }
        }
      }
      semantics.dispose();
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      tester.view.reset();
      await tester.pumpAndSettle();

      // An action that fails. Its error reaches the zone in which the tap
      // called the action if the provider leaves it uncaught, or the
      // handler of the errors of Flutter if the provider reports it there,
      // rather than this test.
      fixtureAskFails = true;
      await showNewScreen(tester);
      await swipeToStep(tester, ask, language);
      fixtureStepCalls.clear();
      final at = tester.getCenter(shown(find.text(texts.action)));
      final uncaught = <Object>[];
      final reported = <Object>[];
      final onError = FlutterError.onError;
      FlutterError.onError = (details) => reported.add(details.exception);
      try {
        late Future<void> tapped;
        runZonedGuarded(
          () => tapped = tester.tapAt(at),
          (error, _) => uncaught.add(error),
        );
        await tapped;
        // As above: a provider that stays busy once the action failed fails
        // the expectations below, with their reasons.
        await pumpFor(tester, const Duration(seconds: 2));
      } finally {
        FlutterError.onError = onError;
      }
      expect(
        fixtureStepCalls,
        ['ask'],
        reason: 'A tap on the button of the action of a step calls the '
            'action once.',
      );
      expect(
        stepShown(tester, language),
        confirm,
        reason: 'Once the future of the action of a step fails, the '
            'onboarding shows the next page too.',
      );
      expect(
        [...uncaught, ...reported],
        [isA<StateError>()],
        reason: 'The error of the action of a step reaches the handlers of '
            'the errors of the app once: the onboarding leaves it uncaught '
            'or reports it with FlutterError.reportError.',
      );
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
