/// The tests that the matrix of CI adds to the apps of the fixture modules,
/// which this package keeps in its `app_tests`, and the roles whose
/// contract they check with every provider; `tool/matrix.dart` runs them.
/// And those of the app of several providers, which
/// `tool/several_providers_matrix.dart` runs.
library;

import 'package:fake_infra/fake_infra.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_flutter_cli/matrix.dart';
import 'package:smf_flutter_cli/matrix_app_tests.dart';

/// The tests of the apps of the fixture modules, and the roles whose
/// contract they check with every provider: the router role and the layout
/// role, whose providers call the listeners of the screen, and whose layout
/// shows the strip of the main navigation, the DI role, the events role,
/// the preferences role, the localization role, the theme role, the app
/// entry role, whose provider builds the root that follows the theme mode
/// and shows the screen of a failed start, the auth role,
/// the onboarding screen role, the notifications role, the push role, the
/// purchases role, the env role, the REST role, the remote config role, the
/// review role, the feedback role, the ads role, the analytics role, whose
/// providers keep the setting of collection, and the state management role,
/// whose providers follow the values that the controllers of the app keep.
///
/// They select the apps with a provider of a role by the roles of the app,
/// whichever module provides it, and name the fixture modules whose files
/// they use: the fixture features, the second of which has routes that ask
/// for a condition, the fixture gates and the fixture late gate, whose
/// guards of the routes a test closes and opens, the fixture analytics and
/// the fixture screen log, whose listeners of the screen note what they
/// hear, the platform side of the fixture analytics, which a test answers
/// as a device, the fixture setting, whose restorers note what they read,
/// the fixture theme, whose colour a test changes, the module that uses the
/// fixture clock, which shows an hour on a clock of 24 hours or of 12, and
/// the fixture steps of the onboarding, whose actions note their calls, and
/// the module that reads values of .env, whose keys a test gives values,
/// the module that makes requests through the REST role, and the fixture
/// whose start-up fails when a test says so.
/// The tests of each role must fail on the providers of the role with a
/// known bug of `brokenProviders`, first on the expectation that the bug
/// breaks, whose message has the reason that the registry gives, such as
/// the `reason:` of the expectation.
Future<MatrixAppTests> fixtureAppTests() async {
  final appTests = await appTestsDirectoryOf('fixture_registry');
  return MatrixAppTests(
    [
      // The platform side of the fixture providers of crash reporting and
      // analytics, which their start-up and services reach, for the tests
      // of every module of the apps with them.
      ...await _fixtureMocks(),
      // The listeners of the screen, the navigator observers, the back
      // button of the system, which the router handles when it closes a
      // route and leaves to the system otherwise, on its error screen as
      // on any other page, push() and replace() on that screen, and the
      // configuration of the router, which it creates once, whichever
      // module provides the router: the tests start the app with main()
      // and navigate through the navigation facade of the router role.
      // The listeners hear of a page route with a name that code shows on
      // the root navigator past the router too, under its name, and of no
      // dialog and no route without a name over it.
      // And the screen of the role for a location that the router cannot
      // show, which the router shows as the page of that error screen, in
      // the language of the app, whose button shows the screen that the
      // app starts on: the matrix writes the texts of the screen for the
      // tests in each language of the app, from the data of the router
      // role and of the localization role, and the cell of the app.
      MatrixAppTest(
        '$appTests/router_screens',
        appliesTo: _hearsScreens,
        generatedFiles: _routerScreensFilesOf,
        roles: {routerRole},
      ),
      // The listeners of the screen, which the router calls each on its
      // own, whichever module provides it: a listener that throws keeps no
      // other from hearing the screen. The apps it applies to have two
      // listeners, those of the fixture analytics and of the fixture screen
      // log, and the tests of router_screens, whose helpers it uses.
      MatrixAppTest(
        '$appTests/router_listeners',
        appliesTo: (app) =>
            _hearsScreens(app) &&
            app.modules.contains(const ModuleId('fake_screen_log')),
        roles: {routerRole},
      ),
      // The guards of the routes, which the router asks about every location
      // before it shows it, and tells of its pages when one of them starts
      // or stops allowing, whichever module provides the router: the tests
      // close and open the gates of the fixture gates, whose guards then
      // keep the user from the screens of the fixture feature, and the
      // fixture late gate, whose guard is of a later stage, though its
      // module comes first, and does not bring the user back. The apps it
      // applies to have the tests of router_screens, whose helpers it uses.
      MatrixAppTest(
        '$appTests/router_guards',
        appliesTo: (app) => _hearsScreens(app) && _hasGates(app),
        roles: {routerRole},
      ),
      // A guard that stands for a condition, which keeps the user only from
      // the routes that ask for it, whichever module provides the router:
      // three routes of the second fixture feature ask for the condition
      // of the fixture badge role, one of them below a route that asks for
      // nothing, and the third guard of the fixture gates stands for it,
      // with the flow of the first, a gate. The tests take the badge away
      // and give it back, next to the gates, also while a page that asks
      // for the condition is on the stack. A request for such a route opens
      // the flow of the guard over the page that the user is on: back
      // returns to that page, and once the condition holds the router does
      // what was asked. The apps it applies to have the tests of
      // router_screens and of router_guards, whose helpers it uses.
      MatrixAppTest(
        '$appTests/router_conditions',
        appliesTo: (app) =>
            _hearsScreens(app) &&
            _hasGates(app) &&
            app.modules.contains(const ModuleId('fake_second')),
        roles: {routerRole},
      ),
      // A request for a route that asks for a condition, which opens the
      // target of the guard of the condition once, and the router throws
      // nothing, whichever module provides the router: in the apps with the
      // two fixture features and the fixture gates. It needs fewer modules
      // than the tests of router_conditions, so the app of a router with a
      // known bug that fails it has few other tests.
      MatrixAppTest(
        '$appTests/router_flow_opens',
        appliesTo: (app) =>
            _hearsScreens(app) &&
            app.modules.contains(const ModuleId('fake_gate')) &&
            app.modules.contains(const ModuleId('fake_second')),
        roles: {routerRole},
      ),
      // The guards over the fallback screen of the app entry, the location
      // `/`, which is no route of a module, whichever module provides the
      // router: in the apps with the fixture gates in which no route starts
      // the app, as the router role chose it.
      MatrixAppTest(
        '$appTests/router_guards_fallback',
        appliesTo: (app) =>
            app.hook!.presentRoles.contains(routerRole) &&
            routerRole.startIn(routerRole.hookInput(app.hook!)) == null &&
            app.modules.contains(const ModuleId('fake_gate')),
        roles: {routerRole},
      ),
      // The guards with a page shown over the main navigation, whichever
      // modules provide the router and the layout: once a guard allows
      // again, the user is back in the main navigation, on the destination
      // that the page of the second fixture feature was pushed from, or,
      // after the guard of the fixture late gate, which does not bring the
      // user back, on the screen that the app starts on. No branch keeps a
      // page that the guard kept the user from, also when the guard allows
      // again in the turn in which it stopped allowing, or while the
      // transition to its target is on its way. And the flow of a guard
      // that stands for a condition opens over the main navigation, which
      // stays below it with its destination selected and the pages of its
      // branches. The apps it applies to have the tests of router_screens
      // and of router_guards, whose helpers it uses.
      MatrixAppTest(
        '$appTests/layout_guards',
        appliesTo: (app) =>
            _hearsScreens(app) &&
            app.hook!.presentRoles.contains(layoutRole) &&
            app.modules.contains(const ModuleId('fake_second')) &&
            _hasGates(app),
        roles: {routerRole},
      ),
      // The fallback screen of the app entry, which the router shows when
      // no route starts the app, as the router role chose it, whichever
      // module provides the router, and which the listener of the fixture
      // screen log hears of.
      MatrixAppTest(
        '$appTests/router_fallback',
        appliesTo: (app) =>
            app.hook!.presentRoles.contains(routerRole) &&
            routerRole.startIn(routerRole.hookInput(app.hook!)) == null &&
            app.modules.contains(const ModuleId('fake_screen_log')),
        roles: {routerRole},
      ),
      // The listeners of the screen as the user switches between the
      // destinations of the two fixture features, whichever modules provide
      // the router and the layout: the test selects a destination through
      // the AppShell of the layout role. Every listener of the app hears of
      // each switch, those of the fixture analytics and of the fixture
      // screen log, and each navigator of a branch has observers of its
      // own. And the router refuses to push a location in the main
      // navigation from the page outside it of the second fixture feature,
      // shown over it, or to replace that page with one. And go() to that
      // page and back to a destination throws nothing, in one turn and
      // while the transition to the page is on its way. And the labels of
      // the destinations follow the language of the app: the matrix writes
      // them for the test in each language of the app, from the data of the
      // layout role and of the localization role, or in English alone for
      // an app without texts. The apps they apply to have the tests of
      // router_screens, whose helpers they use.
      MatrixAppTest(
        '$appTests/layout_screens',
        appliesTo: (app) =>
            _hearsScreens(app) &&
            app.hook!.presentRoles.contains(layoutRole) &&
            app.modules.contains(const ModuleId('fake_second')) &&
            app.modules.contains(const ModuleId('fake_screen_log')),
        generatedFiles: _destinationLabelsOf,
        roles: {routerRole, layoutRole},
      ),
      // The strip of the main navigation, whichever module provides the
      // layout: on every destination, the layout shows it once, as wide as
      // the main navigation, below the screen of the destination and above
      // its bar, and gives it in its MediaQuery the part of the inset of
      // the device at the bottom that it covers. The apps it applies to
      // have a main navigation that the app starts in, and modules that
      // give the strip what to show, such as the second fixture feature.
      MatrixAppTest(
        '$appTests/layout_strip',
        appliesTo: _showsStrip,
        roles: {layoutRole},
      ),
      // What only go_router does: notifications of its delegate that leave
      // the page on top as it is, such as a refresh of its routes, which
      // the listeners of the screen do not hear of, a push() that still
      // completes with the value of its page after a refresh, and the back
      // button of the system on its error screen for a location that only
      // GoRouter can be asked for, where its delegate has no page to close,
      // and once the root of the app is mounted anew over the router. And
      // push() and replace() while go_router has no page of a route to push
      // over or to replace, on that error screen and before its first
      // location, which it gets as go() gives it a location. And the page
      // of each route under a root that go_router does not take for a
      // MaterialApp, which comes in with a transition and goes with the
      // back swipe of iOS. It checks no role, so it names its module, as
      // `tools/app_tests_test.dart` lets it. The apps it applies to have the
      // tests of router_screens, whose helpers it uses.
      MatrixAppTest(
        '$appTests/go_router_screens',
        appliesTo: (app) =>
            _hearsScreens(app) &&
            app.modules.contains(const ModuleId('go_router')),
      ),
      // What only go_router does with the branches of the main navigation:
      // it keeps their pages with the route of the main navigation for as
      // long as a page of that route is in the widget tree, so the router of
      // the module gives it a new route each time the main navigation leaves
      // its pages. After a go() out of the main navigation and back, in one
      // turn and while the transition is on its way too, each branch is on
      // its destination. And the error screen of a location that the
      // redirect of a route refused stays when go_router gets its new
      // routes. It checks no role, so it names its module, as
      // `tools/app_tests_test.dart` lets it. The apps it applies to have a
      // layout and both fixture features, whose destinations and page
      // outside the main navigation it goes between, and the tests of
      // router_screens, whose helpers it uses.
      MatrixAppTest(
        '$appTests/go_router_branches',
        appliesTo: (app) =>
            _hearsScreens(app) &&
            app.hook!.presentRoles.contains(layoutRole) &&
            app.modules.contains(const ModuleId('fake_second')) &&
            app.modules.contains(const ModuleId('go_router')),
      ),
      // What only go_router does about the flow of a guard that stands for
      // a condition: a refresh of its routes while the flow is open, after
      // which the push that waits still completes with the value of its
      // page, and the pages stay; a request on its error screen, which it
      // gets as go() gives it a location and asks about in its redirect;
      // two links in one turn, for which it opens the flow once, and a
      // second link to the page on top, which keeps that page; and the
      // calls of go_router that the router makes itself, within which its
      // redirect does not ask the guards. It checks no role, so it names
      // its module, as `tools/app_tests_test.dart` lets it. The apps it
      // applies to have the tests of router_conditions, whose helpers it
      // uses with those of router_screens and of router_guards.
      MatrixAppTest(
        '$appTests/go_router_conditions',
        appliesTo: (app) =>
            _hearsScreens(app) &&
            _hasGates(app) &&
            app.modules.contains(const ModuleId('fake_second')) &&
            app.modules.contains(const ModuleId('go_router')),
      ),
      // What only bottom_tabs does: its bar shows a tab with the label of
      // each destination, in the language of the app, a tap on a tab
      // selects the destination, and the strip of the main navigation is
      // above the bar, or at the bottom with one destination. It checks no
      // role, so it names its module, as `tools/app_tests_test.dart` lets
      // it. The apps it applies to have the tests of router_screens, whose
      // helpers it uses, those of layout_screens, whose labels of the
      // destinations it reads, and both fixture features, whose
      // destinations it taps and whose strip it measures.
      MatrixAppTest(
        '$appTests/bottom_tabs_screens',
        appliesTo: (app) =>
            _hearsScreens(app) &&
            app.modules.contains(const ModuleId('fake_second')) &&
            app.modules.contains(const ModuleId('fake_screen_log')) &&
            app.modules.contains(const ModuleId('bottom_tabs')),
      ),
      // The services of the apps with the DI role, whichever module provides
      // it, the test that the CLI keeps: only in the apps whose services
      // have every lifetime, those of the fixture services, so that it runs
      // flutter test in a few apps.
      await diRoleAppTest(lifetimes: DiLifetime.values.toSet()),
      // The fixture services, whichever module provides the DI role:
      // resetDependencies() disposes of those that the container created,
      // in the reverse order of their registration, and creates no lazy
      // singleton only to dispose of it. The functions of the fixture
      // services note what they do.
      MatrixAppTest(
        '$appTests/di_disposal',
        appliesTo: (app) =>
            app.hook!.presentRoles.contains(diRole) &&
            app.modules.contains(FakeRegistrationsModule.id),
        roles: {diRole},
      ),
      // The events of the apps with the events role, whichever module
      // provides it, the test that the CLI keeps: only in the apps with
      // every module, which run flutter test for other tests already.
      await eventsRoleAppTest(among: (app) => app.everyModuleWith != null),
      // The preferences of the apps with the preferences role, whichever
      // module provides it, the test that the CLI keeps: only in the apps
      // with every module, which run flutter test for other tests already.
      // There the fixture preferences provide the role.
      await preferencesRoleAppTest(
        among: (app) => app.everyModuleWith != null,
      ),
      // The restorers of the fixture setting, whichever module provides the
      // preferences role: the start-up gives each the preferences, the next
      // start what the setting saved, and one that throws keeps no other
      // from restoring. Only in the apps with every module, which run
      // flutter test for other tests already.
      MatrixAppTest(
        '$appTests/preferences_restorers',
        appliesTo: (app) =>
            app.everyModuleWith != null &&
            app.hook!.presentRoles.contains(preferencesRole) &&
            app.modules.contains(FakePreferencesUserModule.id),
        roles: {preferencesRole},
      ),
      // The languages and the texts of the apps with the localization
      // role, whichever module provides it, the test that the CLI keeps:
      // only in the apps with every module, which run flutter test for
      // other tests already, and whose second fixture feature has texts in
      // two languages of the app.
      await localizationRoleAppTest(
        among: (app) => app.everyModuleWith != null,
      ),
      // The routes of the apps with a router, whichever module provides it,
      // the test that the CLI keeps: only in the apps with every module,
      // which run flutter test for other tests already, and whose layout
      // shows the destinations of both fixture features.
      await routerWalkAppTest(among: (app) => app.everyModuleWith != null),
      // That walk of the routes while a guard keeps the user out, as on a
      // device, where no test opens a guard: with a gate of the fixture
      // gates closed, the walk expects the target of its guard in place of
      // each location outside its flow, as the router role says, whichever
      // module provides the router. And once the gate opens, it expects the
      // screen that the app starts on in place of each location of a flow,
      // which is over. The apps it applies to have the walk, and the tests
      // of router_screens, whose helpers it uses.
      MatrixAppTest(
        '$appTests/router_walk_guards',
        appliesTo: (app) =>
            app.everyModuleWith != null && _hearsScreens(app) && _hasGates(app),
        roles: {routerRole},
      ),
      // The theme mode of the apps with the theme role, whichever module
      // provides it, the test that the CLI keeps, which is a test of the
      // app entry role too: only in the apps with every module, which run
      // flutter test for other tests already. There the fixture theme
      // provides the role, whose themes read a colour from the context of
      // the root.
      await themeRoleAppTest(among: (app) => app.everyModuleWith != null),
      // The flavor of a running app, whichever module provides the app
      // entry, the test that the CLI keeps: only in the apps with every
      // module, which run flutter test for other tests already.
      await flavorsAppTest(among: (app) => app.everyModuleWith != null),
      // Less motion in the whole app for a user who asked the device for it,
      // whichever module provides the app entry, the test that the CLI keeps:
      // only in the apps with every module, which run flutter test for other
      // tests already.
      await reducedMotionAppTest(among: (app) => app.everyModuleWith != null),
      // A start-up that fails, whichever module provides the app entry:
      // main() shows the screen of a failed start of the template of the
      // role in place of the app, which it does not run, and reports the
      // error once, also to the handlers that the start-up set up before it
      // failed. The fixture whose start-up fails when the test says so is
      // in the app of its own and in the apps with every module.
      MatrixAppTest(
        '$appTests/failed_start',
        appliesTo: (app) => app.modules.contains(FakeStartFailureModule.id),
        roles: {appEntryRole},
      ),
      // The look of the fixture theme, whose themes read a colour from the
      // context of the root, through a widget that the fixture puts around
      // the root: when the test changes the colour, the screens get the
      // themes of the new colour. A test of the app entry role, whose
      // provider builds the root: the root rebuilds when an inherited widget
      // that its arguments read notifies. Only in the apps with every
      // module, which run flutter test for other tests already.
      MatrixAppTest(
        '$appTests/theme_look',
        appliesTo: (app) =>
            app.everyModuleWith != null &&
            app.modules.contains(FakeThemeModule.id),
        roles: {appEntryRole},
      ),
      // The steps of the onboarding in the apps with the onboarding screen
      // role, whichever module provides it: a new screen shows each step
      // that its showIf keeps when the screen opens, on a page of its own,
      // in the order of the role, with its icon, its title as a header and
      // its labels in the language of the app; the button of the action
      // calls the action once with the context of the screen, takes no tap
      // until its future completes and then shows the next page, also when
      // the action fails; and that of later shows it without the action. A
      // screen that the action shows over the onboarding, on the navigator
      // at the root of the app, stays there, also while the guards of the
      // routes notify in an app with the fixture gates, so the test is one
      // of the router role too. The matrix writes the screen and the texts
      // of the steps for the tests, from the data of the role and of the
      // localization role, and the guards of the routes that the tests
      // change, and the tests take the two steps of the fixture steps, whose
      // actions note their calls. Only in the apps with every module whose
      // modules give the role steps, which run flutter test for other tests
      // already.
      _onboardingScreenRoleTest(appTests),
      // Sign-in in the apps with the auth role, whichever module provides
      // it, the test that the CLI keeps: in every app with the role, since
      // it must hold in each mode of the role. Those are the apps of the
      // fixture sign-in alone, without a router and with each of the two in
      // the default mode and with a router in each other mode, the apps of
      // the fixture way to sign in, and the apps with every module, which
      // the matrix has once more for the other modes.
      await authRoleAppTest(),
      // The ways to sign in of the apps with the auth role whose modules
      // give the role one, whichever modules provide the role and the ways
      // to sign in, the test that the CLI keeps: the service takes the
      // credentials of identities of each issuer of the app as the role
      // says, and the session signs in with the credential that the
      // function of each way to sign in returns, in each mode of the role.
      // Those are the apps of the fixture way to sign in, with the fixture
      // sign-in, and the apps with every module.
      await authMethodsAppTest(),
      // The notifications of the apps with the notifications role,
      // whichever module provides it, the test that the CLI keeps: only in
      // the apps with every module, which run flutter test for other tests
      // already. There the fixture notifications provide the role.
      await notificationsRoleAppTest(
        among: (app) => app.everyModuleWith != null,
      ),
      // The step of the onboarding that asks for the permission to show
      // notifications, the test that the CLI keeps: only in the apps with
      // every module, which run flutter test for other tests already. There
      // the fixture notifications provide the role, and the fixture
      // onboarding the onboarding screen. No app of the matrix of the
      // fixtures has the notifications role and the settings screen role,
      // so the test of the entry of the notifications on that screen, which
      // the CLI keeps too, has none to run in.
      await notificationsStepAppTest(
        among: (app) => app.everyModuleWith != null,
      ),
      // The push messages of the apps with the push role, whichever module
      // provides it, the test that the CLI keeps: only in the apps with
      // every module, which run flutter test for other tests already. There
      // the fixture push messages provide the role, whose device gets its
      // address a while after the first start, and the fixture
      // notifications the notifications role, which the push role
      // requires.
      await pushRoleAppTest(among: (app) => app.everyModuleWith != null),
      // The address that follows the session, in the apps with the push
      // role and the auth role, whichever modules provide them, the test
      // that the CLI keeps: only in the apps with every module, where the
      // fixture push messages and the fixture sign-in provide the roles.
      await pushSessionAppTest(among: (app) => app.everyModuleWith != null),
      // The purchases of the apps with the purchases role, whichever module
      // provides it, the test that the CLI keeps: only in the apps with
      // every module, which run flutter test for other tests already. There
      // the fixture purchases provide the role, with the fixture sign-in,
      // which the role uses.
      await purchasesRoleAppTest(among: (app) => app.everyModuleWith != null),
      // The purchases of the users of the session in the apps with the
      // purchases role and the auth role, whichever modules provide them,
      // the test that the CLI keeps: only in the apps with every module,
      // which the matrix has once more for each other mode of the auth role.
      await purchasesSessionAppTest(
        among: (app) => app.everyModuleWith != null,
      ),
      // The purchases of the user of the device in the apps with the
      // purchases role and without the auth role, whichever module provides
      // the purchases, the test that the CLI keeps: the apps of the fixture
      // purchases alone, with the texts of the app and without them, since
      // every app with every module has the fixture sign-in.
      await purchasesDeviceAppTest(),
      // The reviews of the apps with the review role, whichever module
      // provides it, the test that the CLI keeps: only in the apps with
      // every module, which run flutter test for other tests already.
      // There the fixture reviews provide the role, next to the fixture
      // preferences and the fixture values of .env, which the role
      // requires.
      await reviewRoleAppTest(among: (app) => app.everyModuleWith != null),
      // No review is due while the user is in the flow of a guard of the
      // routes, whichever modules provide the router and the review role:
      // while a gate of the fixture gates does not allow, and while the
      // target of the guard of the badge, which stands for a condition, is
      // open over a page, the router telling the listener of the screen
      // that the template of the review role gives it; and the app asks
      // once out of every flow. So the test is one of the router role too.
      // Only in the apps with every module that have the gates, which run
      // flutter test for other tests already, and whose tests of the
      // review role, of router_screens, of router_guards and of
      // router_conditions it uses the helpers of.
      MatrixAppTest(
        '$appTests/review_flows',
        appliesTo: (app) =>
            app.everyModuleWith != null &&
            app.hook!.presentRoles.contains(reviewRole) &&
            _hearsScreens(app) &&
            _hasGates(app) &&
            app.modules.contains(const ModuleId('fake_second')),
        roles: {reviewRole, routerRole},
      ),
      // The ads of the apps with the ads role, whichever module provides
      // it, the test that the CLI keeps: only in the apps with every module,
      // which run flutter test for other tests already. There the fixture
      // ads provide the role on a device of the European Economic Area, and
      // the main navigation, which the apps start in, shows their banner in
      // its strip.
      await adsRoleAppTest(among: (app) => app.everyModuleWith != null),
      // A user with premium access sees no ads, whichever modules provide
      // the ads and the purchases, the test that the CLI keeps: in the apps
      // with every module, where the fixture purchases sell a plan.
      await adsPremiumAppTest(among: (app) => app.everyModuleWith != null),
      // Neither the consent form of the ads nor an interstitial ad shows
      // while the user is in the flow of a guard of the routes, whichever
      // modules provide the router and the ads role: while a gate of the
      // fixture gates does not allow, and while the target of the guard of
      // the badge, which stands for a condition, is open over a page, the
      // router telling the listener of the screen that the template of the
      // ads role gives it; and both show out of every flow. So the test is
      // one of the router role too. Only in the apps with every module that
      // have the gates, which run flutter test for other tests already, and
      // whose tests of the ads role, of router_screens, of router_guards and
      // of router_conditions it uses the helpers of.
      MatrixAppTest(
        '$appTests/ads_flows',
        appliesTo: (app) =>
            app.everyModuleWith != null &&
            app.hook!.presentRoles.contains(adsRole) &&
            _hearsScreens(app) &&
            _hasGates(app) &&
            app.modules.contains(const ModuleId('fake_second')),
        roles: {adsRole, routerRole},
      ),
      // The values of .env in the apps with the env role whose modules give
      // the role keys, whichever module provides it, the test that the CLI
      // keeps: only in the apps with every module, which run flutter test
      // for other tests already. There the fixture values of .env provide
      // the role, and the module that reads values of .env gives it three
      // keys, whose values the test of that module gives the app.
      await envRoleAppTest(among: (app) => app.everyModuleWith != null),
      // The module that reads values of .env, fake_env_user: it reads the
      // value of each of its keys from AppEnv, whichever module provides the
      // env role. Its tests give its keys the values that the test of the
      // env role checks: one in double quotes, one empty, and one that .env
      // lacks. Only in the apps with every module, which run flutter test
      // for other tests already. It tests a module, so it names no role.
      MatrixAppTest(
        '$appTests/env_variables',
        appliesTo: (app) =>
            app.everyModuleWith != null &&
            app.hook!.presentRoles.contains(envRole) &&
            app.modules.contains(FakeEnvUserModule.id),
        envValues: (app) => _fixtureValues,
      ),
      // The requests of the apps with the REST role, whichever module provides
      // it, the test that the CLI keeps: only in the apps with every module,
      // which run flutter test for other tests already. There the fixture
      // REST provides the role on dart:io, next to the fixture sign-in, which
      // the role uses.
      await restRoleAppTest(among: (app) => app.everyModuleWith != null),
      // The requests of the users of the session in the apps with the REST
      // role and the auth role, whichever modules provide them, the test that
      // the CLI keeps: only in the apps with every module, which the matrix
      // has once more for each other mode of the auth role.
      await restSessionAppTest(among: (app) => app.everyModuleWith != null),
      // The values of remote config of the apps with the remote config role,
      // whichever module provides it, the test that the CLI keeps: in the apps
      // with every module, which run flutter test for other tests already,
      // and where the module that reads parameters gives the role one of each
      // type, and in the apps whose modules give the role no parameter, which
      // ask the backend nothing, such as that of the fixture remote config
      // alone. The test takes them apart by the data of the role.
      await remoteConfigRoleAppTest(
        among: (app) =>
            app.everyModuleWith != null || _parametersOf(app).isEmpty,
      ),
      // The way through which the users of the apps with the feedback role
      // write to the developer, whichever module provides it, the test that
      // the CLI keeps: appFeedback over a service of the test, and the
      // service of the provider on the device of its mocks. Only in the apps
      // with every module, which run flutter test for other tests already.
      // There the fixture feedback provides the role, on a device that has
      // an app that takes what the user writes and says no when it is asked
      // whether it has one.
      await feedbackRoleAppTest(among: (app) => app.everyModuleWith != null),
      // The bridges of the state manager of the apps whose modules and roles
      // give the state management role values that their controllers keep,
      // whichever modules provide the roles, the test that the CLI keeps:
      // the apps with every module, where the fixture state managers
      // provide the role, next to the fixture theme, texts, sign-in,
      // purchases, notifications, push messages and remote config, whose
      // templates give it a value each.
      await stateManagementRoleAppTest(),
      // The module that makes requests through the REST role, fake_rest_user:
      // it loads the notes of a server, a body of another shape is a reason of
      // the role, and it cancels its call when it is disposed of, whichever
      // module provides the role. In every app with the module. It tests a
      // module, so it names no role.
      MatrixAppTest(
        '$appTests/rest_consumer',
        appliesTo: (app) => app.modules.contains(FakeRestUserModule.id),
      ),
      // Whether an app collects analytics before its code chose, the mode
      // option of the analytics role, --analytics-collection, and what the
      // code chose, which every provider keeps across starts, whichever
      // modules provide the role: in the apps with every module, which the
      // matrix has once more for the other value of the option. The value
      // comes from the choice of the role. The test looks at the fixture
      // analytics, whose platform side it answers as a device that keeps
      // the setting as the SDK of a provider does.
      MatrixAppTest(
        '$appTests/analytics_collection',
        appliesTo: (app) => _withEveryModule(app, analyticsRole),
        values: (app) => {
          'collected_from_first_start': '${_collectedFromFirstStartOf(app)}',
        },
        roles: {analyticsRole},
      ),
      // The module that uses the fixture clock, whose role has a mode
      // option, --clock-hours: the clock of the app has the hours that the
      // role chose, 24 or 12, and the module shows an hour as that clock
      // has it. Only in the apps with every module, which run flutter test
      // for other tests already, and which the matrix has once more for the
      // other value of the option. It tests a module, so it names no role.
      MatrixAppTest(
        '$appTests/clock_hours',
        appliesTo: (app) =>
            _modeOf(app, _clockHours) != null &&
            app.everyModuleWith != null &&
            app.modules.contains(const ModuleId('fake_clock_user')),
        values: (app) => {'clock_hours': _modeOf(app, _clockHours)!},
      ),
    ],
    testedRoles: {
      routerRole,
      layoutRole,
      diRole,
      eventsRole,
      preferencesRole,
      localizationRole,
      themeRole,
      appEntryRole,
      authRole,
      onboardingScreenRole,
      notificationsRole,
      pushRole,
      purchasesRole,
      envRole,
      restRole,
      remoteConfigRole,
      reviewRole,
      feedbackRole,
      adsRole,
      analyticsRole,
      stateManagementRole,
    },
  );
}

