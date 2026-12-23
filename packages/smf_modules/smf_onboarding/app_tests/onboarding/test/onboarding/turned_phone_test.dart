// A test that continuous integration runs in the apps with the onboarding
// module: the user turns the phone while the pages of the onboarding turn.
// The pages go on to the page that Next leads to, whatever the width that
// they had when it was tapped, also for a phone that turns there and back
// and in an app that asks for less motion, and the button, the marks and
// what the user sees agree. A page that rests stays the page that the user
// sees, and so does one that the user swiped to. It keeps its title and its
// text, and the marks say it, on phones of many sizes with the insets of a
// cut-out, on a foldable that opens and in a window that grows, also when
// another screen covers the onboarding meanwhile. Pages that the screen
// turns while it is covered, as it does after the action of a step, show the
// next page with its texts, its marks and its button too. So do the first and
// the last page while the user of an iPhone pulls the pages past them. The
// test calls the action of no step, since one may ask for a permission: what
// it does when the phone turns meanwhile is for a test of the onboarding screen
// role. The test starts the app once, since the start-up of an app may not run
// twice, and each expectation gives its reason.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_pages.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_screen.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_status.dart';

import '../onboarding_mocks.dart';
import 'app.dart';
import 'texts.dart';

/// A size of the screen, with its insets.
typedef _Screen = ({Size size, FakeViewPadding insets});

/// The two sizes of a phone of [size] whose cut-out takes [cutout] at the top
/// while the phone is upright, and at both sides while it is on its side.
(_Screen, _Screen) _phone(Size size, double cutout) => (
      (size: size, insets: FakeViewPadding(top: cutout, bottom: 34)),
      (
        size: size.flipped,
        insets: FakeViewPadding(left: cutout, right: cutout, bottom: 20),
      ),
    );

