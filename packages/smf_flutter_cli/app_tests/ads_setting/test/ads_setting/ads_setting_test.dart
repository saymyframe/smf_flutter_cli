// A test that continuous integration runs in the apps with the ads role and
// the settings screen role, whichever modules provide them: the entry
// "Privacy", which the template of the ads role gives the settings screen,
// over a service of the ads of the test that scripts what a provider
// answers. While the privacy options are required, the screen shows the
// entry once, with its title in each language of the app, and otherwise it
// leaves the entry out. A tap opens the privacy options once, and when they
// do not open, a snack bar says so in the language of the app. On a small
// phone with a large text size, the title stays in the row of the entry, in
// full, and keeps its words whole.
//
// It knows only the two roles, and starts the app once, since the start-up
// of an app may not run twice. The matrix writes setting.dart next to it,
// from the entries of the settings screen role and the languages of the
// localization role of the app: the type of the widget of the entry and its
// texts in each language. It opens the settings screen as the tests of the
// settings screen role do, and takes the service of the test from the files
// of the test of the ads role, both of which run in every app that this one
// runs in. Each expectation gives its reason.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/ads/ads_service.dart';
import 'package:{{app_name}}/core/ads/app_ads.dart';

import '../ads_role/ads_role.dart' show ScriptedAds, consented, inRealTime;
import '../settings_screen_role/open_settings.dart';
import 'setting.dart';

/// A letter, a mark that belongs to one, a digit, or a no-break space, which
/// keeps the words around it together: a line that starts between two of
/// them starts inside a word.
final RegExp _joined = RegExp(
  r'[\p{L}\p{M}\p{N}\u00A0\u2007\u202F]',
  unicode: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'the entry "Privacy" shows its title in the language of the app while '
    'the privacy options are required, opens them, says so when they do not '
    'open, and keeps the words of its title whole on a small phone',
    (tester) async {
      await openSettings(tester);
      // A service of the test, whose consent framework requires the privacy
      // options once the user consented.
      final service = ScriptedAds(kept: consented);
      Future<void> startWith(AdsService ads) async {
        await inRealTime(tester, 'a start of the ads', () => appAds.start(ads));
        await usePlatform(tester, null);
      }

      await startWith(service);

      final entry = find.byType(adsPrivacySetting);
      // The language that the app is in where the entry is.
      String language() =>
          Localizations.localeOf(tester.element(entry)).languageCode;
      // The title of the entry in the language [code].
      Finder titleIn(String code) => find.descendant(
            of: entry,
            matching: find.text(privacyTexts[code]!.title),
          );
      // Has the device ask for the language [code].
      Future<void> useLanguage(String code) async {
        tester.platformDispatcher.localesTestValue = [Locale(code)];
        await tester.pumpAndSettle();
        expect(
          language(),
          code,
          reason: 'The app is in the language that the device asks for, '
              '$code, one of its languages.',
        );
      }

      addTearDown(tester.platformDispatcher.clearLocalesTestValue);

      expect(
        appAds.privacyOptionsRequired.value,
        isTrue,
        reason: 'The consent framework of the test requires the privacy '
            'options.',
      );
      expect(
        entry,
        findsOneWidget,
        reason: 'While the privacy options are required, the settings screen '
            'shows the entry once.',
      );
      for (final code in privacyTexts.keys) {
        await useLanguage(code);
        expect(
          titleIn(code),
          findsOneWidget,
          reason: 'The entry shows its title in the language of the app, '
              '$code.',
        );
      }
      final first = privacyTexts.keys.first;
      await useLanguage(first);

      // A tap opens the privacy options once.
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(
        [
          for (final call in service.calls)
            if (call == 'showPrivacyOptions') call,
        ],
        ['showPrivacyOptions'],
        reason: 'A tap on the entry opens the privacy options once.',
      );
      expect(find.byType(SnackBar), findsNothing);

      // When they do not open, a snack bar says so, in each language.
      service.failing.add('showPrivacyOptions');
      for (final code in privacyTexts.keys) {
        await useLanguage(code);
        await tester.tap(entry);
        await tester.pumpAndSettle();
        expect(
          find.text(privacyTexts[code]!.failed),
          findsOneWidget,
          reason: 'When the privacy options do not open, a snack bar says so '
              'in the language of the app, $code.',
        );
        ScaffoldMessenger.of(tester.element(entry)).removeCurrentSnackBar();
        await tester.pumpAndSettle();
      }
      service.failing.clear();
      await useLanguage(first);

      // While the privacy options are not required, a new settings screen
      // leaves the entry out.
      await startWith(
        ScriptedAds(
          kept: const AdsConsent(
            canRequestAds: true,
            privacyOptionsRequired: false,
          ),
        ),
      );
      expect(
        entry,
        findsNothing,
        reason: 'While the privacy options are not required, as outside the '
            'regions that ask for consent, the settings screen leaves the '
            'entry out.',
      );
      await startWith(service);
      expect(
        entry,
        findsOneWidget,
        reason: 'Once the privacy options are required, the settings screen '
            'shows the entry again.',
      );

      // The list of the screen that holds the entry, the nearest scrollable
      // above it on the tall surface, where the screen builds every row.
      final listOfEntry = find
          .ancestor(of: entry, matching: find.byType(Scrollable))
          .evaluate()
          .first;
      final list = find.byElementPredicate(
        (element) => element == listOfEntry,
        description: 'the list of the entry "Privacy"',
      );

      // A small phone with insets and the text at three times its size,
      // about the largest that the settings of a device have.
      tester.view
        ..physicalSize = const Size(320, 480)
        ..padding = const FakeViewPadding(top: 40, bottom: 40);
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      for (final code in privacyTexts.keys) {
        await useLanguage(code);
        await tester.scrollUntilVisible(entry, 100, scrollable: list);
        await tester.pumpAndSettle();
        final title = titleIn(code);
        final text = privacyTexts[code]!.title;
        final row = tester.getRect(entry);
        final box = tester.getRect(title);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: title,
            matching: find.byType(RichText),
            matchRoot: true,
          ),
        );
        expect(
          (box.left >= row.left, box.right <= row.right),
          (true, true),
          reason: 'The title of the entry stays in its row on a small phone '
              'with a large text size, in $code: it is at $box in the row at '
              '$row.',
        );
        expect(
          (
            paragraph.didExceedMaxLines,
            paragraph.size.height < paragraph.textSize.height,
          ),
          (false, false),
          reason: 'The entry shows its title "$text" in full, on as many '
              'lines as it needs, on a small phone with a large text size, '
              'in $code.',
        );
        double? lineOf(int index) => paragraph
            .getBoxesForSelection(
              TextSelection(baseOffset: index, extentOffset: index + 1),
            )
            .firstOrNull
            ?.top;
        for (var index = 1; index < text.length; index++) {
          if (!_joined.hasMatch(text[index - 1]) ||
              !_joined.hasMatch(text[index])) {
            continue;
          }
          final (before, after) = (lineOf(index - 1), lineOf(index));
          if (before == null || after == null) continue;
          expect(
            after,
            closeTo(before, 0.5),
            reason: 'On the small phone, the title "$text" breaks between its '
                'words and not inside one, in $code.',
          );
        }
      }
      expect(
        tester.takeException(),
        isNull,
        reason: 'The entry fits a small phone with a large text size in each '
            'language of the app.',
      );
    },
    // A widget test fails after ten minutes by default; a test that hangs
    // fails sooner.
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
