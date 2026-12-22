// A test of the analytics role that continuous integration runs in the app
// with every module of the registry of several providers, whichever modules
// provide the role there: what a module that knows nothing of the analytics
// gives the role, its events and its user properties, reaches every
// analytics service of the app, from the start of the app on.
//
// The fixture usage is that module. The test looks at what reaches the
// fixture providers of the role: the service log of the fixtures, and the
// fixture analytics, through its platform side. The matrix sets up the
// mocks of the platform side of every module of the app before the tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/analytics/analytics_service.dart';
import 'package:{{app_name}}/core/fixture_usage/fixture_usage.dart';

import 'analytics_role.dart';
import 'analytics_sources.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const names = {'usage_opened', 'usage_theme', 'usage_size'};
  // What the start of the app gave each of the two services.
  late List<List<Object?>> ofStart;
  late List<List<Object?>> ofFixtureAtStart;

  /// Expects that each of the two services got [calls], and nothing else of
  /// the fixture usage.
  void expectCalls(List<List<Object?>> calls, {required String reason}) {
    expect(callsOfLog(names), calls, reason: 'The service log: $reason');
    expect(
      callsOfFixture(names),
      calls,
      reason: 'The fixture analytics: $reason',
    );
  }

  setUpAll(() async {
    recordFixtureAnalytics(fixtureCalls);
    fixtureUsage.value = {'usage_theme': 'dark', 'usage_size': 'large'};
    final (failure, _) = await runStartUp();
    expect(failure, isNull, reason: 'The app starts.');
    await pumpEventQueue();
    ofStart = callsOfLog(names);
    ofFixtureAtStart = callsOfFixture(names);
  });

  setUp(() async {
    fixtureUsage.value = {'usage_theme': 'dark', 'usage_size': 'large'};
    await pumpEventQueue();
    clearCalls();
  });

  test('the start sets the user properties that a module has by then', () {
    const properties = [
      ['setUserProperty', 'usage_theme', 'dark'],
      ['setUserProperty', 'usage_size', 'large'],
    ];
    const once = 'It gets each user property once.';
    expect(ofStart, properties, reason: 'The service log: $once');
    expect(
      ofFixtureAtStart,
      properties,
      reason: 'The fixture analytics: $once',
    );
  });

  test('an event of a module reaches every analytics service once', () async {
    noteFixtureUsage('usage_opened', {'count': 2});
    await pumpEventQueue();

    expectCalls(
      [
        [
          'logEvent',
          'usage_opened',
          {'count': 2},
        ],
      ],
      reason: 'It gets the event once, with its parameters.',
    );
  });

  test(
      'a user property that changes is set again, and one that the module no '
      'longer has is cleared', () async {
    fixtureUsage.value = {'usage_theme': 'light', 'usage_size': 'large'};
    await pumpEventQueue();
    expectCalls(
      [
        ['setUserProperty', 'usage_theme', 'light'],
      ],
      reason: 'It gets the value that changed, and no other.',
    );

    clearCalls();
    fixtureUsage.value = {'usage_theme': 'light'};
    await pumpEventQueue();
    expectCalls(
      [
        ['setUserProperty', 'usage_size', null],
      ],
      reason: 'It clears the property that the module no longer has.',
    );
  });

  test(
      'the user properties are set again once an analytics service has the '
      'id of a user, and not when the id is cleared', () async {
    await createAnalyticsService().setUserId('user-1');
    expectCalls(
      [
        ['setUserId', 'user-1'],
        ['setUserProperty', 'usage_theme', 'dark'],
        ['setUserProperty', 'usage_size', 'large'],
      ],
      reason: 'It may keep the properties of each user apart, so it gets '
          'them after the id.',
    );

    clearCalls();
    await createAnalyticsService().setUserId(null);
    expectCalls(
      [
        ['setUserId', null],
      ],
      reason: 'Without the id of a user, it gets no property.',
    );
  });

  test('the user properties are set again once collection is on', () async {
    await createAnalyticsService().setAnalyticsCollectionEnabled(false);
    expectCalls(
      [
        ['setAnalyticsCollectionEnabled', false],
      ],
      reason: 'It gets no property while collection is off.',
    );

    clearCalls();
    await createAnalyticsService().setAnalyticsCollectionEnabled(true);
    expectCalls(
      [
        ['setAnalyticsCollectionEnabled', true],
        ['setUserProperty', 'usage_theme', 'dark'],
        ['setUserProperty', 'usage_size', 'large'],
      ],
      reason: 'It dropped what it got while collection was off, so it gets '
          'the properties after collection is on.',
    );
  });
}
