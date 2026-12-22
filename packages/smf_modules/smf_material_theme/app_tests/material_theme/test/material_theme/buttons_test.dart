// A test that continuous integration runs in the apps with the module: the room
// that the themes leave in a filled button around its label. Material gives a
// filled button a least height and no space above and below its label, so a
// label of two lines, or a large text, would touch the edges of the button. A
// button whose label has the room keeps its height, at a large text size too.
//
// It shows the buttons in the two themes of the app and starts no app, so it
// needs nothing of the other modules.

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/theme/app_theme.dart';

/// The least space above and below the label of a filled button, and its least
/// height.
const _room = 10.0;
const _height = 60.0;

/// The kinds of a filled button with [label], each by its name.
Map<String, Widget> _buttonsOf(String label) => {
      'a filled button': FilledButton(
        onPressed: () {},
        child: Text(label),
      ),
      'a filled button that takes no tap': FilledButton(
        onPressed: null,
        child: Text(label),
      ),
      'a tonal button with an icon': FilledButton.tonalIcon(
        onPressed: () {},
        icon: const Icon(Icons.add_rounded),
        label: Text(label),
      ),
      // As a screen has it that needs other colours or more width.
      'a filled button with a style of its own': FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        onPressed: () {},
        child: Text(label),
      ),
    };

void main() {
  for (final (theme, createTheme) in [
    ('light', createLightTheme),
    ('dark', createDarkTheme),
  ]) {
    testWidgets(
      'a filled button of the $theme theme leaves room above and below a '
      'label of any size, and keeps its height where the label has the room',
      (tester) async {
        for (final scale in [1.0, 1.5, 2.0, 3.0]) {
          for (final label in ['Next', 'Try it for free for a whole week']) {
            for (final MapEntry(key: name, value: button)
                in _buttonsOf(label).entries) {
              await tester.pumpWidget(
                Builder(
                  builder: (context) => MaterialApp(
                    theme: createTheme(context),
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        textScaler: TextScaler.linear(scale),
                      ),
                      child: child!,
                    ),
                    home: Scaffold(
                      body: Center(child: SizedBox(width: 280, child: button)),
                    ),
                  ),
                ),
              );
              // A theme that differs from the one before comes in over a
              // moment.
              await tester.pumpAndSettle();
              final box = tester.getRect(
                find.descendant(
                  of: find.byWidget(button),
                  matching: find.byType(Material),
                ),
              );
              final words = tester.getRect(find.text(label));
              final when = 'With the text at $scale times its size, $name with '
                  'the label "$label", which is ${words.height} high,';
              expect(
                [words.top - box.top, box.bottom - words.bottom],
                everyElement(greaterThanOrEqualTo(_room)),
                reason: '$when leaves room above and below it.',
              );
              if (words.height + 2 * _room <= _height) {
                expect(
                  box.height,
                  _height,
                  reason: '$when has the height of every other button.',
                );
              }
            }
          }
        }
      },
    );
  }
}
