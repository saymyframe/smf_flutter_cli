// A test that continuous integration runs in the apps with the onboarding
// module: the questions that an app adds to its onboarding. Two questions
// keep an answer each. A question or an answer whose id is empty or too long
// cannot be created, and a page says in debug mode what is wrong with a
// question of one answer, with two answers of one id, and with an id that is
// not in lower snake_case or that Google Analytics keeps for its own names.
// The test shows the page alone, in the theme of Flutter, without starting
// the app, and each expectation gives its reason.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_answers.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_question_page.dart';

/// The answer with the id [id], which it has as its label too.
OnboardingAnswer _answer(String id) =>
    OnboardingAnswer(id: id, label: 'Answer $id', icon: Icons.star);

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
      expect(
        [
          for (final label in ['yes', 'no', 'one', 'two_or_3'])
            tester
                .getSemantics(find.text('Answer $label'))
                .flagsCollection
                .isSelected
                .toBoolOrNull(),
        ],
        [false, true, false, true],
        reason: 'Each page shows the answer to its own question as chosen.',
      );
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
        for (final id in ['Goal', 'my-goal', 'my goal', 'goal=1', '_goal'])
          (_page(id), 'The id "$id" of the question $id'),
        (_page('goal', ['fun', 'a=b']), 'The id "a=b" of the question goal'),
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
