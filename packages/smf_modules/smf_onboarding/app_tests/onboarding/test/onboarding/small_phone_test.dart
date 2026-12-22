// A test that continuous integration runs in the apps with the onboarding
// module: the onboarding on a small phone that is upright, in each language of
// the app. Each page shows its title and the start of its text at once, so
// that a user who reads "Allow notifications" on the button sees what the
// button is for, unless the texts of a step are too long even below the
// smallest cell. The cells above them give way: the cell of the page gets
// smaller there, stays whole and keeps off the title. A phone with room has
// the cell at its size. The user reaches the end of each text also with a
// large text size, where the page scrolls. The test starts the app once, since
// the start-up of an app may not run twice, and each expectation gives its
// reason.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_pages.dart';
import 'package:{{app_name}}/features/onboarding/onboarding_screen.dart';

import '../onboarding_mocks.dart';
import 'app.dart';
import 'texts.dart';
import 'whole_words.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The app starts as its first launch finds it: the mocks of the module
  // do not finish the onboarding for the tests of this file.
  onboardingIsUnderTest = true;

  final pages = find.descendant(
    of: find.byType(OnboardingScreen),
    matching: find.byType(PageView),
  );

  /// Small phones with the bars of the system at their top and their bottom,
  /// and phones with room, whose pages show the cell at its size.
  const phones = [
    (size: Size(320, 568), top: 52.0, bottom: 24.0, room: false),
    (size: Size(320, 568), top: 20.0, bottom: 0.0, room: false),
    (size: Size(360, 640), top: 24.0, bottom: 48.0, room: false),
    (size: Size(375, 667), top: 20.0, bottom: 0.0, room: false),
    (size: Size(390, 844), top: 47.0, bottom: 34.0, room: true),
    (size: Size(411, 914), top: 52.0, bottom: 24.0, room: true),
  ];

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
    'each page shows its title and the start of its text at once on a small '
    'phone, below a cell that gets smaller',
    (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      tester.view.devicePixelRatio = 1;
      await startApp(tester);
      final count =
          tester.widget<PageView>(pages).childrenDelegate.estimatedChildCount!;

      // The size of the icon in the cell of a page on a phone with room.
      const iconSize = 84.0;
      // How small the cell gets, of its size.
      const smallestCell = 104 / 164;
      for (final language in onboardingTexts.keys) {
        for (final scale in [1.0, largeTextScale]) {
          for (final (:size, :top, :bottom, :room) in phones) {
            final insets = FakeViewPadding(top: top, bottom: bottom);
            tester.view
              ..physicalSize = size
              ..padding = insets
              ..viewPadding = insets;
            tester.platformDispatcher
              ..localesTestValue = [Locale(language)]
              ..textScaleFactorTestValue = scale;
            await tester.pumpAndSettle();
            for (var index = 0; index < count; index++) {
              // To each page without a tap, since the button of a step may ask
              // for a permission.
              tester.widget<PageView>(pages).controller!.jumpToPage(index);
              await tester.pumpAndSettle();
              final page = find.descendant(
                of: find.byWidgetPredicate(
                  (widget) =>
                      widget is OnboardingPageScope && widget.index == index,
                ),
                matching: find.byType(OnboardingPage),
              );
              // A question has no cell above it.
              if (page.evaluate().isEmpty) continue;
              final where = 'on the page ${index + 1} of $count in $language, '
                  'on a phone of $size with the insets $top and $bottom and '
                  'the text at $scale times its size';
              final words = find.descendant(
                of: page,
                matching: find.byType(OnboardingWords),
              );
              final shown = tester.getRect(pages);
              final title = tester.getRect(words.first);
              final text = tester.getRect(words.last);
              final icon = find.descendant(
                of: page,
                matching: find.byType(Icon),
              );
              // The texts of a step are those of another module, and may be
              // too long for the phone even below the smallest cell.
              final step = index > 0 && index < count - 1;
              final smallest = step &&
                  tester.getRect(icon).width < iconSize * smallestCell + 0.01;
              if (scale == 1 && !smallest) {
                expect(
                  title.bottom,
                  lessThanOrEqualTo(shown.bottom),
                  reason: 'The title shows at once, $where.',
                );
                // The height of a line of the text.
                expect(
                  text.top + 27,
                  lessThanOrEqualTo(shown.bottom),
                  reason: 'The first line of the text shows at once, $where.',
                );
              }
              if (icon.evaluate().isNotEmpty) {
                final cell = tester.getRect(icon);
                expect(
                  cell.width,
                  room && scale == 1
                      ? closeTo(iconSize, 0.01)
                      : inInclusiveRange(
                          iconSize * smallestCell - 0.01,
                          iconSize + 0.01,
                        ),
                  reason: 'The cell has its size on a phone with room, and '
                      'gets smaller only to a point on a small one, $where.',
                );
                expect(
                  [cell.top >= shown.top, cell.bottom < title.top],
                  [true, true],
                  reason: 'The icon of the cell is between Skip and the title, '
                      '$where. It is at $cell, and the title at $title.',
                );
              }
              await tester.drag(pages, const Offset(0, -3000));
              await tester.pumpAndSettle();
              expect(
                tester.getRect(words.last).bottom,
                lessThanOrEqualTo(shown.bottom),
                reason: 'The user reaches the end of the text, $where.',
              );
            }
          }
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
