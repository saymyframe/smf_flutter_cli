// A test of what only go_router does, which continuous integration runs in
// the apps of the fixture modules with go_router: go_router gives a route
// that has only a builder a page by the class of the root of the app, a
// MaterialPage under the MaterialApp of the material library that it
// imports, and a page with no transition under any other root, such as the
// MaterialApp of package:material_ui, for which Flutter 3.50 deprecates the
// material library of Flutter. That MaterialApp builds a WidgetsApp, which
// go_router takes for neither of the apps that it knows. So the test shows
// the router of the app under a WidgetsApp: each page of each navigator is a
// MaterialPage, those of the main navigation and of the error screen too, a
// page that a push shows comes in with a transition, and on iOS a swipe
// from the left edge of the screen takes it away. It uses what the tests of
// router_screens share, which every app that it applies to has.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:{{app_name}}/core/router/app_router.dart';
import 'package:{{app_name}}/core/router/navigation.dart';
import 'package:{{app_name}}/features/fake_feature/fixture_home_screen.dart';

import 'screens.dart';

/// The start screen of the app, as the listeners of the screen hear of it.
const _startScreen = ('fake_feature.home', '/fake_feature');

/// Checks that each page of each navigator of the router, those of the
/// branches of the main navigation that are not selected included, is a
/// MaterialPage, at [step].
void _expectMaterialPages(WidgetTester tester, String step) {
  final navigators = tester.stateList<NavigatorState>(
    find.byType(Navigator, skipOffstage: false),
  );
  expect(navigators, isNotEmpty, reason: 'The router shows a navigator.');
  for (final navigator in navigators) {
    for (final page in navigator.widget.pages) {
      expect(
        page,
        isA<MaterialPage<Object?>>(),
        reason: '$step: the router builds the page ${page.name} itself, a '
            'MaterialPage, whatever the class of the root of the app.',
      );
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
    'every page is a MaterialPage under a root that go_router does not take '
    'for a MaterialApp, and a pushed page comes in with a transition and '
    'goes with a swipe from the edge on iOS',
    (tester) async {
      await startApp(tester);
      expect(heard(), [_startScreen]);
      final router = appRouter.config as GoRouter;
      final app = tester.widget<WidgetsApp>(find.byType(WidgetsApp));

      // The router of the app under a WidgetsApp with the texts of the app.
      // The tree of the app leaves first, so that go_router builds its
      // navigators anew and looks for the class of the root again.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        WidgetsApp.router(
          routerConfig: router,
          color: const Color(0xFF000000),
          locale: app.locale,
          supportedLocales: app.supportedLocales,
          localizationsDelegates: app.localizationsDelegates,
        ),
      );
      await tester.pumpAndSettle();
      heard();
      expect(
        find.byType(MaterialApp),
        findsNothing,
        reason: 'go_router finds no MaterialApp above its navigators. '
            'Otherwise the steps below test nothing.',
      );
      expect(find.byType(FixtureHomeScreen), findsOneWidget);
      _expectMaterialPages(tester, 'The start screen');

      // A page that a push shows comes in with a transition. The test does
      // not wait for push(), which completes once the page goes.
      Object? pushed = 'not completed';
      unawaited(
        tester
            .element(find.byType(FixtureHomeScreen))
            .nav
            .fakeFeature
            .home()
            .push<Object?>()
            .then((value) => pushed = value),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final route = ModalRoute.of(
        tester.element(find.byType(FixtureHomeScreen).last),
      )!;
      expect(
        route.animation!.value,
        allOf(greaterThan(0), lessThan(1)),
        reason: 'The page of a push comes in with a transition, so 50 ms in '
            'it has not come in yet.',
      );
      await tester.pumpAndSettle();
      expect(heard(), [_startScreen]);
      _expectMaterialPages(tester, 'A page that a push showed');

      // On iOS, a swipe from the left edge of the screen takes it away.
      expect(
        find.byType(FixtureHomeScreen, skipOffstage: false),
        findsNWidgets(2),
      );
      await tester.dragFrom(const Offset(2, 300), const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(
        find.byType(FixtureHomeScreen, skipOffstage: false),
        findsOneWidget,
        reason: 'A swipe from the left edge of the screen takes the page of '
            'a push away on iOS.',
      );
      expect(heard(), [_startScreen]);
      expect(pushed, isNull);

      // The error screen of go_router for a location that it cannot show is
      // on such a page too.
      router.go('/no/such/screen');
      await tester.pumpAndSettle();
      expect(heard(), [(null, '/no/such/screen')]);
      _expectMaterialPages(tester, 'The error screen');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
