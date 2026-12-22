// A test that continuous integration runs in the apps with the onboarding
// module: what the answers to the question of the onboarding do. No answer
// is chosen on a first launch. A tap chooses one of them, a tap on another
// one changes the choice, and the page stays. The app has the id of the
// answer under the id of the question at once, and saves it as
// `question=answer`. The choice stays while the pages turn, in each language
// of the app, once Skip has finished the onboarding and when the onboarding
// starts again. An app that opens its preferences finds the answer that it
// saved, and leaves out an entry of another form.
//
// The page shows the answers in the order of its list, each with an icon.
// The chosen one is the only one with a check mark and has a border of its
// own, and the label, the icon and the check mark stand out from what is
// behind them, in the light and in the dark mode of the app. For a screen
// reader, each answer is one of a group of which one is checked. Nothing on
// the page moves while the look of a chosen answer changes. On a small phone
// with a large text size, the user drags the page until an answer is in
// view, and a tap chooses it. An answer that is not chosen keeps no room for
// the check mark, which its label can use.
//
// first_launch_test.dart, next to this file, has the place of the question
// among the pages, its texts in each language and its Next without an
// answer, and question_page_test.dart the questions that an app adds. The
// test starts the app once, since the start-up of an app may not run twice,
// and each expectation gives its reason.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/preferences/app_preferences.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_answers.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_pages.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_screen.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_status.dart';

import '../../integration_test/onboarding/probe.dart';
import '../onboarding_mocks.dart';
import 'app.dart';
import 'texts.dart';

/// The key of the preferences of the app under which the module saves the
/// answers.
const _answersKey = 'onboarding.answers';

/// The id of the question of the module.
const _question = 'heard_from';

/// The check mark of a chosen answer.
final Finder _checkMark = find.byIcon(Icons.check_rounded);

/// The icon of the answer in [tile], beside its label, which is not the
/// check mark.
Finder _iconIn(Finder tile) => find.descendant(
      of: tile,
      matching: find.byWidgetPredicate(
        (widget) => widget is Icon && widget.icon != Icons.check_rounded,
      ),
    );