/// Screens that the user turns, opens or makes wider, each narrow and wide.
/// When a phone with a cut-out turns on its side while another screen covers
/// the onboarding, the insets and the buttons beside the pages leave them no
/// width: the onboarding still has that of the upright phone. On each wide
/// screen, the last page is farther to the right than the end of all the
/// pages was on the narrow one.
final Map<String, (_Screen, _Screen)> _screens = {
  'an iPhone SE': _phone(const Size(375, 667), 0),
  'an iPhone 13 mini': _phone(const Size(375, 812), 50),
  'an iPhone 14': _phone(const Size(390, 844), 47),
  'an iPhone 16': _phone(const Size(393, 852), 59),
  'an iPhone 17': _phone(const Size(402, 874), 62),
  'an iPhone Air': _phone(const Size(420, 912), 68),
  'an iPhone 16 Plus': _phone(const Size(430, 932), 59),
  'an iPhone 17 Pro Max': _phone(const Size(440, 956), 62),
  'a foldable': (
    (size: const Size(344, 882), insets: const FakeViewPadding(top: 40)),
    (size: const Size(673, 841), insets: const FakeViewPadding(top: 40)),
  ),
  'a window on a tablet': (
    (size: const Size(320, 1133), insets: const FakeViewPadding(top: 24)),
    (size: const Size(744, 1133), insets: const FakeViewPadding(top: 24)),
  ),
};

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

  const portrait = Size(400, 800);
  const landscape = Size(800, 400);

  /// Where the pages are, in pages: a whole number once they rest.
  double pageOf(WidgetTester tester) =>
      tester.widget<PageView>(pages).controller!.page!;

  /// What the marks of the pages say to a screen reader.
  List<String?> marksOf(WidgetTester tester) => [
        for (final semantics in tester.widgetList<Semantics>(
          find.descendant(of: onboarding, matching: find.byType(Semantics)),
        ))
          if (semantics.properties.liveRegion != null)
            semantics.properties.label,
      ];

  /// What the marks say of the place of the page at [index] of [count].
  String placeOf(int index, int count) => onboardingTexts.values.first['place']!
      .replaceAll('#page', '${index + 1}')
      .replaceAll('#count', '$count');

  /// Checks that the onboarding rests on the page at [index] of [count],
  /// that the user sees the texts of this page, and that the marks say it and
  /// the button is that of it, on a screen that [where] names.
  void expectPage(WidgetTester tester, int index, int count, String where) {
    expect(
      pageOf(tester),
      index,
      reason: 'The page ${index + 1} of $count shows, $where.',
    );
    final page = find.byWidgetPredicate(
      (widget) => widget is OnboardingPageScope && widget.index == index,
    );
    final words = find.descendant(
      of: page,
      matching: find.byType(OnboardingWords),
    );
    expect(words, findsWidgets);
    for (final (order, text)
        in tester.widgetList<OnboardingWords>(words).indexed) {
      expect(
        [
          for (final fade in tester.widgetList<Opacity>(
            find.ancestor(of: words.at(order), matching: find.byType(Opacity)),
          ))
            fade.opacity,
        ],
        everyElement(1),
        reason: 'The page that rests shows "${text.text}" in full, $where.',
      );
    }
    expect(
      marksOf(tester),
      [
        '${tester.widget<OnboardingWords>(words.first).text}\n'
            '${placeOf(index, count)}',
      ],
      reason: 'The marks say the title and the place of the page that shows, '
          '$where.',
    );
    expect(
      find.descendant(
        of: button,
        matching: find.text(onboardingTexts.values.first['done']!),
      ),
      index == count - 1 ? findsOneWidget : findsNothing,
      reason: 'The button is that of the page that shows, $where.',
    );
  }

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
    'the pages go on to the page that Next leads to when the phone turns '
    'while they turn, and stay on the page that they rest on, with its texts '
    'and its marks, whatever the size and the insets of the screen',
    (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = portrait;
      await startApp(tester);

      for (final lessMotion in [false, true]) {
        final where = lessMotion ? ' in an app that asks for less motion' : '';
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: lessMotion);
        for (final sizes in [
          [portrait, landscape],
          [landscape, portrait],
          [portrait, landscape, portrait],
          [landscape, portrait, landscape],
        ]) {
          for (final before in [
            Duration.zero,
            const Duration(milliseconds: 60),
            const Duration(milliseconds: 300),
          ]) {
            tester.view.physicalSize = sizes.first;
            await inRealTime(
              tester,
              'complete() of the status of the onboarding',
              onboardingStatus.complete,
            );
            await tester.pumpAndSettle();
            await restartOnboarding(tester);
            await tester.tap(button);
            await tester.pumpAndSettle();
            expect(pageOf(tester), 1);
            await tester.tap(button);
            for (final size in sizes.skip(1)) {
              if (before > Duration.zero) {
                await tester.pump();
                await tester.pump(before);
              }
              tester.view.physicalSize = size;
              await tester.pump();
            }
            await tester.pumpAndSettle();
            expect(
              pageOf(tester),
              2,
              reason: 'Next leads from the second page to the third one when '
                  'the phone turns through $sizes, $before after the tap'
                  '$where.',
            );
          }
        }

        // A turn of the phone alone turns no page.
        for (final size in [portrait, landscape, portrait]) {
          tester.view.physicalSize = size;
          await tester.pumpAndSettle();
          expect(
            pageOf(tester),
            2,
            reason: 'A page that rests stays when the phone turns$where.',
          );
        }

        // Nor does it take the user back to a page that Next led to before a
        // swipe led on from it.
        await tester.fling(pages, const Offset(300, 0), 1000);
        await tester.pumpAndSettle();
        expect(pageOf(tester), 1);
        tester.view.physicalSize = landscape;
        await tester.pumpAndSettle();
        expect(
          pageOf(tester),
          1,
          reason: 'The page that the user swiped to stays when the phone '
              'turns$where.',
        );

        // A user who takes hold of the pages while Next turns them, and takes
        // them back, stays on the page before.
        if (!lessMotion) {
          tester.view.physicalSize = portrait;
          await tester.pumpAndSettle();
          await tester.tap(button);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 20));
          await tester.fling(pages, const Offset(80, 0), 1000);
          await tester.pump();
          tester.view.physicalSize = landscape;
          await tester.pumpAndSettle();
          expect(
            pageOf(tester),
            1,
            reason: 'Pages that the user took back from Next stay on their '
                'page when the phone turns.',
          );
        }
      }
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();

      // Each page, while the user turns the phone there and back, opens the
      // foldable or makes the window wider, also while another screen covers
      // the onboarding: then its page is built for the new size, but laid out
      // in what the insets of that size leave of the old one.
      tester.platformDispatcher.localesTestValue = [
        Locale(onboardingTexts.keys.first),
      ];
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      await inRealTime(
        tester,
        'complete() of the status of the onboarding',
        onboardingStatus.complete,
      );
      await tester.pumpAndSettle();
      await restartOnboarding(tester);
      final count =
          tester.widget<PageView>(pages).childrenDelegate.estimatedChildCount!;
      Future<void> show(_Screen screen) async {
        tester.view
          ..physicalSize = screen.size
          ..padding = screen.insets
          ..viewPadding = screen.insets;
        await tester.pumpAndSettle();
      }

      // Another screen over the onboarding, until pop() of the navigator.
      Future<void> cover() async {
        unawaited(
          navigator.push<void>(
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  const Scaffold(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(onboarding, findsNothing);
      }

      for (var index = 0; index < count; index++) {
        for (final MapEntry(key: name, value: (narrow, wide))
            in _screens.entries) {
          for (final (screens, covered) in [
            ([narrow, wide], false),
            ([wide, narrow], false),
            ([narrow, wide], true),
            ([wide, narrow], true),
            ([narrow, wide, narrow], true),
          ]) {
            await show(screens.first);
            if (covered) await cover();
            for (final screen in screens.skip(1)) {
              await show(screen);
            }
            if (covered) {
              navigator.pop();
              await tester.pumpAndSettle();
            }
            expectPage(
              tester,
              index,
              count,
              'on $name that went through '
              '${[for (final screen in screens) screen.size]}'
              '${covered ? ' while another screen covered it' : ''}',
            );
          }
        }
        if (index < count - 1) {
          await tester.fling(pages, const Offset(-200, 0), 1000);
          await tester.pumpAndSettle();
        }
      }

      // The screen turns the pages once the screen of an action closes, which
      // still covers them. The test does so with what the button of the page
      // of the question calls, since no tap reaches it there. The marks say
      // the next page from the first frame on, and so say it once.
      while (pageOf(tester) > 1) {
        await tester.fling(pages, const Offset(200, 0), 1000);
        await tester.pumpAndSettle();
      }
      for (final lessMotion in [false, true]) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: lessMotion);
        for (final MapEntry(key: name, value: (narrow, wide))
            in _screens.entries) {
          for (final screens in [
            [narrow, wide],
            [wide, narrow],
            [narrow, wide, narrow],
          ]) {
            await show(screens.first);
            await cover();
            for (final screen in screens.skip(1)) {
              await show(screen);
            }
            final where = 'on $name that went through '
                '${[for (final screen in screens) screen.size]} while another '
                'screen covered it and the pages turned'
                '${lessMotion ? ' in an app that asks for less motion' : ''}';
            tester
                .widget<FilledButton>(
                  find.descendant(
                    of: find.byType(OnboardingScreen, skipOffstage: false),
                    matching: find.byType(FilledButton, skipOffstage: false),
                    skipOffstage: false,
                  ),
                )
                .onPressed!();
            navigator.pop();
            await tester.pump();
            expect(
              marksOf(tester),
              [endsWith(placeOf(2, count))],
              reason: 'The marks say the page that the pages turn to as soon '
                  'as the onboarding shows again, $where.',
            );
            await tester.pumpAndSettle();
            expectPage(tester, 2, count, where);
            await tester.fling(pages, const Offset(200, 0), 1000);
            await tester.pumpAndSettle();
            expectPage(tester, 1, count, '$where, and then swiped back');
          }
        }
      }
      tester.platformDispatcher.clearAccessibilityFeaturesTestValue();

      // A hard pull past the first and past the last page, which iOS lets
      // the pages follow: the page keeps its texts, its marks and its button
      // all the way. The test shows the screen alone, with the texts and the
      // theme of the app, but as on iOS whatever the platform of the app.
      await show(_phone(portrait, 0).$1);
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      await tester.pumpWidget(
        MaterialApp(
          theme: (app.theme ?? ThemeData()).copyWith(
            platform: TargetPlatform.iOS,
          ),
          localizationsDelegates: app.localizationsDelegates,
          supportedLocales: app.supportedLocales,
          home: const OnboardingScreen(),
        ),
      );
      await tester.pumpAndSettle();
      final controller = tester.widget<PageView>(pages).controller!;
      for (final (index, way) in [(0, 1.0), (count - 1, -1.0)]) {
        controller.jumpToPage(index);
        await tester.pumpAndSettle();
        final pull = await tester.startGesture(tester.getCenter(pages));
        for (var step = 0; step < 12; step++) {
          await pull.moveBy(Offset(way * 60, 0));
          await tester.pump();
          expectPage(tester, index, count, 'while the user pulls past it');
        }
        final position = controller.position;
        expect(
          position.outOfRange ? position.pixels * -way : 0,
          greaterThan(way > 0 ? 100 : position.maxScrollExtent + 100),
          reason: 'The pull takes the pages past the page ${index + 1} of '
              '$count, as on iOS.',
        );
        await pull.up();
        await tester.pumpAndSettle();
        expectPage(tester, index, count, 'after the user pulled past it');
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
