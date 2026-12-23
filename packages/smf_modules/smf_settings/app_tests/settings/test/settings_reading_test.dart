// A test that continuous integration runs in the apps with the settings
// module: a screen reader reads the settings in the order in which the
// screen shows them, in each language that the module has its title in.
//
// A text of a setting that has no node of its own in the semantics tree,
// such as the title of a setting above its control, goes into the closest
// node around it. Were that the node of the whole group, a screen reader
// would read the text before every setting, and the control without it.
//
// The matrix writes settings_languages.dart next to this file, from the
// localization role of the app: the languages of the app, and how to choose
// one of them as the user does. An app without the role is in English, with
// nothing to choose, and the test checks that language alone. An app that
// shows no setting has no group, and nothing to check.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/features/settings/settings_screen.dart';

import 'settings_app.dart';
import 'settings_languages.dart';

/// Checks that a screen reader reads the texts of [group], the group of the
/// settings, in the order in which the screen shows them, in [language].
void _expectReadInOrder(WidgetTester tester, Finder group, String language) {
  // The nodes that read the texts, each once, in the order of the screen:
  // the settings are one below the other, and so are the texts of each.
  final shown = <SemanticsNode>{};
  for (final text in find
      .descendant(of: group, matching: find.byType(RichText))
      .evaluate()) {
    final node = tester.getSemantics(
      find.byElementPredicate((element) => identical(element, text)),
    );
    // The icons are texts too, of a font of icons, which nothing reads.
    final words = (text.widget as RichText).text.toPlainText();
    if (node.getSemanticsData().label.contains(words)) shown.add(node);
  }
  expect(
    shown,
    isNotEmpty,
    reason: 'A screen reader reads the texts of the settings, in $language.',
  );
  expect(
    [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        if (shown.contains(node)) node.getSemanticsData().label,
    ],
    [for (final node in shown) node.getSemanticsData().label],
    reason: 'A screen reader reads the settings in the order in which the '
        'screen shows them, in $language.',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
    'a screen reader reads the settings in the order of the screen',
    (tester) async {
      // Tall enough for all the settings: a screen reader reads what is in
      // view.
      tester.view
        ..physicalSize = const Size(800, 4000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await startApp(tester);

      for (final language in appLanguages) {
        if (!settingsTitles.containsKey(language)) continue;
        // In real time: the app saves the choice in its preferences.
        await inRealTime(
          tester,
          'choosing $language',
          () => chooseLanguage(language),
        );
        await tester.pumpAndSettle();
        await goToSettings(tester);

        final group = find.descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(Card),
        );
        if (group.evaluate().isEmpty) return;
        _expectReadInOrder(tester, group, language);
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
