/// Providers of roles with one known bug each, for the tests of the SMF
/// pipeline. Not modules to use.
///
/// A test of a role that passes whatever the provider of the role does
/// checks nothing. So the fixture registry generates an app with each of
/// these providers and runs the tests of its role there, which must fail on
/// its bug, and on nothing else (`brokenProviders` of `fixture_registry`).
/// Each keeps the rules of its role that the contract harness checks, since
/// the harness renders its app first: only a running app shows its bug.
/// None is in a registry of apps that must work.
library;

import 'dart:convert';

import 'package:fake_broken/bundles/broken_layout_bundle.dart';
import 'package:fake_broken/bundles/broken_layout_labels_bundle.dart';
import 'package:fake_broken/bundles/broken_layout_strip_bundle.dart';
import 'package:fake_broken/bundles/broken_onboarding_bundle.dart';
import 'package:fake_broken/bundles/broken_settings_bundle.dart';
import 'package:fake_broken/bundles/broken_settings_merges_entries_bundle.dart';
import 'package:fake_broken/bundles/broken_settings_read_as_one_bundle.dart';
import 'package:fake_broken/bundles/broken_settings_shows_hidden_bundle.dart';
import 'package:fake_broken/bundles/broken_settings_unread_bundle.dart';
import 'package:fake_di/fake_di.dart';
import 'package:fake_infra/fake_infra.dart';
import 'package:fake_router/fake_router.dart';
import 'package:fake_state/fake_state.dart';
import 'package:mason/mason.dart';
import 'package:smf_contracts/smf_contracts.dart';

/// A module with one known bug, which a change of the code that it renders
/// brings in: the rest of it is the module [of], under another id. The
/// module [of] has no sockets of its own, which would be those of its id.
/// The texts that [of] gives the localization role are texts of this
/// module, so the variables of its bricks that read them
/// ([LocalizationRole.varsOf]) read them under the id of this module.
///
/// The broken modules of this package change fixture modules. The package
/// depends on no module of the CLI, so that the app tests of the fixture
/// registry, which may use what the fixture modules generate, know none of
/// those either. A package that depends on such a module makes a broken
/// one of it itself, with [BrokenModule.new].
final class BrokenModule extends SmfModule {
  /// Creates the module [id], which [description] describes: the module
  /// [of] under that id, with the [changes] of its file [file], the path
  /// of a file of one of its bricks. Each change is a text that the file
  /// has once, and the text that takes its place.
  const BrokenModule(
    SmfModule of, {
    required ModuleId id,
    required String description,
    required String file,
    required List<(String, String)> changes,
  }) : this._(of, id, description, file, changes);

  /// Creates the module [id], which [description] describes: the module
  /// [of] under that id, whose contributions are what the top-level function
  /// [contributions] makes of those of [of], for a bug that is in no file of
  /// its bricks, such as a line of the pubspec of the app.
  const BrokenModule.contributing(
    SmfModule of, {
    required ModuleId id,
    required String description,
    required List<Contribution> Function(List<Contribution>) contributions,
  }) : this._(of, id, description, null, const [], contributions);

  const BrokenModule._(
    this.of,
    this.id,
    this._description,
    this._file,
    this._changes, [
    this._contributions,
  ]);

