// A test that continuous integration runs in the apps with the paywall
// module and remote config, whichever module provides it: the look of the
// paywall that the backend asks for with the parameter `paywall_look`, on the
// screen of the app, with a service of remote config and a service of
// purchases of the tests.
//
// Without a value, and with one that is no look, the paywall has the look
// `cards`, and with the name of a look, that look. While the plans load, the
// paywall that `compare` or `trial` was asked for shows none of the looks.
// `trial` shows and buys the plan with the free trial, the yearly one first,
// also a monthly one alone, and gives way to `cards` when no plan has a trial,
// as for a user who had it before.
//
// The value that counts is the one of the moment when the first plans of the
// paywall arrive: one that the backend publishes while they load, or before
// they load again after a failure, is for that paywall, and one that it
// publishes later leaves the paywall as it is, also after a purchase that
// failed, and is for the next one. Plans that do not load show that they are
// not available, whichever look was asked for.
//
// Each paywall tells the analytics the look that remote config asked for and
// the one that the user sees, so that they differ exactly for a user of
// `trial` whose plans have no trial. The app does so with and without
// analytics.
//
// The test knows the module, and of the rest of the app only its roles. It
// uses the helpers, the texts and the mocks of the test of the paywall. The
// test starts the app once, since the start-up of an app may not run twice,
// and each expectation gives its reason.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/purchases/app_purchases.dart';
import 'package:{{app_name}}/core/remote_config/app_remote_config.dart';
import 'package:{{app_name}}/core/remote_config/remote_config_service.dart';
import 'package:{{app_name}}/core/router/navigation.dart';
import 'package:{{app_name}}/features/paywall/paywall_look_cards.dart';
import 'package:{{app_name}}/features/paywall/paywall_look_compare.dart';
import 'package:{{app_name}}/features/paywall/paywall_look_trial.dart';
import 'package:{{app_name}}/features/paywall/paywall_plans.dart';
import 'package:{{app_name}}/features/paywall/paywall_widgets.dart';

import '../paywall/of_app.dart';
import '../paywall/paywall.dart';
import '../paywall_mocks.dart';

/// The parameter of remote config with the look of the paywall.
const _parameter = 'paywall_look';

/// A service of remote config of the tests, which scripts what a provider
/// answers: a backend that has [_fetched], which the device kept from the
/// last fetch, and that tells of what it publishes while the app runs.
final class _ScriptedRemoteConfig implements RemoteConfigService {
  Map<String, String> _fetched = {};
  Map<String, String> _active = {};

  final StreamController<void> _updates = StreamController<void>.broadcast();

  /// The backend publishes [look] as the look of the paywall, or no value.
  void publish(String? look) {
    _fetched = look == null ? {} : {_parameter: look};
    _updates.add(null);
  }

  @override
  bool get liveUpdates => true;

  @override
  Future<void> open(
    Map<String, Object> defaults, {
    required Duration fetchInterval,
    required Duration fetchTimeout,
  }) async {}

  @override
  Future<bool> activate() async {
    final changed = !mapEquals(_fetched, _active);
    _active = {..._fetched};
    return changed;
  }

  @override
  Map<String, String> get values => {..._active};

  @override
  Future<void> fetch() async {}

  @override
  Stream<void> get updates => _updates.stream;
}

/// The service of remote config of the app once the test started it.
final _remoteConfig = _ScriptedRemoteConfig();

/// The backend publishes [look], or no value, which the app makes active as
/// it comes.
Future<void> _publish(WidgetTester tester, String? look) async {
  await inRealTime(tester, 'publishing $look', () async {
    _remoteConfig.publish(look);
    await Future<void>.delayed(const Duration(milliseconds: 20));
  });
  await tester.pumpAndSettle();
  expect(
    appRemoteConfig.value.paywallLook,
    look ?? 'cards',
    reason: 'The app has the look that the backend published.',
  );
}

/// Opens the paywall over the page that the user sees, as the code of the
/// app does, and waits for the screen.
Future<void> _open(WidgetTester tester) async {
  unawaited(
    navigatorOf(tester).push<Object?>(const PaywallPaywallLocation()),
  );
  await tester.pumpAndSettle();
}

/// Closes the paywall with its close button.
Future<void> _close(WidgetTester tester) async {
  await tester.tap(find.byTooltip(texts['close']!));
  await tester.pumpAndSettle();
  expect(paywallScreen, findsNothing);
}