/// The parameters of remote config of [app], an app of the matrix with the
/// remote config role, in the order of the role ([RemoteConfigRole.keysIn]).
List<AppRemoteConfigKey> _parametersOf(MatrixApp app) =>
    remoteConfigRole.keysIn(remoteConfigRole.hookInput(app.hook!));

/// Whether [app], an app with the analytics role, collects analytics from
/// its first start, as the role chose (`--analytics-collection`): from the
/// choice of the role, which an app that got no value of the option has too,
/// not from the options that the matrix gives `smf create`.
bool _collectedFromFirstStartOf(MatrixApp app) =>
    analyticsRole.collectionIn(analyticsRole.hookInput(app.hook!)) ==
    AnalyticsCollection.on;

/// The values that the test of the module that reads values of .env gives
/// its keys in the file of the values of an app: a value that goes into the
/// file in double quotes, since it has white space and a `#`, an empty
/// value, and none, which removes the line of the key, as of a key that the
/// file lacks.
final Map<String, String?> _fixtureValues = {
  FakeEnvUserModule.keys[0].name: 'the first value # of the fixture',
  FakeEnvUserModule.keys[1].name: '',
  FakeEnvUserModule.keys[2].name: null,
};

/// The test of the onboarding screen role, in [appTests], the directory of
/// the app tests of the fixture registry: in the apps with every module
/// whose modules give the role steps, whichever module provides the role.
/// It is a test of the router role too, whichever module provides it: a
/// screen that the action of a step pushes on the root navigator stays,
/// also while the guards of the routes notify in an app with the fixture
/// gates.
MatrixAppTest _onboardingScreenRoleTest(String appTests) => MatrixAppTest(
      '$appTests/onboarding_screen_role',
      appliesTo: (app) =>
          app.everyModuleWith != null && _stepsOf(app).isNotEmpty,
      generatedFiles: _onboardingOf,
      roles: {onboardingScreenRole, routerRole},
    );

