// A test that continuous integration runs in the apps with the onboarding
// module: the onboarding on a low screen, that of a phone on its side, in
// each language of the app. Each page has the whole height of the screen, so
// it shows its title at once, and a question its first answers, while Skip,
// the marks and the buttons are beside it, within the screen and clear of its
// insets. With the text at three times its size, the user still reaches each
// of them, and the last answer, and finishes the onboarding. Page Down of a
// keyboard scrolls the page. A phone that is upright and a tablet keep the
// pages between Skip and the buttons, and a turn of the phone says nothing to
// a screen reader and leaves its focus where it is. In a language that reads
// from right to left, the page and its controls change sides. The test starts
// the app once, since the start-up of an app may not run twice, and each
// expectation gives its reason.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_pages.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_question_page.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_screen.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_status.dart';

import '../onboarding_mocks.dart';
import 'app.dart';
import 'texts.dart';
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

  /// The phones on their side: a small one without insets, and one with a
  /// notch, which has insets at its sides then, and the bar of the home
  /// gesture. Each with how many answers of the question show at once: the
  /// letters of the tests are about twice as wide as those of an app, so the
  /// question takes most of the small one.
  const phones = [
    (size: Size(568, 320), insets: FakeViewPadding.zero, answers: 0),
    (
      size: Size(844, 390),
      insets: FakeViewPadding(left: 59, right: 59, bottom: 21),
      answers: 2,
    ),
  ];

  void hold(WidgetTester tester, Size size, FakeViewPadding insets) =>
      tester.view
        ..physicalSize = size
        ..padding = insets
        ..viewPadding = insets;

  /// The page at the index [index], once the pages rest on it.
  Finder pageAt(int index) => find.byWidgetPredicate(
        (widget) => widget is OnboardingPageScope && widget.index == index,
      );

  /// Checks that Skip and the button are at the outer side of [room], the
  /// screen without its insets, with the margins that they have on an upright
  /// phone, and that the button starts where the page ends, whose own margin
  /// is between the two.
  void expectAtOuterSide(
    WidgetTester tester,
    Rect room, {
    required String where,
    Finder? skip,
    TextDirection direction = TextDirection.ltr,
  }) {
    // How far a control is from the outer side and from the page.
    (double, double) gapsOf(Finder control) {
      final rect = tester.getRect(control);
      final page = tester.getRect(pages);
      return switch (direction) {
        TextDirection.ltr => (room.right - rect.right, rect.left - page.right),
        TextDirection.rtl => (rect.left - room.left, page.left - rect.right),
      };
    }

    final (outer, inner) = gapsOf(button);
    expect(
      [outer, inner],
      [closeTo(28, 0.01), closeTo(0, 0.01)],
      reason: 'The button keeps its margin of 28 to the outer side, and adds '
          'none to that of the page, $where. It is at '
          '${tester.getRect(button)}, in $room.',
    );
    if (skip != null) {
      expect(
        gapsOf(skip).$1,
        closeTo(12, 0.01),
        reason: 'Skip is in the outer corner, $where. It is at '
            '${tester.getRect(skip)}, in $room.',
      );
    }
  }

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
    'a page has the height of a low screen, with its controls beside it, and '
    'the user reaches everything there with a large text size too',
    (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final semantics = tester.ensureSemantics();
      tester.view.devicePixelRatio = 1;
      hold(tester, phones.first.size, phones.first.insets);
      await startApp(tester);

      for (final (:size, :insets, :answers) in phones) {
        for (final language in onboardingTexts.keys) {
          for (final scale in [1.0, largeTextScale]) {
            hold(tester, size, insets);
            tester.platformDispatcher
              ..localesTestValue = [Locale(language)]
              ..textScaleFactorTestValue = scale;
            await inRealTime(
              tester,
              'complete() of the status of the onboarding',
              onboardingStatus.complete,
            );
            await tester.pumpAndSettle();
            await restartOnboarding(tester);

            final where = 'on a screen of $size in $language, with the text '
                'at $scale times its size';
            final room = Rect.fromLTRB(
              insets.left,
              insets.top,
              size.width - insets.right,
              size.height - insets.bottom,
            );
            bool shows(Finder finder) {
              final rect = tester.getRect(finder);
              return rect.top >= room.top - 0.01 &&
                  rect.bottom <= room.bottom + 0.01 &&
                  rect.left >= room.left - 0.01 &&
                  rect.right <= room.right + 0.01 &&
                  finder.hitTestable().evaluate().isNotEmpty;
            }

            final texts = onboardingTexts[language]!;
            final skip = within(
              find.widgetWithText(TextButton, texts['skip']!),
            );
            final count = tester
                .widget<PageView>(pages)
                .childrenDelegate
                .estimatedChildCount!;
            for (var index = 0; index < count; index++) {
              final page = 'the page ${index + 1} of $count $where';
              expect(
                tester.getSize(pages).height,
                room.height,
                reason: 'The pages have the whole height that the insets '
                    'leave, on $page.',
              );
              // The controls of the page.
              final last = index == count - 1;
              for (final (what, control) in [
                if (!last) ('Skip', skip),
                ('The button below the marks', button),
              ]) {
                await tester.ensureVisible(control);
                await tester.pumpAndSettle();
                expect(
                  shows(control),
                  isTrue,
                  reason: '$what is within the screen, clear of its insets, '
                      'and takes a tap, on $page. It is at '
                      '${tester.getRect(control)}.',
                );
                expect(
                  tester.getRect(control).overlaps(tester.getRect(pages)),
                  isFalse,
                  reason: '$what is beside the page and not on it, on $page.',
                );
              }
              expectAtOuterSide(
                tester,
                room,
                where: 'on $page',
                skip: last ? null : skip,
              );
              // The labels of the button and of the second one of a step,
              // which may take two lines in the narrow column.
              for (final label in find
                  .descendant(
                    of: within(
                      find.byWidgetPredicate(
                        (widget) =>
                            widget is FilledButton ||
                            widget is TextButton && widget.onPressed != null,
                      ),
                    ),
                    matching: find.byType(RichText),
                  )
                  .evaluate()) {
                final paragraph = label.renderObject! as RenderParagraph;
                final text = paragraph.text.toPlainText();
                if (text == texts['skip']) continue;
                expect(
                  paragraph.textAlign,
                  TextAlign.center,
                  reason: 'The lines of "$text" are in the middle of its '
                      'button, on $page.',
                );
              }

              final shown = pageAt(index);
              final title = find
                  .descendant(of: shown, matching: find.byType(OnboardingWords))
                  .first;
              if (scale == 1) {
                expect(
                  shows(title),
                  isTrue,
                  reason: 'The title shows at once, on $page. It is at '
                      '${tester.getRect(title)}.',
                );
              }
              final question = find.descendant(
                of: shown,
                matching: find.byType(OnboardingQuestionPage),
              );
              if (question.evaluate().isNotEmpty) {
                Finder answer(String name) => find.descendant(
                      of: question,
                      matching: find.widgetWithText(InkWell, texts[name]!),
                    );
                if (scale == 1) {
                  for (final name in answerTexts.values.take(answers)) {
                    expect(
                      shows(answer(name)),
                      isTrue,
                      reason: 'The first answers show at once, on $page. '
                          '"${texts[name]}" is at '
                          '${tester.getRect(answer(name))}.',
                    );
                  }
                }
                // Page Down of a keyboard, with the focus on no control.
                final scroll = tester
                    .state<ScrollableState>(
                      find.descendant(
                        of: question,
                        matching: find.byType(Scrollable),
                      ),
                    )
                    .position;
                expect(scroll.pixels, 0, reason: 'At its top, on $page.');
                await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
                await tester.pumpAndSettle();
                expect(
                  tester.takeException(),
                  isNull,
                  reason: 'Page Down finds the one view to scroll, on $page.',
                );
                expect(
                  scroll.pixels,
                  greaterThan(0),
                  reason: 'Page Down scrolls the question, on $page.',
                );
                final lastAnswer = answer(answerTexts.values.last);
                await tester.ensureVisible(lastAnswer);
                await tester.pumpAndSettle();
                expect(
                  lastAnswer.hitTestable(),
                  findsOneWidget,
                  reason: 'The user reaches the last answer, on $page.',
                );
              }

              // On with a swipe, which calls the action of no step, and in
              // with the button.
              if (last) {
                await tester.tap(button);
                await tester.pumpAndSettle();
                await expectFinished(tester, 'The button of $page');
              } else {
                await tester.fling(pages, const Offset(-200, 0), 1000);
                await tester.pumpAndSettle();
              }
            }
          }
        }
      }

      // A phone that is upright and a tablet: the pages are between Skip and
      // the button. A phone that turns shows the page that it showed, with the
      // same marks, Skip and button for a screen reader, which so says nothing
      // again and keeps its focus.
      tester.platformDispatcher
        ..localesTestValue = [Locale(onboardingTexts.keys.first)]
        ..clearTextScaleFactorTestValue();
      hold(tester, const Size(390, 844), FakeViewPadding.zero);
      await tester.pumpAndSettle();
      await restartOnboarding(tester);
      await tester.tap(button);
      await tester.pumpAndSettle();
      final skip = within(
        find.widgetWithText(TextButton, onboardingTexts.values.first['skip']!),
      );
      final marks = within(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && (widget.properties.liveRegion ?? false),
        ),
      );
      List<(int, String)> elements() => [
            for (final element in [marks, skip, button])
              if (tester.getSemantics(element) case final node)
                (node.id, node.label),
          ];
      final before = elements();
      for (final size in const [
        Size(844, 390),
        Size(390, 844),
        Size(1133, 744),
        Size(744, 1133),
        Size(844, 390),
      ]) {
        hold(tester, size, FakeViewPadding.zero);
        await tester.pumpAndSettle();
        final low = size.height < 480;
        expect(
          tester.getRect(pages),
          low
              ? predicate<Rect>((rect) => rect.height == size.height)
              : Rect.fromLTRB(
                  0,
                  tester.getRect(skip).bottom,
                  size.width,
                  tester.getRect(marks).top - 20,
                ),
          reason: low
              ? 'The pages have the height of a low screen of $size.'
              : 'The pages are between Skip and the marks on a screen of '
                  '$size, as wide as it is.',
        );
        expect(
          tester.widget<PageView>(pages).controller!.page,
          1,
          reason: 'The page stays when the screen turns to $size.',
        );
        expect(
          elements(),
          before,
          reason: 'The marks, Skip and the button stay the same elements for '
              'a screen reader when the screen turns to $size, so it does '
              'not say the page again, and its focus stays.',
        );
      }

      // The screen in an app that reads from right to left. The languages of
      // this app may all read from left to right, so the test shows the
      // screen alone, with the texts and the theme of the app.
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      await tester.pumpWidget(
        MaterialApp(
          theme: app.theme,
          localizationsDelegates: app.localizationsDelegates,
          supportedLocales: app.supportedLocales,
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
          home: const OnboardingScreen(),
        ),
      );
      for (final (:size, :insets, answers: _) in phones) {
        hold(tester, size, insets);
        await tester.pumpAndSettle();
        expectAtOuterSide(
          tester,
          Rect.fromLTRB(
            insets.left,
            insets.top,
            size.width - insets.right,
            size.height - insets.bottom,
          ),
          where: 'on a screen of $size in an app that reads from right to '
              'left',
          skip: skip,
          direction: TextDirection.rtl,
        );
      }
      semantics.dispose();
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );
}
