// A test that continuous integration runs in the apps with the onboarding
// module: the questions that an app adds to its onboarding. A page shows its
// answers in the order of its list, each with its own icon. Two questions
// keep an answer each, and a screen reader hears whether an answer is chosen
// in the words of its platform. A question or an answer whose id is empty or
// too long cannot be created, and a page says in debug mode what is wrong
// with a question of one answer, with two answers of one id, and with an id
// that is not in lower snake_case or that Google Analytics keeps for its own
// names. The onboarding says there that two of its questions have one id.
// The test shows the page alone, in the theme of Flutter, without starting
// the app, and each expectation gives its reason.
import 'dart:ui' show CheckedState;

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_answers.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_question_page.dart';

/// The answer with the id [id], which it has as its label too, and [icon].
OnboardingAnswer _answer(String id, [IconData icon = Icons.star]) =>
    OnboardingAnswer(id: id, label: 'Answer $id', icon: icon);

/// The page of the question with the id [id] and the answers with the ids
/// [answers].
OnboardingQuestionPage _page(
  String id, [
  List<String> answers = const ['yes', 'no'],
]) =>
    OnboardingQuestionPage(
      id: id,
      question: 'Question $id',
      answers: [for (final answer in answers) _answer(answer)],
    );

Future<void> _show(WidgetTester tester, Widget page) =>
    tester.pumpWidget(MaterialApp(home: Scaffold(body: page)));

void main() {
  testWidgets(
    'two questions keep an answer each',
    (tester) async {
      await _show(
        tester,
        Column(
          children: [
            Expanded(child: _page('first')),
            Expanded(child: _page('second', ['one', 'two_or_3'])),
          ],
        ),
      );
      await tester.tap(find.text('Answer no'));
      await tester.tap(find.text('Answer two_or_3'));
      await tester.pumpAndSettle();
      expect(
        onboardingAnswers.value,
        {'first': 'no', 'second': 'two_or_3'},
        reason: 'Each question has its answer under its own id.',
      );
      final flags = [
        for (final label in ['yes', 'no', 'one', 'two_or_3'])
          tester.getSemantics(find.text('Answer $label')).flagsCollection,
      ];
      expect(
        [for (final flag in flags) flag.isChecked == CheckedState.isTrue],
        [false, true, false, true],
        reason: 'Each page shows the answer to its own question as chosen.',
      );
      final announcesSelected = defaultTargetPlatform == TargetPlatform.iOS;
      expect(
        [for (final flag in flags) flag.isSelected.toBoolOrNull()],
        announcesSelected
            ? [false, true, false, true]
            : [null, null, null, null],
        reason: 'VoiceOver announces the chosen answer as selected and does '
            'not say that it is checked, and TalkBack, which says that, does '
            'not say both.',
      );
    },
    variant: const TargetPlatformVariant(
      {TargetPlatform.android, TargetPlatform.iOS},
    ),
    timeout: const Timeout(Duration(minutes: 1)),
  );

  testWidgets(
    'a page shows its answers in the order of its list, each with its icon',
    (tester) async {
      const icons = {
        'zebra': Icons.star,
        'apple': Icons.home,
        'mango': Icons.search,
      };
      await _show(
        tester,
        OnboardingQuestionPage(
          id: 'goal',
          question: 'Question goal',
          answers: [
            for (final MapEntry(key: id, value: icon) in icons.entries)
              _answer(id, icon),
          ],
        ),
      );
      var above = tester.getRect(find.text('Question goal')).bottom;
      for (final MapEntry(key: id, value: icon) in icons.entries) {
        final label = tester.getRect(find.text('Answer $id'));
        expect(
          label.top,
          greaterThan(above),
          reason: 'The answer $id is below the one before it in the list, or '
              'below the question.',
        );
        above = label.bottom;
        expect(
          tester.getCenter(find.byIcon(icon)).dy,
          closeTo(label.center.dy, 1),
          reason: 'The icon of the answer $id is beside its label.',
        );
      }
    },
    timeout: const Timeout(Duration(minutes: 1)),
  );

  test('two questions of the onboarding cannot have one id', () {
    const page = SizedBox();
    expect(
      OnboardingQuestionPage.problemIn([
        page,
        _page('first'),
        _page('second'),
        page,
      ]),
      isNull,
      reason: 'Each question has an id of its own.',
    );
    expect(
      OnboardingQuestionPage.problemIn([
        _page('first'),
        page,
        _page('second'),
        _page('first', ['one', 'two']),
      ]),
      contains('Two questions of the onboarding have the id first'),
      reason: 'Two questions with one id would share one answer.',
    );
  });

  testWidgets(
    'the id of an answer may start with a digit, such as that of a range',
    (tester) async {
      await _show(tester, _page('age', ['18_24', '25_34', '65']));
      expect(
        tester.takeException(),
        isNull,
        reason: 'The page takes the ids 18_24 and 65 of an answer.',
      );
      expect(find.text('Answer 18_24'), findsOneWidget);
    },
    timeout: const Timeout(Duration(minutes: 1)),
  );

  test('an id is neither empty nor longer than Google Analytics takes', () {
    expect(
      [_page('q' * 24).id.length, _answer('a' * 36).id.length],
      [24, 36],
      reason: 'The longest ids that a question and an answer can have.',
    );
    for (final (what, create) in [
      ('An empty id of a question', () => _page('')),
      ('An id of a question of 25 characters', () => _page('q' * 25)),
      ('An empty id of an answer', () => _answer('')),
      ('An id of an answer of 37 characters', () => _answer('a' * 37)),
    ]) {
      expect(create, throwsAssertionError, reason: '$what is refused.');
    }
  });

  testWidgets(
    'a page says in debug mode what is wrong with its question',
    (tester) async {
      for (final (page, message) in [
        (_page('goal', ['fun']), 'The question goal needs two answers or more'),
        (
          _page('goal', ['fun', 'work', 'fun']),
          'Two answers of the question goal have the id fun',
        ),
        for (final id in [
          'Goal',
          'my-goal',
          'my goal',
          'goal=1',
          '_goal',
          '1_goal',
        ])
          (
            _page(id),
            'The id of the question "$id" is not in lower snake_case'
          ),
        for (final id in ['a=b', 'Fun', '18-24', '18_'])
          (
            _page('goal', ['fun', id]),
            'The id "$id" of an answer to the question goal is not in lower '
                'snake_case',
          ),
        for (final start in ['firebase_', 'google_', 'ga_'])
          (
            _page('${start}goal'),
            'The id of the question ${start}goal starts with $start',
          ),
      ]) {
        await _show(tester, page);
        expect(
          tester.takeException(),
          isA<AssertionError>().having(
            (error) => '${error.message}',
            'message',
            contains(message),
          ),
          reason: 'The page says what is wrong: $message.',
        );
        await tester.pumpWidget(const SizedBox());
      }
    },
    timeout: const Timeout(Duration(minutes: 1)),
  );
}
