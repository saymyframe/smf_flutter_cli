// A test that continuous integration runs in the apps with the onboarding
// module: what the answers to the question of the onboarding do. No answer
// is chosen on a first launch. A tap chooses one of them, a tap on another
// one changes the choice, and the page stays. The app has the id of the
// answer under the id of the question at once, and saves it as
// `question=answer`. The choice stays while the pages turn, in each language
// of the app, once Skip has finished the onboarding and when the onboarding
// starts again. An app that opens its preferences finds the answer that it
// saved, and leaves out an entry of another form. A screen reader announces
// the answers as buttons of a group of which one is selected. On a small
// phone with a large text size, a scroll brings each answer into view, a tap
// chooses it, and no answer changes its size when it is chosen.
//
// first_launch_test.dart, next to this file, has the place of the question
// among the pages, its texts in each language and its Next without an
// answer, and question_page_test.dart the questions that an app adds. The
// test starts the app once, since the start-up of an app may not run twice,
// and each expectation gives its reason.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/preferences/app_preferences.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_answers.dart';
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

  /// Chooses the answer with the id [id] as the user does: scrolls to it and
  /// taps it.
  Future<void> choose(WidgetTester tester, String id) async {
    await tester.ensureVisible(answer(id));
    await tester.pumpAndSettle();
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

  /// Checks that the page of the question shows the answer with the id
  /// [chosen] as the only one that is chosen, or none for `null`, as [when]
  /// says: for a screen reader, which announces each answer as a button of a
  /// group, and with one check mark, which is on the chosen answer.
  void expectChosen(WidgetTester tester, String? chosen, String when) {
    for (final MapEntry(key: id, value: name) in answerTexts.entries) {
      expect(
        tester.getSemantics(answer(id)),
        isSemantics(
          label: texts[name],
          isButton: true,
          isInMutuallyExclusiveGroup: true,
          hasSelectedState: true,
          isSelected: id == chosen,
          hasTapAction: true,
        ),
        reason: 'A screen reader announces the answer $id as a button of a '
            'group, which is ${id == chosen ? '' : 'not '}selected, $when.',
      );
    }
    final marks = find.byIcon(Icons.check_rounded).evaluate().where((mark) {
      var shown = true;
      mark.visitAncestorElements((ancestor) {
        if (ancestor.widget case Visibility(visible: false)) shown = false;
        return shown;
      });
      return shown;
    });
    expect(
      marks,
      hasLength(chosen == null ? 0 : 1),
      reason: 'Only the answer that is chosen has a check mark, $when.',
    );
    if (chosen == null) return;
    final mark = marks.single.renderObject! as RenderBox;
    expect(
      mark.localToGlobal(mark.size.center(Offset.zero)).dy,
      closeTo(tester.getCenter(answer(chosen)).dy, 1),
      reason: 'The check mark is beside the answer $chosen, $when.',
    );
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

      // One answer, and then another in its place.
      for (final id in ['friend', 'store']) {
        await choose(tester, id);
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
          final tile = find.ancestor(
            of: answer(id),
            matching: find.byType(AnimatedContainer),
          );
          final before = tester.getSize(tile);
          expect(
            before.height,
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
            reason: 'On a small phone with a large text size, a scroll '
                'brings the answer $id into view, where a tap chooses it, in '
                '$language.',
          );
          expectChosen(tester, id, 'on a small phone in $language');
          expect(
            tester.getSize(tile),
            before,
            reason: 'The answer $id keeps its size when it is chosen, so '
                'that nothing below it jumps, in $language.',
          );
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
