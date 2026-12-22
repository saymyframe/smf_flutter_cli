// A test that continuous integration runs in the apps with the paywall
// module: the looks `compare` and `trial` of the paywall, whichever look the
// app asks for. The app of the test asks for `cards`, the look of the other
// tests of the paywall. So this test builds PaywallView itself, which draws
// every look, over the state that a test gives it.
//
// The look `compare` has a row for each benefit, which tells a screen reader
// at once what the user has without premium access and with it. Two plans are
// tiles of one height side by side. Three plans, one plan, a narrow phone and
// a large text have a card for each plan instead.
//
// The look `trial` tells how the free trial of the selected plan goes, with
// the price that the store gives, and shows that plan alone until the user
// asks for all plans. Once the user selects a plan without a trial, the
// headline and the steps give way together to what premium access gives, and
// come back with the plan that has the trial. Every price on the paywall is
// one that the store gave.
//
// Both looks fit a phone of 320 by 568, and one of 320 by 480 with the text at
// three times its size, in each language of the app, in the light and in the
// dark theme of the device: nothing overflows, no word breaks, and the
// paywall scrolls to its links.
//
// The test starts the app once, since the start-up of an app may not run
// twice, and each expectation gives its reason.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/purchases/app_purchases.dart';
import 'package:{{app_name}}/core/router/navigation.dart';
import 'package:{{app_name}}/features/paywall/paywall_look.dart';
import 'package:{{app_name}}/features/paywall/paywall_look_cards.dart';
import 'package:{{app_name}}/features/paywall/paywall_look_compare.dart';
import 'package:{{app_name}}/features/paywall/paywall_look_trial.dart';
import 'package:{{app_name}}/features/paywall/paywall_plans.dart';
import 'package:{{app_name}}/features/paywall/paywall_state.dart';
import 'package:{{app_name}}/features/paywall/paywall_view.dart';
import 'package:{{app_name}}/features/paywall/paywall_widgets.dart';

import '../paywall_mocks.dart';
import 'of_app.dart';
import 'paywall.dart';

/// The state of the paywall that the test shows. A plan that the user
/// selects gets into it, as in the app.
final ValueNotifier<PaywallState> _state = ValueNotifier(_stateOf(null));

/// The state of a paywall with the look [look] whose [plans] loaded, with the
/// plan that the look preselects.
PaywallState _stateOf(PaywallLook? look, [List<Plan>? plans]) => PaywallState(
      look: look,
      plans: plans,
      selected:
          plans == null || look == null ? null : preselectedPlan(plans, look),
    );

/// A yearly and a monthly plan, as most apps offer them.
const _two = [yearlyOfTests, monthlyOfTests];

/// The paywall that the test shows.
final Finder _view = find.byType(PaywallView).last;

/// What the paywall of the test shows of [matching].
Finder _shown(Finder matching) =>
    find.descendant(of: _view, matching: matching);

/// What the paywall of the test shows of the text of the module with the name
/// [name].
Finder _text(String name) => _shown(text(name));

/// Shows [state] and waits for the screen.
Future<void> _show(WidgetTester tester, PaywallState state) async {
  _state.value = state;
  await tester.pumpAndSettle();
}

/// The words of the row of the benefit [name] for a screen reader, whose
/// column of an app without premium access says [free].
String _row(String name, {required String free}) => [
      texts[name],
      '${texts['columnFree']}: ${texts[free]}',
      '${texts['premium']}: ${texts['included']}',
    ].join('\n');

/// The names of the texts of the benefits of premium access, below the one
/// that every user has.
const _benefits = ['benefitAll', 'benefitNew', 'benefitSupport'];

/// The names of the texts that only a plan with a free trial has.
const _ofTrial = [
  'trialHeadline',
  'trialToday',
  'trialTodayText',
  'trialUntil',
  'trialUntilText',
];

/// A price with what follows it on the same line, such as `$29.99 / year`.
String _priceOf(String price, String suffix) =>
    '$price\u00A0${texts[suffix]!.replaceAll(' ', '\u00A0')}';

/// The size of the phone of the test, with its text at [scale] times its
/// size.
void _usePhone(WidgetTester tester, Size size, {double scale = 1}) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: 20, bottom: 20);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
}

