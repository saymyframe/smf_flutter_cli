// A test that continuous integration runs in the apps with the onboarding
// module: what a screen reader finds on the onboarding when the user turns
// the phone, opens a foldable or changes the size of a window. On each page,
// in every frame, an element that stays for the screen reader stays in the
// element that it was in. The engine of Flutter for iOS before 3.47.9 loses
// the way from an element that went into another one up to the screen, and
// VoiceOver then finds the button and the marks at a wrong place, until the
// page changes. A phone that is upright tells a screen reader of nothing to
// scroll below the pages, and a drag there moves nothing. The button keeps
// the focus of a keyboard when the phone turns, and Page Down scrolls the page
// from there, or does nothing while two pages show. The test starts the app
// once, since the start-up of an app may not run twice, and each expectation
// gives its reason.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_pages.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_question_page.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_screen.dart';

import '../onboarding_mocks.dart';
import 'app.dart';
import 'whole_words.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The app starts as its first launch finds it: the mocks of the module
  // do not finish the onboarding for the tests of this file.
  onboardingIsUnderTest = true;

  final onboarding = find.byType(OnboardingScreen);
  Finder within(Finder matching) =>
      find.descendant(of: onboarding, matching: matching);
  final pages = within(find.byType(PageView));
  final button = within(find.byType(FilledButton));

  const upright = Size(390, 844);
  const onItsSide = Size(844, 390);

  /// The sizes that the screen goes through on each page: a phone that turns
  /// there and back, one that shares its screen with another app, a foldable
  /// that opens, turns and closes, and a window of a tablet.
  const sizes = [
    onItsSide,
    upright,
    onItsSide,
    Size(418, 390),
    onItsSide,
    Size(390, 418),
    Size(344, 882),
    Size(882, 344),
    Size(673, 841),
    Size(841, 673),
    Size(1133, 744),
    Size(560, 479),
    Size(320, 744),
    upright,
  ];

  /// What the screen reader finds in [node] and below it, each with the
  /// element that it is in. An element that takes the ones below it into its
  /// own words is the last one: the engine hears of none below it.
  Map<int, (int, String)> elementsIn(SemanticsNode node) {
    final elements = <int, (int, String)>{};
    void visit(SemanticsNode node) {
      if (node.mergeAllDescendantsIntoThisNode) return;
      node.visitChildren((child) {
        elements[child.id] = (node.id, child.label);
        visit(child);
        return true;
      });
    }

    visit(node);
    return elements;
  }

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
    'what a screen reader finds stays in its place when the size of the '
    'screen changes, and the button keeps the focus of a keyboard',
    (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final semantics = tester.ensureSemantics();
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = upright;
      await startApp(tester);

      // The elements of the last frame, and those that went into another one
      // since the test looked. It looks after each frame, also those of
      // pumpAndSettle(), as the engine gets the changes of each.
      var elements = <int, (int, String)>{};
      final moved = <String>[];
      void look() {
        final root = tester.binding.renderViews.single.debugSemantics;
        final before = elements;
        elements = root == null ? {} : elementsIn(root);
        for (final MapEntry(key: id, value: (parent, label))
            in elements.entries) {
          if (before[id] case (final old, _) when old != parent) {
            moved.add('$id "$label" from $old to $parent');
          }
        }
      }

      look();
      tester.binding.addPersistentFrameCallback((_) => look());
      expect(
        elements,
        contains(tester.getSemantics(button).id),
        reason: 'The test finds the elements of the onboarding.',
      );

      /// Checks that a screen reader hears of nothing to scroll below the
      /// pages, and that a drag there moves nothing, on an upright screen.
      Future<void> expectStill(String where) async {
        for (SemanticsNode? node = tester.getSemantics(button);
            node != null;
            node = node.parent) {
          final data = node.getSemanticsData();
          expect(
            [
              data.scrollExtentMax ?? 0,
              for (final action in [
                SemanticsAction.scrollUp,
                SemanticsAction.scrollDown,
                SemanticsAction.scrollToOffset,
              ])
                data.hasAction(action),
            ],
            [0, false, false, false],
            reason: 'A screen reader hears of nothing to scroll around the '
                'button, $where.',
          );
        }
        final before = (tester.getRect(button), tester.getRect(pages));
        final drag = await tester.startGesture(
          tester.getRect(button).topCenter - const Offset(0, 6),
        );
        for (final way in [-30.0, -30.0, 90.0]) {
          await drag.moveBy(Offset(0, way));
          await tester.pump();
          expect(
            (tester.getRect(button), tester.getRect(pages)),
            before,
            reason: 'A drag below the pages moves nothing, $where.',
          );
        }
        await drag.up();
        await tester.pumpAndSettle();
      }

      final count =
          tester.widget<PageView>(pages).childrenDelegate.estimatedChildCount!;
      for (var index = 0; index < count; index++) {
        for (final scale in [1.0, largeTextScale]) {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          await tester.pumpAndSettle();
          final where = 'on the page ${index + 1} of $count, with the text at '
              '$scale times its size';
          await expectStill(where);
          moved.clear();
          var last = upright;
          for (final size in sizes) {
            tester.view.physicalSize = size;
            await tester.pumpAndSettle();
            expect(
              moved,
              isEmpty,
              reason: 'Each element that stays for a screen reader stays in '
                  'the one that it was in when the screen goes from $last to '
                  '$size, $where.',
            );
            last = size;
          }
        }

        // The focus of a keyboard on the button, and Page Down from there,
        // which scrolls a question that is higher than the screen.
        final focus = Focus.of(
          tester.element(
            find.descendant(
                of: button, matching: find.byType(AnimatedSwitcher)),
          ),
        );
        focus.requestFocus();
        final question = within(find.byType(OnboardingQuestionPage));
        for (final size in const [
          Size(390, 500),
          Size(844, 330),
          Size(390, 500),
        ]) {
          tester.view.physicalSize = size;
          await tester.pumpAndSettle();
          expect(
            focus.hasFocus,
            isTrue,
            reason: 'The button keeps the focus of a keyboard on a screen of '
                '$size, on the page ${index + 1} of $count.',
          );
          if (question.evaluate().isEmpty) continue;
          final scroll = tester
              .state<ScrollableState>(
                find.descendant(
                  of: question,
                  matching: find.byType(Scrollable),
                ),
              )
              .position;
          scroll.jumpTo(0);
          await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
          await tester.pumpAndSettle();
          expect(
            scroll.pixels,
            greaterThan(0),
            reason: 'Page Down scrolls the question while the button has the '
                'focus, on a screen of $size.',
          );
        }

        // Page Down on the way between two pages, which are both there then.
        for (final size in const [upright, Size(844, 330)]) {
          tester.view.physicalSize = size;
          await tester.pumpAndSettle();
          final finger = await tester.startGesture(tester.getCenter(pages));
          // To the page after this one, or back from the last one.
          final way = index < count - 1 ? -40.0 : 40.0;
          for (var step = 0; step < 3; step++) {
            await finger.moveBy(Offset(way, 0));
            await tester.pump();
          }
          expect(
            within(find.byType(OnboardingPageScope)),
            findsNWidgets(2),
            reason: 'The finger holds the pages between two of them, on a '
                'screen of $size, on the page ${index + 1} of $count.',
          );
          await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
          expect(
            (tester.takeException(), focus.hasFocus),
            (null, true),
            reason: 'Page Down does nothing while two pages show and the '
                'button has the focus, on a screen of $size, on the page '
                '${index + 1} of $count.',
          );
          for (var step = 0; step < 3; step++) {
            await finger.moveBy(Offset(-way, 0));
            await tester.pump();
          }
          await finger.up();
          await tester.pumpAndSettle();
        }
        focus.unfocus();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        tester.view.physicalSize = upright;
        await tester.pumpAndSettle();

        // On with a swipe, which calls the action of no step.
        if (index < count - 1) {
          await tester.fling(pages, const Offset(-200, 0), 1000);
          await tester.pumpAndSettle();
        }
      }
      semantics.dispose();
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
