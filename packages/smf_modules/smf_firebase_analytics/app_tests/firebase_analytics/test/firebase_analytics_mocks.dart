// The platform side of Firebase Analytics for the tests that continuous
// integration runs in the apps with Firebase Analytics: it records what
// reaches it, and what Firebase Analytics makes of it on a device in memory.
// The matrix sets it up before the tests of every module of such an app
// (MatrixAppTest.mocks), so that any of them may run the start-up of the app,
// which logs the screens that the user sees.
//
// The device does with the setting of collection what the SDKs of Firebase
// Analytics for Android and iOS do: while collection is off, they drop the id
// of a user, a user property and an event that they get, a cleared id and a
// cleared property too, and keep the ones that they had before. They tell
// nobody: the call completes without an error.
//
// firebase_analytics_platform_interface 6 has no mocks for tests, as those
// of Firebase Core and Crashlytics, so this answers its messages to the
// platform: each method of FirebaseAnalyticsHostApi on a channel of its
// own, with the arguments as a list in the standard codec, and logEvent
// with a map of the name and the parameters of the event. A version of the
// package that changes them breaks these tests.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The prefix of the channels of the platform side of Firebase Analytics.
const _channels = 'dev.flutter.pigeon.firebase_analytics_platform_interface.'
    'FirebaseAnalyticsHostApi.';

/// What reached the platform side of Firebase Analytics: each call as its
/// method followed by its arguments, also one that the SDKs drop.
final List<List<Object?>> analyticsCalls = [];

/// The device of the tests of a test file: a new install each time the
/// platform side is set up.
FirebaseAnalyticsDevice analyticsDevice = FirebaseAnalyticsDevice();

/// What Firebase Analytics keeps on a device, across the starts of the app,
/// and what it records there: see the top of the file.
final class FirebaseAnalyticsDevice {
  /// Whether Firebase Analytics collects: on a new install as the native
  /// projects of the app say, which follow `--analytics-collection` of
  /// `smf create`, and then as the code of the app chose.
  bool collects = bool.parse('{{collected_from_first_start}}');

  /// The id of the user, or `null` for a user without one.
  String? userId;

  /// The user properties that are set.
  final Map<String, Object?> userProperties = {};

  /// The events that Firebase Analytics recorded, in their order: each as its
  /// name, the id of the user and the user properties that it had for it.
  final List<List<Object?>> events = [];

  void _take(String method, List<Object?> arguments) {
    if (method == 'setAnalyticsCollectionEnabled') {
      collects = arguments.single! as bool;
      return;
    }
    if (!collects) return;
    switch (method) {
      case 'setUserId':
        userId = arguments.single as String?;
      case 'setUserProperty':
        final [name, value] = arguments;
        userProperties[name! as String] = value;
        userProperties.removeWhere((_, value) => value == null);
      case 'logEvent':
        final event = arguments.single! as Map<Object?, Object?>;
        events.add([event['eventName'], userId, Map.of(userProperties)]);
    }
  }
}

/// What each call that reaches the platform side waits for before it is
/// answered, or `null` for a platform side that answers at once.
Future<void>? _answer;

/// Holds back the answer to each call that reaches the platform side from
/// now on, until the completer that this returns completes: with a
/// [PlatformException] as its error, the call fails with it. A second call
/// of this holds back the answers to the calls from then on.
///
/// The end of the test gives the answers that it held back, so that a test
/// that fails holds back none in the next one.
Completer<void> holdAnalyticsAnswers() {
  final answer = Completer<void>();
  _answer = answer.future;
  addTearDown(() {
    answerAnalyticsAtOnce();
    if (!answer.isCompleted) answer.complete();
  });
  return answer;
}

/// Answers each call that reaches the platform side from now on at once
/// again.
void answerAnalyticsAtOnce() => _answer = null;

/// The parameters of the screen views that reached Firebase Analytics.
List<Map<Object?, Object?>> get screenViews => [
      for (final call in analyticsCalls)
        if (call case ['logEvent', {'eventName': 'screen_view'} && final event])
          (event['parameters'] ?? const {}) as Map<Object?, Object?>,
    ];

/// Answers the platform side of Firebase Analytics on a new
/// [analyticsDevice], recording each call in [analyticsCalls].
///
/// A call takes effect on the device only when it is answered, and one that
/// fails changes nothing there. The binding of the tests must be initialized
/// first.
void mockFirebaseAnalytics() {
  analyticsDevice = FirebaseAnalyticsDevice();
  const codec = StandardMessageCodec();
  for (final method in [
    'logEvent',
    'setUserId',
    'setUserProperty',
    'setAnalyticsCollectionEnabled',
  ]) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('$_channels$method', (message) async {
      final arguments = codec.decodeMessage(message)! as List<Object?>;
      analyticsCalls.add([method, ...arguments]);
      try {
        await _answer;
      } on PlatformException catch (error) {
        return codec.encodeMessage(
          <Object?>[error.code, error.message, error.details],
        );
      }
      analyticsDevice._take(method, arguments);
      return codec.encodeMessage(<Object?>[null]);
    });
  }
}