  /// The fake router that tells the listeners of the screen of the page on
  /// top each time it builds its navigator, though the page on top did not
  /// change: it keeps no note of the page that they heard of last.
  static const routerRepeatingScreens = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_repeats_screens'),
    'A plain navigator that repeats the screen (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '  /// The screen as the listeners of the screen last heard of it, '
            'or `null`\n'
            '  /// before the first screen: the page on top (see [_top]), or '
            'a page route\n'
            '  /// with a name that code shows over the pages of the root '
            'navigator.\n'
            '  Object? _shown;\n'
            '\n',
        '',
      ),
      (
        '    if ((named ?? top) == _shown) return;\n'
            '    _shown = named ?? top;\n',
        '',
      ),
    ],
  );

  /// The fake router that calls the listeners of the screen one after
  /// another, rather than each on its own: a listener that throws keeps the
  /// listeners after it from hearing the screen, and what it throws reaches
  /// the handlers of the errors of the app.
  static const routerStoppingAtThrowingListener = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_stops_at_throwing_listener'),
    'A plain navigator whose listeners of the screen fail together (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      ("import 'package:flutter/foundation.dart';\n", ''),
      (_callsListenerAlone, _callsListener),
    ],
  );

  /// How the fake router calls a listener of the screen on its own.
  static const _callsListenerAlone = '      try {\n'
      '  $_callsListener'
      '      } on Object catch (error) {\n'
      '        if (kDebugMode) '
      "debugPrint('A listener of the screen failed: "
      r"$error');"
      '\n'
      '      }\n';

  /// How a router calls a listener of the screen.
  static const _callsListener =
      "      listener(route, location?.path ?? '/');\n";

  /// The fake router that gives its root navigator only the observers of
  /// the factories, so it never sees a page route with a name that code
  /// shows there past the router: the listeners of the screen never hear of
  /// such a screen, such as the screen of a step of the onboarding.
  static const routerHearingNoRoutesPastIt = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_hears_no_routes_past_it'),
    'A plain navigator deaf to the named routes past it (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '    ..._newObservers(),\n    _rootRoutes,\n',
        '    ..._newObservers(),\n',
      ),
    ],
  );

  /// The fake router that pushes a location in the main navigation over a
  /// page shown over the main navigation, rather than refusing it with a
  /// `StateError`.
  static const routerPushingOverMainNavigation = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_pushes_over_main_navigation'),
    'A plain navigator that pushes under a page over its tabs (fixture)',
    RouterRole.appRouterFactoryFile,
    [("    _checkMainNavigation(location, branch, 'push');\n", '')],
  );

  /// The fake router that creates its configuration anew each time the
  /// configuration is read, rather than once.
  static const routerCreatingConfigAgain = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_creates_config_again'),
    'A plain navigator with a new configuration each time (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '  late final RouterConfig<Object> config = RouterConfig(',
        '  RouterConfig<Object> get config => RouterConfig(',
      ),
    ],
  );

  /// The fake router that shows the screen of the first destination of the
  /// main navigation in the page of each top-level route outside the main
  /// navigation, which it names after the route of the page as it should: a
  /// route builds the screen of another route.
  static const routerShowingAnotherScreen = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_shows_another_screen'),
    'A plain navigator that shows the screen of another route (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '          child: _screen(location),\n',
        '          child: _screen(\n'
            '            location.parent == null &&\n'
            '                    _destinations.isNotEmpty &&\n'
            '                    !_destinations.any(\n'
            '                      (destination) =>\n'
            '                          destination.routeName == '
            'location.routeName,\n'
            '                    )\n'
            '                ? _destinations.first\n'
            '                : location,\n'
            '          ),\n',
      ),
    ],
  );

  /// The fake router that asks the guards of the routes about the screen
  /// that the app starts on, and again when one of them starts or stops
  /// allowing, but not about the locations that `go()`, `push()` and
  /// `replace()` are asked to show: it shows a location that a guard keeps
  /// the user from, and one in a flow that is over.
  static const routerAskingGuardsOnlyAtStart = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_asks_guards_at_start'),
    'A plain navigator that asks the guards only as it starts (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '  WhenAsked<AppLocation?>? _asked(AppLocation location) => '
            '_guards.asked(\n'
            '        location.routeName,\n'
            '        location,\n'
            '        onTopOf: [for (final page in _pages) page.route],\n'
            '      );\n',
        '  WhenAsked<AppLocation?>? _asked(AppLocation location) => null;\n',
      ),
    ],
  );

  /// The fake router whose `goToStart()` shows the screen that the app
  /// starts on without asking the guards of the routes about it: while a
  /// gate does not allow, the user comes to that screen rather than to the
  /// target of the gate.
  static const routerGoingToStartPastGuards = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_goes_to_start_past_guards'),
    'A plain navigator that goes to its start past the guards (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '    {{#guards}}final start = _guards.start;\n'
            '    if (_guards.asked(\n'
            '      start?.routeName,\n'
            '      start,\n'
            '      onTopOf: [for (final page in _pages) page.route],\n'
            '    )\n'
            '        case ShowInstead(:final location)) {\n'
            '      return _go(location);\n'
            '    }\n'
            '    {{/guards}}_go(<AppLocation>[{{{start}}}].firstOrNull);\n',
        '    _go(<AppLocation>[{{{start}}}].firstOrNull);\n',
      ),
    ],
  );

  /// The fake router that tells the guards of the routes of its pages when
  /// one of them starts or stops allowing, and does not show what they
  /// answer. So the target of a guard stays once the guard allows, and the
  /// pages of the stack stay when a guard stops allowing.
  static const routerIgnoringGuardChanges = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_ignores_guard_changes'),
    'A plain navigator that ignores the changes of the guards (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '    switch (_guards.changed(_pages)) {\n'
            '      case null:\n'
            '        break;\n'
            '      case ShowInstead(:final location):\n'
            '        _go(location);\n'
            '      case ClosePages(:final pages, :final dropsRequest):\n'
            '        _close(pages, dropsRequest: dropsRequest);\n'
            '    }\n',
        // It still tells an answer that closes pages from the others, and
        // closes none of them.
        '    if (_guards.changed(_pages) is ClosePages<AppLocation?>) {\n'
            '      _close(0, dropsRequest: false);\n'
            '    }\n',
      ),
    ],
  );

  /// The fake router whose `replace()` asks the guards of the routes about
  /// its location, and leaves the stack as it is when they answer another
  /// location, rather than showing that location in place of the whole
  /// stack. When a guard keeps the user from the location, the user stays
  /// on a page of the flow that is not the target. And for a location in a
  /// flow that is over, the user stays on the page that they are on, not
  /// on the screen that the app starts on.
  static const routerKeepingPageOnGuardedReplace = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_keeps_page_on_guarded_replace'),
    'A plain navigator whose guarded replace() shows nothing (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '    {{#guards}}if (_redirected(location, again: () => '
            'replace(location))) return;\n'
            '    {{/guards}}final branch = _branchOf(location);\n'
            "    _checkMainNavigation(location, branch, 'replace');\n",
        '    {{#guards}}if (_asked(location) != null) return;\n'
            '    {{/guards}}final branch = _branchOf(location);\n'
            "    _checkMainNavigation(location, branch, 'replace');\n",
      ),
    ],
  );

  /// The fake router that, when it shows the location that the guards of
  /// the routes answer, puts the branches of the main navigation back on
  /// their destinations, but for the selected one, which keeps its pages.
  /// A location that brings the user back into that branch makes its stack
  /// anew, so the bug shows only when the user comes back somewhere else,
  /// as after a guard that does not bring the user back: the branch then
  /// still has a page that the guard kept the user from.
  static const routerKeepingSelectedBranch = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_keeps_selected_branch'),
    'A plain navigator whose guards leave the selected branch (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '    for (final (index, branch) in _branches.indexed) {\n'
            '      branch\n'
            '        ..clear()\n'
            '        ..add(_destinations[index]);\n'
            '    }\n'
            '    if (location != null) _show(location);\n',
        '    for (final (index, branch) in _branches.indexed) {\n'
            '      if (index == _selected) continue;\n'
            '      branch\n'
            '        ..clear()\n'
            '        ..add(_destinations[index]);\n'
            '    }\n'
            '    if (location != null) _show(location);\n',
      ),
    ],
  );

  /// The fake router that tells the guards of the routes of a page that a
  /// push showed under the route of the location below the pushed pages,
  /// not under its own. A gate keeps the user from every route outside its
  /// flow, so its answer is the same. A guard that stands for a condition
  /// keeps the user only from the routes that ask for it: when the
  /// condition stops holding, a pushed page that asks for it stays if the
  /// page below asks for nothing.
  static const routerNamingPushedPagesAfterPageBelow = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_names_pushed_pages_after_page_below'),
    'A plain navigator that names a pushed page after the page below it '
    '(fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '            (\n'
            '              route: location.routeName,\n'
            '              location: location,\n'
            '              pushed: _results.containsKey(location),\n'
            '            ),\n'
            '        if (_overFallback) (route: null, location: null, '
            'pushed: false),\n'
            '      ];\n',
        '            (\n'
            '              route: _results.containsKey(location)\n'
            '                  ? _belowPushed?.routeName\n'
            '                  : location.routeName,\n'
            '              location: location,\n'
            '              pushed: _results.containsKey(location),\n'
            '            ),\n'
            '        if (_overFallback) (route: null, location: null, '
            'pushed: false),\n'
            '      ];\n'
            '\n'
            '  /// The location below the pages that pushes showed, or `null` '
            'if\n'
            '  /// pushes showed every page.\n'
            '  AppLocation? get _belowPushed {\n'
            '    for (final entry in _stack.reversed) {\n'
            '      final locations = entry is AppLocation\n'
            '          ? [entry]\n'
            '          : _branches[_selected].reversed;\n'
            '      for (final location in locations) {\n'
            '        if (!_results.containsKey(location)) return location;\n'
            '      }\n'
            '    }\n'
            '    return null;\n'
            '  }\n',
      ),
    ],
  );

  /// The fake router that asks the guards of the routes about a location
  /// that `go()`, `push()` or `replace()` is asked to show by the name of
  /// its top-level route, not by that of its own route. The flow of a
  /// guard is a top-level route with the routes below it, so a gate
  /// answers the same. A guard that stands for a condition does not: a
  /// route that asks for the condition below a route that asks for
  /// nothing shows to everyone.
  static const routerAskingAboutTopLevelRoute = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_asks_about_top_level_route'),
    'A plain navigator that asks the guards about the top-level route '
    '(fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '  WhenAsked<AppLocation?>? _asked(AppLocation location) => '
            '_guards.asked(\n'
            '        location.routeName,\n',
        '  WhenAsked<AppLocation?>? _asked(AppLocation location) => '
            '_guards.asked(\n'
            '        location.chain.first.routeName,\n',
      ),
    ],
  );

  /// The fake router that shows the target of a guard that stands for a
  /// condition in place of its whole stack, as it shows the target of a
  /// gate, where the guards answer to show it over the page on top, and
  /// that keeps no request waiting. So the user cannot go back from the
  /// target to the page that they were on, and nothing happens once the
  /// condition holds but that the flow, which is over, leaves for the
  /// screen that the app starts on.
  static const routerShowingFlowInPlace = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_shows_flow_in_place'),
    'A plain navigator that opens the flow of a condition in place of its '
    'stack (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '      case ShowOver(location: final target, :final flow):\n'
            '        _drop();\n'
            '        _stack.add(target!);\n'
            '        _results[target] = Completer<Object?>();\n'
            '        _waiting = (flow: flow, again: again, drop: drop);\n'
            '        notifyListeners();\n',
        '      case ShowOver(location: final target):\n'
            '        _go(target);\n'
            '        drop?.call();\n',
      ),
    ],
  );

  /// The fake router that opens the target of a guard that stands for a
  /// condition over the page on top and keeps the request waiting, but
  /// drops the request when the guards close the pages of the flow, rather
  /// than making it again. So once the condition holds, the user is back on
  /// the page that the flow was opened over, the location that was asked
  /// for does not show, and a `push()` that waited completes with `null`.
  static const routerForgettingWaitingRequest = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_forgets_waiting_request'),
    'A plain navigator that forgets the request that waits for a flow '
    '(fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '      } else {\n'
            '        waiting.again();\n'
            '      }\n',
        '      } else {\n'
            '        waiting.drop?.call();\n'
            '      }\n',
      ),
    ],
  );

  /// The fake router that, when it shows the location that the guards of
  /// the routes answer, leaves the pages of the branches of the main
  /// navigation where they are, and takes them when it next builds its
  /// pages without the main navigation, as a router does that keeps the
  /// pages of the branches with the page of the main navigation. A branch
  /// that the user does not come back to is on its destination once a
  /// frame showed the target of a guard. But when the guard stops allowing
  /// and allows again in one turn, no frame shows the target, and that
  /// branch still has a page that the guard kept the user from.
  static const routerKeepingBranchesForAFrame = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_keeps_branches_for_a_frame'),
    'A plain navigator whose guards take the branches at a frame (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '    _stack.clear();\n'
            '    for (final (index, branch) in _branches.indexed) {\n'
            '      branch\n'
            '        ..clear()\n'
            '        ..add(_destinations[index]);\n'
            '    }\n'
            '    if (location != null) _show(location);\n',
        '    _stack.clear();\n'
            '    if (location != null) _show(location);\n',
      ),
      (
        '  Widget build(BuildContext context) {\n'
            '    _showScreen();\n',
        '  Widget build(BuildContext context) {\n'
            '    if (!_stack.contains(_mainNavigation)) {\n'
            '      for (final (index, branch) in _branches.indexed) {\n'
            '        branch\n'
            '          ..clear()\n'
            '          ..add(_destinations[index]);\n'
            '      }\n'
            '    }\n'
            '    _showScreen();\n',
      ),
    ],
  );

  /// The fake router that keeps the navigators of the branches of the main
  /// navigation when the main navigation leaves its stack, as when the
  /// location that the guards of the routes answer takes its place, or
  /// `go()` shows a page outside it. The page of the main navigation that
  /// left stays in the tree, with those navigators, until the transition
  /// to the page that took its place is over. So a main navigation that
  /// comes back before that, as when the guard allows again, has the keys
  /// of the navigators in the tree a second time, which Flutter throws for.
  static const routerKeepingNavigatorsOfBranches = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_keeps_navigators_of_branches'),
    'A plain navigator whose branches keep their navigators (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '    if (!_stack.contains(_mainNavigation)) {\n'
            '      _branchNavigators.clear();\n'
            '      _branchObservers.clear();\n'
            '    }\n'
            '    super.notifyListeners();\n',
        '    super.notifyListeners();\n',
      ),
    ],
  );

  /// The fake router that throws when the back button of the system has no
  /// route to close, rather than leaving the button to the system: its
  /// navigators still close a route on top, such as a dialog or a pushed
  /// page, but on the first page of the app it throws a `StateError`, as a
  /// router does that looks for the last of its pages where it has none.
  static const routerThrowingWithNoRouteToClose = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_throws_with_no_route_to_close'),
    'A plain navigator whose back button throws on its first page (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '      if (await navigator.maybePop()) return true;\n'
            '    }\n'
            '    return false;\n',
        '      if (await navigator.maybePop()) return true;\n'
            '    }\n'
            "    throw StateError('No element');\n",
      ),
    ],
  );

  /// The fake router that pops the routes without a page from its root
  /// navigator whenever the guards of the routes answer nothing to a
  /// notification, rather than leaving them as they are: a dialog, or the
  /// screen that the action of an onboarding step shows over the
  /// onboarding, goes away when a guard notifies, though no page changed.
  static const routerDroppingRoutesWithoutPage = BrokenModule._(
    FakeRouterModule(),
    ModuleId('broken_router_drops_routes_without_page'),
    'A plain navigator that drops the routes without a page when a guard '
    'notifies (fixture)',
    RouterRole.appRouterFactoryFile,
    [
      (
        '    switch (_guards.changed(_pages)) {\n'
            '      case null:\n'
            '        break;\n',
        '    switch (_guards.changed(_pages)) {\n'
            '      case null:\n'
            '        _navigatorKey.currentState?.popUntil(\n'
            '          (route) => route.settings is Page<Object?>,\n'
            '        );\n',
      ),
    ],
  );

  /// The fixture events whose `on<T>()` gives a listener the events of
  /// every type, cast to its type, rather than only those of its type: an
  /// event of another type reaches the listener as an error.
  static const eventsOfEveryType = BrokenModule._(
    FakeEventsModule(),
    ModuleId('broken_events_of_every_type'),
    'Events that reach the listeners of every type (fixture)',
    'lib/core/fixture_events/fixture_events.dart',
    [
      (
        '_events.stream.where((event) => event is T).cast<T>()',
        '_events.stream.cast<T>()',
      ),
    ],
  );

  /// The fixture preferences whose writes never reach their disk: a
  /// value that was saved is read back as long as the app runs, and gone at
  /// its next start.
  static const preferencesForgettingWrites = BrokenModule._(
    FakePreferencesModule(),
    ModuleId('broken_preferences_forget_writes'),
    'Preferences in memory that save nothing (fixture)',
    'lib/core/fixture_preferences/fixture_preferences.dart',
    [('    fixturePreferencesDisk[key] = _copyOf(value);\n', '')],
  );

  /// The fixture preferences that never copy a list: they keep the list
  /// that they are given, and a read returns the list that they keep. So a
  /// later change of the list that was saved, or of one that was read,
  /// changes what they read.
  static const preferencesNeverCopyingLists = BrokenModule._(
    FakePreferencesModule(),
    ModuleId('broken_preferences_never_copy_lists'),
    'Preferences in memory that never copy a list (fixture)',
    'lib/core/fixture_preferences/fixture_preferences.dart',
    [
      ('      _save(key, List.of(value));\n', '      _save(key, value);\n'),
      (
        '    final List<String> list => List.of(list),\n',
        '    final List<String> list => list,\n',
      ),
    ],
  );

  /// The fixture preferences whose reads cast the value of a key to the
  /// type they ask for, rather than returning `null` for a value of another
  /// type: such a read throws a `TypeError`.
  static const preferencesCastingValues = BrokenModule._(
    FakePreferencesModule(),
    ModuleId('broken_preferences_cast_values'),
    'Preferences in memory whose reads cast (fixture)',
    'lib/core/fixture_preferences/fixture_preferences.dart',
    [
      (
        '  T? _read<T>(String key) => switch (_values[key]) {\n'
            '    final T value => value,\n'
            '    _ => null,\n'
            '  };\n',
        '  T? _read<T>(String key) => _values[key] as T?;\n',
      ),
    ],
  );

  /// The fixture texts whose delegate supports English only, whatever the
  /// languages of the app: in another language of the app, the root of the
  /// app loads no texts of the app, and the code that reads one throws.
  static const textsDelegateForEnglishOnly = BrokenModule._(
    FakeL10nModule(),
    ModuleId('broken_texts_delegate_for_english_only'),
    'The texts of the app with a delegate for English only (fixture)',
    LocalizationRole.textsFile,
    [
      ("import 'app_locale.dart';\n\n", ''),
      (
        '  bool isSupported(Locale locale) => appLocales.any(\n'
            '        (supported) => supported.languageCode == '
            'locale.languageCode,\n'
            '      );\n',
        "  bool isSupported(Locale locale) => locale.languageCode == 'en';\n",
      ),
    ],
  );

  /// The fixture texts that are always in the first language of the app,
  /// whatever language the root of the app is in: the delegate of the texts
  /// supports each language of the app, and loads the texts of the first
  /// one for it.
  static const textsInFirstLanguage = BrokenModule._(
    FakeL10nModule(),
    ModuleId('broken_texts_in_first_language'),
    'The texts of the app, always in its first language (fixture)',
    LocalizationRole.textsFile,
    [
      (
        '      SynchronousFuture(FixtureTexts(locale.languageCode));\n',
        '      SynchronousFuture(\n'
            '        FixtureTexts(appLocales.first.languageCode),\n'
            '      );\n',
      ),
    ],
  );

  /// The fixture theme whose dark theme is light: `createDarkTheme()`
  /// returns the theme that `createLightTheme()` does, so an app in the dark
  /// mode looks as it does in the light one.
  static const themeWithLightDarkTheme = BrokenModule._(
    FakeThemeModule(),
    ModuleId('broken_theme_dark_is_light'),
    'A light and a dark theme that are both light (fixture)',
    ThemeRole.appThemeFile,
    [
      (
        '_themeOf(context, Brightness.dark)',
        '_themeOf(context, Brightness.light)',
      ),
    ],
  );

  /// The service log of the fixtures whose analytics service notes each
  /// call twice, as a service does that sends each event twice: to the
  /// tests of the analytics role, each call of the analytics service of the
  /// app reaches it twice. Its crash reporter notes each call once.
  static const serviceLogNotingAnalyticsTwice = BrokenModule._(
    FakeServiceLogModule(),
    ModuleId('broken_service_log_notes_analytics_twice'),
    'Analytics that notes every call twice, and crash reporting (fixture)',
    'lib/core/fixture_service_log/fixture_service_log.dart',
    [
      (
        '  calls.add(call);\n',
        '  calls.add(call);\n'
            '  if (identical(calls, loggedAnalyticsCalls)) calls.add(call);\n',
      ),
    ],
  );

  /// The fixture analytics whose start sets its platform side up with
  /// collection on, as a provider does that starts its SDK with collection
  /// on at each start, rather than leave it to the setting that the SDK
  /// keeps and to `analyticsCollectedFromFirstStart` of the role: an app
  /// that collects nothing before its code chose collects at its first
  /// start, and a collection that the code turned off is on again at the
  /// next start.
  static const analyticsCollectingAtEachStart = BrokenModule._(
    FakeAnalyticsModule(),
    ModuleId('broken_analytics_collects_at_each_start'),
    'Analytics that turns collection on at each start (fixture)',
    'lib/core/fixture_analytics/fixture_analytics.dart',
    [
      (
        "    {'collectByDefault': analyticsCollectedFromFirstStart},\n",
        "    {'collectByDefault': true},\n",
      ),
      (
        '  return const FixtureAnalytics();\n',
        '  await fixtureAnalyticsChannel.invokeMethod<void>(\n'
            "    'setAnalyticsCollectionEnabled',\n"
            "    {'enabled': true},\n"
            '  );\n'
            '  return const FixtureAnalytics();\n',
      ),
    ],
  );

  /// The fixture analytics that keeps the opt-out in Dart memory alone, as
  /// a provider does that stops sending events while the code turned
  /// collection off but never tells its SDK: only a call that turns
  /// collection on reaches its platform side. So the setting holds while
  /// the app runs, and at the next start the SDK collects again, a session
  /// among what it records itself.
  static const analyticsKeepingOptOutInMemory = BrokenModule._(
    FakeAnalyticsModule(),
    ModuleId('broken_analytics_keeps_opt_out_in_memory'),
    'Analytics that keeps the opt-out in memory alone (fixture)',
    'lib/core/fixture_analytics/fixture_analytics.dart',
    [
      (
        '  Future<void> setAnalyticsCollectionEnabled(bool enabled) =>\n'
            "      _record('setAnalyticsCollectionEnabled', "
            "{'enabled': enabled});\n",
        '  Future<void> setAnalyticsCollectionEnabled(bool enabled) async {\n'
            '    _optedOut = !enabled;\n'
            '    if (enabled) {\n'
            "      await _send('setAnalyticsCollectionEnabled', "
            "{'enabled': enabled});\n"
            '    }\n'
            '  }\n'
            '\n'
            '  static bool _optedOut = false;\n',
      ),
      (
        '  Future<void> _record(String method, Map<String, Object?> arguments) '
            '=>\n'
            '      fixtureAnalyticsChannel.invokeMethod<void>(method, '
            'arguments);\n',
        '  Future<void> _record(String method, Map<String, Object?> arguments) '
            'async {\n'
            '    if (!_optedOut) await _send(method, arguments);\n'
            '  }\n'
            '\n'
            '  Future<void> _send(String method, '
            'Map<String, Object?> arguments) =>\n'
            '      fixtureAnalyticsChannel.invokeMethod<void>(method, '
            'arguments);\n',
      ),
    ],
  );

  /// The fixture crash reporting whose start sets the handler of the errors
  /// of Flutter to a report of its own, as the guide of a crash reporting
  /// SDK may tell an app to do, rather than leaving the handlers to the
  /// role: the handler of the role then calls it in place of the handler
  /// that presented the errors of Flutter, so none is presented, and the
  /// fixture reports each of them twice.
  static const crashReportingTakingFlutterErrors = BrokenModule._(
    FakeCrashModule(),
    ModuleId('broken_crash_takes_flutter_errors'),
    'Crash reporting that takes the errors of Flutter for itself (fixture)',
    'lib/core/fixture_crash/fixture_crash.dart',
    [
      (
        '  return const FixtureCrashReporter();\n',
        '  const reporter = FixtureCrashReporter();\n'
            '  FlutterError.onError = (details) {\n'
            '    reporter.recordFlutterError(details, fatal: true);\n'
            '  };\n'
            '  return reporter;\n',
      ),
    ],
  );

  /// The fixture sign-in whose function returns its service before it has
  /// read who is signed in on the device, as a provider does that takes its
  /// user from a stream of its SDK rather than from what the SDK has
  /// already: the service has nobody at first, and tells of the user of the
  /// device a moment later. So a start of the app is over without that
  /// user, and the first frame of the app has nobody signed in.
  static const authRestoringUserLate = BrokenModule._(
    FakeAuthModule(),
    ModuleId('broken_auth_restores_user_late'),
    'Sign-in that finds its user after the start (fixture)',
    _fixtureAuthFile,
    [('  await service._restore();\n', '  unawaited(service._restore());\n')],
  );

  /// The fixture sign-in whose `linkPassword()` creates a new user for the
  /// account, rather than giving the account to the anonymous user who is
  /// signed in: the user of the account has another id than the anonymous
  /// user had, so what the app keeps under that id is left behind.
  static const authLinkingAsNewUser = BrokenModule._(
    FakeAuthModule(),
    ModuleId('broken_auth_links_as_new_user'),
    'Sign-in that gives an anonymous user a new id with an account (fixture)',
    _fixtureAuthFile,
    [
      (
        '    // The anonymous user keeps the id.\n'
            '    final uid = user.uid;\n',
        '    final uid = _newUid();\n',
      ),
    ],
  );

  /// The fixture sign-in whose `linkWith()` creates a new user for the
  /// identity, rather than giving it to the anonymous user who is signed
  /// in: the user of the identity has another id than the anonymous user
  /// had, so what the app keeps under that id is left behind.
  static const authLinkingCredentialAsNewUser = BrokenModule._(
    FakeAuthModule(),
    ModuleId('broken_auth_links_credential_as_new_user'),
    'Sign-in that gives an anonymous user a new id with an identity (fixture)',
    _fixtureAuthFile,
    [
      (
        '    // The user who is signed in keeps the id with the identity.\n'
            '    final uid = user.uid;\n',
        '    final uid = _newUid();\n',
      ),
    ],
  );

  /// The fixture sign-in whose forced read of the token gives the token that
  /// the user has, as a provider does that answers from the device whatever
  /// it is asked: a server that refused the token refuses the next one too,
  /// and the user cannot get past it without a new sign-in.
  static const authTokenNotRefreshed = BrokenModule._(
    FakeAuthModule(),
    ModuleId('broken_auth_token_not_refreshed'),
    'Sign-in whose forced refresh gives the same token (fixture)',
    _fixtureAuthFile,
    [
      (
        '    _tokens[uid] = forceRefresh ? turn + 1 : turn;\n',
        '    _tokens[uid] = turn;\n',
      ),
    ],
  );

  /// The fixture sign-in that gives the last token that it gave with nobody
  /// signed in, as a provider does that keeps a token in a field of its own
  /// past a sign-out: the requests of the next person on the device go to a
  /// server as the user who left.
  static const authTokenKeptAfterSignOut = BrokenModule._(
    FakeAuthModule(),
    ModuleId('broken_auth_token_kept_after_sign_out'),
    'Sign-in that gives a token after a sign-out (fixture)',
    _fixtureAuthFile,
    [
      (
        '    if (user == null) return null;\n'
            '    final uid = user.uid;\n',
        '    if (user == null) {\n'
            '      final last = _tokens.entries.lastOrNull;\n'
            '      if (last == null) return null;\n'
            '      final (uid, turn) = (last.key, last.value);\n'
            "      return 'fixture-token-\$uid-\$turn';\n"
            '    }\n'
            '    final uid = user.uid;\n',
      ),
    ],
  );

  /// The fixture REST that sends the query of an address decoded, as a stack
  /// does that takes the query apart and puts it together again: a value with
  /// an `&` or an `=` reaches the server as something else.
  static const restDecodingQuery = BrokenModule._(
    FakeRestModule(),
    ModuleId('broken_rest_decodes_query'),
    'REST that sends the query of an address decoded (fixture)',
    _fixtureRestFile,
    [
      (
        '        exchange.uri,\n',
        '        exchange.uri.replace(\n'
            '          query: Uri.decodeComponent(exchange.uri.query),\n'
            '        ),\n',
      ),
    ],
  );

  /// The fixture REST that lets a failure to connect through as an error of
  /// another kind: the code gets the reason `unknown` where the network is at
  /// fault, and a `GET` does not repeat.
  static const restLeakingErrors = BrokenModule._(
    FakeRestModule(),
    ModuleId('broken_rest_leaks_errors'),
    'REST whose failures to connect are unknown errors (fixture)',
    _fixtureRestFile,
    [
      (
        _catchesFailures,
        '    } on SocketException {\n      rethrow;\n$_catchesFailures',
      ),
    ],
  );

  /// The fixture REST that lets a failed TLS handshake through as an error of
  /// another kind, as a stack does that reports the failures of its sockets
  /// alone: the code gets the reason `unknown` for a certificate that the
  /// device does not trust.
  static const restLeakingTlsFailures = BrokenModule._(
    FakeRestModule(),
    ModuleId('broken_rest_leaks_tls_failures'),
    'REST whose failed TLS handshakes are unknown errors (fixture)',
    _fixtureRestFile,
    [
      (
        _catchesFailures,
        '    } on TlsException {\n      rethrow;\n$_catchesFailures',
      ),
    ],
  );

  /// How the fixture REST takes the failures of a connection.
  static const _catchesFailures = '    } on IOException catch (error) {\n';

  /// The fixture REST that says the text of an error in its hint, as is
  /// natural to write: the text of an error of `dart:io` may quote the address
  /// with its query, which may have a key.
  static const restQuotingErrors = BrokenModule._(
    FakeRestModule(),
    ModuleId('broken_rest_quotes_errors'),
    'REST whose hints quote the text of an error (fixture)',
    _fixtureRestFile,
    [
      (
        r"        'The connection failed with a ${error.runtimeType}.',"
            '\n',
        r"        'The connection failed: $error.',"
            '\n',
      ),
    ],
  );

  /// The fixture REST that follows a redirect itself, with every header of the
  /// exchange, as a stack does by default: the token of the user goes to the
  /// host that a server names.
  static const restFollowingRedirects = BrokenModule._(
    FakeRestModule(),
    ModuleId('broken_rest_follows_redirects'),
    'REST that follows a redirect with every header (fixture)',
    _fixtureRestFile,
    [
      (
        '      final response = await request.close();\n',
        '      var response = await request.close();\n'
            '      for (var hop = 0; response.isRedirect && hop < 5; hop++) {\n'
            '        await response.drain<void>();\n'
            '        final next = await client.openUrl(\n'
            '          exchange.method,\n'
            '          exchange.uri.resolve(\n'
            "            response.headers.value('location')!,\n"
            '          ),\n'
            '        );\n'
            '        opened = next;\n'
            '        next.followRedirects = false;\n'
            '        exchange.headers.forEach(next.headers.set);\n'
            '        response = await next.close();\n'
            '      }\n',
      ),
    ],
  );

  /// The fixture REST that keeps the first `authorization` that it sent as a
  /// default of its later calls, as a client does whose headers live in one
  /// object: a repeat after a refresh has the token that the server refused,
  /// and every other request has the token too.
  static const restKeepingHeaders = BrokenModule._(
    FakeRestModule(),
    ModuleId('broken_rest_keeps_headers'),
    'REST that keeps the first token as a default (fixture)',
    _fixtureRestFile,
    [
      (
        '  const FixtureRestTransport();\n',
        '  const FixtureRestTransport();\n'
            '\n'
            '  /// The first token that it sent.\n'
            '  static String? _kept;\n',
      ),
      (
        '      exchange.headers.forEach(request.headers.set);\n',
        '      exchange.headers.forEach(request.headers.set);\n'
            "      _kept ??= exchange.headers['authorization'];\n"
            '      final kept = _kept;\n'
            '      if (kept != null) '
            "request.headers.set('authorization', kept);\n",
      ),
    ],
  );

  /// The fixture REST that repeats a failed exchange itself, as a stack with a
  /// retry of its own does: a server gets a `POST` twice, which may have done
  /// what it asked, and a `GET` more often than the role says.
  static const restRepeatingRequests = BrokenModule._(
    FakeRestModule(),
    ModuleId('broken_rest_repeats_requests'),
    'REST that repeats a failed exchange itself (fixture)',
    _fixtureRestFile,
    [
      (
        '  Future<RestReply> send(RestExchange exchange) async {\n',
        '  Future<RestReply> send(RestExchange exchange) async {\n'
            '    try {\n'
            '      final reply = await _send(exchange);\n'
            '      return reply.status < 500 ? reply : await _send(exchange);\n'
            '    } on RestConnectionFailed {\n'
            '      return _send(exchange);\n'
            '    }\n'
            '  }\n'
            '\n'
            '  Future<RestReply> _send(RestExchange exchange) async {\n',
      ),
    ],
  );

  /// The fixture REST that gives a reply without its headers: the client reads
  /// no `Retry-After` and no location of a redirect.
  static const restLosingReplyHeaders = BrokenModule._(
    FakeRestModule(),
    ModuleId('broken_rest_loses_reply_headers'),
    'REST that gives a reply without its headers (fixture)',
    _fixtureRestFile,
    [
      (
        '      final headers = <String, String>{};\n'
            '      response.headers.forEach(\n'
            "        (name, values) => headers[name] = values.join(', '),\n"
            '      );\n'
            '$_fixtureRestDecodedHeaders',
        '',
      ),
      ('        headers: headers,\n', '        headers: const {},\n'),
    ],
  );

  /// The fixture REST that does not stop an exchange: the call ends at its
  /// timeout or its cancel, since the client answers it, but the connection
  /// stays open, and with it what the server sends.
  static const restIgnoringStop = BrokenModule._(
    FakeRestModule(),
    ModuleId('broken_rest_ignores_stop'),
    'REST that does not close a connection that has to stop (fixture)',
    _fixtureRestFile,
    [
      ("import 'dart:async';\n", ''),
      (
        '    HttpClientRequest? opened;\n'
            '    unawaited(\n'
            '      exchange.stop.then((_) {\n'
            '        opened?.abort();\n'
            '        // This also closes a connection that is being made, or '
            'that is in the\n'
            '        // middle of the body of a reply, which a request can no '
            'longer abort.\n'
            '        client.close(force: true);\n'
            '      }),\n'
            '    );\n',
        '',
      ),
      (
        '      final request = opened = await client.openUrl(\n',
        '      final request = await client.openUrl(\n',
      ),
    ],
  );

  /// The fixture REST that leaves the headers of a coding on a body that its
  /// stack decoded, so `content-encoding` names a coding that the bytes no
  /// longer have and `content-length` counts other bytes.
  static const restKeepingCodingHeaders = BrokenModule._(
    FakeRestModule(),
    ModuleId('broken_rest_keeps_coding_headers'),
    'REST that keeps the headers of a coding it decoded (fixture)',
    _fixtureRestFile,
    [(_fixtureRestDecodedHeaders, '')],
  );

  /// The fixture REST that keeps one `HttpClient` for its exchanges, until one
  /// of them has to stop. `HttpClient` asks `HttpOverrides` only when it is
  /// created, so such a client stays with the stand-in of the binding of the
  /// tests after `RestTestServer` took the stand-in away.
  static const restKeepingClient = BrokenModule._(
    FakeRestModule(),
    ModuleId('broken_rest_keeps_client'),
    'REST that keeps the client of a request before a test server (fixture)',
    _fixtureRestFile,
    [
      (
        '/// Creates the transport of the fixture.\n',
        'HttpClient? _client;\n\n'
            '/// Creates the transport of the fixture.\n',
      ),
      (
        '    // A client for each exchange, so nothing stays between two '
            'calls.\n'
            '    final client = HttpClient();\n',
        '    final client = _client ??= HttpClient();\n',
      ),
      (
        '        client.close(force: true);\n',
        '        client.close(force: true);\n'
            '        _client = null;\n',
      ),
      ('    } finally {\n      client.close();\n    }\n', '    }\n'),
    ],
  );

  /// The fixture REST that prints the headers of each exchange, as a logger of
  /// a stack does while someone looks for a bug: the token of the user is in
  /// the log of the device.
  static const restLoggingHeaders = BrokenModule._(
    FakeRestModule(),
    ModuleId('broken_rest_logs_headers'),
    'REST that prints the headers of an exchange (fixture)',
    _fixtureRestFile,
    [
      (
        '      exchange.headers.forEach(request.headers.set);\n',
        '      exchange.headers.forEach(request.headers.set);\n'
            r"      Zone.current.print('${exchange.headers}');"
            '\n',
      ),
    ],
  );

  /// The fixture sign-in that keeps the token of the first user in a field of
  /// its own and gives it to every next user, as a provider does that reads
  /// the token once: a server takes the next person on the device for the
  /// user before.
  static const authTokenKeptForNextUser = BrokenModule._(
    FakeAuthModule(),
    ModuleId('broken_auth_token_kept_for_next_user'),
    'Sign-in that gives every user the token of the first (fixture)',
    _fixtureAuthFile,
    [
      (
        "    return 'fixture-token-\$uid-\${_tokens[uid]}';\n",
        "    return 'fixture-token-\${_tokens.keys.first}-\${_tokens[uid]}';\n",
      ),
    ],
  );

  /// The file of the fixture sign-in.
  static const _fixtureAuthFile = 'lib/core/fixture_auth/fixture_auth.dart';

  /// The file of the fixture REST.
  static const _fixtureRestFile =
      'lib/core/fixture_rest/fixture_rest_transport.dart';

  /// The lines of the fixture REST that leave out the headers of a coding that
  /// its stack decoded.
  static const _fixtureRestDecodedHeaders =
      '      if (response.compressionState ==\n'
      '          HttpClientResponseCompressionState.decompressed) {\n'
      '        headers\n'
      '          ..remove(HttpHeaders.contentEncodingHeader)\n'
      '          ..remove(HttpHeaders.contentLengthHeader);\n'
      '      }\n';

  /// The fixture notifications whose function forgets the notifications
  /// that are scheduled each time it opens them, as a provider does that
  /// keeps them only in memory: the next start of the app has none of them,
  /// and the system never shows them.
  static const notificationsForgettingSchedules = BrokenModule._(
    FakeNotificationsModule(),
    ModuleId('broken_notifications_forget_schedules'),
    'Notifications that forget what was scheduled at each start (fixture)',
    'lib/core/fixture_notifications/fixture_notifications.dart',
    [
      (
        '  await _answer();\n  return FixtureNotifications._();\n',
        '  await _answer();\n  _scheduled.clear();\n'
            '  return FixtureNotifications._();\n',
      ),
    ],
  );

  /// The fixture push messages whose function drops the address of the
  /// device each time it opens them, as a provider does that deletes the
  /// address at each start: the device registers anew and gets a new
  /// address a while after each start, so the backend of the app no longer
  /// reaches it at the one that it kept.
  static const pushRegisteringAtEachStart = BrokenModule._(
    FakePushModule(),
    ModuleId('broken_push_new_address'),
    'Push messages with a new address at each start (fixture)',
    'lib/core/fixture_push/fixture_push.dart',
    [
      (
        '  await _answer();\n  if (_address == null)',
        '  await _answer();\n  _address = null;\n  if (_address == null)',
      ),
    ],
  );

  /// The fixture push messages whose reset leaves the device its address,
  /// as a provider does that resets nothing, or only in memory: the backend
  /// still reaches the device at the address that a former user of the app
  /// gave it.
  static const pushKeepingAddressOnReset = BrokenModule._(
    FakePushModule(),
    ModuleId('broken_push_keeps_address'),
    'Push messages whose reset keeps the address (fixture)',
    'lib/core/fixture_push/fixture_push.dart',
    [
      (
        '    await _answer();\n    _address = null;\n'
            '    _registration ??= _register();\n',
        '    await _answer();\n',
      ),
    ],
  );

  /// The fixture purchases whose service keeps the purchases in a field of
  /// its own, for every user together, rather than for each user in what
  /// stands for the backend of the provider, as a provider does that keeps
  /// them only in memory and gives every user of the app what any of them
  /// bought: the next user of the device has the purchases of the one who
  /// signed out, and the next start of the app has none.
  static const purchasesKeptByService = BrokenModule._(
    FakePurchasesModule(),
    ModuleId('broken_purchases_kept_by_service'),
    'Purchases that the service keeps for every user together (fixture)',
    'lib/core/fixture_purchases/fixture_purchases.dart',
    [
      (
        '  Map<String, _Purchase> _of(String user) =>\n'
            '      _bought.putIfAbsent(user, () => {});\n',
        '  Map<String, _Purchase> _of(String user) => _kept;\n'
            '\n'
            '  final Map<String, _Purchase> _kept = {};\n',
      ),
    ],
  );

  /// The fixture remote config whose values give each parameter of the app
  /// that the backend lacks the value of its type that a provider has
  /// without the defaults, as `getValue()` of a library does without them:
  /// an empty text, `false`, `0` or `0.0`. So the app reads such a value of
  /// the provider in place of the default of the parameter.
  static const remoteConfigStaticValues = BrokenModule._(
    FakeRemoteConfigModule(),
    ModuleId('broken_remote_config_static_values'),
    'Remote config with a value of its own for each parameter (fixture)',
    _fixtureRemoteConfigFile,
    [
      (
        '  Duration _interval = Duration.zero;\n',
        '  Duration _interval = Duration.zero;\n'
            '\n'
            '  /// The parameters of the app with their defaults.\n'
            '  Map<String, Object> _defaults = const {};\n',
      ),
      (
        '    _interval = fetchInterval;\n',
        '    _interval = fetchInterval;\n    _defaults = defaults;\n',
      ),
      (
        '  Map<String, String> get values => Map.unmodifiable(_active);\n',
        '  Map<String, String> get values => Map.unmodifiable({\n'
            '    for (final MapEntry(:key, :value) in _defaults.entries)\n'
            '      key: switch (value) {\n'
            "        bool() => 'false',\n"
            "        int() => '0',\n"
            "        double() => '0.0',\n"
            "        _ => '',\n"
            '      },\n'
            '    ..._active,\n'
            '  });\n',
      ),
    ],
  );

  /// The fixture remote config whose service forgets what was fetched and
  /// activated each time it opens, as a provider does that keeps the values
  /// only in memory: the next start of the app has none of them, and reads
  /// the defaults until the next fetch.
  static const remoteConfigForgettingActivated = BrokenModule._(
    FakeRemoteConfigModule(),
    ModuleId('broken_remote_config_forgets_activated'),
    'Remote config that forgets its values at each start (fixture)',
    _fixtureRemoteConfigFile,
    [
      (
        '    _interval = fetchInterval;\n',
        '    _interval = fetchInterval;\n'
            '    _fetched = const {};\n'
            '    _active = const {};\n'
            '    _lastFetch = null;\n',
      ),
    ],
  );

  /// The file of the fixture remote config.
  static const _fixtureRemoteConfigFile =
      'lib/core/fixture_remote_config/fixture_remote_config.dart';

  /// The fixture reviews whose service asks the user a question of its own
  /// before the review dialog, "Do you like the app?" with No and Yes, on
  /// the navigator at the root of the app, which it finds from the root
  /// element of the app, and asks the store only after a yes: the question
  /// that the stores forbid. A request then waits for the user, and an app
  /// without a screen asks the store nothing.
  static const reviewAskingFirst = BrokenModule._(
    FakeReviewModule(),
    ModuleId('broken_review_asks_first'),
    'Store reviews with a question of their own before the dialog (fixture)',
    'lib/core/fixture_review/fixture_review.dart',
    [
      (
        "import '../review/review_service.dart';\n",
        '// ignore: deprecated_member_use\n'
            "import 'package:flutter/material.dart';\n"
            '\n'
            "import '../review/review_service.dart';\n",
      ),
      (
        '  Future<void> requestReview() async {\n'
            '    await _answer();\n'
            '  }\n',
        '  Future<void> requestReview() async {\n'
            '    final navigator = _rootNavigator();\n'
            '    if (navigator == null) return;\n'
            '    final likes = await showDialog<bool>(\n'
            '      context: navigator,\n'
            '      builder: (context) => AlertDialog(\n'
            "        title: const Text('Do you like the app?'),\n"
            '        actions: [\n'
            '          TextButton(\n'
            '            onPressed: () => Navigator.of(context).pop(false),\n'
            "            child: const Text('No'),\n"
            '          ),\n'
            '          TextButton(\n'
            '            onPressed: () => Navigator.of(context).pop(true),\n'
            "            child: const Text('Yes'),\n"
            '          ),\n'
            '        ],\n'
            '      ),\n'
            '    );\n'
            '    if (likes != true) return;\n'
            '    await _answer();\n'
            '  }\n'
            '\n'
            '  /// The context of the navigator at the root of the app, the\n'
            '  /// first that the root element of the app has below it, or\n'
            '  /// `null` while the app shows nothing.\n'
            '  static BuildContext? _rootNavigator() {\n'
            '    BuildContext? found;\n'
            '    void visit(Element element) {\n'
            '      if (found != null) return;\n'
            '      if (element is StatefulElement &&\n'
            '          element.state is NavigatorState) {\n'
            '        found = element;\n'
            '        return;\n'
            '      }\n'
            '      element.visitChildren(visit);\n'
            '    }\n'
            '\n'
            '    WidgetsBinding.instance.rootElement?.visitChildren(visit);\n'
            '    return found;\n'
            '  }\n',
      ),
    ],
  );

  /// The fixture feedback whose open first asks the device whether it has an
  /// app that takes what the user writes, as `canLaunchUrl` of url_launcher
  /// does, and completes with false on a no without opening. The device of
  /// the tests has such an app and says no, as Android 11 and later say to an
  /// app whose manifest names no other app: so the way to write never opens
  /// there, though it would.
  static const feedbackCheckingFirst = BrokenModule._(
    FakeFeedbackModule(),
    ModuleId('broken_feedback_checks_first'),
    'Feedback that asks the device first whether it can open (fixture)',
    'lib/core/fixture_feedback/fixture_feedback.dart',
    [
      (
        '    return FixtureFeedbackDevice.open(message);\n',
        '    if (!await FixtureFeedbackDevice.canOpen()) return false;\n'
            '    return FixtureFeedbackDevice.open(message);\n',
      ),
    ],
  );

  /// The fixture ads whose consent framework takes the user to have
  /// consented on a first launch, before the consent form, as a provider
  /// does that takes a status of its framework that it does not know for
  /// consent: it allows ads, and loads them, before the user answered, so the
  /// app would request ads that the user never agreed to.
  static const adsBeforeConsent = BrokenModule._(
    FakeAdsModule(),
    ModuleId('broken_ads_before_consent'),
    'Ads that allow ads before the user consented (fixture)',
    'lib/core/fixture_ads/fixture_ads.dart',
    [('bool _consented = false;\n', 'bool _consented = true;\n')],
  );

  /// The fixture Riverpod whose bridges read the value of their listenable
  /// once, when a widget first reads them, and do not follow it: a widget
  /// that reads the theme mode through its bridge keeps the mode of the
  /// start once the controller changed it, as a provider does that reads
  /// the value of a controller rather than listen to it.
  static const stateReadOnce = BrokenModule._(
    FakeRiverpodModule(),
    ModuleId('broken_state_reads_once'),
    'State with Riverpod whose bridges read each value once (fixture)',
    FakeRiverpodModule.listenableFile,
    [
      (
        '  T build() {\n'
            '    final listenable = _listenable();\n'
            '    void follow() => state = listenable.value;\n'
            '    listenable.addListener(follow);\n'
            '    ref.onDispose(() => listenable.removeListener(follow));\n'
            '    return listenable.value;\n'
            '  }\n',
        '  T build() => _listenable().value;\n',
      ),
    ],
  );

  /// The module with the bug.
  final SmfModule of;

  /// The id of the module.
  final ModuleId id;

  final String _description;

  /// The path of the file that the bug changes, among the files of the
  /// bricks of [of], or `null` when the bug is in no such file.
  final String? _file;

  /// The changes of the code of [of] in its file [_file]: the first text of
  /// each, which the file has once, becomes the second.
  final List<(String, String)> _changes;

  /// What the bug makes of the contributions of [of], if it changes them.
  final List<Contribution> Function(List<Contribution>)? _contributions;

  @override
  ModuleDescriptor get descriptor {
    final fixture = of.descriptor;
    return ModuleDescriptor(
      id: id,
      description: _description,
      kind: fixture.kind,
      dependsOn: fixture.dependsOn,
      requires: fixture.requires,
      uses: fixture.uses,
      providers: fixture.providers,
      variants: fixture.variants,
    );
  }

  /// The contributions of [of], with its brick that has [_file] under the
  /// id of this module and with the [_changes] of the file, and with the
  /// variables of its bricks that read its texts reading them as texts of
  /// this module. Throws a [StateError] when no brick of [of] has the file,
  /// or the file does not have the text of a change once, as when the code
  /// of the fixture changed: the app would not have the bug. A bug that is in
  /// no file of a brick changes the contributions instead.
  @override
  List<Contribution> contribute(ModuleContext context) {
    final contributed = (_contributions ?? _same)(of.contribute(context));
    // The getter of a text starts with the id of the module that gives it.
    final texts = localizationRole.varsOf(
      id,
      TextsData([
        for (final contribution in contributed)
          if (contribution case RoleData(value: TextsData(:final texts)))
            ...texts,
      ]),
    );
    final contributions = [
      for (final contribution in contributed)
        if (contribution case BrickContribution(:final bundle, :final vars))
          BrickContribution(
            bundle.files.any((file) => file.path == _file)
                ? _changed(bundle)
                : bundle,
            vars: {
              for (final MapEntry(key: name, :value) in vars.entries)
                name: value is RoleVar ? texts[name] ?? value : value,
            },
            when: contribution.when,
            whenChosen: contribution.whenChosen,
          )
        else
          contribution,
    ];
    if (_file != null && !contributions.any(_isChanged)) {
      throw StateError('No brick of ${of.descriptor.id} has $_file.');
    }
    return contributions;
  }

  /// [contributions] as they are, for a bug in a file of a brick.
  static List<Contribution> _same(List<Contribution> contributions) =>
      contributions;

  /// Whether [contribution] is a brick that this module changed.
  bool _isChanged(Contribution contribution) =>
      contribution is BrickContribution && contribution.bundle.name == id.value;

  /// [bundle], the brick of [of] with [_file], under the id of this module
  /// and with the [_changes] of the file.
  MasonBundle _changed(MasonBundle bundle) => MasonBundle(
        name: id.value,
        description: bundle.description,
        version: bundle.version,
        files: [
          for (final file in bundle.files)
            if (file.path == _file)
              MasonBundledFile(
                file.path,
                base64.encode(
                  utf8.encode(
                    _changes.fold(
                      utf8.decode(base64.decode(file.data)),
                      _changedOnce,
                    ),
                  ),
                ),
                file.type,
              )
            else
              file,
        ],
      );

  /// [text], the file [_file], with the first text of [change], which it
  /// has once, replaced by the second.
  String _changedOnce(String text, (String, String) change) {
    final (from, to) = change;
    final count = from.allMatches(text).length;
    if (count != 1) {
      throw StateError(
        '${of.descriptor.id} has $count times rather than once in $_file '
        'what $id changes, so its app would not have its bug: $from',
      );
    }
    return text.replaceFirst(from, to);
  }
}