/// Checks the look `compare` with its table and its plans in the language of
/// [texts]. [when] names the language.
Future<void> _expectCompare(WidgetTester tester, String when) async {
  await _show(tester, _stateOf(PaywallLook.compare, _two));
  expect(
    tester.getSemantics(_text('headline')),
    isSemantics(label: texts['headline'], isHeader: true),
    reason: '$when, a screen reader reads the headline as a header.',
  );
  expect(
    [
      for (final name in ['benefitBasics', ..._benefits])
        tester.getSemantics(_text(name)).label,
    ],
    [
      _row('benefitBasics', free: 'included'),
      for (final name in _benefits) _row(name, free: 'notIncluded'),
    ],
    reason: '$when, a screen reader reads each row of the table at once: the '
        'benefit, and for each column whether it is included.',
  );

  // Two plans side by side.
  final tiles = _shown(find.byType(PlanButton));
  expect(
    (_shown(find.byType(PlanTiles)).evaluate().length, tiles.evaluate().length),
    (1, 2),
    reason: '$when, two plans are tiles.',
  );
  final (yearly, monthly) = (
    tester.getRect(tiles.first),
    tester.getRect(tiles.last),
  );
  expect(
    (monthly.top, monthly.bottom, monthly.width),
    (yearly.top, yearly.bottom, yearly.width),
    reason: '$when, the two tiles are side by side and of one size.',
  );
  final perYear = '${texts['planYearly']}, '
      r'$29.99'
      ' ${texts['perYear']}, ${texts['oneWeek']} ${texts['free']}, '
      '${texts['bestValue']}';
  final perMonth = '${texts['planMonthly']}, '
      r'$4.99'
      ' ${texts['perMonth']}';
  for (final (tile, label, selected) in [
    (tiles.first, perYear, true),
    (tiles.last, perMonth, false),
  ]) {
    expect(
      tester.getSemantics(tile),
      isSemantics(
        label: label,
        isButton: true,
        hasSelectedState: true,
        isSelected: selected,
        isInMutuallyExclusiveGroup: true,
      ),
      reason: '$when, a screen reader reads a tile as one button of a group '
          'of which one is selected.',
    );
  }
  await tester.tapAt(monthly.center);
  await tester.pumpAndSettle();
  expect(
    _state.value.selected,
    monthlyOfTests,
    reason: '$when, a tap on a tile selects its plan.',
  );
  expect(
    _shown(find.descendant(of: purchaseButton, matching: text('subscribe'))),
    findsOneWidget,
    reason: '$when, the button follows the selected tile.',
  );

  // Any other offer has cards.
  for (final plans in [
    [yearlyOfTests],
    [yearlyOfTests, monthlyOfTests, lifetimeOfTests],
  ]) {
    await _show(tester, _stateOf(PaywallLook.compare, plans));
    expect(
      (
        _shown(find.byType(PlanTiles)).evaluate().length,
        _shown(planCards).evaluate().length,
      ),
      (0, plans.length),
      reason: '$when, an offer of ${plans.length} plans has a card for each.',
    );
  }
}

