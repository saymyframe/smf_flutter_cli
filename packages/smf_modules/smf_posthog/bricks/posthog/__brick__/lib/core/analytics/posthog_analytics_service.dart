import 'dart:async';

{{#has_router}}import 'package:flutter/foundation.dart' show debugPrint;
{{/has_router}}import 'package:flutter/services.dart' show appFlavor;
import 'package:posthog_flutter/posthog_flutter.dart';

import 'analytics_service.dart';

/// Whether PostHog started in this run of the app: once
/// [initPostHogAnalytics] completed. Until then, and in a build without a
/// project token, the app records nothing in PostHog.
bool get postHogStarted => _started;

bool _started = false;

/// Whether PostHog collects in this run of the app: what it kept on the
/// device from the last call of `setAnalyticsCollectionEnabled()`, or what
/// [analyticsCollectedFromFirstStart] says on a device where the code never
/// chose.
bool _collecting = analyticsCollectedFromFirstStart;

/// The id of the user that the code of the app set last, or `null` for a
/// user without an id.
String? _userId;

/// The user whom PostHog has identified, as far as this run of the app
/// knows: the id that the service identified last, or `null` once it reset
/// PostHog. Only while [_identityKnown] is true.
String? _identifiedId;

/// Whether this run knows whom PostHog has identified: once the service
/// identified a user or reset PostHog. Until then, PostHog may keep a user
/// of an earlier start, and its distinct id does not tell whether that is a
/// user or an anonymous id.
bool _identityKnown = false;

/// Whether the code set or cleared the id of the user while collection was
/// off. PostHog gets nothing then, so it gets that call once collection is on
/// again in this run.
bool _userHeld = false;

/// The properties of the user that PostHog has not got yet, `null` for one
/// that the code cleared: those of a user without an id, which go with the
/// next id, and those that the code set while collection was off.
final Map<String, Object?> _pendingProperties = {};

/// The properties that PostHog got in this run for the user whom it has
/// identified, `null` for one that it cleared, so that none goes to it a
/// second time: each time would be an event of its own. Empty each time
/// PostHog may have none of them.
final Map<String, Object?> _sentProperties = {};

/// Completes once PostHog answered the last call that [_inOrder] took, or
/// `null` while it has none on its way.
Completer<void>? _lastCall;

/// Whether PostHog has all of that call and only has to answer it, so that an
/// event need not wait for the answer.
bool _lastHandedOver = false;

/// The properties of that call and its outcome, while it waits and is one of
/// `setUserProperty()`, or `null`. The next call of `setUserProperty()` adds
/// its own to them and shares the outcome, so that properties that wait in a
/// row are one event of PostHog rather than one each.
({Map<String, String?> values, Future<void> sent})? _waitingProperties;

/// How often PostHog started in this run: more than once only in tests. A
/// call that still waits when it starts again is not made in the new start.
int _starts = 0;

{{#has_router}}/// The name of the screen that [logPostHogScreen] was told last in this run,
/// or `null` before the first one: the screen that the user sees, for the
/// events of [_capture].
String? _screenName;

{{/has_router}}/// Starts PostHog with the project token and the host of `.env`, and returns
/// an analytics service that records to it. `bootstrap()` awaits it.
///
/// PostHog collects from its first start as [analyticsCollectedFromFirstStart]
/// says, and from then on as the code chose with
/// `setAnalyticsCollectionEnabled()`, which PostHog keeps on the device. It
/// makes a person profile only for a user with an id, and records no session
/// replay, no survey and no push message. Every event has the flavor of the
/// build in its property `app_flavor`.
///
/// Throws a [StateError] when the build has no project token that PostHog
/// takes (see [postHogProjectToken]), or a host that is no http or https
/// address: the app then records nothing in PostHog, and a debug build
/// prints why.
Future<AnalyticsService> initPostHogAnalytics() async {
  final token = postHogProjectToken({{{env_posthog_project_token}}});
  final host = {{{env_posthog_host}}};
  if (host != null && !_isWebAddress(host)) {
    throw StateError(
      'POSTHOG_HOST of this build is no http or https address, so the app '
      'records nothing in PostHog: leave it empty for US Cloud, or give it '
      'the host of your PostHog project, as the section "{{readme_heading}}" '
      'of its README tells.',
    );
  }
  final config = PostHogConfig(token)
    // What the code chose, which PostHog keeps on the device, wins over this.
    ..optOut = !analyticsCollectedFromFirstStart
    ..personProfiles = PostHogPersonProfiles.identifiedOnly
    ..sessionReplay = false
    ..surveys = false
    // No request for feature flags with the id of a user at each start: the
    // app reads none.
    ..preloadFeatureFlags = false
    // Push messages belong to the push role.
    ..capturePushNotificationSubscriptions = false
    ..capturePushNotificationOpened = false;
  if (host != null) config.host = host;
  _started = false;
  _starts++;
  _userId = null;
  _identifiedId = null;
  _identityKnown = false;
  _userHeld = false;
  _pendingProperties.clear();
  _sentProperties.clear();
  _lastCall = null;
  _waitingProperties = null;
{{#has_router}}  _screenName = null;
{{/has_router}}  await Posthog().setup(config);
  _collecting = !await Posthog().isOptOut();
  await _registerFlavor();
  _started = true;
  return const PostHogAnalyticsService();
}

/// The project token with which [initPostHogAnalytics] starts PostHog:
/// [value], the value of `POSTHOG_PROJECT_TOKEN` in this build.
///
/// Throws a [StateError] that tells what to do when the build has no token,
/// or one of spaces alone, with which PostHog would not start, and when it
/// has a personal API key of PostHog (`phx_`), which never goes into an app.
String postHogProjectToken(String? value) {
  if (value == null || value.trim().isEmpty) {
    throw StateError(
      'POSTHOG_PROJECT_TOKEN has no value in this build, so the app records '
      'nothing in PostHog. In .env, give it the project token of your PostHog '
      'project, and build the app as the section "{{values_heading}}" of its '
      'README says. The section "{{readme_heading}}" tells more.',
    );
  }
  if (value.trim().startsWith('phx_')) {
    throw StateError(
      'POSTHOG_PROJECT_TOKEN in .env is a personal API key of PostHog, which '
      'never goes into an app, so the app records nothing in PostHog. Give it '
      'the project token of your PostHog project, which starts with phc_, and '
      'roll the personal API key in PostHog if a build with it left your '
      'machine. The section "{{readme_heading}}" of its README tells more.',
    );
  }
  return value;
}

/// Whether [value] is an http or https address with a host.
bool _isWebAddress(String value) {
  final address = Uri.tryParse(value.trim());
  return address != null &&
      (address.scheme == 'http' || address.scheme == 'https') &&
      address.host.isNotEmpty;
}

/// Gives every event of the app the flavor of the build.
Future<void> _registerFlavor() =>
    Posthog().register('app_flavor', appFlavor ?? '{{default_flavor}}');

/// Makes [call] once PostHog answered the calls that this took before, or at
/// once while none is on its way, and completes as [call] does.
///
/// Every call that changes the user, its properties or the setting of
/// collection goes through here, and so does an event that comes meanwhile
/// (see [_record]). A change of the user is several calls of PostHog, and until
/// the last one it has an anonymous user or the one before, whom such an event
/// would join. A [call] that hands PostHog all that it has to before it waits
/// for an answer says so with [atOnce].
///
/// A call that fails does so for its own caller, and the next one goes out
/// all the same. What the SDK of PostHog refuses is no such error:
/// posthog_flutter prints it in a debug build and tells no caller. The wait
/// has no limit: posthog_flutter answers every call, and past a limit an event
/// could join the wrong user again.
Future<void> _inOrder(
  Future<void> Function() call, {
  bool atOnce = false,
}) async {
  final start = _starts;
  final before = _lastCall;
  final last = _lastCall = Completer<void>();
  _lastHandedOver = false;
  _waitingProperties = null;
  if (before != null) await before.future;
  try {
    if (start != _starts) return;
    final answer = call();
    if (identical(_lastCall, last)) {
      _lastHandedOver = atOnce;
      _waitingProperties = null;
    }
    await answer;
  } finally {
    last.complete();
    if (identical(_lastCall, last)) _lastCall = null;
  }
}

/// Makes [call], which records an event: at once if PostHog has all of the
/// calls that [_inOrder] took, and else in its turn, once PostHog has the user.
///
/// An event that goes out at once holds nothing back, since posthog_flutter
/// hands the calls to PostHog in the order in which it gets them.
Future<void> _record(Future<void> Function() call) =>
    _lastCall == null || _lastHandedOver
        ? call()
        : _inOrder(call, atOnce: true);

/// Records what users do in the app with PostHog.
///
/// The app need not await a call: PostHog gets them in the order in which the
/// app made them, and an event that comes after `setUserId()` waits until
/// PostHog has the new user.
///
/// A sign-in and a sign-up are the events `login` and `sign_up`, with the
/// method in their property `method`, as Firebase Analytics names them.
///
/// `setUserId(null)` starts a new anonymous user, so the app calls it when
/// the user signs out, not at each start. `setUserId(id)` of another user
/// than the one that PostHog has identified resets PostHog first, since
/// PostHog would ignore it and the events of that user would join the user
/// before. A property of a user without an id waits for the next id, since
/// PostHog would make a person profile for it. A property that PostHog has
/// already, as after a second `setUserId()` of the same user, does not go to
/// it again.
///
/// PostHog keeps the user on the device from one start to the next, but the
/// service does not know that user, so after each start the app calls
/// `setUserId(id)` for a user who is signed in: until then, a property waits
/// in memory, and it is lost if the app closes. While collection is off,
/// PostHog gets neither a new user, nor a sign-out, nor a property. The service
/// holds them in memory, and gives them to PostHog once collection is on again
/// in the same run of the app. So an app that turns collection on at a later
/// start calls `setUserId()` right after it, with the id of the user who is
/// signed in, or with `null` when nobody is. `setUserId(null)` drops the
/// properties that still wait, as those of a user without an id do until the
/// next id, so the app sets its own again after it.
final class PostHogAnalyticsService implements AnalyticsService {
  /// Creates the service, which records to the PostHog that
  /// [initPostHogAnalytics] started.
  const PostHogAnalyticsService();

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) =>
      _capture(name, parameters);

  @override
  Future<void> logSignIn({String? method, Map<String, Object>? parameters}) =>
      _capture('login', {...?parameters, 'method': ?method});

  @override
  Future<void> logSignUp({
    required String method,
    Map<String, Object>? parameters,
  }) =>
      _capture('sign_up', {...?parameters, 'method': method});

  /// Turns collection on or off, which PostHog keeps on the device.
  ///
  /// Once it is on again, PostHog gets the user that the code set or
  /// cleared while it was off in this run of the app, and the properties that
  /// it set then.
  @override
  Future<void> setAnalyticsCollectionEnabled(bool enabled) =>
      _inOrder(() async {
        _collecting = enabled;
        if (!enabled) {
          // PostHog drops a property that it gets from now on.
          _sentProperties.clear();
          await Posthog().optOut();
          return;
        }
        await Posthog().optIn();
        if (_userHeld) {
          _userHeld = false;
          await _sendUser();
        } else {
          await _sendProperties();
        }
      });

  @override
  Future<void> setUserId(String? userId) => _inOrder(() async {
        if (userId == null || (_userId != null && _userId != userId)) {
          // The properties that wait belong to the user who leaves.
          _pendingProperties.clear();
        }
        _userId = userId;
        if (!_collecting) {
          _userHeld = true;
          return;
        }
        _userHeld = false;
        await _sendUser();
      });

  @override
  Future<void> setUserProperty({required String name, required String? value}) {
    if (_waitingProperties case final waiting?) {
      waiting.values[name] = value;
      return waiting.sent;
    }
    final waits = _lastCall != null;
    final values = {name: value};
    final sent = _inOrder(atOnce: true, () async {
      _pendingProperties.addAll(values);
      // PostHog would make a person profile for a user without an id, so the
      // properties wait for the next id. One that the code cleared has nothing
      // to wait for.
      if (_userId == null) {
        _pendingProperties.removeWhere((_, value) => value == null);
      }
      await _sendProperties();
    });
    if (waits) _waitingProperties = (values: values, sent: sent);
    return sent;
  }
}

{{#has_router}}/// Records the event [name] of the app with [properties] and, unless they name
/// a screen, with the name of the screen that the user sees, as PostHog names
/// it.
///
/// PostHog itself gives each event the name of the screen that it recorded
/// last, but its `reset()` forgets that screen, which the user still sees, and
/// on iOS it takes no screen while collection is off. posthog_flutter has a
/// copy of the name in Dart, which a reset leaves, but adds it only to an event
/// with properties, and documents neither, so the service does not rely on it.
/// A second `$screen` event would count the screen twice, and a registered
/// property would stay on the device and name the screen at the next start too.
/// So the service remembers the name and gives it to each event itself. The
/// events that PostHog records on its own, such as `Application Backgrounded`,
/// name none from a reset until the next screen.
Future<void> _capture(String name, Map<String, Object>? properties) {
  // Before the wait, during which the user may open another screen.
  final named = {r'$screen_name': ?_screenName, ...?properties};
  return _record(() => Posthog().capture(eventName: name, properties: named));
}
{{/has_router}}{{^has_router}}/// Records the event [name] of the app with [properties].
Future<void> _capture(String name, Map<String, Object>? properties) => _record(
      () => Posthog().capture(eventName: name, properties: properties),
    );
{{/has_router}}

/// Gives PostHog the user that the code set last: identifies a user with an
/// id, with the properties that wait, and starts a new anonymous user
/// without one.
///
/// The SDKs of PostHog for Android and iOS ignore an identify of an id while
/// they have identified another one, and tell nobody, so that the events of
/// the next user would join the user before. So the service resets PostHog
/// before it identifies an id other than the one that PostHog has: first
/// when this run identified another user, as after a direct change of the
/// user or a sign-out while collection was off, whose reset waited; and once
/// the identify changed nothing, when PostHog kept a user of an earlier
/// start. A reset before every first identify of a run would cut the events
/// of an anonymous user, which PostHog links to the user whom it identifies,
/// from that user.
///
/// A property that the code cleared goes to PostHog afterwards.
Future<void> _sendUser() async {
  await _identifyOrReset();
  await _sendProperties();
}

/// Makes the user that the code set last the one of PostHog; see [_sendUser].
Future<void> _identifyOrReset() async {
  final userId = _userId;
  if (userId == null) {
    await _reset();
    return;
  }
  if (_identityKnown && _identifiedId != null && _identifiedId != userId) {
    await _reset();
  }
  final set = _takeSetProperties();
  final userProperties = set.isEmpty ? null : set;
  await Posthog().identify(userId: userId, userProperties: userProperties);
  if (!_identityKnown && await Posthog().getDistinctId() != userId) {
    // PostHog kept the user of an earlier start, and ignored the identify.
    await _reset();
    await Posthog().identify(userId: userId, userProperties: userProperties);
  }
  _identifiedId = userId;
  _identityKnown = true;
  _sentProperties.addAll(set);
}

/// Resets PostHog to a new anonymous user, with the flavor, and in an app
/// that collects nothing before its code chose, the setting of collection
/// kept again.
Future<void> _reset() async {
  // The new user has none of the properties.
  _sentProperties.clear();
  // reset() forgets the registered properties, and the setting of collection
  // that PostHog kept on the device. The flavor goes to PostHog together with
  // it, so that an event which PostHog records on its own, such as
  // `Application Backgrounded`, hardly ever comes between the two.
  await Future.wait([Posthog().reset(), _registerFlavor()]);
  _identifiedId = null;
  _identityKnown = true;
  if (!analyticsCollectedFromFirstStart) {
    // The next start of an app that collects nothing before its code chose
    // would collect nothing, though the user agreed: so PostHog keeps that
    // collection is on again, through off, which records nothing meanwhile,
    // since PostHog does nothing for a call that changes nothing.
    await Posthog().optOut();
    await Posthog().optIn();
  }
}

/// Gives PostHog the properties that wait and that it does not have, once it
/// has the user with an id whose they are and collects.
Future<void> _sendProperties() async {
  if (!_collecting || _userHeld || _userId == null) return;
  final set = _takeSetProperties();
  final cleared = _takeClearedProperties();
  await Future.wait([
    if (set.isNotEmpty) Posthog().setPersonProperties(userPropertiesToSet: set),
    if (cleared.isNotEmpty) _unset(cleared),
  ]);
  _sentProperties.addAll({...set, for (final name in cleared) name: null});
}

/// Takes the properties that the code set from those that wait, and returns
/// them without those that PostHog has already.
Map<String, Object> _takeSetProperties() {
  final set = <String, Object>{
    for (final MapEntry(key: name, :value) in _pendingProperties.entries)
      if (value != null && value != _sentProperties[name]) name: value,
  };
  _pendingProperties.removeWhere((_, value) => value != null);
  return set;
}

/// Takes the properties that the code cleared from those that wait, and
/// returns the names of those that this run did not clear in PostHog yet.
List<String> _takeClearedProperties() {
  final cleared = [
    for (final MapEntry(key: name, :value) in _pendingProperties.entries)
      if (value == null &&
          (_sentProperties[name] != null || !_sentProperties.containsKey(name)))
        name,
  ];
  _pendingProperties.removeWhere((_, value) => value == null);
  return cleared;
}

/// Clears the properties [names] of the user, with the event `$set` and its
/// `$unset`, which PostHog takes on any event.
Future<void> _unset(List<String> names) =>
    Posthog().capture(eventName: r'$set', properties: {r'$unset': names});{{#has_router}}

/// Records the screen the user sees in PostHog, which the router of the app
/// tells it about, named by the full name of its route, such as
/// `home.home`.
///
/// A page route with a name that code shows itself on the navigator at the
/// root of the app, past the router, is recorded under that name while it
/// is above the pages of the router; a dialog, a sheet and a route without
/// a name are not recorded.
///
/// A screen that is no route of a module is the fallback start screen of the
/// app, recorded as `/`, or the error screen of the router, which is not
/// recorded: the location that the app cannot show may hold anything, such
/// as a token of a link. Nothing is recorded until PostHog started, or in a
/// build without a project token.
///
/// A screen that the user sees while PostHog is getting another user, as the
/// first one after a sign-out usually is, is recorded once PostHog has that
/// user. Nothing waits for the screen, so an error of the platform is printed
/// rather than left to the handler of the uncaught errors of the app.
void logPostHogScreen(String? route, String location) {
  if (!_started) return;
  final name = route ?? (Uri.parse(location).path == '/' ? '/' : null);
  if (name == null) return;
  _screenName = name;
  _record(() => Posthog().screen(screenName: name)).catchError(
    (Object error) => debugPrint('PostHog: $error'),
  );
}{{/has_router}}