/// The name of the look that the paywall shows, or nothing while the plans
/// that decide it load. Two looks at once would be two names.
String _look() => [
      for (final (name, look) in [
        ('cards', CardsLook),
        ('compare', CompareLook),
        ('trial', TrialLook),
      ])
        if (find.byType(look).evaluate().isNotEmpty) name,
    ].join(', ');

/// A monthly plan with three free days, and a yearly one without a trial.
const _monthlyWithTrial = Plan(
  id: 'monthly_with_trial',
  title: 'Monthly of the tests',
  price: r'$4.99',
  amount: 4.99,
  currencyCode: 'USD',
  period: BillingPeriod(1, BillingUnit.month),
  introOffer: IntroOffer(
    price: r'$0.00',
    amount: 0,
    period: BillingPeriod(3, BillingUnit.day),
  ),
);
const _yearlyWithoutTrial = Plan(
  id: 'yearly_without_trial',
  title: 'Yearly of the tests',
  price: r'$29.99',
  amount: 29.99,
  currencyCode: 'USD',
  period: BillingPeriod(1, BillingUnit.year),
);

/// A yearly plan with 30 free days, a length that the paywall has no words
/// for.
const _yearlyWith30Days = Plan(
  id: 'yearly_with_30_days',
  title: 'Yearly of the tests',
  price: r'$29.99',
  amount: 29.99,
  currencyCode: 'USD',
  period: BillingPeriod(1, BillingUnit.year),
  introOffer: IntroOffer(
    price: r'$0.00',
    amount: 0,
    period: BillingPeriod(30, BillingUnit.day),
  ),
);