/// The steps of the onboarding of [app], an app of the matrix, in the order
/// of the role ([OnboardingScreenRole.stepsIn]), or none in an app without
/// the onboarding screen role.
List<AppOnboardingStep> _stepsOf(MatrixApp app) {
  final hook = app.hook!;
  return hook.presentRoles.contains(onboardingScreenRole)
      ? onboardingScreenRole.stepsIn(onboardingScreenRole.hookInput(hook))
      : const [];
}

/// The path in an app of what the matrix writes for the tests of the
/// onboarding screen role: `onboardingScreen`, the type of the screen of the
/// route that the provider of the role names
/// ([OnboardingScreenRole.screenIn]), and `newOnboardingScreen()`, which
/// creates one as that route does; `stepLanguages`, the codes of the
/// languages of the app in their order ([LocalizationRole.localesIn]), or
/// English alone in an app without the localization role; `appSteps`, the
/// steps of the app in the order of the role, each with its full name and
/// its texts in each of these languages; and `chooseLanguage()`, which puts
/// the app into one of these languages, and does nothing in an app without
/// the localization role.
const onboardingOfAppFile = 'test/onboarding_screen_role/of_app.dart';

/// The file at [onboardingOfAppFile] of [app], an app of the matrix with
/// the onboarding screen role, whose package is [packageName].
///
/// A step shows a text of its owner in a language as the template of the
/// role reads it: the text that the owner gave the localization role under
/// its name, in that language or in English where it has no translation
/// ([LocalizationRole.appTextOf]), and its English text otherwise, as for an
/// owner that does not list that role. Throws a [StateError] if no module
/// names a route of its own as the onboarding screen, which the rules of the
/// role report in an app of the matrix.
///
/// It also writes the file at [onboardingGuardsFile] of [app].
Map<String, String> _onboardingOf(MatrixApp app, String packageName) {
  final hook = app.hook!;
  final input = onboardingScreenRole.hookInput(hook);
  final route = onboardingScreenRole.screenIn(input);
  if (route == null) {
    throw StateError(
      'No module of ${app.name} names a route of its own as the onboarding '
      'screen.',
    );
  }
  final screen = route.route.screen;
  final localized = hook.presentRoles.contains(localizationRole);
  final languages = localized
      ? localizationRole.localesIn(localizationRole.hookInput(hook))
      : const ['en'];
  String textOf(AppOnboardingStep placed, LocalizedText text, String code) {
    final given = localizationRole.appTextOf(input, placed.owner, text)?.text;
    return SmfNames.dartString(
      given == null ? text.en : given.textIn(code) ?? given.en,
    );
  }

  final steps = StringBuffer();
  for (final placed in onboardingScreenRole.stepsIn(input)) {
    final step = placed.step;
    steps
      ..writeln('  (')
      ..writeln('    name: ${SmfNames.dartString(placed.fullName)},')
      ..writeln('    texts: {');
    for (final code in languages) {
      final later = step.later;
      final fields = [
        'title: ${textOf(placed, step.title, code)}',
        'text: ${textOf(placed, step.text, code)}',
        'action: ${textOf(placed, step.action, code)}',
        'later: ${later == null ? 'null' : textOf(placed, later, code)}',
      ];
      steps.writeln(
        '      ${SmfNames.dartString(code)}: (${fields.join(', ')}),',
      );
    }
    steps
      ..writeln('    },')
      ..writeln('  ),');
  }
  final codes = [
    for (final code in languages) SmfNames.dartString(code),
  ].join(', ');
  // The file of the language of the app, which only an app with the
  // localization role has.
  final appLocale =
      ImportRef.app(LocalizationRole.appLocaleFile.substring('lib/'.length))
          .resolveUri(packageName);
  final directives = [
    "import 'package:flutter/widgets.dart';",
    if (localized) "import '$appLocale';",
    "import '${screen.import.resolveUri(packageName)}' as screen;",
  ]..sort();
  return {
    onboardingGuardsFile: _onboardingGuardsOf(app, packageName),
    onboardingOfAppFile: '''
// The onboarding screen of the app and the texts of its steps, which the
// matrix of SMF writes from the data of the onboarding screen role and of
// the localization role of the app for the tests of the onboarding screen
// role.
${directives.join('\n')}

/// The type of the onboarding screen: that of the route that the provider
/// of the onboarding screen role names.
const Type onboardingScreen = screen.${screen.className};

/// Creates an onboarding screen, as the route of the screen does.
Widget newOnboardingScreen() => screen.${screen.className}();

/// The codes of the languages that the tests read the texts of the steps
/// in: those of the app, in their order, or English alone for an app
/// without the localization role.
const List<String> stepLanguages = [$codes];

/// The texts of a step in one language: its title, its text, the label of
/// its action, and the label of its later, or `null` for a step without
/// that button.
typedef StepTexts = ({
  String title,
  String text,
  String action,
  String? later,
});

/// The steps of the onboarding of the app, in the order of the onboarding
/// screen role, each with its full name and its texts by the code of each
/// language of [stepLanguages].
const List<({String name, Map<String, StepTexts> texts})> appSteps = [
$steps];
${localized ? _withStepLanguages : _withoutStepLanguages}''',
  };
}

