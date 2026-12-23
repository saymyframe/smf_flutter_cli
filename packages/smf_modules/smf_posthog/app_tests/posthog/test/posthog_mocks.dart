// The mocks of PostHog for the tests that continuous integration runs in the
// apps with the posthog module: a device with the SDK of PostHog in memory,
// which records each call that reaches it and sends nothing. The matrix sets
// them up before the tests of every module of such an app
// (MatrixAppTest.mocks), so that any of them may run the start-up of the
// app, which starts PostHog.
//
// posthog_flutter has no mocks for tests. On Android and iOS it talks to its
// SDKs through a method channel, and on Linux and Windows, where flutter test
// registers the plugins of the host, through a client in Dart that writes to
// the disk and to the network. So the mocks replace the implementation of the
// platform, PosthogFlutterPlatformInterface.instance, with a device of their
// own, which works on every host and touches neither. The class is in src/ of
// the package and not exported, so a version of the package that changes it
// breaks these tests.
//
// The device keeps to what the SDK of PostHog for iOS does with the setting
// of collection, which posthog_flutter leaves to the SDKs:
// - what the code chose with optOut() and optIn() is kept on the device, and
//   wins over the optOut of the config at the next start;
// - reset() forgets what was kept, and the registered properties, and keeps
//   the setting in memory until the next start;
// - an optOut() or an optIn() that changes nothing in memory keeps nothing;
// - while it is opted out, it records no event and no property. identify()
//   still makes the user its distinct id then, as the SDKs for Android and
//   iOS do, and only its event is dropped.
// It keeps to both SDKs in four more ways:
// - it does what a call asks for when the call reaches it, one call after
//   another, and answers later: a call that comes before the answer to a
//   reset() already finds neither the user nor the registered properties. A
//   test sets how late the answers come, and which calls the SDK refuses or
//   fail;
// - once it identified a user, it ignores an identify of another id until a
//   reset, and keeps that user across starts: PostHog for Android and iOS
//   log "already identified" and change nothing then, so that the events of
//   the next user would join the user before;
// - it ignores a second setup in the same start: only the next start reads
//   the config again;
// - it adds the name of the screen that it recorded last to every event that
//   has none of its own, over a registered property. It has that name in
//   memory only, and reset() forgets it. While it is opted out, it takes no
//   name of a screen, as the SDK for iOS: the one for Android does.
//
// ignore_for_file: implementation_imports
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:posthog_flutter/src/posthog_flutter_platform_interface.dart';

/// The device of the tests of a test file, whose SDK of PostHog the app
/// uses: a new one each time the mocks are set up.
MockPostHog postHogDevice = MockPostHog();

/// Gives posthog_flutter a new device, [postHogDevice]: see the top of the
/// file.
void mockPostHog() {
  postHogDevice = MockPostHog();
  PosthogFlutterPlatformInterface.instance = postHogDevice;
}

/// An event that the device would send to PostHog: its name and its
/// properties, the registered ones among them, and the distinct id of the
/// user whom it belongs to.
typedef RecordedEvent = ({
  String event,
  Map<String, Object?> properties,
  String distinctId,
});

/// A device with the SDK of PostHog in memory: see the top of the file.
final class MockPostHog extends PosthogFlutterPlatformInterface {
  /// Each call that reached the device, as its method and its arguments, in
  /// their order.
  final List<List<Object?>> calls = [];

  /// The events that the device would have sent, in their order.
  final List<RecordedEvent> events = [];

  /// The config with which the SDK was set up in this start, or `null`
  /// before it: a later setup of the same start changes nothing.
  PostHogConfig? config;

  /// The setting of collection that the device keeps across starts: whether
  /// it is opted out, or `null` when it keeps nothing.
  bool? storedOptOut;

  /// Whether the SDK is opted out in this start.
  bool optedOut = false;

  /// The name of the screen that the SDK recorded last in this start, which
  /// every event without one of its own gets, or `null` before the first
  /// screen and after a reset.
  String? screenName;

  /// The properties that every event gets, which the device keeps.
  final Map<String, Object> registered = {};

  /// The distinct id of the user of the device: an anonymous id until the
  /// app identifies the user.
  String distinctId = 'anonymous-1';

  /// Whether [distinctId] is a user that the app identified, which the device
  /// keeps across starts until a reset.
  bool identified = false;

  /// The properties of the person of each distinct id, which the device
  /// sent.
  final Map<String, Map<String, Object?>> people = {};

  /// A future that the answers to the calls of the methods in [held] wait
  /// for, as those of an SDK that does not answer at once, or `null` for a
  /// device that answers at once.
  Future<void>? hold;

  /// The methods whose answers wait for [hold]: the reads of the device,
  /// unless a test names others.
  Set<String> held = {'isOptOut', 'getDistinctId'};

  /// Whether the answer to each call comes in a later turn of the event loop,
  /// as it does from the SDKs, which are on the other side of a channel. Not
  /// unless a test says so, since it takes a timer, which never ends in the
  /// fake time of a widget test.
  bool answersLate = false;

  /// The methods whose calls the SDK refuses: they change nothing on the
  /// device and complete without an error, since posthog_flutter catches the
  /// error of the SDK, prints it in a debug build and tells no caller.
  Set<String> refused = {};