/// Checks the look `trial` with its steps, and what a plan without a trial
/// has in their place, in the language of [texts]. [when] names the language.
Future<void> _expectTrial(WidgetTester tester, String when) async {
  await _show(tester, _stateOf(PaywallLook.trial, _two));
  expect(
    tester.getSemantics(_text('trialHeadline')),
    isSemantics(label: texts['trialHeadline'], isHeader: true),
    reason: '$when, a screen reader reads the headline as a header.',
  );
  final after = '${texts['trialAfter']} ${texts['oneWeek']}';
  final starts = '${texts['trialStarts']}: ${_priceOf(r'$29.99', 'perYear')}.';
  expect(
    [
      for (final title in [texts['trialToday']!, texts['trialUntil']!, after])
        tester.getSemantics(_shown(find.text(title))).label,
    ],
    [
      '${texts['trialToday']}\n${texts['trialTodayText']}',
      '${texts['trialUntil']}\n${texts['trialUntilText']}',
      '$after\n$starts',
    ],
    reason: '$when, the steps tell what the user gets today, until when a '
        'cancellation costs nothing, and when the plan starts, with the price '
        'of the store, and a screen reader reads each step at once.',
  );
  expect(
    [
      for (final card in tester.widgetList<PlanCard>(_shown(planCards)))
        (card.words.name, card.selected),
    ],
    [(texts['planYearly'], true)],
    reason: '$when, the paywall shows the plan with the trial alone.',
  );

  // All plans, and one without a trial.
  await tester.tap(_text('allPlans'));
  await tester.pumpAndSettle();
  expect(
    (_shown(planCards).evaluate().length, _text('allPlans').evaluate().length),
    (2, 0),
    reason: '$when, the button shows every plan and is gone then.',
  );
  await tester.tap(_shown(planCards).last);
  await tester.pumpAndSettle();
  expect(
    _state.value.selected,
    monthlyOfTests,
    reason: '$when, a tap on a card selects its plan.',
  );
  expect(
    [
      for (final name in _ofTrial)
        if (_text(name).evaluate().isNotEmpty) name,
    ],
    isEmpty,
    reason: '$when, a plan without a trial leaves no word of one.',
  );
  expect(
    _shown(find.text(after)),
    findsNothing,
    reason: '$when, a plan without a trial leaves no word of one.',
  );
  expect(
    [
      for (final name in ['headline', ..._benefits, 'benefitBasics'])
        _text(name).evaluate().length,
    ],
    [1, 1, 1, 1, 0],
    reason: '$when, the headline and the steps give way together to what '
        'premium access gives, without what every user has.',
  );
  await tester.tap(_shown(planCards).first);
  await tester.pumpAndSettle();
  expect(
    [
      for (final name in [..._ofTrial, 'headline'])
        _text(name).evaluate().length,
    ],
    [1, 1, 1, 1, 1, 0],
    reason: '$when, the plan with the trial brings its steps back.',
  );
  expect(
    _shown(planCards),
    findsNWidgets(2),
    reason: '$when, all plans stay in sight.',
  );

  // Nothing to choose from.
  await _show(tester, _stateOf(PaywallLook.cards, _two));
  await _show(tester, _stateOf(PaywallLook.trial, const [yearlyOfTests]));
  expect(
    (_shown(planCards).evaluate().length, _text('allPlans').evaluate().length),
    (1, 0),
    reason: '$when, an offer of one plan has no button for the others.',
  );
}

/// Checks that every price that the paywall shows is one of [prices], which
/// the store gave.
void _expectPricesOfStore(
  WidgetTester tester,
  Set<String> prices, {
  required String when,
}) {
  final shown = {
    for (final text in tester.widgetList<RichText>(
      _shown(find.byType(RichText)),
    ))
      for (final price in RegExp(r'\$[\d.,]*\d').allMatches(
        text.text.toPlainText(),
      ))
        price[0]!,
  };
  expect(
    shown,
    prices,
    reason: '$when, every price is one that the store gave, such as no '
        'monthly price of a yearly plan.',
  );
}

