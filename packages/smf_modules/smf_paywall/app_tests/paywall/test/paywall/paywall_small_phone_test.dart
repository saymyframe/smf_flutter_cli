// A test that continuous integration runs in the apps with the paywall
// module: the paywall on a phone of 320 by 480 with insets and the text at
// three times its size, in each language of the app, in the light and in
// the dark theme of the device, with a service of purchases of the test
// (ScriptedPurchases).
//
// Nothing overflows. The close button is in sight without a scroll and once
// the paywall scrolled to its links, which end above the inset at the
// bottom. The letters of the cell of the app keep their size, since the cell
// is a picture, a price grows only by half and is the largest text of its
// plan, and the price below the button stays on one line with what follows
// it. A screen reader reads the name of the app with Premium as a header,
// each plan as one button of a group of which one is checked, with its name,
// its price, its intro offer and its badge, and a failure as a live region.
// In an app that asks for less motion, the first frames of the paywall show
// every part in its place, the plans too.
//
// The phone is that small only while the paywall is the only screen that
// the app has built, so the test shows it in place of the stack, as the
// router does for the flow of its guard, and pushes a second paywall over
// it for the close button. The test starts the app once, since the start-up
// of an app may not run twice, and each expectation gives its reason.
//
// Two more tests show the card of a plan alone, without the app. The price
// and what follows it are on one line, or below each other where the card has
// no room for both, and no word of them breaks. A screen reader hears which
// plan is selected in the words of its platform.
//
// And two more show the links on their own, whose dots are only between two
// links of one line, and a step of the look `trial`, whose text is never larger
// than its title.
import 'dart:async';
import 'dart:ui' show CheckedState;

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/purchases/app_purchases.dart';
import 'package:{{app_name}}/core/router/navigation.dart';
import 'package:{{app_name}}/features/paywall/paywall_card.dart';
import 'package:{{app_name}}/features/paywall/paywall_look_trial.dart';
import 'package:{{app_name}}/features/paywall/paywall_plans.dart';
import 'package:{{app_name}}/features/paywall/paywall_screen.dart';
import 'package:{{app_name}}/features/paywall/paywall_texts.dart';
import 'package:{{app_name}}/features/paywall/paywall_widgets.dart';

import '../paywall_mocks.dart';
import 'of_app.dart';
import 'paywall.dart';

/// The insets of the small phone, in logical pixels.
const _top = 24.0;
const _bottom = 20.0;

/// Gives the app the small phone with the text at three times its size.
void _useSmallPhone(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(320, 480)
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: _top, bottom: _bottom);
  tester.platformDispatcher.textScaleFactorTestValue = 3;
}

/// The texts of the paywall on top, the last one that the app built.
Finder _inPaywall(Finder matching) =>
    find.descendant(of: find.byType(PaywallScreen).last, matching: matching);