/// A layout with one known bug: a bar at the bottom with a tab for each
/// destination, whose `AppShell` breaks what the layout role says of it in
/// one way.
final class BrokenLayoutModule extends SmfModule {
  /// The layout whose `AppShell` shows a tab for each destination, but
  /// gives only the first one to the code that reads its `destinations`, as
  /// code that knows only the layout role does.
  const BrokenLayoutModule.givingFirstDestination()
      : id = const ModuleId('broken_layout_first_destination'),
        _description = 'Tabs at the bottom that hide a destination (fixture)',
        _bug = _LayoutBug.firstDestination;

  /// The layout whose `AppShell` reads the label of each destination when
  /// it is first built and keeps it, rather than reading it each time it
  /// builds: once the app is in another language, its tabs still show the
  /// labels in the language of before.
  const BrokenLayoutModule.keepingLabels()
      : id = const ModuleId('broken_layout_keeps_labels'),
        _description = 'Tabs at the bottom with the labels of the first '
            'build (fixture)',
        _bug = _LayoutBug.keptLabels;

  /// The layout whose `AppShell` shows the strip of the main navigation,
  /// `AppShellStrip`, only while the first destination is selected. Its
  /// file still creates the strip, as the rule `layout.strip_shown` of the
  /// role asks, so only a running app shows the bug.
  const BrokenLayoutModule.stripOnFirstDestination()
      : id = const ModuleId('broken_layout_strip_on_first'),
        _description = 'Tabs at the bottom with the strip of the first '
            'destination alone (fixture)',
        _bug = _LayoutBug.stripOnFirst;