/// The path in an app of the guards of the routes that the tests of the
/// onboarding screen role change, which the matrix writes for them:
/// `keepOnGate()`, which keeps the user on the target of a gate or lets the
/// user in again, as an onboarding keeps a new user on it with a guard of
/// the routes, and `notifyGuards()`, which has the guards notify though
/// they keep the user from no page that the app shows. In an app with the
/// fixture gates, they change the guards of that module, and in any other
/// app, whose guards the tests cannot change, they do nothing.
const onboardingGuardsFile = 'test/onboarding_screen_role/guards_of_app.dart';

/// The file at [onboardingGuardsFile] of [app], an app of the matrix whose
/// package is [packageName].
String _onboardingGuardsOf(MatrixApp app, String packageName) {
  const intro = '''
// The guards of the routes that the tests of the onboarding screen role
// change, which the matrix of SMF writes for them.''';
  if (!app.modules.contains(const ModuleId('fake_gate'))) {
    return '''
$intro The app has none of the
// guards that the tests change.

/// Does nothing: the app has no gate that the tests close.
void keepOnGate({required bool keep}) {}

/// Does nothing: the app has no guard that the tests have notify.
Future<void> notifyGuards(Future<void> Function() settle) async {}
''';
  }
  final gates = const ImportRef.app('features/fake_gate/fixture_gates.dart')
      .resolveUri(packageName);
  return '''
$intro They are the guards of the
// fixture gates.
import '$gates';

/// Keeps the user on the target of the first guard of the fixture gates
/// while [keep] is `true`, as an onboarding keeps a new user on it with a
/// guard of the routes, and lets the user into the app again once it is
/// `false`.
void keepOnGate({required bool keep}) => fixtureGate.value = !keep;

/// Has the guards of the fixture gates notify, though they keep the user
/// from no page that the app shows: the first gate and the second notify
/// without a change, and the guard of the badge of the fixture stops
/// allowing and allows again while no page asks for the badge. [settle]
/// shows the frames after each notification.
Future<void> notifyGuards(Future<void> Function() settle) async {
  fixtureGate.poke();
  await settle();
  fixtureSecondGate.poke();
  await settle();
  fixtureHolder.value = false;
  await settle();
  fixtureHolder.value = true;
  await settle();
}
''';
}