/// A yearly plan whose first week costs less, but is not free.
const _yearlyWithPrice = Plan(
  id: 'yearly_with_price',
  title: 'Yearly of the tests',
  price: r'$29.99',
  amount: 29.99,
  currencyCode: 'USD',
  period: BillingPeriod(1, BillingUnit.year),
  introOffer: IntroOffer(
    price: r'$0.99',
    amount: 0.99,
    period: BillingPeriod(1, BillingUnit.week),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  WidgetController.hitTestWarningShouldBeFatal = true;
  paywallIsUnderTest = true;

  testWidgets(
    'the paywall has the look that remote config asks for when its plans '
    'arrive, cards for a value that is no look and for a trial that no plan has, and '
    'keeps it while it is open',
    (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      useTallPhone(tester);
      await useLanguage(tester, paywallTexts.keys.first);
      await startApp(tester);
      final purchases = ScriptedPurchases()
        ..offer = const [yearlyOfTests, monthlyOfTests];
      await startPurchases(tester, purchases);
      await inRealTime(tester, 'starting remote config', () async {
        await appRemoteConfig.start(_remoteConfig);
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      final events = recordPaywallEvents();

      // Each value, as the paywall opens.
      for (final (value, look) in [
        (null, 'cards'),
        ('cards', 'cards'),
        ('compare', 'compare'),
        ('trial', 'trial'),
        ('Trial', 'cards'),
        ('banner', 'cards'),
        ('', 'cards'),
      ]) {
        await _publish(tester, value);
        await _open(tester);
        expect(
          _look(),
          look,
          reason: 'For the value $value of remote config, the paywall has the '
              'look $look.',
        );
        expect(
          await events.take(tester),
          [shownEvent(look)],
          reason: 'For the value $value, the paywall tells the analytics the '
              'look $look.',
        );
        await _close(tester);
      }

      // The plans with and without a free trial.
      await _publish(tester, 'trial');
      for (final (what, offer, look, selected) in [
        (
          'a yearly plan with a trial after a monthly one with a trial',
          [_monthlyWithTrial, yearlyOfTests],
          'trial',
          'yearly',
        ),
        (
          'a monthly plan alone with a trial',
          [_yearlyWithoutTrial, _monthlyWithTrial],
          'trial',
          'monthly_with_trial',
        ),
        (
          'plans without a trial, as for a user who had it before',
          [monthlyOfTests, _yearlyWithoutTrial],
          'cards',
          'yearly_without_trial',
        ),
        (
          'an intro offer that costs something',
          [monthlyOfTests, _yearlyWithPrice],
          'cards',
          'yearly_with_price',
        ),
        (
          'a free trial of a length that the paywall does not name',
          [monthlyOfTests, _yearlyWith30Days],
          'cards',
          'yearly_with_30_days',
        ),
        ('no plans', <Plan>[], 'cards', null),
      ]) {
        purchases
          ..offer = offer
          ..calls.clear()
          // The purchase ends as one that the user cancelled, so that the
          // paywall stays open.
          ..purchaseAnswer = null;
        await _open(tester);
        expect(
          (_look(), text('trialHeadline').hitTestable().evaluate().length),
          (look, look == 'trial' ? 1 : 0),
          reason: 'With $what, the look trial shows $look.',
        );
        expect(
          await events.take(tester),
          [shownEvent('trial', look)],
          reason: 'With $what, the paywall tells the analytics that the app '
              'asked for trial and that the user sees $look.',
        );
        if (selected != null) {
          await tester.tap(purchaseButton);
          await tester.pumpAndSettle();
          expect(
            purchases.calls.last,
            'purchase $selected',
            reason: 'With $what, the paywall selects and buys the plan '
                '$selected.',
          );
          expect(
            _look(),
            look,
            reason: 'With $what, a purchase that the user cancelled leaves '
                'the look as it is.',
          );
          expect(
            await events.take(tester),
            isEmpty,
            reason: 'A purchase that the user cancelled is none for the '
                'analytics.',
          );
        }
        await _close(tester);
      }

      // A value that comes while the plans load.
      purchases.offer = const [yearlyOfTests, monthlyOfTests];
      for (final (asked, published, loading) in [
        ('compare', 'trial', ''),
        ('trial', 'compare', ''),
        ('cards', 'trial', 'cards'),
        ('trial', 'cards', ''),
      ]) {
        // The look of the next paywall.
        final next = published == 'cards' ? 'compare' : 'cards';
        await _publish(tester, asked);
        final plans = purchases.hold('plans');
        await _open(tester);
        expect(
          (
            _look(),
            find.byType(PlanSkeleton).evaluate().length,
            tester.widget<PurchaseButton>(purchaseButton).onPressed,
          ),
          (loading, 2, null),
          reason: 'While the plans load, the paywall that has to be $asked '
              'by then shows grey shapes and nothing to buy, and no look but '
              'cards, which is the same whatever the plans are.',
        );
        await _publish(tester, published);
        await inRealTime(tester, 'the plans', () async => plans.complete());
        await tester.pumpAndSettle();
        expect(
          _look(),
          published,
          reason: 'A paywall reads the look when its plans arrive, so '
              '$published, which came while they loaded, counts.',
        );
        expect(
          await events.take(tester),
          [shownEvent(published)],
          reason: 'The paywall tells the analytics the look that the user '
              'sees, $published, and not $asked, which nobody saw with '
              'plans.',
        );

        // A value that comes while the plans are there.
        await _publish(tester, next);
        purchases.failure = const PurchasesFailure(
          PurchasesFailureReason.network,
        );
        await tester.tap(purchaseButton);
        await tester.pumpAndSettle();
        purchases.failure = null;
        expect(text('failureNetwork'), findsOneWidget);
        expect(
          _look(),
          published,
          reason: 'The look $published stays while the paywall is open, also '
              'after a purchase that failed.',
        );
        expect(
          await events.take(tester),
          isEmpty,
          reason: 'A purchase that failed is none for the analytics.',
        );
        await _close(tester);
        await _open(tester);
        expect(
          _look(),
          next,
          reason: 'The next paywall has the look that remote config asks for '
              'by then.',
        );
        expect(await events.take(tester), [shownEvent(next)]);
        await _close(tester);

        // Plans that do not load at first.
        await _publish(tester, asked);
        purchases.plansFailure = const PurchasesFailure(
          PurchasesFailureReason.network,
        );
        await _open(tester);
        expect(
          text('plansUnavailable'),
          findsOneWidget,
          reason: 'Plans that did not load say so, also when the paywall has '
              'to be $asked.',
        );
        expect(
          await events.take(tester),
          isEmpty,
          reason: 'A paywall without plans was not shown.',
        );
        await _publish(tester, published);
        purchases.plansFailure = null;
        await tester.tap(text('tryAgain'));
        await tester.pumpAndSettle();
        expect(
          _look(),
          published,
          reason: 'The first plans arrive after Try again, so $published, '
              'which came before them, counts.',
        );
        expect(await events.take(tester), [shownEvent(published)]);
        await _close(tester);
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
