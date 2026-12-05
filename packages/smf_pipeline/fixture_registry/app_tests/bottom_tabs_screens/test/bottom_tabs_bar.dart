// What the tests of bottom_tabs share: the bar that its AppShell draws at
// the bottom of the main navigation, and the tabs of the bar. The classes
// of the bar are private to the file of the layout, so the tests find the
// bar where the layout puts it: in the Scaffold of the AppShell, in its
// bottomNavigationBar, below the strip of the main navigation, as the
// Material on which the bar draws its tabs.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/layout/app_shell.dart';
import 'package:{{app_name}}/core/layout/shell_strip.dart';

/// The bar at the bottom of the main navigation: the Material in the
/// bottomNavigationBar of the Scaffold of the AppShell that is not in the
/// strip of the main navigation. It finds nothing while the layout shows
/// no bar.
Finder bar(WidgetTester tester) {
  final bottom = tester
      .widget<Scaffold>(
        find
            .descendant(
              of: find.byType(AppShell),
              matching: find.byType(Scaffold),
            )
            .first,
      )
      .bottomNavigationBar;
  return find.byElementPredicate((element) {
    if (bottom == null || element.widget is! Material) return false;
    var inBottom = false;
    var inStrip = false;
    element.visitAncestorElements((ancestor) {
      if (ancestor.widget is AppShellStrip) inStrip = true;
      inBottom = identical(ancestor.widget, bottom);
      return !inBottom;
    });
    return inBottom && !inStrip;
  });
}

/// The text of the tab that shows [label] in the bar.
Finder tab(WidgetTester tester, String label) =>
    find.descendant(of: bar(tester), matching: find.text(label));

/// The icon of the tab of the destination with [icon] in the bar.
Finder tabIcon(WidgetTester tester, IconData icon) =>
    find.descendant(of: bar(tester), matching: find.byIcon(icon));