/// What [onboardingOfAppFile] has in an app with the localization role, to
/// put the app into a language.
const _withStepLanguages = '''

/// Puts the app into [language], one of [stepLanguages], as a choice of the
/// user does.
Future<void> chooseLanguage(String language) =>
    appLocale.choose(Locale(language));
''';

/// What [onboardingOfAppFile] has in an app without the localization role,
/// which is in English, the one language of `stepLanguages`.
const _withoutStepLanguages = '''

/// Does nothing: the app has no localization role, so its steps are in
/// English, the one language of [stepLanguages].
Future<void> chooseLanguage(String language) async {}
''';

/// The name of the mode option of the clock role of the fixtures, which
/// that role, of a package of its own, declares.
const _clockHours = 'clock-hours';

/// The value of the mode option [option] in [app], an app of the matrix,
/// as the role with that option chose it, or `null` in an app without that
/// role: the value that the template of the role gives the option for its
/// choice ([RoleTemplate.optionsOf]), as the contract harness reads the
/// mode of an app.
///
/// It comes from the choice of the role, which an app that got no value of
/// the option has too, not from the options that the matrix gives
/// `smf create` ([MatrixApp.roleOptions]). The test of a role of
/// `smf_contracts` reads it with a function of that role instead; this
/// library imports no package of a fixture module for a role of it.
String? _modeOf(MatrixApp app, String option) {
  final hook = app.hook!;
  for (final role in hook.presentRoles) {
    if (role.options.any((other) => other.isMode && other.name == option)) {
      return role.template!.optionsOf(role.hookInput(hook).choice)[option];
    }
  }
  return null;
}