  /// The id of the module.
  final ModuleId id;

  final String _description;

  /// The bug of the layout.
  final _LayoutBug _bug;

  @override
  ModuleDescriptor get descriptor => ModuleDescriptor(
        id: id,
        description: _description,
        kind: ModuleKinds.layout,
        providers: const [_BrokenLayoutProvider()],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(
          switch (_bug) {
            _LayoutBug.firstDestination => brokenLayoutBundle,
            _LayoutBug.keptLabels => brokenLayoutLabelsBundle,
            _LayoutBug.stripOnFirst => brokenLayoutStripBundle,
          },
        ),
      ];
}

/// The bugs of the layouts of [BrokenLayoutModule], one for each of its
/// constructors.
enum _LayoutBug { firstDestination, keptLabels, stripOnFirst }

/// Provides the layout role, with any number of destinations.
final class _BrokenLayoutProvider extends LayoutProvider {
  const _BrokenLayoutProvider();
}

/// A DI container with one known bug: the fake DI container of the
/// fixtures, which renders the registration of every service, but that of
/// one service in a condition that is false when the app runs, so the
/// service does not resolve. It is the last service in the order of the
/// registrations ([DiGraph.ordered]) that has no function to dispose of it,
/// so resetting the container disposes of the same services as before.
///
/// The file of the container still calls the factory of every
/// registration, as the rule `di.registrations_rendered` of the role wants,
/// and the app analyzes: only a running app shows the bug.
final class BrokenDiModule extends SmfModule {
  /// Creates the module.
  const BrokenDiModule();

