// A test that continuous integration runs in the apps with the paywall
// module: the looks `compare` and `trial` of the paywall, whichever look the
// app asks for. The app of the test asks for `cards`, the look of the other
// tests of the paywall. So this test builds PaywallView itself, which draws
// every look, over the state that a test gives it.
//
// The look `compare` has a row for each benefit, which tells a screen reader
// at once what the user has without premium access and with it. Two plans are
// tiles of one height side by side, which show what they tell a screen reader.
// Three plans, one plan, a narrow phone, a large text and a price that does not
// fit a tile have a card for each plan instead. In the light and in the dark
// theme of the app, each text and each icon that tells something stands out
// from what is behind it.
//
// The look `trial` tells how the free trial of the selected plan goes, with
// the price that the store gives, and shows that plan alone until the user
// asks for all plans. Once the user selects a plan without a trial, the
// headline and the steps give way together to what premium access gives, and
// come back with the plan that has the trial. The cards of the plans stay where
// they are meanwhile, and a look that is built anew over another plan than the
// one that it starts with shows all plans. Every price on the paywall is one
// that the store gave.
//
// While the plans that decide the look load, a screen reader hears the name of
// premium access. The look then starts at its top, also on a small phone whose
// user scrolled to the button that tries again.
//
// Both looks fit a phone of 320 by 568, and one of 320 by 480 with the text at
// three times its size, in each language of the app, in the light and in the
// dark theme of the device: nothing overflows, no word breaks, the title of a
// step is no smaller than its text and no larger than the headline, and the
// paywall scrolls to its links, which have a dot between two of one line and
// nowhere else. A wide place has a line with links side by side.
//
// The test starts the app once, since the start-up of an app may not run
// twice, and each expectation gives its reason.
import 'dart:async';
import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

/// A monthly plan with three free days.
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

/// The plans of [_two] with other prices, as a store gives them.
List<Plan> _twoFor(String yearly, String monthly) => [
      for (final (plan, price) in [
        (yearlyOfTests, yearly),
        (monthlyOfTests, monthly),
      ])
        Plan(
          id: plan.id,
          title: plan.title,
          price: price,
          amount: plan.amount,
          currencyCode: plan.currencyCode,
          period: plan.period,
          introOffer: plan.introOffer,
        ),
    ];

/// The paywall that the test shows.
final Finder _view = find.byType(PaywallView).last;

/// What the paywall of the test shows of [matching].
Finder _shown(Finder matching) =>
    find.descendant(of: _view, matching: matching);

/// What the paywall of the test shows of the text of the module with the name
/// [name].
Finder _text(String name) => _shown(text(name));

/// How often the paywall of the test shows [words] to the user, without what
/// only keeps the room of a text.
int _seen(String words) =>
    _shown(find.text(words)).hitTestable().evaluate().length;