/// The path in an app of what the matrix writes for the tests of the labels
/// of the destinations of the main navigation: `labelLanguages`, the codes
/// of the languages that the tests read the labels in, those of the app in
/// their order ([LocalizationRole.localesIn]), or English alone for an app
/// without the localization role, whose labels are in English;
/// `destinationLabels`, the labels of the destinations in the order of the
/// main navigation ([LayoutRole.destinationsIn]) in each of these languages,
/// by its code; and `chooseLanguage()` and `followDevice()`, which put the
/// app into one of these languages and let it follow the device again, and
/// do nothing in an app without the localization role, which has nothing of
/// what that role generates.
const destinationLabelsFile = 'test/destination_labels.dart';

/// The file at [destinationLabelsFile] of [app], an app of the matrix with
/// the layout role, whose package is [packageName].
///
/// A destination has the label that the app shows for it in a language:
/// the text of its module in that language, or in English when the text has
/// no translation into it, if the module gave the localization role the
/// text ([LocalizationRole.appTextOf]); and its English text otherwise, as
/// for a module that does not list that role.
Map<String, String> _destinationLabelsOf(MatrixApp app, String packageName) {
  final hook = app.hook!;
  final input = layoutRole.hookInput(hook);
  final localized = hook.presentRoles.contains(localizationRole);
  final languages = localized
      ? localizationRole.localesIn(localizationRole.hookInput(hook))
      : const ['en'];
  String labelOf(FacadeRoute route, String language) {
    final label = route.route.destination!.label;
    final text = localizationRole
        .appTextOf(input, ModuleOrigin(route.feature.module), label)
        ?.text;
    return text?.textIn(language) ?? label.en;
  }

  final labels = StringBuffer();
  for (final language in languages) {
    labels.writeln("  '$language': [");
    for (final route in layoutRole.destinationsIn(input)) {
      labels.writeln('    ${SmfNames.dartString(labelOf(route, language))},');
    }
    labels.writeln('  ],');
  }
  final codes = [for (final language in languages) "'$language'"].join(', ');
  // The file of the language of the app, which only an app with the
  // localization role has.
  final appLocale =
      ImportRef.app(LocalizationRole.appLocaleFile.substring('lib/'.length))
          .resolveUri(packageName);
  final directives = [
    "import 'package:flutter/widgets.dart';",
    "import '$appLocale';",
  ]..sort();
  final imports = localized ? '${directives.join('\n')}\n\n' : '';
  return {
    destinationLabelsFile: '''
// The labels of the destinations of the main navigation of the app in each
// of its languages, which the matrix of SMF writes from the data of the
// layout role and of the localization role of the app for the tests of the
// labels, destination_labels_test.dart.
$imports/// The codes of the languages that the tests read the labels in: those of
/// the app, in their order, or English alone for an app without the
/// localization role.
const List<String> labelLanguages = [$codes];

/// The labels of the destinations, in the order of the main navigation, in
/// each language of [labelLanguages], by the code of the language.
const Map<String, List<String>> destinationLabels = {
$labels};
${localized ? _withLanguages : _withoutLanguages}''',
  };
}