  /// The methods whose calls fail with a [StateError] and change nothing on
  /// the device. No error of an SDK comes so today (see [refused]), but
  /// posthog_flutter does not promise that.
  Set<String> failing = {};

  int _anonymous = 1;

  /// The calls of [method], each with its arguments.
  List<List<Object?>> callsOf(String method) => [
        for (final call in calls)
          if (call.first == method) call.sublist(1),
      ];

  /// The names of the methods of the calls, in their order.
  List<Object?> get methods => [for (final call in calls) call.first];

  /// Starts the app again on this device, as its next launch does: what
  /// the SDK has in memory is gone, and what it kept on the device stays.
  void startAgain() {
    config = null;
    optedOut = false;
    screenName = null;
  }

  /// Takes [call], a method and its arguments: does [run], what the SDK does
  /// for it, at once, and completes with its result once the device answers.
  Future<T> _take<T>(List<Object?> call, T Function() run) async {
    calls.add(call);
    final method = call.first;
    final fails = failing.contains(method);
    final result = fails || refused.contains(method) ? null : run();
    if (held.contains(method)) await hold;
    if (answersLate) await Future<void>.delayed(Duration.zero);
    if (fails) throw StateError('$method failed on the device.');
    return result as T;
  }

  /// Records [event] as the SDK does one of its own, such as
  /// `Application Backgrounded`, which it takes at any moment.
  void recordOwn(String event) => _record(event, null);

  void _record(String event, Map<String, Object?>? properties) {
    if (optedOut) return;
    events.add((
      event: event,
      properties: {
        ...registered,
        if (screenName != null) r'$screen_name': screenName,
        ...?properties,
      },
      distinctId: distinctId,
    ));
  }

  @override
  Future<void> setup(PostHogConfig config) => _take(['setup', config], () {
        if (this.config != null) return;
        this.config = config;
        optedOut = storedOptOut ?? config.optOut;
      });

  @override
  Future<bool> isOptOut() => _take(['isOptOut'], () => optedOut);

  @override
  Future<void> disable() => _take(['disable'], () {
        if (optedOut) return;
        optedOut = true;
        storedOptOut = true;
      });

  @override
  Future<void> enable() => _take(['enable'], () {
        if (!optedOut) return;
        optedOut = false;
        storedOptOut = false;
      });

  @override
  Future<void> reset() => _take(['reset'], () {
        storedOptOut = null;
        screenName = null;
        identified = false;
        registered.clear();
        distinctId = 'anonymous-${++_anonymous}';
      });

  @override
  Future<void> register(String key, Object value) =>
      _take(['register', key, value], () => registered[key] = value);

  @override
  Future<void> unregister(String key) =>
      _take(['unregister', key], () => registered.remove(key));

  @override
  Future<void> capture({
    required String eventName,
    Map<String, Object>? properties,
    Map<String, Object>? userProperties,
    Map<String, Object>? userPropertiesSetOnce,
  }) =>
      _take(['capture', eventName, properties], () {
        _record(eventName, properties);
        if (optedOut || eventName != r'$set') return;
        final unset = properties?[r'$unset'];
        if (unset is List) {
          people[distinctId]?.removeWhere((name, _) => unset.contains(name));
        }
      });

  @override
  Future<void> screen({
    required String screenName,
    Map<String, Object>? properties,
  }) =>
      _take(['screen', screenName], () {
        if (!optedOut) this.screenName = screenName;
        _record(r'$screen', {r'$screen_name': screenName, ...?properties});
      });

  @override
  Future<void> identify({
    required String userId,
    Map<String, Object>? userProperties,
    Map<String, Object>? userPropertiesSetOnce,
  }) =>
      _take(['identify', userId, userProperties], () {
        if (userId != distinctId) {
          // Already identified with another id: the SDKs change nothing.
          if (identified) return;
          distinctId = userId;
          identified = true;
          // The event of the identification carries the properties.
          if (optedOut) return;
          (people[userId] ??= {}).addAll({...?userProperties});
          _record(r'$identify', null);
          return;
        }
        // The same id: the SDKs set the properties, and mark an anonymous id
        // that the app gave identified.
        final transition = !identified;
        identified = true;
        if (optedOut || (!transition && (userProperties?.isEmpty ?? true))) {
          return;
        }
        (people[userId] ??= {}).addAll({...?userProperties});
        _record(r'$set', null);
      });

  @override
  Future<void> setPersonProperties({
    Map<String, Object>? userPropertiesToSet,
    Map<String, Object>? userPropertiesToSetOnce,
  }) =>
      _take(['setPersonProperties', userPropertiesToSet], () {
        if (optedOut) return;
        (people[distinctId] ??= {}).addAll({...?userPropertiesToSet});
        _record(r'$set', null);
      });

  @override
  Future<String> getDistinctId() => _take(['getDistinctId'], () => distinctId);

  @override
  Future<void> flush() => _take(['flush'], () {});

  @override
  Future<void> debug(bool enabled) => _take(['debug', enabled], () {});

  @override
  Future<void> close() => _take(['close'], () {
        config = null;
        screenName = null;
      });
}
