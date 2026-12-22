// A test that continuous integration runs in the apps with the paywall
// module and analytics, whichever modules provide the analytics: what the
// paywall tells of its look and of a purchase reaches the analytics of the
// running app, though the module knows nothing of them.
//
// Once the plans of a paywall arrive, the event paywall_shown goes there
// once. A restore that finds nothing and a purchase that fails send
// nothing, and a purchase sends the event paywall_purchased once, with how
// often the plan renews and never with its id, though the router closes the
// paywall.
//
// The test names no provider. It reads each message that the app sends to
// its platform side, where an SDK of analytics gets what it records, and
// looks for the names of the events in it. A provider that sends what it gets
// another way shows up in none of them, so the test asks for one provider
// that sends it, and for no channel that gets it twice. That what the app
// tells its analytics reaches every provider is for the tests of the
// analytics role to check, and what the parameters are with each look for the
// tests paywall and paywall_look, in the apps without analytics too.
//
// It uses the helpers, the texts and the mocks of the test of the paywall,
// which each of these apps has too, with the service of purchases of that
// test, and starts the app once.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/purchases/app_purchases.dart';
import 'package:{{app_name}}/core/router/navigation.dart';

import '../paywall/paywall.dart';
import '../paywall_mocks.dart';

/// The events of the paywall.
const _shown = 'paywall_shown';
const _purchased = 'paywall_purchased';

/// A message that the app sent to its platform side: its channel, and its
/// bytes as text, in which the names stand as they are, since each codec of
/// Flutter writes a text in UTF-8.
typedef _Message = ({String channel, String text});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  WidgetController.hitTestWarningShouldBeFatal = true;
  paywallIsUnderTest = true;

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

  /// The messages with an event of the paywall since the last call.
  Future<List<_Message>> sent(WidgetTester tester) async {
    // What the app sends may wait for the answer to what it sent before.
    await inRealTime(
      tester,
      'waiting for the messages',
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    final events = [
      for (final message in messages)
        if (message.text.contains(_shown) || message.text.contains(_purchased))
          message,
    ];
    messages.clear();
    return events;
  }

  /// Expects that [found] is the event [name] with [parameters], once on each
  /// channel that gets it.
  void expectOnce(
    List<_Message> found,
    String name,
    List<String> parameters, {
    required String reason,
  }) {
    expect(found, isNotEmpty, reason: reason);
    expect(
      {for (final message in found) message.channel},
      hasLength(found.length),
      reason: '$reason It goes to each provider once: $found',
    );
    for (final message in found) {
      expect(
        message.text,
        allOf([
          contains(name),
          for (final parameter in parameters) contains(parameter),
        ]),
        reason: reason,
      );
    }
  }

  testWidgets(
    'the look of the paywall and a purchase there reach the analytics of the '
    'app, each once, and nothing of a restore or of a purchase that failed '
    'does',
    (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      useTallPhone(tester);
      noteMessages(tester);
      await startApp(tester);
      final purchases = ScriptedPurchases();
      await startPurchases(tester, purchases);
      final plans = purchases.hold('plans');
      messages.clear();

      unawaited(
        navigatorOf(tester).push<Object?>(const PaywallPaywallLocation()),
      );
      await tester.pumpAndSettle();
      expect(paywallScreen, findsOneWidget);
      expect(
        await sent(tester),
        isEmpty,
        reason: 'A paywall whose plans load was not shown yet.',
      );

      await inRealTime(tester, 'the plans', () async => plans.complete());
      await tester.pumpAndSettle();
      expect(planCards, findsWidgets);
      expectOnce(
        await sent(tester),
        _shown,
        ['shown_look', 'cards'],
        reason: 'Once its plans arrive, the event $_shown has the look of '
            'the paywall.',
      );

      await tester.tap(link('restore'));
      await tester.pumpAndSettle();
      expect(text('nothingToRestore'), findsOneWidget);
      purchases.failure = const PurchasesFailure(
        PurchasesFailureReason.pending,
      );
      await tester.tap(purchaseButton);
      await tester.pumpAndSettle();
      expect(text('pendingNotice'), findsOneWidget);
      expect(
        await sent(tester),
        isEmpty,
        reason: 'A restore and a purchase that the store has yet to approve '
            'send no event.',
      );

      purchases.failure = null;
      await tester.tap(purchaseButton);
      await tester.pumpAndSettle();
      expect(
        (appPurchases.hasPremium.value, builtPaywall.evaluate().length),
        (true, 0),
        reason: 'The purchase gives the user premium access, and the router '
            'closes the paywall.',
      );
      final bought = await sent(tester);
      const reason = 'The purchase sends the event $_purchased with the look '
          'and with how often the plan renews.';
      expectOnce(
        bought,
        _purchased,
        ['shown_look', 'cards', 'plan', 'year'],
        reason: reason,
      );
      for (final message in bought) {
        expect(
          message.text,
          isNot(contains(yearlyOfTests.id)),
          reason: '$reason The id of the plan is not among it.',
        );
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