/// What [destinationLabelsFile] has in an app with the localization role,
/// to put the app into a language.
const _withLanguages = '''

/// Puts the app into [language], one of [labelLanguages], as a choice of
/// the user does.
Future<void> chooseLanguage(String language) =>
    appLocale.choose(Locale(language));

/// Lets the app follow the languages of the device again.
Future<void> followDevice() => appLocale.choose(null);
''';

/// What [destinationLabelsFile] has in an app without the localization
/// role, which is in English, the one language of `labelLanguages`.
const _withoutLanguages = '''

/// Does nothing: the app has no localization role, so its labels are in
/// English, the one language of [labelLanguages].
Future<void> chooseLanguage(String language) async {}

/// Does nothing: the app has no localization role, so no language was
/// chosen.
Future<void> followDevice() async {}
''';

/// The files that the matrix writes for the tests of the screens of [app],
/// an app of the matrix with a router, whose package is [packageName]: the
/// file at [locationsFromAnyPageFile], and the file at [notFoundOfAppFile].
Map<String, String> _routerScreensFilesOf(
  MatrixApp app,
  String packageName,
) =>
    {
      ..._locationsFromAnyPageOf(app, packageName),
      ..._notFoundOfApp(app, packageName),
    };

/// The path in an app of what the matrix writes for the tests of the screen
/// of the router role for a location that the router cannot show:
/// `notFoundLanguages`, the codes of the languages that the tests read the
/// texts of the screen in, those of the app in their order
/// ([LocalizationRole.localesIn]), or English alone for an app without the
/// localization role; `notFoundTexts`, the title of the screen and the label
/// of its button in each of these languages, by its code; `notFoundCell`,
/// the symbol and the number of the cell of the app on the screen, which
/// the template of the router role takes from the name of the app
/// ([SmfNames.elementSymbolOf] and [SmfNames.elementNumberOf]); and
/// `chooseLanguage()`, which puts the app into one of these languages and
/// does nothing in an app without the localization role.
const notFoundOfAppFile = 'test/not_found_of_app.dart';

/// The file at [notFoundOfAppFile] of [app], an app of the matrix with a
/// router, whose package is [packageName].
///
/// The screen shows a text of the template of the router role in a
/// language as the template reads it: the text that the template gave the
/// localization role, in that language or in English where it has no
/// translation ([LocalizationRole.appTextOf]), and its English text in an
/// app without that role.
Map<String, String> _notFoundOfApp(MatrixApp app, String packageName) {
  final hook = app.hook!;
  final input = routerRole.hookInput(hook);
  final localized = hook.presentRoles.contains(localizationRole);
  final languages = localized
      ? localizationRole.localesIn(localizationRole.hookInput(hook))
      : const ['en'];
  String textOf(LocalizedText text, String language) {
    final given = localizationRole
        .appTextOf(input, const RoleTemplateOrigin(routerRole), text)
        ?.text;
    return SmfNames.dartString(
      given == null ? text.en : given.textIn(language) ?? given.en,
    );
  }

  final texts = StringBuffer();
  for (final language in languages) {
    final code = SmfNames.dartString(language);
    final title = textOf(RouterRole.notFoundTitle, language);
    final action = textOf(RouterRole.notFoundAction, language);
    texts.writeln('  $code: (title: $title, action: $action),');
  }
  final codes = [
    for (final language in languages) SmfNames.dartString(language),
  ].join(', ');
  // The file of the language of the app, which only an app with the
  // localization role has.
  final appLocale = ImportRef.app(
    LocalizationRole.appLocaleFile.substring('lib/'.length),
  ).resolveUri(packageName);
  final directives = [
    "import 'package:flutter/widgets.dart';",
    "import '$appLocale';",
  ]..sort();
  final imports = localized ? '${directives.join('\n')}\n\n' : '';
  final symbol = SmfNames.dartString(SmfNames.elementSymbolOf(packageName));
  final number =
      SmfNames.dartString('${SmfNames.elementNumberOf(packageName)}');
  return {
    notFoundOfAppFile: '''
// The texts of the screen of the router role for a location that the router
// cannot show in each language of the app, and the cell of the app on it,
// which the matrix of SMF writes from the data of the router role and of
// the localization role of the app for the tests of that screen,
// router_not_found_test.dart.
$imports/// The codes of the languages that the tests read the texts of the screen
/// in: those of the app, in their order, or English alone for an app without
/// the localization role.
const List<String> notFoundLanguages = [$codes];

/// The title of the screen and the label of its button in each language of
/// [notFoundLanguages], by the code of the language.
const Map<String, ({String title, String action})> notFoundTexts = {
$texts};

/// The symbol and the number in the cell of the app on the screen.
const ({String symbol, String number}) notFoundCell = (
  symbol: $symbol,
  number: $number,
);
${localized ? _withNotFoundLanguages : _withoutNotFoundLanguages}''',
  };
}

/// What [notFoundOfAppFile] has in an app with the localization role, to
/// put the app into a language.
const _withNotFoundLanguages = '''

/// Puts the app into [language], one of [notFoundLanguages], as a choice of
/// the user does.
Future<void> chooseLanguage(String language) =>
    appLocale.choose(Locale(language));
''';

/// What [notFoundOfAppFile] has in an app without the localization role,
/// which is in English, the one language of `notFoundLanguages`.
const _withoutNotFoundLanguages = '''

/// Does nothing: the app has no localization role, so the screen is in
/// English, the one language of [notFoundLanguages].
Future<void> chooseLanguage(String language) async {}
''';

/// The file of the tests of the screens that the matrix writes for an app
/// with a router from the routes of the app: `locationsFromAnyPage`, the
/// locations that a router shows from any page, one of which the tests ask
/// the router for from its error screen.
const locationsFromAnyPageFile = 'test/locations_from_any_page.dart';

/// The file at [locationsFromAnyPageFile] of [app], an app of the matrix
/// with a router, whose package is [packageName].
///
/// The locations are those of the routes of the app that a router shows
/// from any page while the gates of the app allow, in the order of the
/// routes: such a route needs no values, no guard keeps the user from it,
/// as it asks for no condition and is in no flow, and in an app with a
/// main navigation it is outside it, since a router refuses to push a
/// location in the main navigation from a page that is shown over it.
Map<String, String> _locationsFromAnyPageOf(
  MatrixApp app,
  String packageName,
) {
  final hook = app.hook!;
  final facade = routerRole.facadeOf(routerRole.hookInput(hook));
  final inMainNavigation = hook.presentRoles.contains(layoutRole)
      ? {...facade.destinations}
      : const <FacadeRoute>{};
  final inFlows = {for (final guard in facade.guards) ...guard.flow};
  final locations = [
    for (final route in facade.routes)
      if (!route.hasRequiredParams &&
          route.conditions.isEmpty &&
          !inFlows.contains(route) &&
          !inMainNavigation.contains(route.topLevel))
        '  ${route.locationClass}(),\n',
  ];
  final navigation =
      ImportRef.app(RouterRole.navigationFile.substring('lib/'.length))
          .resolveUri(packageName);
  return {
    locationsFromAnyPageFile: '''
// Locations of the app for the tests of the screens, router_screens_test.dart,
// which the matrix of SMF writes from the routes of the app.
import '$navigation';

/// The locations that the router of the app shows from any page, in the
/// order of the routes: each of a route that needs no values, that no guard
/// keeps the user from while the gates of the app allow, and that is
/// outside the main navigation of an app with one.
const List<AppLocation> locationsFromAnyPage = [${locations.isEmpty ? '' : '\n${locations.join()}'}];
''',
  };
}

