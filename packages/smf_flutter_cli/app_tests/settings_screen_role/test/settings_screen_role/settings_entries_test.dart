// A test that continuous integration runs in the apps with the settings
// screen role, whichever module provides it: the settings screen shows
// every entry that the modules of the app, and the templates of roles,
// give the role (SettingsScreenRole.entriesIn), each once, one below the
// other in the order of the role, on a Material, in a list of the screen.
// The screen sets the width of each entry, the same for every entry
// between the same left and right edges, and puts no limit on its height,
// and the list scrolls to its last entry on a surface too short for the
// entries.
//
// For a screen reader, each entry has a node of the semantics tree of its
// own, which holds nothing of another entry, and every entry is read, in
// the order in which the screen shows them. So a text of an entry that has
// no node of its own, such as a title above a control, is read with its
// entry and in its place, rather than as the name of the whole group.
//
// An entry with a function that says whether it shows
// (SettingsEntry.showIf) shows only while the function returns true, and
// the screen asks the function each time it builds. So the test looks at
// the screen on the platform of the tests and once more on iOS, after
// every widget of the app built again: there the screen shows the entries
// whose function returns true on iOS, as above, and none of the others.
//
// It knows only the role, and starts the app once, since the start-up of
// an app may not run twice. Each expectation gives its reason, which a
// provider of the role with a known bug fails the test with
// (brokenProviders of the fixture registry).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'open_settings.dart';
import 'settings.dart';

/// The scrollables of [screen] above [entry], the outermost first: the
/// list of the entry is the last of them.
Finder _listsOf(Finder entry, Finder screen) => find.descendant(
      of: screen,
      matching: find.ancestor(of: entry, matching: find.byType(Scrollable)),
    );

/// Shows that the list of [last], the last entry of [screen], scrolls: on
/// a surface that ends in the middle of the entry, a drag of the list
/// brings the end of the entry into view.
Future<void> _expectScrollsTo(
  WidgetTester tester,
  Finder last,
  Finder screen,
) async {
  // What the app shows below the screen, such as the bar of its main
  // navigation, stays below it on the shorter surface.
  final surface = tester.view.physicalSize;
  final below = surface.height - tester.getRect(screen).bottom;
  tester.view.physicalSize = Size(
    surface.width,
    tester.getRect(last).center.dy + below,
  );
  await tester.pumpAndSettle();
  final hidden = tester.getRect(last).bottom - tester.getRect(screen).bottom;
  expect(
    hidden,
    greaterThan(0),
    reason: 'The last entry does not fit on a surface that ends in its '
        'middle, which the test needs to show that the list scrolls.',
  );

  // The first pixels of a drag only start it, and the list moves by the
  // rest.
  await tester.drag(
    _listsOf(last, screen).last,
    Offset(0, -(hidden + kDragSlopDefault)),
  );
  await tester.pumpAndSettle();
  expect(
    tester.getRect(last).bottom,
    lessThanOrEqualTo(tester.getRect(screen).bottom),
    reason: 'The list of the settings screen scrolls: on a surface too '
        'short for the entries, a drag brings the end of the last entry '
        'into view.',
  );
}

/// Whether [node] of the semantics tree is [other] or above it.
bool _holds(SemanticsNode node, SemanticsNode other) {
  for (SemanticsNode? at = other; at != null; at = at.parent) {
    if (identical(at, node)) return true;
  }
  return false;
}

