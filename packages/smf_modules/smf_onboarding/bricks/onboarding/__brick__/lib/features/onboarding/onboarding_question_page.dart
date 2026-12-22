import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'onboarding_answers.dart';
import 'onboarding_pages.dart';

/// An answer to the question of an [OnboardingQuestionPage].
@immutable
class OnboardingAnswer {
  /// Creates the answer.
  const OnboardingAnswer({
    required this.id,
    required this.label,
    required this.icon,
  }) : assert(
         id != '' && id.length <= 36,
         'The id of an answer has 1 to 36 characters.',
       );

  /// What the app remembers when the user chooses the answer, in lower
  /// snake_case and of 36 characters at most, such as `friend` or `18_24`.
  /// Keep it when [label] changes: the app finds the answers that its users
  /// chose earlier only by this id.
  final String id;

  /// What the answer says, in the language of the app.
  final String label;

  /// The icon beside [label].
  final IconData icon;
}

/// A page of the onboarding that asks a question, with the [answers] to
/// choose from below it. The user chooses one of them or none: a tap
/// chooses an answer, a tap on another one changes it, and the button below
/// the pages leads on either way.
///
/// The page keeps the answer in [onboardingAnswers], under the [id] of the
/// question, which the app remembers between its launches. An answer that
/// the user chose before is chosen when the page is shown again.
///
/// The page scrolls when it is too small for its answers, and its texts keep
/// their words whole. A screen reader announces the question as a header
/// and which of the answers is chosen: TalkBack reads each as a radio button
/// that is checked or not, and VoiceOver as a button, of which the chosen
/// one is selected.
class OnboardingQuestionPage extends StatelessWidget {
  /// Creates the page.
  const OnboardingQuestionPage({
    required this.id,
    required this.question,
    required this.answers,
    super.key,
  }) : assert(
         id != '' && id.length <= 24,
         'The id of a question has 1 to 24 characters.',
       );

  /// Under what the app remembers the answer, in lower snake_case and of 24
  /// characters at most, such as `heard_from`. Keep it when the words of
  /// [question] change: the app finds the answers that its users chose
  /// earlier only by this id. A page that asks something else has an id of
  /// its own.
  ///
  /// In an app with analytics, an answer is a user property, whose name is
  /// this id and whose value is the id of the answer. So the ids keep to the
  /// limits of Google Analytics for a user property: the lengths, and no
  /// name that starts with `firebase_`, `google_` or `ga_`, or with anything
  /// but a letter.
  final String id;

  /// The question, which is the title of the page.
  final String question;

  /// The answers to choose from, two or more, in the order of the page.
  final List<OnboardingAnswer> answers;

  /// An id in lower snake_case, which has no `=`: the preferences keep an
  /// answer as `question=answer`. That of a question starts with a letter
  /// too.
  static final _snakeCase = RegExp(r'^[a-z0-9]+(_[a-z0-9]+)*$');

  /// What Google Analytics keeps for its own names.
  static const _reserved = ['firebase_', 'google_', 'ga_'];

  /// What is wrong with the questions of [pages], the pages of an
  /// onboarding, taken together, or `null`: each needs an id of its own,
  /// since two questions with one id would share one answer. The screen of
  /// the onboarding asks it in debug mode, where the message shows in place
  /// of the onboarding.
  static String? problemIn(List<Widget> pages) {
    final ids = <String>{};
    for (final page in pages.whereType<OnboardingQuestionPage>()) {
      if (!ids.add(page.id)) {
        return 'Two questions of the onboarding have the id ${page.id}, so '
            'they would share one answer. Give each an id of its own.';
      }
    }
    return null;
  }

  /// What is wrong with the question and its answers, or `null`. A page asks
  /// it only in debug mode, where the message shows in place of the page.
  String? _problem() {
    if (answers.length < 2) {
      return 'The question $id needs two answers or more.';
    }
    final ids = <String>{};
    for (final answer in answers) {
      if (!ids.add(answer.id)) {
        return 'Two answers of the question $id have the id ${answer.id}.';
      }
    }
    if (!_snakeCase.hasMatch(id) || id.startsWith(RegExp('[0-9]'))) {
      return 'The id of the question "$id" is not in lower snake_case that '
          'starts with a letter, such as heard_from.';
    }
    for (final answer in ids) {
      if (!_snakeCase.hasMatch(answer)) {
        return 'The id "$answer" of an answer to the question $id is not in '
            'lower snake_case, such as friend or 18_24.';
      }
    }
    for (final start in _reserved) {
      if (id.startsWith(start)) {
        return 'The id of the question $id starts with $start, which Google '
            'Analytics keeps for its own names.';
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    assert(_problem() == null, _problem());
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            headingLevel: 1,
            // As large as the title of the other pages, which grows only by
            // half with the text size of the device.
            child: OnboardingWords(
              question,
              style: Theme.of(context).textTheme.displaySmall,
              maxScaleFactor: 1.5,
            ),
          ),
          const SizedBox(height: 28),
          ValueListenableBuilder(
            valueListenable: onboardingAnswers,
            builder: (context, chosen, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                for (final answer in answers)
                  _AnswerTile(
                    answer: answer,
                    chosen: chosen[id] == answer.id,
                    onTap: () => onboardingAnswers.choose(id, answer.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// An answer on its page: its icon in a cell, its label and, once it is
/// [chosen], a check mark and a border in the accent of the theme.
class _AnswerTile extends StatelessWidget {
  const _AnswerTile({
    required this.answer,
    required this.chosen,
    required this.onTap,
  });

  final OnboardingAnswer answer;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = colors.secondary;
    // The cell of the icon of the chosen answer, and the icon in it.
    final (cell, ink) = switch (theme.brightness) {
      Brightness.light => (colors.primary, colors.inversePrimary),
      Brightness.dark => (colors.primaryContainer, accent),
    };
    // An app that asks for less motion shows the choice at once.
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Durations.short4;
    final radius = BorderRadius.circular(16);
    return Semantics(
      container: true,
      button: true,
      inMutuallyExclusiveGroup: true,
      // As the radio buttons of Flutter do: Android takes an answer for one
      // of a group only with a checked state. VoiceOver does not announce
      // that state, so there the chosen answer is selected too.
      checked: chosen,
      selected: switch (defaultTargetPlatform) {
        TargetPlatform.iOS || TargetPlatform.macOS => chosen,
        _ => null,
      },
      child: AnimatedContainer(
        duration: duration,
        curve: Easing.standard,
        decoration: BoxDecoration(
          color: chosen
              ? Color.alphaBlend(accent.withValues(alpha: 0.08), colors.surface)
              : colors.surfaceContainerLow,
          borderRadius: radius,
        ),
        // The border is painted over the answer and takes no room, so that
        // nothing moves while it grows wider on the chosen answer.
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: chosen ? accent : colors.outlineVariant,
            width: chosen ? 2 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: duration,
                    width: 40,
                    height: 40,
                    color: chosen ? cell : colors.secondaryContainer,
                    child: Icon(
                      answer.icon,
                      size: 20,
                      color: chosen ? ink : colors.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: OnboardingWords(
                      answer.label,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  // The check mark takes room only on the chosen answer: on
                  // a narrow phone, the other labels need theirs.
                  if (chosen) Icon(Icons.check_rounded, color: accent),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