/// Whether the tests of the listeners of the screen can hear the screens of
/// [app]: it has a router, whichever module provides it, the fixture
/// feature, whose screens they navigate between, and the fixture
/// analytics, whose listener of the screen notes each.
bool _hearsScreens(MatrixApp app) =>
    app.hook!.presentRoles.contains(routerRole) &&
    app.modules.contains(const ModuleId('fake_feature')) &&
    app.modules.contains(const ModuleId('fake_analytics'));

/// Whether [app] starts in a main navigation whose strip shows something:
/// it has the layout role, the route that it starts on is a destination of
/// the main navigation, and its modules give the strip widgets.
bool _showsStrip(MatrixApp app) {
  if (!app.hook!.presentRoles.contains(layoutRole)) return false;
  final input = layoutRole.hookInput(app.hook!);
  final start = routerRole.startIn(routerRole.hookInput(app.hook!));
  return layoutRole.stripsIn(input).isNotEmpty &&
      layoutRole
          .destinationsIn(input)
          .any((destination) => destination.fullPath == start?.fullPath);
}

/// Whether [app] has the guards of the routes that the tests of the guards
/// close and open: those of the fixture gates, one of which stands for a
/// condition, and that of the fixture late gate, of a later stage, which
/// does not bring the user back.
bool _hasGates(MatrixApp app) =>
    app.modules.contains(const ModuleId('fake_gate')) &&
    app.modules.contains(const ModuleId('fake_late_gate'));

/// The apps of the registry of several providers
/// (`severalProvidersModules`) that its tool generates and checks: one app
/// with every module for each provider of the app entry. The registry has
/// one such provider, so that is one app, the first, which has the first
/// provider of each other role that takes one. So a module with a variant
/// for each state manager, such as the sign-in of the CLI, brings the
/// registry a second app with every module, and the tool no second app to
/// check. It checks no app of another mode of a role either.
const MatrixSelection severalProvidersApps = MatrixSelection(
  everyModule: true,
  everyModuleApps: EveryModuleAppPerProvider(appEntryRole),
);

/// The tests of the app with every module of the registry of several
/// providers (`severalProvidersModules`): those that the modules of the CLI
/// keep for the apps they are in (`smfAppTests`), which must pass next to
/// the fixture providers of their roles and whatever else the start-up of
/// the app does, with the mocks of the platform side of those fixtures; and
/// the tests of the roles that an app can have several providers of, the
/// analytics role and the crash reporting role, whose contract they check
/// with every provider. The two tests of the localization role that the
/// CLI keeps are among the first: that app has the fixture texts and the
/// settings module of the CLI, so the role and the setting of the language
/// are checked with a second provider of the role there. The test of the
/// onboarding screen role, which the fixture registry keeps, runs there
/// too, with the onboarding of the CLI, which provides that role, and the
/// fixture steps. Of the tests that the CLI keeps, two are left out. The
/// test of the purchases of the user of the device is for an app without
/// sign-in, and the app with every module has sign-in. The test of what the
/// start check makes of the first screen of an app shows the screens itself
/// and needs no module, so the apps whose only role is the app entry run
/// it.
///
/// A test of such a role checks that each call of the service of the role
/// reaches every provider once, whatever the other providers do with it. So
/// it runs only in the app with every module of the registry, whichever
/// modules provide the role there, and looks only at the fixture providers
/// of the role: the service log of the fixtures, which notes each call and
/// which that app has (`test/fixture_registry_test.dart` makes sure), and
/// the platform side of the other fixture providers.
Future<MatrixAppTests> severalProvidersAppTests() async {
  final appTests = await appTestsDirectoryOf('fixture_registry');
  final leftOut = {
    (await purchasesDeviceAppTest()).directory,
    (await startScreenAppTest()).directory,
  };
  return MatrixAppTests(
    [
      for (final test in (await smfAppTests()).tests)
        if (!leftOut.contains(test.directory)) test,
      ...await _fixtureMocks(),
      // Each call of the analytics service of the app reaches every
      // analytics service once. A service that fails, or that changes the
      // parameters it gets, keeps no other from the call, and one whose
      // factory or start fails is left out.
      MatrixAppTest(
        '$appTests/analytics_role',
        appliesTo: (app) => _withEveryModule(app, analyticsRole),
        roles: {analyticsRole},
      ),
      // The events and the user properties that a module gives the analytics
      // role, here the fixture usage, which only feeds the role: they reach
      // every analytics service from the start of the app on, and the user
      // properties again once a service has the id of a user or collection
      // is on. A source that throws keeps no other from them. The apps it
      // applies to have the tests of analytics_role, whose helpers it uses.
      MatrixAppTest(
        '$appTests/analytics_sources',
        appliesTo: (app) =>
            _withEveryModule(app, analyticsRole) &&
            app.modules.contains(FakeUsageModule.id),
        roles: {analyticsRole},
      ),
      // Each call of the crash reporter of the app, and each error that
      // nothing catches, reaches every crash reporter once. A crash
      // reporter that fails keeps no other from it and is not reported to
      // again, and one whose factory or start fails is left out.
      MatrixAppTest(
        '$appTests/crash_reporting_role',
        appliesTo: (app) => _withEveryModule(app, crashReportingRole),
        roles: {crashReportingRole},
      ),
      // The steps of the onboarding, as in the apps of the fixtures, with
      // the onboarding of the CLI, which provides the role there, and the
      // fixture steps.
      _onboardingScreenRoleTest(appTests),
    ],
    testedRoles: {analyticsRole, crashReportingRole, onboardingScreenRole},
  );
}

/// Whether [app] is an app with every module of its registry, as the app
/// of several providers is, and has [role], whichever modules provide it.
bool _withEveryModule(MatrixApp app, Role role) =>
    app.everyModuleWith != null && app.hook!.presentRoles.contains(role);

/// The mocks of the platform side of the fixture providers of crash
/// reporting and analytics, which their start-up and services reach, in the
/// directory `app_tests` of their package: the matrix sets them up for the
/// tests of every module of the apps with them (`MatrixAppTest.mocks`).
Future<List<MatrixAppTest>> _fixtureMocks() async {
  final appTests = await appTestsDirectoryOf('fake_infra');
  return [
    MatrixAppTest(
      '$appTests/fake_crash',
      appliesTo: (app) => app.modules.contains(FakeCrashModule.id),
      mocks:
          const MatrixMocks('test/fake_crash_mocks.dart', 'mockFixtureCrash'),
    ),
    MatrixAppTest(
      '$appTests/fake_analytics',
      appliesTo: (app) => app.modules.contains(FakeAnalyticsModule.id),
      mocks: const MatrixMocks(
        'test/fake_analytics_mocks.dart',
        'mockFixtureAnalytics',
      ),
    ),
  ];
}