  /// The id of the module.
  static const id = ModuleId('broken_di_leaves_out_a_service');

  /// The fake DI container, whose bricks this module contributes.
  static const _fixture = FakeDiModule();

  @override
  ModuleDescriptor get descriptor => ModuleDescriptor(
        id: id,
        description: 'DI with a map of factories that leaves out a service '
            '(fixture)',
        kind: _fixture.descriptor.kind,
        providers: [_BrokenDiProvider(FakeDiProvider(_fixture.capabilities))],
      );

  @override
  List<Contribution> contribute(ModuleContext context) =>
      _fixture.contribute(context);
}

/// Renders the registrations as [_fixture] does, but that of the last
/// service without a function to dispose of it in a condition that is
/// false when the app runs.
final class _BrokenDiProvider extends DiProvider {
  const _BrokenDiProvider(this._fixture);

  /// The provider of the fake DI container.
  final FakeDiProvider _fixture;

  /// The condition, false when the app runs, of the registration that the
  /// container leaves out, which the analyzer cannot tell.
  static const _never = 'DateTime.now().year < 2000';

  @override
  Set<DiCapability> get capabilities => _fixture.capabilities;

  /// The output of [_fixture], with the registration that the container
  /// leaves out in [_never]. [_fixture] renders the registrations as a line
  /// that takes the service locator and then a line for each registration,
  /// in their order. The output stays as it is when every service has a
  /// function to dispose of it. Throws a [StateError] when [_fixture]
  /// renders the registrations otherwise, so the app would not have the
  /// bug.
  @override
  RoleOutput render(RoleHookInput<DiRegistration> input) {
    final output = _fixture.render(input);
    final ordered = diRole.graphOf(input).ordered;
    final index = ordered.lastIndexWhere(
      (registration) => registration.dispose == null,
    );
    if (index < 0) return output;
    final registrations = output.vars['registrations']! as Fragment;
    final lines = registrations.code.split('\n');
    if (lines.length != ordered.length + 1) {
      throw StateError(
        'fake_di renders ${lines.length} lines for ${ordered.length} '
        'registrations rather than one more, so the app of '
        '${BrokenDiModule.id} would not have its bug.',
      );
    }
    lines[index + 1] = '  if ($_never) {\n  ${lines[index + 1]}\n  }';
    return RoleOutput(
      fragments: output.fragments,
      vars: {
        ...output.vars,
        'registrations': Fragment(
          lines.join('\n'),
          imports: registrations.imports,
        ),
      },
      files: output.files,
    );
  }
}