/// How much two colours differ in brightness, from 1 for the same one to 21
/// for black and white, as the accessibility guidelines of the web define
/// it.
double _contrast(Color one, Color other) {
  final a = one.computeLuminance() + 0.05;
  final b = other.computeLuminance() + 0.05;
  return a > b ? a / b : b / a;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  WidgetController.hitTestWarningShouldBeFatal = true;
  // The app starts as its first launch finds it: the mocks of the module
  // do not finish the onboarding for the tests of this file.
  onboardingIsUnderTest = true;

  /// The texts of the onboarding in the language that the device asks for.
  var texts = onboardingTexts.values.first;

  /// The text of the onboarding with the name [name], on its screen.
  Finder text(String name) => find.descendant(
        of: find.byType(OnboardingScreen),
        matching: find.text(texts[name]!),
      );

  /// The label of the answer with the id [id].
  Finder answer(String id) => text(answerTexts[id]!);

  /// Has the device ask for [language], a language of the app.
  Future<void> useLanguage(WidgetTester tester, String language) async {
    tester.platformDispatcher.localesTestValue = [Locale(language)];
    texts = onboardingTexts[language]!;
    await tester.pumpAndSettle();
  }

  /// Shows the page after the one that the user sees, with the button below
  /// the pages.
  Future<void> tapNext(WidgetTester tester) async {
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
  }

  /// Turns the pages by one, to the next page or [back] to the one before.
  Future<void> swipe(WidgetTester tester, {bool back = false}) async {
    await tester.fling(
      find.byType(PageView),
      Offset(back ? 400 : -400, 0),
      1000,
    );
    await tester.pumpAndSettle();
  }

  /// The box of the answer with the id [id], with its border and its fill.
  Finder tile(String id) => find.ancestor(
        of: answer(id),
        matching: find.byType(AnimatedContainer),
      );

  /// Brings the answer with the id [id] into view as the user does, who
  /// drags the page up or down. A page that does not follow the finger leaves
  /// the answer where it is, and a tap then does not reach it.
  Future<void> scrollTo(WidgetTester tester, String id) async {
    final page = find.ancestor(
      of: answer(id),
      matching: find.byType(SingleChildScrollView),
    );
    for (var drags = 0; drags < 60; drags++) {
      final view = tester.getRect(page);
      final center = tester.getCenter(answer(id)).dy;
      if (center > view.top + 1 && center < view.bottom - 1) return;
      await tester.drag(page, Offset(0, center < view.center.dy ? 40 : -40));
      await tester.pumpAndSettle();
    }
  }

  /// Chooses the answer with the id [id] as the user does: scrolls to it and
  /// taps it.
  Future<void> choose(WidgetTester tester, String id) async {
    await scrollTo(tester, id);
    await tester.tap(answer(id));
    await tester.pumpAndSettle();
  }

  /// What the preferences have saved of the answers, once the write that
  /// saves [expected] had a moment: a tap on an answer does not wait for it.
  Future<List<String>?> saved(
    WidgetTester tester, {
    required List<String> expected,
  }) async {
    List<String>? read() => createAppPreferences().getStringList(_answersKey);
    for (var attempt = 0; attempt < 50; attempt++) {
      if ('${read()}' == '$expected') break;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    return read();
  }

  /// Where each answer is on the screen: its box, and the left end of the
  /// first and of the last line of its label.
  Map<String, (Rect, Offset, Offset)> places(WidgetTester tester) => {
        for (final id in answerTexts.keys)
          id: (
            tester.getRect(tile(id)),
            tester.getTopLeft(answer(id)),
            tester.getBottomLeft(answer(id)),
          ),
      };

  /// Checks that [color], in which the page shows [what], stands out from
  /// [behind] by [contrast] at least, as [when] says.
  void expectStandsOut(
    Color color,
    Color behind,
    String what,
    String when, {
    required double contrast,
  }) {
    expect(color.a, 1, reason: '$what is not transparent, $when.');
    expect(
      _contrast(color, behind),
      greaterThanOrEqualTo(contrast),
      reason: '$what stands out from what is behind it, $when.',
    );
  }

  /// Checks that the page of the question shows the answer with the id
  /// [chosen] as the only one that is chosen, or none for `null`, as [when]
  /// says: for a screen reader, which announces each answer as one of a
  /// group and whether it is checked, and for the eye, with a check mark and
  /// a border of its own.
  void expectChosen(WidgetTester tester, String? chosen, String when) {
    final borders = <String, BoxBorder?>{};
    for (final MapEntry(key: id, value: name) in answerTexts.entries) {
      final isChosen = id == chosen;
      expect(
        tester.getSemantics(answer(id)),
        isSemantics(
          label: texts[name],
          isButton: true,
          isInMutuallyExclusiveGroup: true,
          hasCheckedState: true,
          isChecked: isChosen,
          hasTapAction: true,
        ),
        reason: 'A screen reader announces the answer $id as one of a group, '
            'which is ${isChosen ? '' : 'not '}checked, $when.',
      );

      final box = tester.widget<AnimatedContainer>(tile(id));
      final fill = (box.decoration! as BoxDecoration).color!;
      borders[id] = (box.foregroundDecoration! as BoxDecoration).border;
      // The contrasts that the accessibility guidelines of the web (WCAG)
      // ask of a text and of an icon.
      expectStandsOut(
        tester.renderObject<RenderParagraph>(answer(id)).text.style!.color!,
        fill,
        'The label of the answer $id',
        when,
        contrast: 4.5,
      );
      final icon = _iconIn(tile(id));
      final cell = tester.widget<AnimatedContainer>(
        find.ancestor(of: icon, matching: find.byType(AnimatedContainer)).first,
      );
      expectStandsOut(
        tester.widget<Icon>(icon).color!,
        (cell.decoration! as BoxDecoration).color!,
        'The icon of the answer $id',
        when,
        contrast: 3,
      );

      final mark = find.descendant(of: tile(id), matching: _checkMark);
      expect(
        mark,
        isChosen ? findsOneWidget : findsNothing,
        reason: 'Only the answer that is chosen has a check mark, $when: '
            'here the answer $id.',
      );
      if (isChosen) {
        expectStandsOut(
          tester.widget<Icon>(mark).color!,
          fill,
          'The check mark of the answer $id',
          when,
          contrast: 3,
        );
      }
    }
    for (final MapEntry(key: id, value: border) in borders.entries) {
      if (id == chosen) continue;
      expect(
        border,
        isNot(borders[chosen]),
        reason: 'The chosen answer has a border of its own, $when: here it '
            'is compared with the answer $id.',
      );
    }
  }

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
    'the user chooses one answer to the question of the onboarding or none, '
    'and the app keeps it, also once the onboarding is finished, when it '
    'starts again and when the app is started again',
    (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final languages = onboardingTexts.keys.toList();
      await useLanguage(tester, languages.first);
      await startApp(tester);
      await tapNext(tester);

      expectChosen(tester, null, 'on a first launch');
      expect(
        onboardingAnswers.value,
        isEmpty,
        reason: 'On a first launch, the app has no answer.',
      );
      expect(
        createAppPreferences().getStringList(_answersKey),
        isNull,
        reason: 'On a first launch, the app has no answer saved.',
      );
      final tops = [for (final (box, _, _) in places(tester).values) box.top];
      expect(
        tops,
        [...tops]..sort(),
        reason: 'The answers are below one another in the order of the list '
            'of the page.',
      );
      expect(
        {
          for (final id in answerTexts.keys)
            tester.widget<Icon>(_iconIn(tile(id))).icon,
        },
        hasLength(answerTexts.length),
        reason: 'Each answer has an icon of its own.',
      );

      // One answer, and then another in its place. The look of the answers
      // changes over a moment, in which nothing on the page moves.
      for (final id in ['friend', 'store']) {
        await scrollTo(tester, id);
        final before = places(tester);
        await tester.tap(answer(id));
        await tester.pump();
        for (var time = 0; time <= 240; time += 40) {
          expect(
            places(tester),
            before,
            reason: 'Each answer and its label stay where they are $time ms '
                'after a tap on the answer $id.',
          );
          await tester.pump(const Duration(milliseconds: 40));
        }
        await tester.pumpAndSettle();
        expectChosen(tester, id, 'after a tap on it');
        expect(
          onboardingAnswers.value,
          {_question: id},
          reason: 'After a tap on the answer $id, the app has it under the '
              'id of the question, and no other.',
        );
        expect(
          await saved(tester, expected: ['$_question=$id']),
          ['$_question=$id'],
          reason: 'After a tap on the answer $id, the preferences have it '
              'saved.',
        );
      }
      expect(
        text('heardFrom'),
        findsOneWidget,
        reason: 'A tap on an answer does not turn the page.',
      );
      expect(
        onboardingStatus.completed.value,
        isFalse,
        reason: 'A tap on an answer does not finish the onboarding.',
      );

      // In an app whose theme has a dark mode, the device asks for it.
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await tester.pumpAndSettle();
      expectChosen(tester, 'store', 'on a device in the dark mode');
      tester.platformDispatcher.clearPlatformBrightnessTestValue();
      await tester.pumpAndSettle();

      // The choice does not hang on the texts, nor on the page.
      for (final language in languages.reversed) {
        await useLanguage(tester, language);
        expectChosen(tester, 'store', 'in $language');
      }
      await swipe(tester);
      expect(
        text('heardFrom'),
        findsNothing,
        reason: 'A swipe shows the page after the question.',
      );
      await swipe(tester, back: true);
      expectChosen(tester, 'store', 'after a swipe there and back');

      // Skip, and the onboarding again.
      await tester.tap(text('skip'));
      await tester.pumpAndSettle();
      await expectFinished(tester, 'Skip on the page of the question');
      expect(
        onboardingAnswers.value,
        {_question: 'store'},
        reason: 'The answer stays once the onboarding is finished.',
      );
      await restartOnboarding(tester);
      await tapNext(tester);
      expectChosen(tester, 'store', 'once the onboarding starts again');
      expect(
        createAppPreferences().getStringList(_answersKey),
        ['$_question=store'],
        reason: 'restart() of the status of the onboarding keeps the answer '
            'saved.',
      );

      // The preferences are opened anew, as the next launch of the app
      // opens them, with what an earlier launch saved.
      await inRealTime(
        tester,
        'saving answers and opening the preferences anew',
        () async {
          await createAppPreferences().setStringList(
            _answersKey,
            ['no sign', '$_question=search', 'a=b=c', 'nothing=', 'goal=fun'],
          );
          await initPreferences();
        },
      );
      await tester.pumpAndSettle();
      expect(
        onboardingAnswers.value,
        {_question: 'search', 'goal': 'fun'},
        reason: 'The app restores each answer that is saved, and leaves out '
            'an entry of another form.',
      );
      expectChosen(tester, 'search', 'once the app restored it');

      // A small phone with a large text size.
      for (final language in languages) {
        await useLanguage(tester, language);
        await useSmallPhone(tester);
        for (final id in answerTexts.keys) {
          expect(
            tester.getSize(tile(id)).height,
            greaterThanOrEqualTo(48),
            reason: 'The answer $id is high enough for a finger, in '
                '$language.',
          );
          await choose(tester, id);
          expect(
            tester.takeException(),
            isNull,
            reason: 'The answer $id fits a small phone with a large text '
                'size, in $language.',
          );
          expect(
            onboardingAnswers.value[_question],
            id,
            reason: 'On a small phone with a large text size, a drag of the '
                'page brings the answer $id into view, where a tap chooses '
                'it, in $language.',
          );
          expectChosen(tester, id, 'on a small phone in $language');
          for (final other in answerTexts.keys) {
            if (other == id) continue;
            final words = find.ancestor(
              of: answer(other),
              matching: find.byType(OnboardingWords),
            );
            expect(
              tester.getRect(tile(other)).right - tester.getRect(words).right,
              lessThan(tester.getSize(_checkMark).width),
              reason: 'The answer $other, which is not chosen, keeps no room '
                  'for the check mark, so that its label takes no more lines '
                  'than it needs, in $language.',
            );
          }
        }
        tester.view.reset();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        await tester.pumpAndSettle();
      }
      await useLanguage(tester, languages.first);
      await tester.tap(text('skip'));
      await tester.pumpAndSettle();
      await expectFinished(tester, 'Skip after a small phone');
      expect(
        createAppPreferences().getBool(completedKey),
        isTrue,
        reason: 'The answers are saved next to whether the onboarding is '
            'finished, and not in place of it.',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
