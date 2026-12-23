// What the tests of the sources of the analytics share: the calls that the
// source of the fixture usage caused, as each of the two analytics services
// that the tests look at got them.
import 'package:{{app_name}}/core/fixture_service_log/fixture_service_log.dart';

/// The calls that reached the platform side of the fixture analytics, each
/// as its method and its arguments.
final List<List<Object?>> fixtureCalls = [];

/// Clears the calls that the two analytics services got.
void clearCalls() {
  fixtureCalls.clear();
  loggedAnalyticsCalls.clear();
}

/// The calls that the service log got, but those of other modules of the
/// app, which may have events and user properties of their own: the calls
/// of [names], and those without a name, such as `setUserId`.
List<List<Object?>> callsOfLog(Set<String> names) => [
      for (final call in loggedAnalyticsCalls)
        if (!_named.contains(call[0]) || names.contains(call[1])) call,
    ];

/// The calls that the platform side of the fixture analytics got, as
/// [callsOfLog] gives those of the service log.
List<List<Object?>> callsOfFixture(Set<String> names) => [
      for (final call in fixtureCalls)
        if (call case [final method, final Map<Object?, Object?> arguments]
            when !_named.contains(method) || names.contains(arguments['name']))
          [method, ...arguments.values],
    ];

/// The methods whose first argument is a name that a module chose.
const _named = {'logEvent', 'setUserProperty'};