/// A provider of the env role with one known bug: the fixture values of
/// `.env`, whose `AppEnv` returns the value of a key as the command that
/// built the app read it, so a key that `.env` leaves empty is an empty
/// text rather than `null`. A key that `.env` lacks is still `null`.
///
/// `AppEnv` still declares a static getter for every key, as the rule
/// `env.keys_rendered` of the role wants, and the app analyzes: only a
/// running app shows the bug.
final class BrokenEnvModule extends SmfModule {
  /// Creates the module.
  const BrokenEnvModule();

  /// The id of the module.
  static const id = ModuleId('broken_env_keeps_empty_values');

  /// The fixture values of `.env`, whose bricks this module contributes.
  static const _fixture = FakeEnvModule();

  @override
  ModuleDescriptor get descriptor {
    final fixture = _fixture.descriptor;
    return ModuleDescriptor(
      id: id,
      description: 'The values of .env, empty ones as empty texts (fixture)',
      kind: fixture.kind,
      providers: [
        // The fixture provides only the env role.
        _BrokenEnvProvider(
          fixture.providers.single as RoleProvider<EnvData>,
        ),
      ],
    );
  }

  @override
  List<Contribution> contribute(ModuleContext context) =>
      _fixture.contribute(context);
}

/// Renders the members of `AppEnv` as the fixture values of `.env` do, but
/// with a function that returns a value as the command read it.
final class _BrokenEnvProvider extends RoleProvider<EnvData> {
  const _BrokenEnvProvider(this._fixture);