/// Checks that a screen reader finds each of [entries] on its own, and
/// reads all of them in their order.
///
/// The node of an entry is the one that its widget makes, or else the
/// closest one around it, which takes in each text of the entry that has
/// no node of its own. If that node holds another entry too, such as the
/// one node of a card around all of them, it reads those texts apart from
/// their entry, before all that it holds.
void _expectReadInOrder(WidgetTester tester, List<Finder> entries) {
  final nodes = [for (final entry in entries) tester.getSemantics(entry)];
  for (final (index, node) in nodes.indexed) {
    expect(
      [
        for (final (other, held) in nodes.indexed)
          if (other != index && _holds(node, held)) settingsEntries[other],
      ],
      isEmpty,
      reason: 'The node of the semantics tree that takes in the texts of an '
          'entry holds no other entry, so that a screen reader reads each '
          'entry on its own. The node of ${settingsEntries[index]} is '
          '"${node.getSemanticsData().label}".',
    );
  }

  // The place of each node that a screen reader stops at, in its order.
  final read = tester.semantics.simulatedAccessibilityTraversal().toList();
  var last = -1;
  for (final (index, node) in nodes.indexed) {
    final places = [
      for (final (place, stop) in read.indexed)
        if (_holds(node, stop)) place,
    ];
    expect(
      places,
      isNotEmpty,
      reason: 'A screen reader reads each entry, but it finds nothing to read '
          'in ${settingsEntries[index]}.',
    );
    expect(
      places.first,
      greaterThan(last),
      reason: 'A screen reader reads the entries in the order in which the '
          'screen shows them: ${settingsEntries[index]} comes after the '
          'entries above it.',
    );
    last = places.last;
  }
}

/// Checks that [screen], the settings screen, shows the entries that show
/// now ([settingsEntries]) once each, one below the other in the order of
/// the role, each on a Material, in a list of the screen, with the width
/// that the screen sets, the same for every entry, and no limit on its
/// height, and for a screen reader each on its own, in that order; and
/// returns them.
List<Finder> _expectEntries(WidgetTester tester, Finder screen) {
  final entries = [
    for (final entry in settingsEntries)
      find.descendant(of: screen, matching: find.byType(entry)),
  ];
  for (final entry in entries) {
    expect(
      entry,
      findsOneWidget,
      reason: 'Every entry of the modules is on the settings screen once.',
    );
  }

  final rects = [for (final entry in entries) tester.getRect(entry)];
  for (var index = 1; index < rects.length; index++) {
    expect(
      rects[index].top,
      greaterThanOrEqualTo(rects[index - 1].bottom),
      reason: 'Each entry is below the one before it, in the order of the '
          'role.',
    );
  }

  for (final (index, entry) in entries.indexed) {
    expect(
      find.ancestor(of: entry, matching: find.byType(Material)),
      findsWidgets,
      reason: 'Every entry is on a Material.',
    );
    expect(
      _listsOf(entry, screen),
      findsWidgets,
      reason: 'Every entry is in a list of the settings screen that scrolls: '
          'a Scrollable of the screen is above it.',
    );
    // The constraints that the screen laid the entry out with.
    final constraints = tester.renderObject<RenderBox>(entry).constraints;
    expect(
      constraints.minWidth,
      constraints.maxWidth,
      reason: 'The screen sets the width of each entry: the least width that '
          'it allows the entry is the greatest one.',
    );
    expect(
      (rects[index].left, rects[index].right),
      (rects.first.left, rects.first.right),
      reason: 'Every entry has the same width, between the same left and '
          'right edges as the first entry.',
    );
    expect(
      constraints.maxHeight,
      double.infinity,
      reason: 'The screen puts no limit on the height of an entry, so the '
          'entry is as tall as it takes.',
    );
  }
  _expectReadInOrder(tester, entries);
  return entries;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
    'the settings screen shows every entry of the modules once, one below '
    'the other in the order of the role, and no entry whose function says '
    'that it does not show',
    (tester) async {
      await openSettings(tester);

      final screen = find.byType(settingsScreen);
      final entries = _expectEntries(tester, screen);

      // On iOS, where an entry of the app may not show, as after any change
      // of what its function reads: the screen asks the functions again
      // when it builds.
      await usePlatform(tester, TargetPlatform.iOS);
      try {
        _expectEntries(tester, screen);
        for (final entry in hiddenSettingsEntries) {
          expect(
            find.descendant(of: screen, matching: find.byType(entry)),
            findsNothing,
            reason: 'An entry whose function says that it does not show is '
                'not on the settings screen.',
          );
        }
      } finally {
        await usePlatform(tester, null);
      }

      if (entries.isNotEmpty) {
        await _expectScrollsTo(tester, entries.last, screen);
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
