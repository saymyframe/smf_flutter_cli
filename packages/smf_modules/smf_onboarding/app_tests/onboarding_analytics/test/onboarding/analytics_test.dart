// A test that continuous integration runs in the apps with the onboarding
// module and analytics, whichever modules provide the analytics: what the
// user answers in the onboarding reaches the analytics of the running app,
// though the module knows nothing of them.
//
// The answer that the user chooses goes there as a user property, at once
// and again as the next launch of the app starts. Once the user finishes the
// onboarding, the event onboarding_answered goes there once, with the ids of
// the question and of the answer: not when the onboarding is finished
// already, and again after the user went through it again. It goes there
// before anything about the next screen, `{{start_screen}}`, and does not
// name that screen: a provider may give an event the screen that the app
// shows, which is still the onboarding.
//
// The test names no provider. It reads each message that the app sends to
// its platform side, where an SDK of analytics gets what it records, and
// looks for the ids in it. A provider that sends what it gets another way,
// or keeps a user property until the app identifies a user, shows up in none
// of them, so the test asks for one provider that sends it, and for no
// channel that gets it twice. That what the app tells its analytics reaches
// every provider is for the tests of the analytics role to check.
//
// It uses the helpers and the texts of the test of the onboarding
// (first_launch_test.dart and the files next to it), which each of these
// apps has too, and starts the app once.
import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/analytics/analytics_service.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_answers.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_status.dart';

import '../onboarding_mocks.dart';
import 'app.dart';
import 'texts.dart';

/// The id of the question of the module.
const _question = 'heard_from';

/// The event of an answer.
const _event = 'onboarding_answered';

/// The name under which the analytics record the screen that the app shows
/// once the onboarding is finished: that of its route.
const _nextScreen = '{{start_screen}}';