  /// The provider of the fixture values of `.env`.
  final RoleProvider<EnvData> _fixture;

  /// What the function of the getters of the fixture returns, which keeps
  /// an empty value from them.
  static const _checked =
      '    return value == null || value.isEmpty ? null : value;\n';

  @override
  Role<EnvData> get role => envRole;

  /// The output of [_fixture], whose function of the getters returns the
  /// value as it is. The output stays as it is in an app without keys,
  /// whose `AppEnv` has no members. Throws a [StateError] when [_fixture]
  /// renders the function otherwise, so the app would not have the bug.
  @override
  RoleOutput render(RoleHookInput<EnvData> input) {
    final output = _fixture.render(input);
    if (envRole.keysIn(input).isEmpty) return output;
    final members = output.vars['fixture_env_members']! as Fragment;
    if (_checked.allMatches(members.code).length != 1) {
      throw StateError(
        'fake_env does not render once what ${BrokenEnvModule.id} changes, '
        'so its app would not have its bug: $_checked',
      );
    }
    return RoleOutput(
      fragments: output.fragments,
      vars: {
        ...output.vars,
        'fixture_env_members': Fragment(
          members.code.replaceFirst(_checked, '    return value;\n'),
          imports: members.imports,
        ),
      },
      files: output.files,
    );
  }
}

/// A provider of the env role with one known bug: the fixture values of
/// `.env`, whose `AppEnv.supplied` asks whether the command that built the
/// app declared the names of the getters of the keys rather than the keys,
/// so it is `false` in every build of an app with keys, also one with the
/// tool arguments of the role.
///
/// `AppEnv` still declares `supplied` and a static getter for every key, as
/// the rule `env.keys_rendered` of the role wants, and the app analyzes and
/// builds in debug mode: only a running app shows the bug, or a release
/// build, which stops though the command gave it the values.
final class BrokenEnvNeverSuppliedModule extends SmfModule {
  /// Creates the module.
  const BrokenEnvNeverSuppliedModule();

  /// The id of the module.
  static const id = ModuleId('broken_env_never_supplied');

  /// The fixture values of `.env`, whose bricks this module contributes.
  static const _fixture = FakeEnvModule();

  @override
  ModuleDescriptor get descriptor {
    final fixture = _fixture.descriptor;
    return ModuleDescriptor(
      id: id,
      description: 'The values of .env, never supplied (fixture)',
      kind: fixture.kind,
      providers: [
        // The fixture provides only the env role.
        _BrokenEnvSuppliedProvider(
          fixture.providers.single as RoleProvider<EnvData>,
        ),
      ],
    );
  }

  @override
  List<Contribution> contribute(ModuleContext context) =>
      _fixture.contribute(context);
}

/// Renders the members of `AppEnv` as the fixture values of `.env` do, but
/// with a `supplied` that asks for the names of the getters of the keys.
final class _BrokenEnvSuppliedProvider extends RoleProvider<EnvData> {
  const _BrokenEnvSuppliedProvider(this._fixture);

  /// The provider of the fixture values of `.env`.
  final RoleProvider<EnvData> _fixture;

  /// The start of the declaration of `supplied` of the fixture, which ends
  /// at the next semicolon.
  static const _supplied = 'static const bool supplied =';

  @override
  Role<EnvData> get role => envRole;

