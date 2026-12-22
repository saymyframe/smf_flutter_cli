// A test that continuous integration runs in the apps with the onboarding
// module: what a screen reader says when the page of the onboarding changes.
// The marks below the pages say in words which page the user sees, its title
// and its place among the pages, in each language of the app. They are a live
// region, which a screen reader reads aloud once their text changes, so a
// user whose focus stays on Next hears that another page shows, and which.
// They say each page once: from the tap on Next on, and once a swipe turned
// the pages past half of the way. They are no live region until the pages
// first turn, since the screen reader reads the screen that opens anyway.
// The screen neither moves the focus of the screen reader nor sends it an
// announcement of its own, which Android would say on top of it. The test
// starts the app once, since the start-up of an app may not run twice, and
// each expectation gives its reason.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_pages.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_screen.dart';

import '../onboarding_mocks.dart';
import 'app.dart';
import 'texts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The app starts as its first launch finds it: the mocks of the module
  // do not finish the onboarding for the tests of this file.
  onboardingIsUnderTest = true;

  final onboarding = find.byType(OnboardingScreen);
  final pages = find.descendant(
    of: onboarding,
    matching: find.byType(PageView),
  );
  final button = find.descendant(
    of: onboarding,
    matching: find.byType(FilledButton),
  );

  /// The labels of the nodes of the app that are live regions, or, with
  /// [live] false, of those that say the place of a page in [language].
  List<String> said(WidgetTester tester, String language, {bool live = true}) {
    final before = onboardingTexts[language]!['place']!.split('#page').first;
    final labels = <String>[];
    void visit(SemanticsNode node) {
      final data = node.getSemanticsData();
      final says = live
          ? data.flagsCollection.isLiveRegion
          : data.label.split('\n').last.startsWith(before);
      if (says) labels.add(data.label);
      node.visitChildren((child) {
        visit(child);
        return true;
      });
    }

    visit(tester.getSemantics(onboarding).owner!.rootSemanticsNode!);
    return labels;
  }

  /// How many pages the onboarding has.
  int count(WidgetTester tester) =>
      tester.widget<PageView>(pages).childrenDelegate.estimatedChildCount!;

  /// The title of the page that the user sees: what is its header.
  String titleShown(WidgetTester tester) => tester
      .widget<OnboardingWords>(
        find
            .descendant(
              of: find.descendant(
                of: pages,
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is Semantics &&
                      (widget.properties.header ?? false),
                ),
              ),
              matching: find.byType(OnboardingWords),
            )
            .hitTestable()
            .first,
      )
      .text;

  /// What a screen reader says of the page at the index [page], which the
  /// user sees, in [language].
  String ofPage(WidgetTester tester, int page, String language) {
    final place = onboardingTexts[language]!['place']!
        .replaceAll('#page', '${page + 1}')
        .replaceAll('#count', '${count(tester)}');
    return '${titleShown(tester)}\n$place';
  }

  /// What a screen reader says in [language] while frames of two seconds go
  /// by: the text of the marks, each once it is another than the one before,
  /// [before] first, and only if the marks are a live region in the frame
  /// that changes it. Android says nothing of a text that changed before its
  /// element became a live region.
  Future<List<String>> heardFrom(
    WidgetTester tester,
    String language, {
    required List<String> before,
  }) async {
    final heard = <String>[];
    var last = before;
    for (var frame = 0; frame < 125; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      final now = said(tester, language, live: false);
      if (now.join() != last.join()) heard.addAll(said(tester, language));
      last = now;
    }
    return heard;
  }

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
    'a screen reader says each page once when it shows, with its title and '
    'its place among the pages, in the language of the app, and keeps its '
    'focus',
    (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final semantics = tester.ensureSemantics();
      final languages = onboardingTexts.keys.toList();
      tester.platformDispatcher.localesTestValue = [Locale(languages.first)];
      final events = <Object?>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(
        SystemChannels.accessibility,
        (message) async {
          if (message case {'type': 'announce' || 'focus'}) events.add(message);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
          SystemChannels.accessibility,
          null,
        ),
      );
      await startApp(tester);

      for (final (round, language) in languages.indexed) {
        tester.platformDispatcher.localesTestValue = [Locale(language)];
        await tester.pumpAndSettle();
        if (round > 0) {
          await tester.fling(pages, const Offset(300, 0), 1000);
          await tester.pumpAndSettle();
        }
        expect(
          said(tester, language, live: false),
          [ofPage(tester, 0, language)],
          reason: 'The marks of the pages say the title of the first page and '
              'its place, in $language.',
        );
        if (round == 0) {
          expect(
            said(tester, language),
            isEmpty,
            reason: 'A screen that opens says nothing on its own: the screen '
                'reader reads it anyway.',
          );
        }

        // Next, with the focus of the screen reader on it.
        await tester.tap(button);
        final next = await heardFrom(
          tester,
          language,
          before: said(tester, language, live: false),
        );
        expect(
          next,
          [ofPage(tester, 1, language)],
          reason: 'After Next, a screen reader says the title of the page '
              'that shows and its place, once, in $language.',
        );

        // A swipe back and one on.
        for (final (to, offset) in [(0, 300.0), (1, -300.0)]) {
          final before = said(tester, language, live: false);
          await tester.fling(pages, Offset(offset, 0), 1000);
          expect(
            await heardFrom(tester, language, before: before),
            [ofPage(tester, to, language)],
            reason: 'After a swipe, a screen reader says the page that shows, '
                'once, in $language.',
          );
        }
      }

      // At once in an app that asks for less motion.
      final language = languages.last;
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pumpAndSettle();
      final before = said(tester, language, live: false);
      await tester.tap(button);
      expect(
        await heardFrom(tester, language, before: before),
        [ofPage(tester, 2, language)],
        reason: 'In an app that asks for less motion, a screen reader says '
            'the page that Next shows once too.',
      );

      expect(
        events,
        isEmpty,
        reason: 'The onboarding neither moves the focus of the screen reader '
            'nor sends it an announcement of its own, which would come on '
            'top of what the marks say.',
      );
      semantics.dispose();
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