/// A message that the app sent to its platform side: its channel, and its
/// bytes as text, in which the ids stand as they are, since each codec of
/// Flutter writes a text in UTF-8.
typedef _Message = ({String channel, String text});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  WidgetController.hitTestWarningShouldBeFatal = true;
  // The app starts as its first launch finds it: the mocks of the module
  // do not finish the onboarding for the tests of this file.
  onboardingIsUnderTest = true;

  final messages = <_Message>[];

  /// Notes each message to the platform side in [messages], and lets the
  /// mocks of the modules of the app answer it.
  void noteMessages(WidgetTester tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.allMessagesHandler = (channel, handler, message) {
      if (message != null) {
        final bytes = message.buffer.asUint8List(
          message.offsetInBytes,
          message.lengthInBytes,
        );
        messages.add(
          (channel: channel, text: utf8.decode(bytes, allowMalformed: true)),
        );
      }
      return handler == null
          ? messenger.delegate.send(channel, message)
          : handler(message);
    };
    addTearDown(() => messenger.allMessagesHandler = null);
  }

  /// Lets the app send what waits for the answer to what it sent before. The
  /// start of the app, which ran in real time, connected the analytics to the
  /// onboarding, so those answers come only while real time passes.
  Future<void> sendWaiting(WidgetTester tester) async {
    await inRealTime(
      tester,
      'waiting for the messages',
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
  }

  /// The messages since the last call that have the question, those that
  /// save the answers in the preferences left out, as the events and the user
  /// properties among them.
  Future<({List<_Message> events, List<_Message> properties})> sent(
    WidgetTester tester,
  ) async {
    await sendWaiting(tester);
    final ofQuestion = [
      for (final message in messages)
        if (message.text.contains(_question) &&
            !message.text.contains('$_question='))
          message,
    ];
    messages.clear();
    return (
      events: [
        for (final message in ofQuestion)
          if (message.text.contains(_event)) message,
      ],
      properties: [
        for (final message in ofQuestion)
          if (!message.text.contains(_event)) message,
      ],
    );
  }

  /// Expects that the event of the answer reached the platform side before
  /// anything about the next screen, and does not name that screen. It reads
  /// [messages], so it comes before [sent], once the app shows that screen.
  Future<void> expectEventOnOnboarding(WidgetTester tester) async {
    await sendWaiting(tester);
    final screen = messages.indexWhere(
      (message) =>
          message.text.contains(_nextScreen) && !message.text.contains(_event),
    );
    expect(
      screen,
      isNot(-1),
      reason: 'The analytics record the next screen, $_nextScreen.',
    );
    final events = [
      for (final (index, message) in messages.indexed)
        if (message.text.contains(_event)) (index, message),
    ];
    expect(events, isNotEmpty, reason: 'The event $_event is sent.');
    for (final (index, message) in events) {
      expect(
        index,
        lessThan(screen),
        reason: 'The event $_event comes before the next screen, since the '
            'user answered on the onboarding: $message',
      );
      expect(
        message.text,
        isNot(contains(_nextScreen)),
        reason: 'The event $_event is not one of the next screen.',
      );
    }
  }

  /// Expects that [found] reached the platform side of a provider, once on
  /// each channel, with the id [answer].
  void expectOnce(
    List<_Message> found,
    String answer, {
    required String reason,
  }) {
    expect(found, isNotEmpty, reason: reason);
    expect(
      {for (final message in found) message.channel},
      hasLength(found.length),
      reason: '$reason It goes to each provider once: $found',
    );
    for (final message in found) {
      expect(message.text, contains(answer), reason: reason);
    }
  }

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
    'the answer to the question of the onboarding reaches the analytics of '
    'the app: as a user property when the user chooses it, and as an event '
    'each time the user finishes the onboarding',
    (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final MapEntry(key: language, value: texts) =
          onboardingTexts.entries.first;
      tester.platformDispatcher.localesTestValue = [Locale(language)];

      Future<void> tap(String name) async {
        await tester.tap(find.text(texts[name]!));
        await tester.pumpAndSettle();
      }

      noteMessages(tester);
      await startApp(tester);
      await tap('next');
      var found = await sent(tester);
      expect(
        [...found.events, ...found.properties],
        isEmpty,
        reason: 'Without an answer, the app sends nothing of the question.',
      );

      for (final answer in ['store', 'friend']) {
        await tap(answerTexts[answer]!);
        found = await sent(tester);
        expectOnce(
          found.properties,
          answer,
          reason: 'The answer $answer, which the user chose, is a user '
              'property.',
        );
        expect(
          found.events,
          isEmpty,
          reason: 'A chosen answer is no event before the user finishes the '
              'onboarding.',
        );
      }

      await tap('skip');
      expect(onboardingStatus.completed.value, isTrue);
      await expectEventOnOnboarding(tester);
      found = await sent(tester);
      const event = 'Once the user finishes the onboarding, the event '
          '$_event has the answer.';
      expectOnce(found.events, 'friend', reason: event);
      for (final message in found.events) {
        expect(
          message.text.replaceAll(_event, ''),
          allOf(contains('question'), contains('answer')),
          reason: '$event Its parameters are question and answer.',
        );
      }

      await inRealTime(
        tester,
        'complete() of the status of the onboarding',
        onboardingStatus.complete,
      );
      expect(
        (await sent(tester)).events,
        isEmpty,
        reason: 'An onboarding that is finished already sends no event.',
      );

      await restartOnboarding(tester);
      expect(
        (await sent(tester)).events,
        isEmpty,
        reason: 'An onboarding that starts again sends no event.',
      );
      await tap('skip');
      expectOnce(
        (await sent(tester)).events,
        'friend',
        reason: 'A user who goes through the onboarding again sends the '
            'event again.',
      );

      // As the next launch of the app does, which finds the answer saved.
      connectAnalytics();
      found = await sent(tester);
      expectOnce(
        found.properties,
        'friend',
        reason: 'The start of the app sets the user property.',
      );
      expect(
        found.events,
        isEmpty,
        reason: 'The start of the app sends no event.',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
      'the functions that give the analytics the answers return the same '
      'broadcast stream and the same listenable at each call', () {
    expect(onboardingEvents(), same(onboardingEvents()));
    expect(onboardingEvents().isBroadcast, isTrue);
    expect(onboardingUserProperties(), same(onboardingUserProperties()));
  });
}
