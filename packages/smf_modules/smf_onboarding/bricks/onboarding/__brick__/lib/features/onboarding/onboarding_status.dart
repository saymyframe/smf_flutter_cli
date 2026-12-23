import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/preferences/app_preferences.dart';
import 'onboarding_answers.dart';

/// Whether the user has finished the onboarding of the app, which the app
/// remembers between its launches.
///
/// Until the user has, the router shows the onboarding in place of every
/// other screen: the guard of the routes of the onboarding asks
/// [onboardingCompleted]. So the app shows the onboarding exactly while it
/// is not finished, and nothing navigates to it: [OnboardingStatus.restart]
/// shows it again.
final onboardingStatus = OnboardingStatus._();

/// Keeps whether the user has finished the onboarding, tells its listeners
/// when that changes, and saves it in the preferences of the app. The app
/// has one, [onboardingStatus].
final class OnboardingStatus {
  OnboardingStatus._();

  /// The key in the preferences under which it is saved.
  static const _key = {{{completed_key}}};

  /// The preferences that remember it, once the app opened them.
  AppPreferences? _preferences;

  final ValueNotifier<bool> _completed = ValueNotifier(false);

  /// Tells who listens to [onboardingEvents] what the user answered, before
  /// `add()` returns, so that [complete] goes on only once they know. It
  /// keeps nothing: without a listener, as in an app without analytics, an
  /// event goes nowhere.
  final StreamController<({String name, Map<String, Object> parameters})>
  _events = StreamController.broadcast(sync: true);

  /// The stream of [_events], which has another object for it at each read.
  late final Stream<({String name, Map<String, Object> parameters})> _answered =
      _events.stream;

  /// Whether the user has finished the onboarding. It notifies its
  /// listeners when that changes.
  ValueListenable<bool> get completed => _completed;

  /// Finishes the onboarding, at once, and saves that: the future completes
  /// once it is saved. Until the app opened its preferences for the first
  /// time, it changes only memory.
  ///
  /// The router leaves the onboarding as soon as this is called, so call it
  /// outside the build of a frame, such as in the handler of a tap.
  ///
  /// When the onboarding was not finished before, it first tells
  /// [onboardingEvents] each answer of the user. The app is still on the
  /// onboarding then, so analytics that give an event the current screen
  /// give it that one. A listener of [onboardingEvents] does not call this:
  /// the onboarding is not finished yet, so the call would tell it the same
  /// answers again.
  ///
  /// If the preferences fail to save it, the future completes with their
  /// error. The app has left the onboarding by then, and its next launch
  /// shows the onboarding again.
  Future<void> complete() async {
    if (!_completed.value) _tellAnswers();
    _completed.value = true;
    await _preferences?.setBool(_key, true);
  }

  /// Tells who listens to [onboardingEvents] each answer of the user.
  void _tellAnswers() {
    for (final MapEntry(key: question, value: answer)
        in onboardingAnswers.value.entries) {
      _events.add((
        name: 'onboarding_answered',
        parameters: {'question': question, 'answer': answer},
      ));
    }
  }

  /// Starts the onboarding again, at once, and saves that: the future
  /// completes once it is saved. Call it where the user asks to see the
  /// onboarding again, such as in the handler of a tap on a row of the
  /// settings, and navigate nowhere.
  ///
  /// The router shows the onboarding as soon as this is called, in place of
  /// the screen that the user is on. Once the onboarding is finished again,
  /// the router shows that screen again. If the user was on a page pushed
  /// over another screen, it shows the screen below the pushed pages
  /// instead. An app that is closed before that shows the onboarding on its
  /// next launch.
  ///
  /// Call it outside the build of a frame, where the router cannot
  /// navigate. In a build, Flutter reports an error, and the app shows the
  /// onboarding only at its next navigation.
  ///
  /// The answers that the user chose on the question pages stay, and those
  /// pages show them as chosen.
  ///
  /// Call it after `bootstrap()`. Until the app opened its preferences for
  /// the first time, it changes only memory, and the start-up then takes
  /// what the preferences have saved.
  ///
  /// If the preferences fail to save it, the future completes with their
  /// error, and the next launch of the app finds the onboarding finished.
  Future<void> restart() async {
    _completed.value = false;
    await _preferences?.setBool(_key, false);
  }

  /// Takes what [preferences] have saved, and keeps the current value when
  /// they have nothing saved. It keeps [preferences] for [complete] and
  /// [restart].
  void _restore(AppPreferences preferences) {
    _preferences = preferences;
    _completed.value = preferences.getBool(_key) ?? _completed.value;
  }
}

/// Whether the user has finished the onboarding, as the guard of the routes
/// of the onboarding asks it: while the value is `false`, the router shows
/// the onboarding in place of every other screen.
ValueListenable<bool> onboardingCompleted() => onboardingStatus.completed;

/// What the onboarding tells the analytics of the app: the event
/// `onboarding_answered` for each answer of the user, with the ids of its
/// `question` and of the `answer`, once the user finishes the onboarding,
/// with the button on its last page or with Skip. It is the same broadcast
/// stream at each call.
///
/// A listener gets the events at once, while the app is still on the
/// onboarding, and does not call [OnboardingStatus.complete].
///
/// A user who goes through the onboarding again, after
/// [OnboardingStatus.restart], sends them again. A start of an app whose
/// onboarding is finished sends nothing. An app with analytics logs the
/// events. In an app without analytics nothing listens, and they go nowhere.
Stream<({String name, Map<String, Object> parameters})> onboardingEvents() =>
    onboardingStatus._answered;

/// Restores from [preferences], which the app opened, whether the user has
/// finished the onboarding and the answers that the user chose in it, and
/// keeps them for when that changes: a restorer of the preferences, which
/// the app calls before its first frame.
void restoreOnboarding(AppPreferences preferences) {
  onboardingStatus._restore(preferences);
  restoreOnboardingAnswers(preferences);
}
