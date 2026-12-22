// A test of the analytics role that continuous integration runs in the app
// with every module of the registry of several providers, whichever modules
// provide the role there: the events that a module gives the analytics
// throw as the app starts. The app starts all the same, prints the error in
// debug mode, and the user properties, which the module gives after its
// events, reach every analytics service.
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/fixture_usage/fixture_usage.dart';

import 'analytics_role.dart';
import 'analytics_sources.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
      'a source of the analytics that throws does not stop the start of the '
      'app, and keeps no other source from the analytics', () async {
    recordFixtureAnalytics(fixtureCalls);
    fixtureUsageEventsThrow = true;
    fixtureUsage.value = {'usage_theme': 'dark'};

    final (failure, printed) = await runStartUp();
    await pumpEventQueue();

    expect(failure, isNull, reason: 'The app starts.');
    expect(
      printed.where(
        (line) =>
            line.contains('fixtureUsageEvents()') &&
            line.contains('The events of the use of the fixture throw.'),
      ),
      hasLength(1),
      reason: 'In debug mode, the start-up prints the error once, with the '
          'name of the function that threw.',
    );
    const property = [
      ['setUserProperty', 'usage_theme', 'dark'],
    ];
    const reason = 'Each analytics service gets the user property.';
    expect(callsOfLog({'usage_theme'}), property, reason: reason);
    expect(callsOfFixture({'usage_theme'}), property, reason: reason);
  });
}
