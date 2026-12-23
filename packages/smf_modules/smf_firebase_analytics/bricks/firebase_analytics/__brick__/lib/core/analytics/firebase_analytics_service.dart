import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
{{#has_router}}import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show PlatformException;
{{/has_router}}
import 'analytics_service.dart';

/// Creates an analytics service that records to Firebase Analytics, which
/// needs Firebase to be initialized.
///
/// The app has one analytics service, which `createAnalyticsService()`
/// returns and which forwards every call to this one.
AnalyticsService createFirebaseAnalyticsService() =>
    FirebaseAnalyticsService(FirebaseAnalytics.instance);

/// Completes once Firebase Analytics answered the last call of the app, or
/// `null` while no call is on its way.
Completer<void>? _lastCall;

/// Makes [call] once Firebase Analytics answered the call before, or at once
/// while none is on its way, and completes as [call] does.
///
/// Every call to Firebase Analytics goes through here, so that it gets them
/// in the order in which the app made them. On Android, the plugin runs each
/// call on a thread of a pool, which keeps no order between two calls that
/// are on their way together. An event could come before the id of its user
/// or before collection is on, and the older of two values of a user
/// property could come last and stay.{{#has_router}} The view of the next screen could
/// overtake an event, which Firebase would then record with that screen.{{/has_router}}
///
/// A call that fails does so for its own caller, and the next one goes out
/// all the same. The wait has no limit: the plugin answers every call, with
/// an error if the call failed, and past a limit the calls could lose their
/// order again.
Future<void> _inOrder(Future<void> Function() call) async {
  final before = _lastCall;
  final last = _lastCall = Completer<void>();
  if (before != null) await before.future;
  try {
    await call();
  } finally {
    last.complete();
    if (identical(_lastCall, last)) _lastCall = null;
  }
}

/// Records what users do in the app with Firebase Analytics.
///
/// A sign-in and a sign-up are the standard `login` and `sign_up` events of
/// Firebase Analytics, with the method in their `method` parameter.
///
/// While collection is off, Firebase Analytics drops the id of a user that it
/// gets, and a sign-out too. The service keeps the last one, and gives it to
/// Firebase Analytics once collection is on again in the same run of the app.
/// Firebase Analytics keeps its user on the device from one start to the next,
/// but the service does not know that user. So an app that turns collection on
/// at a later start calls `setUserId()` right after it, with the id of the user
/// who is signed in, or with `null` when nobody is.
final class FirebaseAnalyticsService implements AnalyticsService {
  /// Creates the service on the given [FirebaseAnalytics].
  FirebaseAnalyticsService(this._analytics);

  final FirebaseAnalytics _analytics;

  /// The user that the code of the app set last in this run, whose id is `null`
  /// after a sign-out, or `null` while it set none.
  ({String? id})? _user;

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) =>
      _inOrder(() => _analytics.logEvent(name: name, parameters: parameters));

  @override
  Future<void> logSignIn({String? method, Map<String, Object>? parameters}) =>
      _inOrder(
        () => _analytics.logLogin(loginMethod: method, parameters: parameters),
      );

  @override
  Future<void> logSignUp({
    required String method,
    Map<String, Object>? parameters,
  }) =>
      _inOrder(
        () => _analytics.logSignUp(
          signUpMethod: method,
          parameters: parameters,
        ),
      );

  /// Turns collection on or off, which Firebase Analytics keeps on the device.
  ///
  /// Once it is on, the service gives Firebase Analytics the user that the code
  /// set last in this run once more, before any later call: Firebase Analytics
  /// dropped a user who came while collection was off. The same user a second
  /// time changes nothing.
  @override
  Future<void> setAnalyticsCollectionEnabled(bool enabled) =>
      _inOrder(() async {
        await _analytics.setAnalyticsCollectionEnabled(enabled);
        if (!enabled) return;
        if (_user case (:final id)) await _analytics.setUserId(id: id);
      });

  @override
  Future<void> setUserId(String? userId) => _inOrder(() {
        // In its turn: the events before it belong to the user before.
        _user = (id: userId);
        return _analytics.setUserId(id: userId);
      });

  @override
  Future<void> setUserProperty({
    required String name,
    required String? value,
  }) =>
      _inOrder(() => _analytics.setUserProperty(name: name, value: value));
}{{#has_router}}

/// Logs a screen view to Firebase Analytics for the screen the user sees,
/// which the router of the app tells it about, named by the full name of
/// its route, such as `home.home`.
///
/// A page route with a name that code shows itself on the navigator at the
/// root of the app, past the router, is logged under that name while it is
/// above the pages of the router; a dialog, a sheet and a route without a
/// name are not logged.
///
/// A screen that is no route of a module is the fallback start screen of
/// the app, logged as `/`, or the error screen of the router, which is not
/// logged: the location that the app cannot show may hold anything, such
/// as a token of a link.
///
/// Nothing waits for the screen view, so an error of the platform is
/// printed rather than left to the handler of the uncaught errors of the
/// app.
void logFirebaseScreenView(String? route, String location) {
  final name = route ?? (Uri.parse(location).path == '/' ? '/' : null);
  if (name == null) return;
  // Before the wait, so that the router catches and prints the error that
  // this throws without Firebase, as in a widget test of a screen.
  final analytics = FirebaseAnalytics.instance;
  _inOrder(() => analytics.logScreenView(screenName: name)).catchError(
    (Object error) => debugPrint('Firebase Analytics: $error'),
    test: (error) => error is PlatformException,
  );
}{{/has_router}}
