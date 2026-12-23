// A test that continuous integration runs in the apps with the onboarding
// module: on its first launch, with nothing saved in its preferences, the
// app shows the onboarding in place of the screen that it starts on, which
// it does not build. Next, the button below the pages, shows the page after
// the first, the question of the module with its answers, and goes on from
// there without an answer too: question_test.dart, next to this file, has
// what the answers do. The page after the question is that of the first step
// that the modules of the app add to the onboarding, or the last page in an
// app without such a step. On the page of a step, the button below the pages
// is the action of the step, with its later below it if the step has one,
// and the pages keep their place. On the last page the button is Get started
// and finishes the onboarding: the app saves that in its preferences and
// shows the screen that it starts on, or the fallback screen of the app
// entry in an app that no route can start. Skip, above the pages, does the
// same from the first page and from the page of a step, and is gone from the
// last one. A swipe shows the page before or after, and the marks of the
// pages and the buttons follow the page, also under a finger that goes back
// and forth around the middle between two pages. In an app that asks for less
// motion, Next shows the next page at once. Every page has its texts in each
// language of the app, as the device asks for it, with its title as a header
// for a screen reader, and fits a small phone with a large text size and
// insets in each. The letters and the number in the cell of a page keep to
// the cell there: they are part of a picture, which does not grow with the
// text. The title and the text of each page, the pages of the steps
// included, the answers to the question and the label of each button keep
// their words whole there. The titles grow only by half with the text size
// of the device, and a text whose longest word would not fit is as large as
// that word allows. whole_words.dart, next to this file, has that check, and
// whole_words_test.dart checks it on texts with a hyphen, two spaces, a line
// break, a tab or a no-break space.
//
// The screen only finishes the onboarding: the router of the app, whichever
// module provides it, leaves the screen, as the router role says of the
// guards of the routes. The matrix writes texts.dart next to this file, the
// texts of the module in each language of the app: the languages of the
// localization role of the app, whichever module provides it, or English
// alone in an app without the role. The steps are those of the list that
// the onboarding screen role generates, whichever modules add them, and
// their labels return their texts in the language of the app, which a test
// of that role checks. This test calls the action of no step, which may ask
// for a permission: it goes on from the page of a step with its later, or
// with a swipe. The test starts the app once, since the start-up of an app
// may not run twice, and each expectation gives its reason.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/onboarding/onboarding_steps.dart';
import 'package:{{app_name}}/core/preferences/app_preferences.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_pages.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_screen.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_status.dart';