/// How often a screen reader hears [words] on the paywall of the test, also
/// among other words.
int _heard(String words) =>
    _shown(find.bySemanticsLabel(RegExp(RegExp.escape(words))))
        .evaluate()
        .length;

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
    tester.getSemantics(_text('headline')).headingLevel,
    1,
    reason: '$when, TalkBack announces the headline as a heading only by its '
        'level.',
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

  expect(
    [_seen(texts['columnFree']!), _seen(texts['premium']!)],
    [1, 1],
    reason: '$when, the table names its two columns.',
  );
  expect(
    [
      for (final icon in tester.widgetList<Icon>(
        _shown(
          find.descendant(
            of: find.byType(CompareLook),
            matching: find.byType(Icon),
          ),
        ),
      ))
        icon.icon,
    ],
    [
      Icons.check_rounded,
      Icons.check_rounded,
      for (final _ in _benefits) ...[Icons.remove_rounded, Icons.check_rounded],
      Icons.check_circle_rounded,
      Icons.circle_outlined,
    ],
    reason: '$when, each row shows a check or a dash without premium access '
        'and a check with it, and the selected tile has the check.',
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
  final words = find.descendant(
    of: _shown(find.byType(PlanTiles)),
    matching: find.byType(Text),
  );
  expect(
    [for (final text in tester.widgetList<Text>(words)) text.data],
    [
      texts['planYearly'],
      r'$29.99',
      texts['perYear'],
      texts['bestValue'],
      '${texts['oneWeek']} ${texts['free']}',
      texts['planMonthly'],
      r'$4.99',
      texts['perMonth'],
    ],
    reason: '$when, a tile shows the name of its plan, the price with its '
        'period, the best value and the free trial.',
  );
  for (var index = 0; index < words.evaluate().length; index++) {
    final rect = tester.getRect(words.at(index));
    final tile = index < 5 ? yearly : monthly;
    expect(
      tile.contains(rect.topLeft) && tile.contains(rect.bottomRight),
      isTrue,
      reason: '$when, the box of a tile is around its words.',
    );
  }
  expect(
    _shown(find.bySemanticsLabel(texts['planYearly']!)),
    findsNothing,
    reason: '$when, a screen reader reads a tile once, and not its words '
        'again.',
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
        hasCheckedState: true,
        isChecked: selected,
        isInMutuallyExclusiveGroup: true,
      ),
      reason: '$when, a screen reader reads a tile as one button of a group '
          'of which one is checked.',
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
  expect(
    tester.getSemantics(_text('trialHeadline')).headingLevel,
    1,
    reason: '$when, TalkBack announces the headline as a heading only by its '
        'level.',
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
  final heardAtFirst = _heard(texts['trialToday']!);
  await tester.tap(_text('allPlans'));
  await tester.pumpAndSettle();
  expect(
    (_shown(planCards).evaluate().length, _text('allPlans').evaluate().length),
    (2, 0),
    reason: '$when, the button shows every plan and is gone then.',
  );
  final place = tester.getRect(_shown(planCards).last);
  await tester.tap(_shown(planCards).last);
  await tester.pumpAndSettle();
  expect(
    _state.value.selected,
    monthlyOfTests,
    reason: '$when, a tap on a card selects its plan.',
  );
  expect(
    tester.getRect(_shown(planCards).last),
    place,
    reason: '$when, the card stays under the finger that selected it, so that '
        'a second tap takes no other plan.',
  );
  expect(
    heardAtFirst,
    1,
    reason: '$when, a screen reader hears the steps of the trial.',
  );
  expect(
    [
      for (final words in [for (final name in _ofTrial) texts[name]!, after])
        if (_seen(words) + _heard(words) > 0) words,
    ],
    isEmpty,
    reason: '$when, a plan without a trial leaves no word of one, also for a '
        'screen reader.',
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
      for (final name in [..._ofTrial, 'headline']) _seen(texts[name]!),
    ],
    [1, 1, 1, 1, 1, 0],
    reason: '$when, the plan with the trial brings its steps back.',
  );
  expect(
    _shown(planCards),
    findsNWidgets(2),
    reason: '$when, all plans stay in sight.',
  );

  // Another plan with a trial, before the one that the look starts with.
  const both = [_monthlyWithTrial, yearlyOfTests];
  final monthlyAfter = '${texts['trialAfter']} ${texts['threeDays']}';
  final monthlyStarts =
      '${texts['trialStarts']}: ${_priceOf(r'$4.99', 'perMonth')}.';
  List<int> steps() => [
        for (final words in [after, starts, monthlyAfter, monthlyStarts])
          _seen(words),
      ];
  await _show(tester, _stateOf(PaywallLook.cards, both));
  await _show(tester, _stateOf(PaywallLook.trial, both));
  expect(
    [...steps(), _seen(texts['bestValue']!)],
    [1, 1, 0, 0, 1],
    reason: '$when, the steps have the length and the price of the selected '
        'plan, whichever plan is first, and its card says that it is the best '
        'value of all plans.',
  );
  await tester.tap(_text('allPlans'));
  await tester.pump();
  expect(
    [
      for (final button in _shown(find.byType(PlanButton)).evaluate())
        (tester
                .widget<DecoratedBox>(
                  find
                      .descendant(
                        of: find.byWidget(button.widget),
                        matching: find.byType(DecoratedBox),
                      )
                      .first,
                )
                .decoration as BoxDecoration)
            .border!
            .top
            .width,
    ],
    [1, 2],
    reason: '$when, a card that comes in above the selected one never looks '
        'selected.',
  );
  await tester.pumpAndSettle();
  await tester.tap(_shown(planCards).first);
  await tester.pumpAndSettle();
  expect(
    steps(),
    [0, 0, 1, 1],
    reason: '$when, the steps follow the plan that the user selects.',
  );

  // A look that is built anew, as when the user opens the paywall again
  // while the one before leaves.
  for (final (plans, selected) in [
    (_two, monthlyOfTests),
    (both, _monthlyWithTrial),
  ]) {
    await _show(tester, _stateOf(PaywallLook.cards, plans));
    await _show(
      tester,
      PaywallState(look: PaywallLook.trial, plans: plans, selected: selected),
    );
    expect(
      (_shown(planCards).evaluate().length, _seen(texts['allPlans']!)),
      (2, 0),
      reason: '$when, over ${selected.id}, which the user selected among all '
          'plans, the look shows all plans, so that the plan that it starts '
          'with is not hidden.',
    );
  }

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

/// How much two colours differ in brightness, from 1 for the same one to 21
/// for black and white, as the accessibility guidelines of the web define
/// it.
double _contrast(Color one, Color other) {
  final a = one.computeLuminance() + 0.05;
  final b = other.computeLuminance() + 0.05;
  return a > b ? a / b : b / a;
}

/// Checks that each text and each icon of the look `compare` stands out from
/// what is behind it by the contrasts that the accessibility guidelines of the
/// web (WCAG) ask of a text and of an icon that tells something. What is behind
/// one is what the screen shows right beside it.
Future<void> _expectStandsOut(WidgetTester tester, String when) async {
  final view = tester.binding.renderViews.single;
  final bounds = view.paintBounds;
  late final ByteData pixels;
  await tester.runAsync(() async {
    final image = await (view.debugLayer! as OffsetLayer).toImage(bounds);
    pixels = (await image.toByteData())!;
    image.dispose();
  });
  Color beside(Rect rect) {
    final (x, y) = (rect.left.floor() - 2, rect.center.dy.floor());
    final at = 4 * (y * bounds.width.toInt() + x);
    return Color.fromARGB(
      pixels.getUint8(at + 3),
      pixels.getUint8(at),
      pixels.getUint8(at + 1),
      pixels.getUint8(at + 2),
    );
  }

  Finder inLook(Finder matching) => _shown(
        find.descendant(of: find.byType(CompareLook), matching: matching),
      );
  final words = inLook(find.byType(Text));
  // The empty ring of a plan that is not selected tells nothing: the selected
  // plan has a check instead.
  final icons = inLook(
    find.byWidgetPredicate(
      (widget) => widget is Icon && widget.icon != Icons.circle_outlined,
    ),
  );
  expect(
    (words.evaluate().length, icons.evaluate().length),
    (15, 9),
    reason: '$when, the look shows its headline, its table and two tiles.',
  );
  for (final (found, contrast) in [(words, 4.5), (icons, 3.0)]) {
    for (var index = 0; index < found.evaluate().length; index++) {
      final part = found.at(index);
      final widget = tester.widget(part);
      final what = widget is Text
          ? 'the text "${widget.data}"'
          : 'the icon "${(widget as Icon).semanticLabel ?? 'selected'}"';
      // An icon draws its symbol as a text, in the middle of its place.
      final drawn = find.descendant(
        of: part,
        matching: find.byType(RichText),
      );
      final color = tester.widget<RichText>(drawn).text.style!.color!;
      expect(color.a, 1, reason: '$when, $what is not transparent.');
      expect(
        _contrast(color, beside(tester.getRect(drawn))),
        greaterThanOrEqualTo(contrast),
        reason: '$when, $what stands out from what is behind it.',
      );
    }
  }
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
  expectDotsBetweenLinks(tester, _shown(find.byType(PaywallLink)), when: when);
}

/// Checks that the title of each step of the look `trial` is as large as its
/// text at least, and as the headline at most. [when] names the phone.
void _expectTitlesOfSteps(WidgetTester tester, String when) {
  RenderParagraph drawn(String words) => tester.renderObject<RenderParagraph>(
        find.descendant(
          of: _shown(find.text(words)),
          matching: find.byType(RichText),
          matchRoot: true,
        ),
      );
  double sizeOf(String words) {
    final paragraph = drawn(words);
    return paragraph.textScaler.scale(paragraph.text.style!.fontSize!);
  }

  // The headline with the text size of the device, before a long word makes it
  // smaller: the wide letters of the font of a test do so in some languages
  // where those of a device do not.
  final headline = drawn(texts['trialHeadline']!).textScaler.scale(
        Theme.of(tester.element(_text('trialHeadline')))
            .textTheme
            .headlineMedium!
            .fontSize!,
      );
  for (final (title, words) in [
    (texts['trialToday']!, texts['trialTodayText']!),
    (texts['trialUntil']!, texts['trialUntilText']!),
    (
      '${texts['trialAfter']} ${texts['oneWeek']}',
      '${texts['trialStarts']}: ${_priceOf(r'$29.99', 'perYear')}.',
    ),
  ]) {
    expect(
      sizeOf(title),
      greaterThanOrEqualTo(sizeOf(words)),
      reason: '$when, the title "$title" of a step is no smaller than the '
          'text of the step.',
    );
    expect(
      sizeOf(title),
      lessThanOrEqualTo(headline),
      reason: '$when, the title "$title" of a step is no larger than the '
          'headline above the steps.',
    );
  }
}

/// Checks that the look [look] starts at its top on a small phone whose user
/// scrolled to the button that tries again.
Future<void> _expectStartsAtTop(WidgetTester tester, PaywallLook look) async {
  await _show(
    tester,
    const PaywallState(
      look: null,
      loadFailure: PurchasesFailure(PurchasesFailureReason.network),
    ),
  );
  final scrollable = _shown(find.byType(Scrollable)).first;
  await tester.scrollUntilVisible(
    _text('tryAgain').hitTestable(),
    100,
    scrollable: scrollable,
  );
  await tester.pumpAndSettle();
  final position = tester.state<ScrollableState>(scrollable).position;
  expect(
    position.pixels,
    greaterThan(0),
    reason: 'On a small phone, the button that tries again is below the '
        'screen.',
  );
  await _show(tester, _stateOf(null));
  await _show(tester, _stateOf(look, _two));
  expect(
    position.pixels,
    0,
    reason: 'After Try again, the look ${look.name} starts with its headline, '
        'and not where the user scrolled to before.',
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
      final name = _shown(find.bySemanticsLabel(texts['premium']!));
      expect(
        name,
        findsOneWidget,
        reason: 'While the plans load, a screen reader hears what the screen '
            'is about.',
      );
      expect(
        tester.getSemantics(name),
        isSemantics(label: texts['premium'], isHeader: true),
        reason: 'While the plans load, a screen reader hears what the screen '
            'is about as a header.',
      );
      expect(
        tester.getSemantics(name).headingLevel,
        1,
        reason: 'While the plans load, TalkBack announces what the screen is '
            'about as a heading only by its level.',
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

      // In an app whose theme has a dark mode, the device asks for it. The
      // free trial is on the selected tile, and then on the other one.
      for (final brightness in Brightness.values) {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        for (final plan in _two) {
          await _show(
            tester,
            _stateOf(PaywallLook.compare, _two).selecting(plan),
          );
          await _expectStandsOut(
            tester,
            'In the ${brightness.name} theme, with the ${plan.id} plan '
            'selected',
          );
        }
      }
      tester.platformDispatcher.clearPlatformBrightnessTestValue();

      // From which width, up to which text size and with which prices two
      // plans are tiles. The letters of the font of a test are as wide as
      // they are high, unless the theme of the app has a font of its own, so
      // the prices are far from the width of a tile.
      for (final (width, scale, yearly, monthly, tiles) in [
        (360.0, 1.0, r'$3', r'$1', 1),
        (360.0, 1.5, r'$3', r'$1', 1),
        (359.0, 1.0, r'$3', r'$1', 0),
        (360.0, 1.6, r'$3', r'$1', 0),
        (360.0, 1.3, 'UAH\u00A01\u00A0299,00', r'$1', 0),
        (360.0, 1.5, r'$3', 'Rp\u00A01.299.000', 0),
      ]) {
        _usePhone(tester, Size(width, 1600), scale: scale);
        await _show(
          tester,
          _stateOf(PaywallLook.compare, _twoFor(yearly, monthly)),
        );
        final when = 'On a phone $width wide with the text at $scale times its '
            'size and the prices $yearly and $monthly';
        expect(
          (
            _shown(find.byType(PlanTiles)).evaluate().length,
            _shown(planCards).evaluate().length,
          ),
          (tiles, 2 - 2 * tiles),
          reason: '$when, two plans are ${tiles == 1 ? 'tiles' : 'cards'}: '
              'no price gets smaller for a tile.',
        );
      }
      semantics.dispose();
      _usePhone(tester, const Size(320, 480));
      for (final look in [PaywallLook.compare, PaywallLook.trial]) {
        await _expectStartsAtTop(tester, look);
      }

      // A place so wide that links are side by side whatever the font of the
      // test: on the small phones below, each may have a line of its own.
      _usePhone(tester, const Size(600, 900));
      await useLanguage(tester, languages.first);
      await _show(tester, _stateOf(PaywallLook.trial, _two));
      final links = _shown(find.byType(PaywallLink));
      expect(
        tester.getCenter(links.at(1)).dy,
        tester.getCenter(links.at(0)).dy,
        reason: 'In a wide place, the first two links are on one line.',
      );
      expectDotsBetweenLinks(tester, links, when: 'In a wide place');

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
            _expectTitlesOfSteps(tester, where);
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
