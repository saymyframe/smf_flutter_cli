import 'dart:async';

import 'package:flutter/foundation.dart';

/// Whether [fixtureUsageEvents] throws, as a test that a source of the
/// analytics that throws keeps no other from them sets it before the app
/// starts.
bool fixtureUsageEventsThrow = false;

final StreamController<({String name, Map<String, Object> parameters})>
    _events = StreamController.broadcast();

/// What the user does with the fixture, as [noteFixtureUsage] tells it: the
/// same stream at each call.
Stream<({String name, Map<String, Object> parameters})> fixtureUsageEvents() {
  if (fixtureUsageEventsThrow) {
    throw StateError('The events of the use of the fixture throw.');
  }
  return _events.stream;
}

/// Tells who listens to [fixtureUsageEvents] that the user did [name], with
/// [parameters]. Only a test calls it.
void noteFixtureUsage(String name, Map<String, Object> parameters) =>
    _events.add((name: name, parameters: parameters));

/// How the user set the fixture up. It is empty until a test changes it, so
/// the start of an app sets no user property for the other tests.
final ValueNotifier<Map<String, String>> fixtureUsage =
    ValueNotifier(const {});

/// The [fixtureUsage], which whoever follows it does not change: the same
/// listenable at each call.
ValueListenable<Map<String, String>> fixtureUsageProperties() => fixtureUsage;