import '../../integration_test/onboarding/probe.dart';
import '../onboarding_mocks.dart';
import 'app.dart';
import 'start_screen.dart';
import 'texts.dart';
import 'whole_words.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The app starts as its first launch finds it: the mocks of the module
  // do not finish the onboarding for the tests of this file.
  onboardingIsUnderTest = true;

  final onboarding = find.byType(OnboardingScreen);

  /// The texts of the onboarding in the language that the device asks for
  /// (see [useLanguage]), each by its name in the module.
  var texts = onboardingTexts.values.first;

  /// The steps that the onboarding that opened last shows, in their order
  /// (see [openSteps]).
  var steps = <OnboardingStep>[];

  /// Takes the steps that the onboarding that just opened shows: those of
  /// the list of the steps of the app whose showIf kept them, which the
  /// onboarding asked when it opened. No action of a step has run since, so
  /// showIf answers as it did then.
  void openSteps() => steps = [
        for (final step in appOnboardingSteps)
          if (step.showIf?.call() ?? true) step,
      ];

  /// How many pages the onboarding has: the first page, the question and
  /// the last page of the module, and the page of each step before the last
  /// one.
  int pageCount() => steps.length + 3;

  /// The step on the page at the index [page], or `null` for a page of the
  /// module.
  OnboardingStep? stepAt(int page) =>
      page > 1 && page <= steps.length + 1 ? steps[page - 2] : null;

  /// What the screen of the onboarding shows of [matching].
  Finder shown(Finder matching) =>
      find.descendant(of: onboarding, matching: matching);

  /// The text of the onboarding with the name [name], on its screen.
  Finder text(String name) => shown(find.text(texts[name]!));

  // The buttons of the onboarding, each by its label in that language: Skip
  // above the pages, and the button below them, which is Next and, on the
  // last page, Get started, the text `done` of the module.
  Finder skip() => shown(find.widgetWithText(TextButton, texts['skip']!));
  Finder next() => shown(find.widgetWithText(FilledButton, texts['next']!));
  Finder done() => shown(find.widgetWithText(FilledButton, texts['done']!));

  /// The text buttons that the screen of the onboarding shows: Skip, and the
  /// later of the step whose page the user sees.
  Finder textButtons() => shown(find.byType(TextButton));

  /// The context of the screen of the onboarding, in whose language the
  /// labels of a step return their texts.
  BuildContext screen(WidgetTester tester) => tester.element(onboarding);

  // The buttons of the page of [step], by their labels in the language of
  // the app: its action, the button below the pages, and its later, below
  // that button.
  Finder action(WidgetTester tester, OnboardingStep step) =>
      shown(find.widgetWithText(FilledButton, step.action(screen(tester))));
  Finder later(WidgetTester tester, OnboardingStep step) =>
      shown(find.widgetWithText(TextButton, step.later!(screen(tester))));

  /// The title of the page at the index [page] in the language of the app:
  /// the name of the app on the first page, the question on the second, the
  /// title of a step on its page, and the title of the last page.
  String titleOf(WidgetTester tester, int page) => switch (stepAt(page)) {
        _ when page == 0 => appName,
        _ when page == 1 => texts['heardFrom']!,
        final step? => step.title(screen(tester)),
        null => texts['readyTitle']!,
      };

  /// Has the device ask for [language], a language of the app, which the
  /// app follows while its user chose none.
  Future<void> useLanguage(WidgetTester tester, String language) async {
    tester.platformDispatcher.localesTestValue = [Locale(language)];
    texts = onboardingTexts[language]!;
    await tester.pumpAndSettle();
  }

  /// The code of the language that the screen of the onboarding is in.
  String languageOf(WidgetTester tester) =>
      Localizations.localeOf(tester.element(onboarding)).languageCode;

  /// The titles of the pages of the onboarding that are built: that of the
  /// page that the user sees. A title is what the page has as a header.
  List<String> titles(WidgetTester tester) => [
        for (final title in tester.widgetList<OnboardingWords>(
          find.descendant(
            of: shown(
              find.byWidgetPredicate(
                (widget) =>
                    widget is Semantics && (widget.properties.header ?? false),
              ),
            ),
            matching: find.byType(OnboardingWords),
          ),
        ))
          title.text,
      ];

  /// Checks that a screen reader announces [title], the title of the page
  /// that the user sees, as a header.
  void expectHeader(WidgetTester tester, String title) {
    final node = tester.getSemantics(shown(find.text(title)));
    expect(
      node,
      isSemantics(label: title, isHeader: true),
      reason: 'A screen reader announces the title of a page of the '
          'onboarding as a header: $title.',
    );
    expect(
      node.headingLevel,
      1,
      reason: 'TalkBack announces the title of a page of the onboarding as '
          'a heading only by its level: $title.',
    );
  }

  /// Checks that the screen of the onboarding shows [text], a text of the
  /// page that the user sees, in full: the texts of a page fade only while
  /// the pages turn. A page that has settled keeps them, also once the
  /// device asked for [language] under it, which gives the pages a new
  /// scroll position.
  void expectInFull(WidgetTester tester, Finder text, String language) =>
      expect(
        [
          for (final fade in tester.widgetList<Opacity>(
            find.ancestor(of: text, matching: shown(find.byType(Opacity))),
          ))
            fade.opacity,
        ],
        everyElement(1.0),
        reason: 'A page of the onboarding that the user sees shows its '
            'texts in full, also once the device asked for $language.',
      );

  /// Checks the marks below the pages while the user sees the page at the
  /// index [page]: one for each page, with the one of that page stretched
  /// and in the primary colour of the theme.
  void expectMarks(WidgetTester tester, {required int page}) {
    final colors = Theme.of(tester.element(onboarding)).colorScheme;
    final count = pageCount();
    // The marks are the rounded boxes of the screen outside its pages.
    final inPages = tester
        .widgetList<Container>(
          find.descendant(
            of: shown(find.byType(PageView)),
            matching: find.byType(Container),
          ),
        )
        .toSet();
    final marks = [
      for (final container in tester.widgetList<Container>(
        shown(find.byType(Container)),
      ))
        if (!inPages.contains(container))
          if (container.decoration
              case BoxDecoration(:final color, borderRadius: BorderRadius _))
            (
              color: color,
              width: tester.getSize(find.byWidget(container)).width,
            ),
    ];
    expect(
      marks,
      hasLength(count),
      reason: 'The onboarding has a mark for each of its pages, the pages of '
          'its steps included.',
    );
    for (final (index, mark) in marks.indexed) {
      if (index == page) {
        expect(
          mark.color,
          colors.primary,
          reason: 'The mark of the page that the user sees is in the primary '
              'colour: here the page ${page + 1} of $count.',
        );
      } else {
        expect(
          mark.color,
          isNot(colors.primary),
          reason: 'Only the mark of the page that the user sees is in the '
              'primary colour: here the page ${page + 1} of $count.',
        );
        expect(
          mark.width,
          lessThan(marks[page].width),
          reason: 'The mark of the page that the user sees is stretched: '
              'here the page ${page + 1} of $count.',
        );
      }
    }
  }

  /// Checks that the pages and [buttons] keep out of the insets of the
  /// small phone of the test.
  void expectOutOfInsets(WidgetTester tester, List<Finder> buttons) {
    final height =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(
      tester.getRect(shown(find.byType(PageView))).top,
      greaterThanOrEqualTo(smallPhoneInset),
      reason: 'The pages of the onboarding are below the inset at the top '
          'of the screen, such as a notch.',
    );
    for (final button in buttons) {
      expect(
        tester.getRect(button).top,
        greaterThanOrEqualTo(smallPhoneInset),
        reason: 'The buttons of the onboarding are below the inset at the '
            'top of the screen, such as a notch.',
      );
      expect(
        tester.getRect(button).bottom,
        lessThanOrEqualTo(height - smallPhoneInset),
        reason: 'The buttons of the onboarding are above the inset at the '
            'bottom of the screen, such as the bar of the home gesture.',
      );
    }
  }

  /// The sizes of the texts in the cell of the page that the user sees,
  /// each by what it says: its number, and its letters if it has no icon.
  /// The cell is the box with a shadow in the picture of the page.
  Map<String, Size> cellTexts(WidgetTester tester) {
    final cell = shown(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            switch (widget.decoration) {
              BoxDecoration(boxShadow: [_, ...]) => true,
              _ => false,
            },
      ),
    );
    return {
      for (final text in tester.widgetList<Text>(
        find.descendant(of: cell, matching: find.byType(Text)),
      ))
        text.data!: tester.getSize(find.byWidget(text)),
    };
  }

  /// Checks, on a device with a large text size, the page that the user
  /// sees, whose title is [title]: the texts in its cell have the sizes
  /// [atNormalSize], which they have at the normal text size, since they
  /// are part of a picture in a cell that does not grow.
  void expectCellKeepsTextSize(
    WidgetTester tester,
    String title,
    Map<String, Size> atNormalSize,
    String language,
  ) =>
      expect(
        cellTexts(tester),
        atNormalSize,
        reason: 'With a large text size, the texts in the cell of the page '
            '"$title" keep their size, in $language: they are part of the '
            'picture, and would not fit a cell that does not grow.',
      );

  /// Checks, on the small phone, the texts of the page that the user sees,
  /// in [language]: its title [title] and the text [text] below it keep
  /// their words whole. The title grows only by half with the text size of
  /// the device, since it is large already, and the text as the device
  /// asks, each less where its longest word would not fit.
  void expectWholeTexts(
    WidgetTester tester,
    String title,
    String text,
    String language,
  ) {
    final shownTitle = shown(find.text(title));
    final style = Theme.of(tester.element(shownTitle)).textTheme.displaySmall!;
    expectWholeWords(
      tester,
      shownTitle,
      title,
      what: 'the title',
      language: language,
      largest: style.fontSize! * 1.5,
    );
    expectWholeWords(
      tester,
      shown(find.text(text)),
      text,
      what: 'the text',
      language: language,
      largest: pageTextSize * largeTextScale,
    );
  }

  /// Checks, on the small phone, the texts of the page of the question, in
  /// [language]: the question, which grows only by half as every title, and
  /// each of its answers, which grows as the device asks, keep their words
  /// whole.
  void expectWholeQuestion(WidgetTester tester, String language) {
    final question = text('heardFrom');
    final style = Theme.of(tester.element(question)).textTheme;
    expectWholeWords(
      tester,
      question,
      texts['heardFrom']!,
      what: 'the question',
      language: language,
      largest: style.displaySmall!.fontSize! * 1.5,
    );
    for (final name in answerTexts.values) {
      expectWholeWords(
        tester,
        text(name),
        texts[name]!,
        what: 'the answer',
        language: language,
        largest: style.titleMedium!.fontSize! * largeTextScale,
      );
    }
  }

  /// Checks, on a device with a large text size, that the labels of
  /// [buttons], the buttons below the pages, grow only by half with the
  /// text size of the device, in [language]: the pages take the room that
  /// the buttons leave, and would have none left on a small phone.
  void expectLabelsGrowByHalf(
    WidgetTester tester,
    List<Finder> buttons,
    String language,
  ) {
    for (final button in buttons) {
      final label = find.descendant(of: button, matching: find.byType(Text));
      expect(
        MediaQuery.textScalerOf(tester.element(label)).scale(10),
        15,
        reason: 'With a large text size, the labels of the buttons below the '
            'pages grow only by half, in $language.',
      );
    }
  }

  /// Checks, on the small phone, [label], the label of [button], in
  /// [language]: it keeps its words whole, and it grows by [scale] with the
  /// text size of the device, or less where its longest word would not fit.
  void expectWholeLabel(
    WidgetTester tester,
    Finder button,
    String label,
    String language, {
    required double scale,
  }) {
    final shownLabel = find.descendant(of: button, matching: find.text(label));
    // In the style that the theme of the app gives the button.
    final base = DefaultTextStyle.of(tester.element(shownLabel)).style;
    expectWholeWords(
      tester,
      shownLabel,
      label,
      what: 'the label',
      language: language,
      largest: base.fontSize! * scale,
    );
  }

  /// Goes on from the page of [step], which the user sees, to the next
  /// page without its action: with its later if it has one, and with a
  /// swipe otherwise. The swipe is half as long as a page is wide, so that
  /// it shows the next page and not the one after it, also on a small
  /// phone.
  Future<void> passStep(WidgetTester tester, OnboardingStep step) async {
    if (step.later != null) {
      await tester.tap(later(tester, step));
    } else {
      final pages = shown(find.byType(PageView));
      await tester.fling(
        pages,
        Offset(-tester.getSize(pages).width / 2, 0),
        1000,
      );
    }
    await tester.pumpAndSettle();
  }

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
    'on its first launch the app shows the onboarding in place of the '
    'screen that it starts on, in the language of the device, with the '
    'steps of the app before its last page, until its last button or Skip '
    'finishes it',
    (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final languages = onboardingTexts.keys.toList();
      await useLanguage(tester, languages.first);
      await startApp(tester);
      openSteps();

      expect(
        createAppPreferences().getBool(completedKey),
        isNull,
        reason: 'On its first launch, the app has nothing saved of the '
            'onboarding.',
      );
      expect(
        onboarding,
        findsOneWidget,
        reason: 'On its first launch, the app shows the onboarding when it '
            'starts.',
      );
      expect(
        find.byType(startScreen, skipOffstage: false),
        findsNothing,
        reason: 'While the onboarding is not finished, the app does not '
            'build the screen that it starts on.',
      );
      final pages = shown(find.byType(PageView));
      final controller = tester.widget<PageView>(pages).controller!;
      final last = pageCount() - 1;

      // The first page, as the device asks for each language of the app.
      for (final language in languages) {
        await useLanguage(tester, language);
        expect(
          languageOf(tester),
          language,
          reason: 'The onboarding follows the device into $language, a '
              'language of the app.',
        );
        expect(
          titles(tester),
          [appName],
          reason: 'The first page of the onboarding has the name of the '
              'app, in $language too.',
        );
        expectInFull(tester, shown(find.text(appName)), language);
        expectHeader(tester, appName);
        expect(
          text('welcome'),
          findsOneWidget,
          reason: 'The first page welcomes the user in $language.',
        );
        expect(
          skip(),
          findsOneWidget,
          reason: 'The first page has Skip, in $language.',
        );
        expect(
          next(),
          findsOneWidget,
          reason: 'The first page has Next, in $language.',
        );
        expect(
          done(),
          findsNothing,
          reason: 'Only on the last page is the button Get started.',
        );
        expect(
          textButtons(),
          findsOneWidget,
          reason: 'The first page has no text button but Skip: the later of '
              'a step shows only on the page of its step, in $language.',
        );
      }
      await useLanguage(tester, languages.first);
      expectMarks(tester, page: 0);
      final firstCell = cellTexts(tester);
      expect(
        firstCell,
        hasLength(2),
        reason: 'The cell of the first page has letters and a number.',
      );
      expect(
        tester.getRect(skip()).bottom,
        lessThanOrEqualTo(tester.getRect(pages).top),
        reason: 'Skip is above the pages.',
      );
      expect(
        tester.getRect(next()).top,
        greaterThanOrEqualTo(tester.getRect(pages).bottom),
        reason: 'Next is below the pages.',
      );
      expect(
        tester.getSize(next()).width,
        greaterThan(tester.getSize(pages).width / 2),
        reason: 'Next takes the width of the screen, but for its margins.',
      );
      final area = tester.getRect(pages);

      await tester.tap(next());
      await tester.pumpAndSettle();
      expect(
        titles(tester),
        [titleOf(tester, 1)],
        reason: 'Next shows the page after the first, one page at a time: '
            'the question of the module.',
      );

      // The question, in each language of the app too.
      for (final language in languages) {
        await useLanguage(tester, language);
        expect(
          titles(tester),
          [texts['heardFrom']],
          reason: 'The second page asks its question in $language.',
        );
        expectInFull(tester, text('heardFrom'), language);
        expectHeader(tester, texts['heardFrom']!);
        for (final name in answerTexts.values) {
          expect(
            text(name),
            findsOneWidget,
            reason: 'The question has its answer $name in $language.',
          );
        }
        expect(
          [skip(), next()],
          everyElement(findsOneWidget),
          reason: 'The page of the question has Skip and Next, in $language.',
        );
        expect(
          textButtons(),
          findsOneWidget,
          reason: 'The page of the question has no text button but Skip, in '
              '$language.',
        );
      }
      await useLanguage(tester, languages.first);
      expectMarks(tester, page: 1);
      expect(
        tester.getRect(pages),
        area,
        reason: 'On the page of the question, the pages keep the place and '
            'the size that they have on the first page.',
      );
      await tester.tap(next());
      await tester.pumpAndSettle();
      expect(
        titles(tester),
        [titleOf(tester, 2)],
        reason: 'Next goes on from the question without an answer, to the '
            'page of the first step, or to the last page in an app without '
            'steps.',
      );

      // The page of each step, in each language of the app too.
      final stepCells = <Map<String, Size>>[];
      for (var page = 2; page < last; page++) {
        final step = stepAt(page)!;
        for (final language in languages) {
          await useLanguage(tester, language);
          final title = titleOf(tester, page);
          expect(
            titles(tester),
            [title],
            reason: 'The page ${page + 1} is that of a step, with the title '
                'of the step in $language.',
          );
          expectInFull(tester, shown(find.text(title)), language);
          expectHeader(tester, title);
          final stepText = shown(find.text(step.text(screen(tester))));
          expect(
            stepText,
            findsOneWidget,
            reason: 'The page of a step has the text of the step below its '
                'title, in $language: $title.',
          );
          expectInFull(tester, stepText, language);
          expect(
            action(tester, step),
            findsOneWidget,
            reason: 'On the page of a step, the button below the pages is '
                'the action of the step, in $language: $title.',
          );
          if (step.later != null) {
            expect(
              later(tester, step),
              findsOneWidget,
              reason: 'The page of a step with a later has its button, in '
                  '$language: $title.',
            );
          }
          expect(
            skip(),
            findsOneWidget,
            reason: 'The page of a step has Skip, which skips the steps too, '
                'in $language: $title.',
          );
          expect(
            [next(), done()],
            everyElement(findsNothing),
            reason: 'On the page of a step, the button below the pages is '
                'neither Next nor Get started: $title.',
          );
          expect(
            textButtons(),
            step.later == null ? findsOneWidget : findsNWidgets(2),
            reason: 'The page of a step has no text button but Skip and the '
                'later of the step, if it has one: $title.',
          );
        }
        await useLanguage(tester, languages.first);
        final title = titleOf(tester, page);
        expectMarks(tester, page: page);
        final cell = cellTexts(tester);
        expect(
          cell,
          hasLength(1),
          reason: 'The cell of the page of a step has the icon of the step '
              'and a number: $title.',
        );
        expect(
          shown(find.byIcon(step.icon)),
          findsOneWidget,
          reason: 'The cell of the page of a step has the icon of the step: '
              '$title.',
        );
        stepCells.add(cell);
        expect(
          tester.getRect(pages),
          area,
          reason: 'On the page of a step, the pages keep the place and the '
              'size that they have on the first page, so that nothing jumps '
              'while they turn: $title.',
        );
        expect(
          tester.getSize(action(tester, step)).width,
          greaterThan(tester.getSize(pages).width / 2),
          reason: 'The button of the action of a step takes the width of '
              'the screen, but for its margins: $title.',
        );
        if (step.later != null) {
          expect(
            tester.getRect(later(tester, step)).top,
            greaterThanOrEqualTo(tester.getRect(action(tester, step)).bottom),
            reason: 'The button of later is below that of the action of the '
                'step: $title.',
          );
        }
        await passStep(tester, step);
        expect(
          titles(tester),
          [titleOf(tester, page + 1)],
          reason: 'The later of a step, or a swipe, shows the page after the '
              'page of the step: $title.',
        );
      }

      // The last page, in each language of the app too.
      for (final language in languages) {
        await useLanguage(tester, language);
        expect(
          titles(tester),
          [texts['readyTitle']],
          reason: 'The page after the steps is the last page, with its title '
              'in $language.',
        );
        expectInFull(tester, text('readyTitle'), language);
        expectHeader(tester, texts['readyTitle']!);
        expect(
          text('ready'),
          findsOneWidget,
          reason: 'The last page has its text in $language.',
        );
        expect(
          done(),
          findsOneWidget,
          reason: 'On the last page the button is Get started, in $language.',
        );
        expect(next(), findsNothing, reason: 'The last page has no Next.');
        expect(
          skip(),
          findsNothing,
          reason: 'The last page has no Skip: once it has faded away, it '
              'is gone from the screen.',
        );
        expect(
          textButtons(),
          findsNothing,
          reason: 'The last page has no text button: Skip is gone, and the '
              'later of a step shows only on the page of its step, in '
              '$language.',
        );
      }
      await useLanguage(tester, languages.first);
      expectMarks(tester, page: last);
      final lastCell = cellTexts(tester);
      expect(
        lastCell,
        hasLength(1),
        reason: 'The cell of the last page has an icon and a number.',
      );
      expect(
        tester.getRect(pages),
        area,
        reason: 'On the last page, the pages keep the place and the size '
            'that they have on the first page.',
      );

      // A swipe to the page before, and one to the page after.
      await tester.fling(pages, const Offset(400, 0), 1000);
      await tester.pumpAndSettle();
      expect(
        titles(tester),
        [titleOf(tester, last - 1)],
        reason: 'A swipe shows the page before the one that the user sees.',
      );
      expectMarks(tester, page: last - 1);
      for (final button in [
        skip(),
        if (stepAt(last - 1) case final step?) action(tester, step) else next(),
      ]) {
        expect(
          button,
          findsOneWidget,
          reason: 'After a swipe to the page before the last, the onboarding '
              'has Skip again, and Next or the action of a step.',
        );
      }
      await tester.fling(pages, const Offset(-400, 0), 1000);
      await tester.pumpAndSettle();
      expect(
        titles(tester),
        [texts['readyTitle']],
        reason: 'A swipe shows the page after the one that the user sees.',
      );
      expectMarks(tester, page: last);
      expect(
        done(),
        findsOneWidget,
        reason: 'After a swipe to the last page, the button is Get started.',
      );
      expect(
        skip(),
        findsNothing,
        reason: 'After a swipe to the last page, Skip is gone again.',
      );

      // A finger that holds the pages about half way and moves a little, so
      // that the label of the button changes back and forth in less time than
      // a label takes to fade away. It leaves the pages on the side of the
      // last one.
      final finger = await tester.startGesture(
        tester.getCenter(pages) - Offset(tester.getSize(pages).width * 0.4, 0),
      );
      while (controller.page! >= last - 0.5) {
        await finger.moveBy(const Offset(4, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      for (var move = 0; move < 5; move++) {
        await finger.moveBy(Offset(move.isEven ? -8 : 8, 0));
        await tester.pump(const Duration(milliseconds: 16));
        expect(
          tester.takeException(),
          isNull,
          reason: 'A finger that moves the pages back and forth around the '
              'middle between two of them breaks nothing on the screen.',
        );
      }
      await finger.up();
      await tester.pumpAndSettle();
      expectMarks(tester, page: last);
      expect(
        done(),
        findsOneWidget,
        reason: 'Once that finger leaves the pages, they rest on the last '
            'page, with its button.',
      );
      expect(
        onboardingStatus.completed.value,
        isFalse,
        reason: 'Next, the later of a step and a swipe finish nothing.',
      );
      expect(
        createAppPreferences().getBool(completedKey),
        isNull,
        reason: 'Next, the later of a step and a swipe save nothing: an app '
            'that is closed in the middle of the onboarding shows it again.',
      );

      await tester.tap(done());
      await tester.pumpAndSettle();
      await expectFinished(tester, 'Get started');
      expect(
        () => controller.addListener(() {}),
        throwsFlutterError,
        reason: 'Once the router has left the onboarding, its screen has '
            'disposed of the controller of its pages.',
      );

      // Skip, from the first page of an onboarding that the app starts
      // again.
      await restartOnboarding(tester);
      openSteps();
      expect(
        titles(tester),
        [appName],
        reason: 'An onboarding that starts again shows its first page.',
      );
      await tester.tap(skip());
      await tester.pumpAndSettle();
      await expectFinished(tester, 'Skip');

      // Skip, from the page of a step, skips the steps that come after it.
      if (steps.isNotEmpty) {
        await restartOnboarding(tester);
        openSteps();
        for (var page = 0; page < 2; page++) {
          await tester.tap(next());
          await tester.pumpAndSettle();
        }
        expect(
          titles(tester),
          [titleOf(tester, 2)],
          reason: 'Next shows the page of the first step after the question.',
        );
        await tester.tap(skip());
        await tester.pumpAndSettle();
        await expectFinished(tester, 'Skip on the page of a step');
      }

      // A double tap on Next on the page of the question. Its second tap
      // comes while the pages still turn to the page after it, which is that
      // of a step or the last one, past half of the way, where the
      // button below the pages has the label of that page already. The
      // button acts only on the page that the user has settled on, so that
      // tap does nothing: it calls the action of no step whose page the
      // user has not read yet, such as the question for a permission, and
      // does not finish the onboarding in an app without steps.
      await restartOnboarding(tester);
      openSteps();
      await tester.tap(next());
      await tester.pumpAndSettle();
      await tester.tap(next());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.widget<PageView>(pages).controller!.page,
        inExclusiveRange(1.5, 2),
        reason: 'A tenth of a second after Next, the pages still turn to the '
            'page after the question, past half of the way.',
      );
      await tester.tap(shown(find.byType(FilledButton)));
      // Frames for two seconds rather than until the screen settles: the
      // button of the action of a step spins while the action runs.
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(
        onboardingStatus.completed.value,
        isFalse,
        reason: 'A tap on the button below the pages while they turn does '
            'not finish the onboarding.',
      );
      expect(
        onboarding,
        findsOneWidget,
        reason: 'A tap on the button below the pages while they turn calls '
            'the action of no step, which may show a screen of its own over '
            'the onboarding.',
      );
      expect(
        titles(tester),
        [titleOf(tester, 2)],
        reason: 'After a double tap on Next, the onboarding shows the page '
            'after the question: the second tap, while the pages turn, does '
            'not take the button of that page.',
      );
      expect(
        shown(find.byType(CircularProgressIndicator)),
        findsNothing,
        reason: 'A tap on the button below the pages while they turn calls '
            'the action of no step, whose button would spin while it runs.',
      );
      await tester.tap(steps.isEmpty ? done() : skip());
      await tester.pumpAndSettle();
      await expectFinished(tester, 'The button after a double tap on Next');

      // An app that asks for less motion: Next shows the next page at once,
      // so one frame after the tap the page is there. The page after the
      // question has its button then, and no Skip if it is the last one.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await restartOnboarding(tester);
      openSteps();
      await tester.tap(next());
      await tester.pump();
      expect(
        titles(tester),
        [titleOf(tester, 1)],
        reason: 'In an app that asks for less motion, Next shows the next '
            'page at once.',
      );
      await tester.tap(next());
      await tester.pump();
      expect(
        titles(tester),
        [titleOf(tester, 2)],
        reason: 'In an app that asks for less motion, Next shows the page '
            'after the question at once too.',
      );
      expect(
        next(),
        findsNothing,
        reason: 'In an app that asks for less motion, the label of the '
            'button changes at once.',
      );
      if (stepAt(2) case final step?) {
        expect(
          action(tester, step),
          findsOneWidget,
          reason: 'In an app that asks for less motion, the button is the '
              'action of the step as soon as its page is shown.',
        );
      } else {
        expect(
          done(),
          findsOneWidget,
          reason: 'In an app that asks for less motion, the button is Get '
              'started as soon as the last page is shown.',
        );
        expect(
          skip(),
          findsNothing,
          reason: 'In an app that asks for less motion, Skip is gone as '
              'soon as the last page is shown.',
        );
      }
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
      await tester.pumpAndSettle();
      for (var page = 2; page < last; page++) {
        await passStep(tester, stepAt(page)!);
      }
      await tester.tap(done());
      await tester.pumpAndSettle();
      await expectFinished(
        tester,
        'Get started in an app that asks for less motion',
      );

      // A small phone with insets and the text at three times its size,
      // about the largest that the settings of a device have, in each
      // language of the app, whose texts differ in length.
      for (final language in languages) {
        // The onboarding first, and its language and the small phone then:
        // whether the screen that the app starts on fits such a phone, or
        // another language, is for the tests of its own module.
        await restartOnboarding(tester);
        openSteps();
        await useLanguage(tester, language);
        await useSmallPhone(tester);
        expect(
          tester.takeException(),
          isNull,
          reason: 'The first page of the onboarding fits a small phone with '
              'a large text size, in $language.',
        );
        expectWholeTexts(tester, appName, texts['welcome']!, language);
        expectWholeLabel(
          tester,
          skip(),
          texts['skip']!,
          language,
          scale: largeTextScale,
        );
        expectWholeLabel(tester, next(), texts['next']!, language, scale: 1.5);
        for (final button in [skip(), next()]) {
          expect(
            button.hitTestable(),
            findsOneWidget,
            reason: 'Skip and Next are on the screen of a small phone with '
                'a large text size, where a tap reaches them, in $language.',
          );
        }
        expectOutOfInsets(tester, [skip(), next()]);
        expectLabelsGrowByHalf(tester, [next()], language);
        expectCellKeepsTextSize(tester, appName, firstCell, language);
        await tester.tap(next());
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'The question fits a small phone with a large text size, '
              'in $language.',
        );
        expectWholeQuestion(tester, language);
        for (final button in [skip(), next()]) {
          expect(
            button.hitTestable(),
            findsOneWidget,
            reason: 'Skip and Next are on the screen of a small phone with '
                'a large text size on the page of the question too, where a '
                'tap reaches them, in $language.',
          );
        }
        expectOutOfInsets(tester, [skip(), next()]);
        await tester.tap(next());
        await tester.pumpAndSettle();
        for (var page = 2; page < last; page++) {
          final step = stepAt(page)!;
          final title = titleOf(tester, page);
          expect(
            tester.takeException(),
            isNull,
            reason: 'The page of a step fits a small phone with a large text '
                'size, in $language: $title.',
          );
          expectWholeTexts(
            tester,
            title,
            step.text(screen(tester)),
            language,
          );
          expectWholeLabel(
            tester,
            skip(),
            texts['skip']!,
            language,
            scale: largeTextScale,
          );
          expectWholeLabel(
            tester,
            action(tester, step),
            step.action(screen(tester)),
            language,
            scale: 1.5,
          );
          if (step.later case final stepLater?) {
            expectWholeLabel(
              tester,
              later(tester, step),
              stepLater(screen(tester)),
              language,
              scale: 1.5,
            );
          }
          final buttons = [
            skip(),
            action(tester, step),
            if (step.later != null) later(tester, step),
          ];
          for (final button in buttons) {
            expect(
              button.hitTestable(),
              findsOneWidget,
              reason: 'Skip and the buttons of a step are on the screen of a '
                  'small phone with a large text size, where a tap reaches '
                  'them, in $language: $title.',
            );
          }
          expectOutOfInsets(tester, buttons);
          expectLabelsGrowByHalf(tester, buttons.skip(1).toList(), language);
          expectCellKeepsTextSize(tester, title, stepCells[page - 2], language);
          await passStep(tester, step);
        }
        expect(
          tester.takeException(),
          isNull,
          reason: 'The last page of the onboarding fits a small phone with '
              'a large text size, in $language.',
        );
        expectWholeTexts(
          tester,
          texts['readyTitle']!,
          texts['ready']!,
          language,
        );
        expectWholeLabel(tester, done(), texts['done']!, language, scale: 1.5);
        expect(
          done().hitTestable(),
          findsOneWidget,
          reason: 'Get started is on the screen of a small phone with a '
              'large text size, where a tap reaches it, in $language.',
        );
        expectOutOfInsets(tester, [done()]);
        expectLabelsGrowByHalf(tester, [done()], language);
        expectCellKeepsTextSize(
          tester,
          texts['readyTitle']!,
          lastCell,
          language,
        );
        // The screen and the language of the test again, before the app
        // shows the screen that it starts on.
        tester.view.reset();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        await useLanguage(tester, languages.first);
        await tester.tap(done());
        await tester.pumpAndSettle();
        await expectFinished(
          tester,
          'Get started after a small phone, in $language,',
        );
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