/// Checks that the paywall fits the phone of the test: its words are whole
/// and it scrolls to its links. Flutter fails the test at an overflow.
Future<void> _expectFits(WidgetTester tester, Type look, String when) async {
  final scrollable = _shown(find.byType(Scrollable)).first;
  await tester.drag(scrollable, const Offset(0, 5000));
  await tester.pumpAndSettle();
  final words = _shown(find.byType(PaywallWords));
  expect(
    find.descendant(of: _shown(find.byType(look)), matching: words),
    findsWidgets,
    reason: '$when, the paywall shows the look.',
  );
  for (var index = 0; index < words.evaluate().length; index++) {
    final text = words.at(index);
    expectWholeWords(
      tester,
      find.descendant(of: text, matching: find.byType(RichText)),
      tester.widget<PaywallWords>(text).text,
      when: when,
    );
  }
  expect(
    _shown(find.byTooltip(texts['close']!)).hitTestable(),
    findsOneWidget,
    reason: '$when, the close button is in sight.',
  );
  // Scrolls until the link takes a tap, and fails when it never does.
  await tester.scrollUntilVisible(
    _shown(link('restore')).hitTestable(),
    200,
    scrollable: scrollable,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  WidgetController.hitTestWarningShouldBeFatal = true;
  paywallIsUnderTest = true;

  testWidgets(
    'the paywall compares what the user has with premium access and without '
    'it, and tells how the free trial of a plan goes, in each language, and '
    'both looks fit a small phone with a large text size',
    (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      useTallPhone(tester);
      final languages = paywallTexts.keys.toList();
      await useLanguage(tester, languages.first);
      await startApp(tester);
      final semantics = tester.ensureSemantics();
      expect(
        currentPaywallLook(),
        PaywallLook.cards,
        reason: 'The app asks for the look cards until the developer, or '
            'remote config, asks for another one.',
      );
      await startPurchases(tester, ScriptedPurchases());
      // The paywall alone, as the router shows the flow of its guard, so
      // that no other screen of the app is on the small phone.
      navigatorOf(tester).go(const PaywallPaywallLocation());
      await tester.pumpAndSettle();
      final root = tester.state<NavigatorState>(find.byType(Navigator).first);
      unawaited(
        root.push<void>(
          MaterialPageRoute(
            builder: (context) => ValueListenableBuilder(
              valueListenable: _state,
              builder: (context, state, _) => PaywallView(
                state: state,
                onSelect: (plan) => _state.value = state.selecting(plan),
                onPurchase: () {},
                onRestore: () {},
                onRetry: () {},
                onOpenLink: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        [
          for (final look in [CardsLook, CompareLook, TrialLook])
            _shown(find.byType(look)).evaluate().length,
        ],
        [0, 0, 0],
        reason: 'While the plans load, the paywall of an app that asks for '
            'another look than cards shows none of the looks.',
      );
      expect(
        _shown(find.byType(PlanSkeleton)),
        findsNWidgets(2),
        reason: 'While the plans load, grey cards are in their place.',
      );

      for (final language in languages) {
        await useLanguage(tester, language);
        await _expectCompare(tester, 'In $language');
        await _expectTrial(tester, 'In $language');
      }
      for (final look in PaywallLook.values) {
        await _show(tester, _stateOf(look, _two));
        _expectPricesOfStore(
          tester,
          // The look trial shows the plan with the trial alone at first.
          {r'$29.99', if (look != PaywallLook.trial) r'$4.99'},
          when: 'In the look ${look.name}',
        );
      }

      // From which width and up to which text size two plans are tiles.
      for (final (width, scale, tiles) in [
        (360.0, 1.0, 1),
        (360.0, 1.5, 1),
        (359.0, 1.0, 0),
        (360.0, 1.6, 0),
      ]) {
        _usePhone(tester, Size(width, 1600), scale: scale);
        await _show(tester, _stateOf(PaywallLook.compare, _two));
        expect(
          (
            _shown(find.byType(PlanTiles)).evaluate().length,
            _shown(planCards).evaluate().length,
          ),
          (tiles, 2 - 2 * tiles),
          reason: 'On a phone $width wide with the text at $scale times its '
              'size, two plans are ${tiles == 1 ? 'tiles' : 'cards'}.',
        );
      }
      semantics.dispose();

      for (final (size, scale) in [
        (const Size(320, 480), 3.0),
        (const Size(320, 568), 1.0),
        (const Size(360, 640), 1.5),
      ]) {
        _usePhone(tester, size, scale: scale);
        for (final brightness in Brightness.values) {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          for (final language in languages) {
            await useLanguage(tester, language);
            final where = 'On a phone of ${size.width} by ${size.height} with '
                'the text at $scale times its size, in $language, '
                '${brightness.name}';
            await _show(tester, _stateOf(PaywallLook.compare, _two));
            await _expectFits(tester, CompareLook, '$where, compare');
            expect(
              MediaQuery.textScalerOf(
                tester.element(_text('benefitAll')),
              ).scale(10),
              lessThanOrEqualTo(15),
              reason: '$where, the texts of the table grow only by half, since '
                  'its columns are narrow.',
            );
            await _show(tester, _stateOf(PaywallLook.trial, _two));
            await _expectFits(tester, TrialLook, '$where, trial');
            // The plan without a trial, whose words are others.
            _state.value = _state.value.selecting(monthlyOfTests);
            await _expectFits(tester, TrialLook, '$where, without a trial');
          }
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