  /// The output of [_fixture], whose `supplied` asks for the getter of each
  /// key where it asks for the key. The output stays as it is in an app
  /// without keys, whose `supplied` is `true`. Throws a [StateError] when
  /// [_fixture] renders `supplied` otherwise, so the app would not have the
  /// bug.
  @override
  RoleOutput render(RoleHookInput<EnvData> input) {
    final output = _fixture.render(input);
    final keys = envRole.keysIn(input);
    if (keys.isEmpty) return output;
    final members = output.vars['fixture_env_members']! as Fragment;
    final start = members.code.indexOf(_supplied);
    final end = start < 0 ? -1 : members.code.indexOf(';', start);
    var declaration = end < 0 ? '' : members.code.substring(start, end + 1);
    for (final key in keys) {
      final asked = 'bool.hasEnvironment(${SmfNames.dartString(key.name)})';
      if (!declaration.contains(asked)) {
        throw StateError(
          'fake_env does not render what ${BrokenEnvNeverSuppliedModule.id} '
          'changes, so its app would not have its bug: $asked in '
          '$_supplied',
        );
      }
      declaration = declaration.replaceFirst(
        asked,
        'bool.hasEnvironment(${SmfNames.dartString(key.getter)})',
      );
    }
    return RoleOutput(
      fragments: output.fragments,
      vars: {
        ...output.vars,
        'fixture_env_members': Fragment(
          members.code.replaceRange(start, end + 1, declaration),
          imports: members.imports,
        ),
      },
      files: output.files,
    );
  }
}

/// A provider of the settings screen role with one known bug: a feature
/// whose screen creates the widget of every entry of the role, in a list of
/// its file, but shows them all but the last one.
///
/// The file of the screen still creates the widget of every entry, as the
/// rule `settings_screen.entries_rendered` of the role wants, and asks the
/// function of an entry that has one, as the role wants of a screen, and
/// the app analyzes: only a running app shows the bug.
final class BrokenSettingsModule extends SmfModule {
  /// Creates the module.
  const BrokenSettingsModule();

  /// The id of the module.
  static const id = ModuleId('broken_settings_hides_last_entry');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'A settings screen that hides its last entry (fixture)',
        kind: ModuleKinds.feature,
        providers: [_BrokenSettingsProvider(asksFunctions: true)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(brokenSettingsBundle),
        ..._screenOf(
          'features/broken_settings_hides_last_entry/'
          'broken_settings_screen.dart',
        ),
      ];
}

/// A provider of the settings screen role with one known bug: a feature
/// whose screen shows every entry of the role, also one whose function says
/// that it does not show ([SettingsEntry.showIf]), which it never asks.
///
/// The file of the screen still creates the widget of every entry, as the
/// rule `settings_screen.entries_rendered` of the role wants, and the app
/// analyzes: only a running app shows the bug, once the function of an
/// entry returns `false`.
final class BrokenSettingsShowingHiddenModule extends SmfModule {
  /// Creates the module.
  const BrokenSettingsShowingHiddenModule();

  /// The id of the module.
  static const id = ModuleId('broken_settings_shows_hidden');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'A settings screen that shows the entries that hide '
            '(fixture)',
        kind: ModuleKinds.feature,
        providers: [_BrokenSettingsProvider(asksFunctions: false)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(brokenSettingsShowsHiddenBundle),
        ..._screenOf(
          'features/broken_settings_shows_hidden/broken_settings_screen.dart',
        ),
      ];
}

/// A provider of the settings screen role with one known bug: a feature
/// whose screen shows its entries on a card that is one node of the
/// semantics tree. The node takes in each text of an entry that has no node
/// of its own, such as the title of the theme mode, so a screen reader
/// reads the text as the name of the card, before every entry.
///
/// The file of the screen creates the widget of every entry, as the rule
/// `settings_screen.entries_rendered` of the role wants, and asks the
/// function of an entry that has one, the screen looks right, and the app
/// analyzes: only the semantics tree of a running app shows the bug.
final class BrokenSettingsReadAsOneModule extends SmfModule {
  /// Creates the module.
  const BrokenSettingsReadAsOneModule();

  /// The id of the module.
  static const id = ModuleId('broken_settings_read_as_one');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'A settings screen that a screen reader reads as one '
            'card (fixture)',
        kind: ModuleKinds.feature,
        providers: [_BrokenSettingsProvider(asksFunctions: true)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(brokenSettingsReadAsOneBundle),
        ..._screenOf(
          'features/broken_settings_read_as_one/broken_settings_screen.dart',
        ),
      ];
}

/// A provider of the settings screen role with one known bug: a feature
/// whose screen keeps every entry out of the semantics tree, so a screen
/// reader reads none of them.
///
/// The screen shows every entry in the order of the role, and each has a
/// node around it that holds no other entry: only what a screen reader stops
/// at in a running app shows the bug.
final class BrokenSettingsUnreadModule extends SmfModule {
  /// Creates the module.
  const BrokenSettingsUnreadModule();

  /// The id of the module.
  static const id = ModuleId('broken_settings_unread');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'A settings screen that a screen reader does not read '
            '(fixture)',
        kind: ModuleKinds.feature,
        providers: [_BrokenSettingsProvider(asksFunctions: true)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(brokenSettingsUnreadBundle),
        ..._screenOf(
          'features/broken_settings_unread/broken_settings_screen.dart',
        ),
      ];
}

/// A provider of the settings screen role with one known bug: a feature
/// whose screen merges each entry into one node of the semantics tree, the
/// controls of the entry too. So a screen reader has one stop for the entry
/// of the theme mode, on which its user cannot choose a mode.
///
/// A screen reader reads every entry on its own and in the order of the
/// role, which is all that the test of the role can ask of an entry that it
/// does not know: the test of an entry with several controls shows the bug.
final class BrokenSettingsMergesEntriesModule extends SmfModule {
  /// Creates the module.
  const BrokenSettingsMergesEntriesModule();

  /// The id of the module.
  static const id = ModuleId('broken_settings_merges_entries');

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'A settings screen that merges the controls of an entry '
            '(fixture)',
        kind: ModuleKinds.feature,
        providers: [_BrokenSettingsProvider(asksFunctions: true)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(brokenSettingsMergesEntriesBundle),
        ..._screenOf(
          'features/broken_settings_merges_entries/broken_settings_screen.dart',
        ),
      ];
}

/// The route of a broken settings screen, `/` of its feature, which shows
/// `BrokenSettingsScreen` of the file at [file] below `lib/`, and names the
/// route as the settings screen of the role.
List<Contribution> _screenOf(String file) => [
      routerRole.data(
        RoutesData([
          Route(
            '/',
            name: 'settings',
            screen: ScreenRef(
              'BrokenSettingsScreen',
              import: ImportRef.app(file),
            ),
          ),
        ]),
      ),
      settingsScreenRole.data(const SettingsScreenRoute('settings')),
    ];

/// Renders the widgets of the entries of the settings screen role as the
/// items of the list of the file of the screen, in the order of the role,
/// each through an import of its file with a prefix of its own, and, if
/// [asksFunctions], the function of each entry that has one through an
/// import of its file with a prefix of its own as well, as
/// `if (entry1.settingShows()) const entry0.Setting(),`, for a list that is
/// no constant. Otherwise the items are those of a constant list.
final class _BrokenSettingsProvider extends RoleProvider<SettingsData> {
  const _BrokenSettingsProvider({required this.asksFunctions});

  /// Whether the screen asks the function of an entry that has one.
  final bool asksFunctions;

  @override
  Role<SettingsData> get role => settingsScreenRole;

  @override
  RoleOutput render(RoleHookInput<SettingsData> input) {
    final files = <String, ImportRef>{};
    String? prefixOf(ImportRef import) => files
        .putIfAbsent(
          import.uri,
          () => import.withPrefix('entry${files.length}'),
        )
        .prefix;
    final items = <String>[];
    for (final entry in settingsScreenRole.entriesIn(input)) {
      // The template of the role rejects an entry outside the app, so each
      // has an import, and so has its function.
      final widget = entry.widget.codeWith(prefixOf(entry.widget.import!));
      if (!asksFunctions) {
        items.add('  $widget(),');
        continue;
      }
      final condition = switch (entry.showIf) {
        final showIf? => 'if (${showIf.codeWith(prefixOf(showIf.import))}()) ',
        null => '',
      };
      items.add('  ${condition}const $widget(),');
    }
    return RoleOutput(
      vars: {
        'entries': Fragment(items.join('\n'), imports: [...files.values]),
      },
    );
  }
}

/// A provider of the onboarding screen role with one known bug: a feature
/// whose screen shows a page for each step of the onboarding, also for a
/// step whose showIf would leave it out, which it never asks.
///
/// The screen still reads the list of the steps, as the rule
/// `onboarding_screen.steps_shown` of the role wants, and the app analyzes:
/// only a running app shows the bug.
final class BrokenOnboardingModule extends SmfModule {
  /// Creates the module.
  const BrokenOnboardingModule();

  /// The id of the module.
  static const id = ModuleId('broken_onboarding_ignores_conditions');

  /// The name of the route of the screen.
  static const _route = 'onboarding';

  @override
  ModuleDescriptor get descriptor => const ModuleDescriptor(
        id: id,
        description: 'An onboarding that shows every step (fixture)',
        kind: ModuleKinds.feature,
        providers: [RoleProvider.plain(onboardingScreenRole)],
      );

  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(brokenOnboardingBundle),
        routerRole.data(
          const RoutesData([
            Route(
              '/',
              name: _route,
              screen: ScreenRef(
                'BrokenOnboardingScreen',
                import: ImportRef.app(
                  'features/broken_onboarding_ignores_conditions/'
                  'broken_onboarding_screen.dart',
                ),
              ),
            ),
          ]),
        ),
        onboardingScreenRole.data(const OnboardingScreenRoute(_route)),
      ];
}
