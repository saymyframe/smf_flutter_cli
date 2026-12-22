import 'package:flutter/foundation.dart';

import '../../core/preferences/app_preferences.dart';

/// The answers that the user chose on the question pages of the onboarding,
/// which the app remembers between its launches.
///
/// It has the id of the answer under the id of its question, such as
/// `friend` under `heard_from`, so the app reads an answer with
/// `onboardingAnswers.value['heard_from']`, which is `null` while the user
/// has chosen none: an answer is optional.
final onboardingAnswers = OnboardingAnswers._();

/// Keeps the answers of the user to the questions of the onboarding, tells
/// its listeners when they change, and saves them in the preferences of the
/// app. The app has one, [onboardingAnswers].
///
/// It knows only the ids that the pages of the onboarding give it, so it
/// keeps an answer also once the app no longer asks its question, until
/// [forget] drops it. The answers stay when the onboarding starts again, and
/// its pages show them as chosen.
///
/// In an app with analytics, each answer is a user property there too, also
/// that to a question that the app no longer asks: see
/// [onboardingUserProperties].
final class OnboardingAnswers implements ValueListenable<Map<String, String>> {
  OnboardingAnswers._();

  /// The key in the preferences under which they are saved, all in one list
  /// of `question=answer`: the preferences do not tell which keys they
  /// have.
  static const _key = {{{answers_key}}};

  /// An entry of that list: the id of a question and that of its answer.
  static final _entry = RegExp(r'^([^=]+)=([^=]+)$');

  /// The preferences that remember them, once the app opened them.
  AppPreferences? _preferences;

  final ValueNotifier<Map<String, String>> _answers = ValueNotifier(const {});

  /// The id of the chosen answer by the id of its question. The map cannot
  /// be changed: [choose] and [forget] set another one.
  @override
  Map<String, String> get value => _answers.value;

  @override
  void addListener(VoidCallback listener) => _answers.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _answers.removeListener(listener);

  /// Chooses the answer with the id [answer] to the question with the id
  /// [question], at once, in place of the one that the user chose before,
  /// and saves that: the future completes once it is saved. Until the app
  /// opened its preferences for the first time, it changes only memory.
  ///
  /// Neither id is empty or has a `=`, since the next launch would leave out
  /// what is saved of it. In debug mode, the future completes with an
  /// [AssertionError] for such an id, and nothing is chosen.
  ///
  /// If the preferences fail to save it, the future completes with their
  /// error. The answer stays chosen while the app runs.
  Future<void> choose(String question, String answer) async {
    assert(
      _entry.hasMatch('$question=$answer'),
      'The ids of a question and of its answer are not empty and have no "=": '
      '"$question" and "$answer".',
    );
    _set({..._answers.value, question: answer});
    await _save();
  }

  /// Forgets the answer to the question with the id [question], at once, and
  /// saves that: the future completes once it is saved. Without such an
  /// answer it does nothing.
  ///
  /// Call it after `bootstrap()`, at each start, for a question that the app
  /// no longer asks: the users who answered it have the answer saved. In an
  /// app with analytics, the first of these starts still sends the user
  /// property, and this call then clears it.
  ///
  /// If the preferences fail to save it, the future completes with their
  /// error, and the next launch of the app has the answer again.
  Future<void> forget(String question) async {
    if (!_answers.value.containsKey(question)) return;
    _set({..._answers.value}..remove(question));
    await _save();
  }

  /// Saves the current answers.
  Future<void> _save() async => _preferences?.setStringList(_key, [
    for (final entry in value.entries) '${entry.key}=${entry.value}',
  ]);

  /// Takes the answers that [preferences] have saved, and keeps the current
  /// ones when they have nothing saved. An entry of another form is left
  /// out. It keeps [preferences] for [choose] and [forget].
  void _restore(AppPreferences preferences) {
    _preferences = preferences;
    final saved = preferences.getStringList(_key);
    if (saved == null) return;
    _set({
      for (final entry in saved)
        if (_entry.firstMatch(entry) case final match?) match[1]!: match[2]!,
    });
  }

  /// Sets [answers], and tells the listeners when they differ from the
  /// current ones.
  void _set(Map<String, String> answers) {
    if (mapEquals(answers, _answers.value)) return;
    _answers.value = Map.unmodifiable(answers);
  }
}

/// The answers of the user as user properties for the analytics of the app:
/// the id of the chosen answer under the id of its question, such as
/// `friend` under `heard_from`. It is the same listenable at each call.
///
/// An app with analytics sets each as soon as the user chooses the answer,
/// also when the user never finishes the onboarding, again when the user
/// chooses another one, and at each start. It does so for the answer to a
/// question that the app no longer asks too, until
/// [OnboardingAnswers.forget] clears it. In an app without analytics nothing
/// calls this, and the app sends the answers nowhere.
ValueListenable<Map<String, String>> onboardingUserProperties() =>
    onboardingAnswers;

/// Restores from [preferences], which the app opened, the answers of the
/// user, and keeps them for when the user chooses another: the restorer of
/// the onboarding calls it, before the first frame of the app.
void restoreOnboardingAnswers(AppPreferences preferences) =>
    onboardingAnswers._restore(preferences);