/// The largest size at which [paragraph] draws a text, with the text size of
/// the device.
double _largestSizeOf(RenderParagraph paragraph) {
  var largest = 0.0;
  void visit(InlineSpan span, double? inherited) {
    if (span is! TextSpan) return;
    final size = span.style?.fontSize ?? inherited;
    if (span.text != null && size != null) {
      final shown = paragraph.textScaler.scale(size);
      if (shown > largest) largest = shown;
    }
    for (final child in span.children ?? const <InlineSpan>[]) {
      visit(child, size);
    }
  }

  visit(paragraph.text, null);
  return largest;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  WidgetController.hitTestWarningShouldBeFatal = true;
  paywallIsUnderTest = true;

  testWidgets(
    'the paywall fits a small phone with a large text size in each language '
    'and theme, scrolls to its links, keeps the letters of its cell, and '
    'tells a screen reader its header, its plans and a failure',
    (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      useTallPhone(tester);
      final languages = paywallTexts.keys.toList();
      await useLanguage(tester, languages.first);
      await startApp(tester);
      final semantics = tester.ensureSemantics();
      final service = ScriptedPurchases();
      await startPurchases(tester, service);
      // The paywall alone, as the router shows the flow of its guard.
      navigatorOf(tester).go(const PaywallPaywallLocation());
      await tester.pumpAndSettle();
      // A second paywall over it, which has the close button.
      final root = tester.state<NavigatorState>(find.byType(Navigator).first);
      unawaited(
        root.push<void>(
          MaterialPageRoute(builder: (context) => const PaywallScreen()),
        ),
      );
      await tester.pumpAndSettle();
      _useSmallPhone(tester);
      await tester.pumpAndSettle();

      for (final brightness in Brightness.values) {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        for (final language in languages) {
          await useLanguage(tester, language);
          final when = 'On a small phone, in $language, ${brightness.name}';
          final scrollable = _inPaywall(find.byType(Scrollable)).first;
          await tester.drag(scrollable, const Offset(0, 2000));
          await tester.pumpAndSettle();
          expect(
            _inPaywall(find.byTooltip(texts['close']!)).hitTestable(),
            findsOneWidget,
            reason: '$when, the close button is in sight without a scroll.',
          );
          await tester.scrollUntilVisible(
            _inPaywall(link('restore')),
            200,
            scrollable: scrollable,
          );
          await tester.drag(scrollable, const Offset(0, -2000));
          await tester.pumpAndSettle();
          final restore = tester.getRect(_inPaywall(link('restore')));
          expect(
            restore.bottom,
            lessThanOrEqualTo(480 - _bottom),
            reason: '$when, the paywall scrolls to its links, which end '
                'above the inset at the bottom.',
          );
          expect(
            _inPaywall(find.byTooltip(texts['close']!)).hitTestable(),
            findsOneWidget,
            reason: '$when, the close button stays in sight once the paywall '
                'scrolled to its end.',
          );
          // The price and what follows it stay on one line.
          final afterOffer =
              '${texts['oneWeek']} ${texts['free']}, ${texts['then']} '
              r'$29.99'
              '\u00A0${texts['perYear']!.replaceAll(' ', '\u00A0')}';
          await tester.scrollUntilVisible(
            _inPaywall(find.text(afterOffer)),
            100,
            scrollable: scrollable,
          );
          for (final text in [
            afterOffer,
            texts['startTrial']!,
            texts['planYearly']!,
            texts['benefitNew']!,
          ]) {
            expectWholeWords(
              tester,
              _inPaywall(find.text(text)).first,
              text,
              when: when,
            );
          }
          await tester.scrollUntilVisible(
            _inPaywall(planCards).first,
            100,
            scrollable: scrollable,
          );
          final card = _inPaywall(planCards).first;
          final nameText = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.descendant(
                of: card,
                matching: find.text(texts['planYearly']!),
              ),
              matching: find.byType(RichText),
              matchRoot: true,
            ),
          );
          expect(
            nameText.textScaler.scale(10),
            lessThanOrEqualTo(15),
            reason: '$when, the name of a plan grows only by half, as its '
                'price does, so that it is never larger than the price.',
          );
          final name = _largestSizeOf(nameText);
          final price = _largestSizeOf(
            tester.renderObject<RenderParagraph>(
              find
                  .descendant(
                    of: card,
                    matching: find.textContaining(
                      r'$29.99',
                      findRichText: true,
                    ),
                  )
                  .first,
            ),
          );
          expect(
            name,
            lessThanOrEqualTo(price),
            reason: '$when, the price of a plan is its largest text: the name '
                'is $name, the price $price.',
          );
          final scale = MediaQuery.textScalerOf(
            tester.element(
              _inPaywall(
                find.textContaining(r'$29.99', findRichText: true),
              ).first,
            ),
          ).scale(10);
          expect(
            scale,
            lessThanOrEqualTo(15),
            reason: '$when, a price grows only by half.',
          );
        }
      }

      // The letters of the cell keep their size.
      final cell = find.descendant(
        of: _inPaywall(find.byType(PremiumCard)),
        matching: find.byWidgetPredicate(
          (widget) => widget is Text && (widget.style?.fontSize ?? 0) > 30,
        ),
      );
      expect(cell, findsOneWidget);
      expect(
        MediaQuery.textScalerOf(tester.element(cell)),
        TextScaler.noScaling,
        reason: 'The letters of the cell of the app are a picture, and keep '
            'their size at a large text size.',
      );

      // What a screen reader reads.
      final scrollable = _inPaywall(find.byType(Scrollable)).first;
      await tester.drag(scrollable, const Offset(0, 2000));
      await tester.pumpAndSettle();
      final name = tester.getSemantics(
        _inPaywall(
          find.bySemanticsLabel(RegExp(RegExp.escape(texts['premium']!))),
        ).first,
      );
      expect(
        name,
        isSemantics(isHeader: true),
        reason: 'A screen reader reads the name of the app with Premium as '
            'a header.',
      );
      expect(
        name.headingLevel,
        1,
        reason: 'The name of the app with Premium is the heading of the '
            'paywall, which TalkBack announces only by its level.',
      );
      await tester.scrollUntilVisible(
        _inPaywall(planCards).first,
        100,
        scrollable: scrollable,
      );
      expect(
        tester.getSemantics(_inPaywall(planCards).first),
        isSemantics(
          label: '${texts['planYearly']}, '
              r'$29.99'
              ' ${texts['perYear']}, ${texts['oneWeek']} ${texts['free']}, '
              '${texts['bestValue']}',
          isButton: true,
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
        ),
        reason: 'A screen reader reads a plan as one button of a group of '
            'which one is checked.',
      );
      service.failure = const PurchasesFailure(PurchasesFailureReason.network);
      await tester.scrollUntilVisible(
        _inPaywall(purchaseButton),
        100,
        scrollable: scrollable,
      );
      await tester.tap(_inPaywall(purchaseButton));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(
          _inPaywall(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  (widget.properties.liveRegion ?? false),
              description: 'the live region of the message',
            ),
          ),
        ),
        isSemantics(isLiveRegion: true),
        reason: 'A screen reader announces a failure when it appears.',
      );
      service.failure = null;
      semantics.dispose();

      // Less motion: the first frame has every part in its place.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      unawaited(
        root.push<void>(
          PageRouteBuilder<void>(
            transitionDuration: Duration.zero,
            pageBuilder: (context, _, _) => const PaywallScreen(),
          ),
        ),
      );
      // The first frames, in which the plans come in.
      for (var frame = 0; frame < 3; frame++) {
        await tester.pump();
      }
      expect(_inPaywall(planCards), findsNWidgets(3));
      expect(
        [
          for (final opacity in tester.widgetList<Opacity>(
            _inPaywall(find.byType(Opacity)),
          ))
            opacity.opacity,
          for (final fade in tester.widgetList<FadeTransition>(
            _inPaywall(find.byType(FadeTransition)),
          ))
            fade.opacity.value,
        ].where((opacity) => opacity < 1),
        isEmpty,
        reason: 'In an app that asks for less motion, the first frame of the '
            'paywall shows every part in its place.',
      );
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      await tester.pumpAndSettle();
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  testWidgets(
    'a price and what follows it keep their words whole, on one line where it '
    'has room for both',
    (tester) async {
      const price = 'UAH\u00A0199,00';
      const suffix = '/ month';
      Future<void> show(double width) => tester.pumpWidget(
            MaterialApp(
              home: Center(
                child: SizedBox(
                  width: width,
                  child: const PlanCard(
                    words: PlanWords(
                      name: 'Monthly',
                      price: price,
                      suffix: suffix,
                      offer: null,
                      badge: null,
                    ),
                    selected: false,
                    onTap: null,
                  ),
                ),
              ),
            ),
          );

      /// The place on the screen of each line that has a part of [word].
      List<Rect> linesOf(String word) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.textContaining(word, findRichText: true).last,
        );
        final start = paragraph.text.toPlainText().indexOf(word);
        final lines = <double, Rect>{};
        for (final box in paragraph.getBoxesForSelection(
          TextSelection(baseOffset: start, extentOffset: start + word.length),
        )) {
          final rect = box.toRect();
          final line = lines[rect.bottom] ?? rect;
          lines[rect.bottom] = line.expandToInclude(rect);
        }
        return [
          for (final rect in lines.values)
            rect.shift(paragraph.localToGlobal(Offset.zero)),
        ];
      }

      // The letters of the font of a test are as wide as they are high, so
      // the widths are far from those at which the line changes.
      final heights = <double>[];
      for (final (width, oneLine) in [
        (450.0, true),
        // The line ends inside the last word.
        (380.0, false),
        // The line ends inside the price.
        (280.0, false),
      ]) {
        await show(width);
        final when = 'On a card $width wide';
        for (final word in [price, '/', 'month']) {
          expect(
            linesOf(word),
            hasLength(1),
            reason: '$when, "$word" is on one line.',
          );
        }
        final (priceAt, slashAt, monthAt) = (
          linesOf(price).single,
          linesOf('/').single,
          linesOf('month').single,
        );
        expect(
          (slashAt.bottom, slashAt.right < monthAt.left),
          (monthAt.bottom, true),
          reason: '$when, what follows the price stays together.',
        );
        expect(
          (monthAt.top >= priceAt.bottom, monthAt.left > priceAt.right),
          (!oneLine, oneLine),
          reason: '$when, what follows the price is '
              '${oneLine ? 'beside' : 'below'} it.',
        );
        heights.add(priceAt.height);
      }
      expect(
        (heights[1], heights[2] < heights[0]),
        (heights[0], true),
        reason: 'The price gets smaller only where it would not fit a line of '
            'its own: $heights.',
      );
    },
  );

  testWidgets(
    'the links have a dot between two of one line and nowhere else, and keep '
    'apart with a large text',
    (tester) async {
      // The letters of the font of a test are as wide as they are high, 14 at
      // the usual size of the text. So the three links are about 114, 86 and
      // 114 wide, and the widths are far from those at which a line changes.
      for (final direction in TextDirection.values) {
        for (final (width, size, scale, lines) in [
          (400.0, 14.0, 1.0, 1),
          (270.0, 14.0, 1.0, 2),
          (170.0, 14.0, 1.0, 3),
          (400.0, 20.0, 1.0, 1),
          (700.0, 14.0, 2.0, 1),
          (400.0, 14.0, 3.0, 3),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(scale),
                ),
                child: Directionality(textDirection: direction, child: child!),
              ),
              // The dot is in the style of the text around the links, and the
              // links are in one of their own.
              theme: ThemeData(
                textTheme: TextTheme(bodyMedium: TextStyle(fontSize: size)),
              ),
              home: Material(
                child: Center(
                  child: SizedBox(
                    width: width,
                    child: PaywallLinks(
                      links: [
                        for (final label in ['Restore', 'Terms', 'Privacy'])
                          PaywallLink(label: label, onPressed: () {}),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          // The app goes over to the style of a new theme in a few frames.
          await tester.pumpAndSettle();
          final when = 'In a place $width wide with a text of $size at $scale '
              'times its size, ${direction.name}';
          final links = find.byType(PaywallLink);
          expect(
            {
              for (var index = 0; index < 3; index++)
                tester.getCenter(links.at(index)).dy,
            },
            hasLength(lines),
            reason: '$when, the links take $lines lines.',
          );
          expectDotsBetweenLinks(tester, links, when: when);
          expect(
            {for (final dot in dotsAmong(tester, links)) dot.height.round()},
            {if (lines < 3) (size * scale).round()},
            reason: '$when, a dot is as large as the text around it, also '
                'where that one changes while the links show.',
          );
          final labels = [
            for (final label in ['Restore', 'Terms', 'Privacy'])
              tester.getRect(find.text(label)),
          ];
          for (var index = 1; index < 3; index++) {
            if (labels[index].top < labels[index - 1].bottom) continue;
            expect(
              labels[index].top - labels[index - 1].bottom,
              greaterThanOrEqualTo(16),
              reason: '$when, a link is apart from the one on the line above.',
            );
          }
        }
      }
    },
  );

  testWidgets(
    'the text of a step of a trial is no larger than its title, whose longest '
    'word makes it smaller',
    (tester) async {
      for (final (title, smaller) in [('Now', false), ('Tomorrow', true)]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Material(
              child: Center(
                // The cell of the step and the space beside it take 60.
                child: SizedBox(
                  width: 140,
                  child: TrialStep(
                    icon: Icons.lock_open_rounded,
                    title: title,
                    text: 'It is on',
                    last: true,
                  ),
                ),
              ),
            ),
          ),
        );
        double sizeOf(String words) =>
            tester.widget<Text>(find.text(words)).style!.fontSize!;
        expect(
          (sizeOf(title) < 14, sizeOf('It is on')),
          (smaller, smaller ? sizeOf(title) : 14),
          reason: 'Below "$title", which is ${sizeOf(title)} large, the text '
              'is as large as it asks and no larger than its title.',
        );
      }
    },
  );

  testWidgets(
    'a screen reader hears which plan is selected in the words of its platform',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              for (final name in ['Yearly', 'Monthly'])
                PlanCard(
                  words: PlanWords(
                    name: name,
                    price: r'$4.99',
                    suffix: null,
                    offer: null,
                    badge: null,
                  ),
                  selected: name == 'Monthly',
                  onTap: () {},
                ),
            ],
          ),
        ),
      );
      final flags = [
        for (var index = 0; index < 2; index++)
          tester.getSemantics(planCards.at(index)).flagsCollection,
      ];
      expect(
        [
          for (final flag in flags)
            (flag.isInMutuallyExclusiveGroup, flag.isChecked),
        ],
        [(true, CheckedState.isFalse), (true, CheckedState.isTrue)],
        reason: 'Each plan is one of a group of which one is checked: Android '
            'takes a plan for one of a group only with a checked state.',
      );
      expect(
        [for (final flag in flags) flag.isSelected.toBoolOrNull()],
        defaultTargetPlatform == TargetPlatform.iOS
            ? [false, true]
            : [null, null],
        reason: 'VoiceOver announces the plan as selected and does not say '
            'that it is checked, and TalkBack, which says that, does not say '
            'both.',
      );
    },
    variant: const TargetPlatformVariant(
      {TargetPlatform.android, TargetPlatform.iOS},
    ),
  );
}
