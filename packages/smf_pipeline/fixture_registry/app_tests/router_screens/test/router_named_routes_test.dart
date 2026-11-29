// A test that continuous integration runs in the apps of the fixture
// modules with a router, whichever module provides it: a page route with a
// name that code shows on the navigator at the root of the app, past the
// router, as a step of the onboarding shows a screen of its own, is a
// screen that the user sees (RouterRole.screenListeners). While it is above
// the pages of the router, the listeners hear of it under its name, at the
// location of the page of the router below it, and once it closes, of the
// screen below it again. A dialog and a route without a name are no
// screens: the screen below them stays. It starts the app with main() of
// lib/main.dart, and navigates through the navigators of Flutter and the
// navigation of the router role, so it applies to a new provider of the
// role as it is. Each expectation gives its reason, which a provider of the
// role with a known bug fails the test with (brokenProviders of the fixture
// registry).
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/router/app_router.dart';
import 'package:{{app_name}}/core/router/navigation.dart';
import 'package:{{app_name}}/features/fake_feature/fixture_home_screen.dart';

import 'locations_from_any_page.dart';
import 'screens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
      'a page route with a name that code shows on the root navigator is '
      'a screen that the user sees', (tester) async {
    await startApp(tester);
    const start = ('fake_feature.home', '/fake_feature');
    expect(heard(), [start], reason: 'The first screen is heard of once.');

    // The navigator at the root of the app, as a step of the onboarding
    // finds it, and a page route with a name, which shows its name.
    final root = Navigator.of(
      tester.element(find.byType(FixtureHomeScreen)),
      rootNavigator: true,
    );
    Route<void> named(String name) => MaterialPageRoute<void>(
          settings: RouteSettings(name: name),
          builder: (_) => Text(name),
        );
    Element shown(String text) => tester.element(find.text(text));
    const past = ('fixture.past', '/fake_feature');

    // It comes on top of the page of the router.
    unawaited(root.push(named('fixture.past')));
    await tester.pumpAndSettle();
    expect(
      heard(),
      [past],
      reason: 'A page route with a name that code shows on the root '
          'navigator, past the router, is heard of once, under its name and '
          'at the location of the page of the router below it.',
    );

    // A dialog over it is no screen.
    unawaited(
      showDialog<void>(
        context: shown('fixture.past'),
        builder: (_) => const Text('dialog'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      heard(),
      isEmpty,
      reason: 'A dialog over a page route with a name is no screen.',
    );
    Navigator.of(shown('dialog')).pop();
    await tester.pumpAndSettle();
    expect(
      heard(),
      isEmpty,
      reason: 'Below a dialog that closes, the page route with a name stayed '
          'the screen.',
    );

    // A route without a name over it is no screen either.
    unawaited(
      root.push(
          MaterialPageRoute<void>(builder: (_) => const Text('nameless'))),
    );
    await tester.pumpAndSettle();
    expect(
      heard(),
      isEmpty,
      reason: 'A page route without a name that code shows past the router is '
          'no screen: the page route with a name below it stays the screen.',
    );
    root.pop();
    await tester.pumpAndSettle();
    expect(
      heard(),
      isEmpty,
      reason: 'Below a route without a name that closes, the page route with '
          'a name stayed the screen.',
    );

    // Another page route with a name over it, and it again once that one
    // closes.
    unawaited(root.push(named('fixture.second')));
    await tester.pumpAndSettle();
    expect(
      heard(),
      [('fixture.second', '/fake_feature')],
      reason: 'A page route with a name over another is heard of once.',
    );
    root.pop();
    await tester.pumpAndSettle();
    expect(
      heard(),
      [past],
      reason: 'A page route with a name that shows again as the route above '
          'it closes is heard of once.',
    );

    // The back button of the system closes it, and the page of the router
    // below it is the screen again.
    expect(
      await tester.binding.handlePopRoute(),
      isTrue,
      reason: 'The router handles the back button of the system that closes '
          'a page route with a name on the root navigator.',
    );
    await tester.pumpAndSettle();
    expect(
      heard(),
      [start],
      reason: 'Once the back button of the system closed the page route with '
          'a name, the page of the router below it is heard of once.',
    );

    // Code takes it away from below a dialog, as a step of the onboarding
    // closes its screen once the user is done: the page of the router below
    // it is the screen again, with the dialog over it.
    final removed = named('fixture.past');
    unawaited(root.push(removed));
    await tester.pumpAndSettle();
    expect(heard(), [past], reason: 'The page route with a name is heard of.');
    unawaited(
      showDialog<void>(
        context: shown('fixture.past'),
        builder: (_) => const Text('dialog'),
      ),
    );
    await tester.pumpAndSettle();
    root.removeRoute(removed);
    await tester.pumpAndSettle();
    expect(
      heard(),
      [start],
      reason: 'Once code removes a page route with a name from below a '
          'dialog, the page of the router below it is heard of once.',
    );
    Navigator.of(shown('dialog')).pop();
    await tester.pumpAndSettle();
    expect(
      heard(),
      isEmpty,
      reason: 'The page of the router below a dialog that closes stayed the '
          'screen.',
    );

    // A page that the router pushes while it is on top: over it on the root
    // navigator, or below it in a branch of the main navigation, for a
    // route of the main navigation, which is up to the app.
    unawaited(root.push(named('fixture.past')));
    await tester.pumpAndSettle();
    expect(heard(), [past], reason: 'The page route with a name is heard of.');
    const details = ('fake_feature.details', '/fake_feature/details/7');
    Object? pushed = 'not completed';
    unawaited(
      shown('fixture.past')
          .nav
          .fakeFeature
          .details(id: 7)
          .push<Object?>()
          .then((value) => pushed = value),
    );
    await tester.pumpAndSettle();
    if (find.text('fixture.past').evaluate().isEmpty) {
      expect(
        heard(),
        [details],
        reason: 'A page that the router pushes over a page route with a name '
            'is heard of once.',
      );
      root.pop('closed');
      await tester.pumpAndSettle();
      expect(pushed, 'closed', reason: 'The push completes with its value.');
      expect(
        heard(),
        [past],
        reason: 'Once the page of the router over it closes, the page route '
            'with a name is the screen again, heard of once, and the page of '
            'the router below it not before it.',
      );
      root.pop();
      await tester.pumpAndSettle();
      expect(
        heard(),
        [start],
        reason: 'Once the page route with a name closes, the page of the '
            'router below it is heard of once.',
      );
    } else {
      expect(
        heard(),
        isEmpty,
        reason: 'A page that the router shows below a page route with a name, '
            'as in a branch of the main navigation, is no screen while that '
            'route covers it.',
      );
      root.pop();
      await tester.pumpAndSettle();
      expect(
        heard(),
        [details],
        reason: 'Once the page route with a name closes, the page that the '
            'router showed below it is heard of once.',
      );
    }

    // go() from it shows its location in place of the stack. The page route
    // with a name goes with the page of the router below it, unless the
    // router keeps that page, which is up to the router. The matrix writes
    // the locations that a router shows from any page into
    // locations_from_any_page.dart, and an app may have none.
    if (locationsFromAnyPage.isEmpty) return;
    final asked = locationsFromAnyPage.first;
    unawaited(root.push(named('fixture.past')));
    await tester.pumpAndSettle();
    expect(
      heard(),
      [
        isA<(String?, String)>()
            .having((screen) => screen.$1, 'route', 'fixture.past')
      ],
      reason: 'The page route with a name is heard of under its name.',
    );
    appRouter.navigatorOf(shown('fixture.past')).go(asked);
    await tester.pumpAndSettle();
    final stays = find.text('fixture.past').evaluate().isNotEmpty;
    expect(
      heard(),
      stays ? isEmpty : [(asked.routeName, asked.path)],
      reason: stays
          ? 'A page route with a name stays the screen while the page of the '
              'router below it stays, whatever location that page shows.'
          : 'go() from a page route with a name shows its location in place '
              'of the stack, with which the route went: the location is heard '
              'of once, and the route with a name not again.',
    );
  }, timeout: const Timeout(Duration(minutes: 2)));
}
