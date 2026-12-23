// A test that continuous integration runs in the apps with the posthog
// module whose .env has a project token: what only this provider of the
// analytics role does, on the real posthog_flutter, over the mocks of its
// platform side (posthog_mocks.dart), a device that keeps the setting of
// collection as the SDK of PostHog for iOS does. In every app of the module,
// it also checks which values of .env the start takes as a project token.
//
// The start sets PostHog up with the token of .env, its default host, the
// setting of collection that the app starts with, and the private defaults
// of the module, and registers the flavor of the build. Each call of the
// service reaches PostHog as PostHog names it. A property of a user without
// an id waits for the next id. setUserId(null) resets PostHog only while it
// collects: a reset forgets the setting of collection that PostHog keeps, so
// after one, an app that collects nothing before its code chose has PostHog
// keep that collection is on again, and while collection is off the service
// gives PostHog the user once collection is on again. PostHog ignores an
// identify of another id while it has identified a user, so the service
// resets it before it identifies the next user. Meanwhile a property waits,
// so that it goes to neither the user before nor an anonymous one, and a
// property that PostHog has already does not go to it again. What the code
// chose holds at the next start.
//
// The app need not await a call. So an event that it logs while a change of
// the user is on its way waits for that change, and has the flavor and the
// new user, though PostHog takes a change in several calls and forgets the
// flavor with the first. The other calls keep their order too, a change that
// PostHog refuses or that fails holds none of them back, and an event reaches
// PostHog at once while PostHog has all of the calls before it.
//
// The app may have other analytics services, which only the tests of their
// own modules know, so the test uses the service of the module rather than
// createAnalyticsService(), which forwards to all of them. Each test starts
// PostHog on a new device, as a new install does.
@Timeout(Duration(minutes: 2))
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:{{app_name}}/core/analytics/analytics_service.dart';
import 'package:{{app_name}}/core/analytics/posthog_analytics_service.dart';
import 'package:{{app_name}}/core/env/app_env.dart';

import '../posthog_mocks.dart';
import 'posthog.dart';

/// Whether the app collects from its first start, which the tests branch on
/// when the app runs.
final bool _collectedFromFirstStart = analyticsCollectedFromFirstStart;

/// The methods with which PostHog keeps again that collection is on after a
/// reset, in an app that collects nothing before its code chose: through
/// off, which records nothing meanwhile.
final List<String> _onAgain =
    _collectedFromFirstStart ? <String>[] : <String>['disable', 'enable'];

/// Starts PostHog on a new device, as a new install of the app does, then
/// turns collection on, or off without [collecting], with the service where
/// the app does not start so, and forgets what reached the device.
Future<AnalyticsService> _start({bool collecting = true}) async {
  mockPostHog();
  final service = await initPostHogAnalytics();
  if (collecting != _collectedFromFirstStart) {
    await service.setAnalyticsCollectionEnabled(collecting);
  }
  postHogDevice.calls.clear();
  postHogDevice.events.clear();
  return service;
}

/// Starts the app again on the device, as its next launch does.
Future<AnalyticsService> _startAgain() {
  postHogDevice.startAgain();
  return initPostHogAnalytics();
}

/// The events that the device recorded, each with its user and its flavor.
List<(String, String, Object?)> _usersOfEvents() => [
      for (final event in postHogDevice.events)
        (event.event, event.distinctId, event.properties['app_flavor']),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
      'the start takes a project token, and refuses no value, one of spaces '
      'alone and a personal API key of PostHog, with what to do', () {
    expect(postHogProjectToken('phc_tests'), 'phc_tests');
    for (final value in [null, '', ' ', ' \t ']) {
      expect(
        () => postHogProjectToken(value),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            startsWith('POSTHOG_PROJECT_TOKEN has no value in this build'),
          ),
        ),
        reason: 'PostHog trims the token and does not start without one, so '
            'the role would keep a provider that records nothing: '
            '"$value".',
      );
    }
    for (final value in ['phx_personal', ' phx_personal ']) {
      expect(
        () => postHogProjectToken(value),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            allOf(
              startsWith('POSTHOG_PROJECT_TOKEN in .env is a personal API key '
                  'of PostHog, which never goes into an app'),
              contains('the project token of your PostHog project, which '
                  'starts with phc_'),
              isNot(contains('phx_personal')),
            ),
          ),
        ),
        reason: 'A personal API key of PostHog never goes into an app: '
            '"$value".',
      );
    }
  });

  group('With a project token', () {
    test(
        'the start sets PostHog up with the token of .env, its default host, '
        'the setting of collection of the app and the private defaults of '
        'the module, and registers the flavor of the build', () async {
      mockPostHog();

      await initPostHogAnalytics();

      expect(postHogStarted, isTrue);
      expect(postHogDevice.methods, ['setup', 'isOptOut', 'register']);
      final config = postHogDevice.config!;
      expect(config.projectToken, AppEnv.posthogProjectToken);
      expect(config.host, 'https://us.i.posthog.com');
      expect(
        config.optOut,
        !_collectedFromFirstStart,
        reason: 'A new install collects as the app says until its code chose.',
      );
      expect(postHogDevice.optedOut, !_collectedFromFirstStart);
      expect(
        (
          config.personProfiles,
          config.sessionReplay,
          config.surveys,
          config.preloadFeatureFlags,
          config.capturePushNotificationSubscriptions,
          config.capturePushNotificationOpened,
        ),
        (
          PostHogPersonProfiles.identifiedOnly,
          false,
          false,
          false,
          false,
          false
        ),
      );
      expect(
        (
          config.captureApplicationLifecycleEvents,
          config.errorTrackingConfig.captureFlutterErrors,
          config.errorTrackingConfig.capturePlatformDispatcherErrors,
          config.errorTrackingConfig.captureNativeExceptions,
          config.debug,
        ),
        (true, false, false, false, false),
        reason: 'PostHog records the lifecycle of the app, and no error, '
            'which the crash reporting of the app reports.',
      );
      expect(postHogDevice.registered, {'app_flavor': '{{default_flavor}}'});
    });

    test(
        'each call of the service reaches PostHog as PostHog names it, and '
        'every event has the flavor of the build', () async {
      final service = await _start();

      await service.logEvent('smf_test', parameters: {'count': 1});
      await service.logSignIn(
        method: 'email',
        parameters: {'screen': 'sign_in'},
      );
      await service.logSignIn();
      await service.logSignUp(method: 'email');
      await service.setUserId('user-1');
      await service.setUserProperty(name: 'plan', value: 'free');
      await service.setUserProperty(name: 'plan', value: null);
      await service.setAnalyticsCollectionEnabled(false);

      expect(postHogDevice.calls, [
        [
          'capture',
          'smf_test',
          {'count': 1},
        ],
        [
          'capture',
          'login',
          {'screen': 'sign_in', 'method': 'email'},
        ],
        ['capture', 'login', <String, Object>{}],
        [
          'capture',
          'sign_up',
          {'method': 'email'},
        ],
        ['identify', 'user-1', null],
        ['getDistinctId'],
        [
          'setPersonProperties',
          {'plan': 'free'},
        ],
        [
          'capture',
          r'$set',
          {
            r'$unset': ['plan'],
          },
        ],
        ['disable'],
      ]);
      expect(
        [
          for (final event in postHogDevice.events)
            (event.event, event.properties['app_flavor']),
        ],
        [
          ('smf_test', '{{default_flavor}}'),
          ('login', '{{default_flavor}}'),
          ('login', '{{default_flavor}}'),
          ('sign_up', '{{default_flavor}}'),
          (r'$identify', '{{default_flavor}}'),
          (r'$set', '{{default_flavor}}'),
          (r'$set', '{{default_flavor}}'),
        ],
      );
      expect(postHogDevice.people['user-1'], isEmpty);
    });

    test(
        'a property of a user without an id waits for the next id, and one '
        'that the code cleared meanwhile does not', () async {
      final service = await _start();

      await service.setUserProperty(name: 'plan', value: 'free');
      await service.setUserProperty(name: 'team', value: 'a');
      await service.setUserProperty(name: 'team', value: null);

      expect(
        postHogDevice.calls,
        isEmpty,
        reason: 'PostHog would make a person profile for a user without an '
            'id.',
      );
      await service.setUserId('user-2');
      expect(postHogDevice.calls, [
        [
          'identify',
          'user-2',
          {'plan': 'free'},
        ],
        ['getDistinctId'],
      ]);
      expect(postHogDevice.people['user-2'], {'plan': 'free'});
    });

    test(
        'setUserId(null) right after collection is turned on drops the '
        'properties that wait, and one that the code sets after it goes to the '
        'next user', () async {
      final service = await _start(collecting: false);
      await service.setUserProperty(name: 'plan', value: 'free');
      await service.setUserProperty(name: 'size', value: 'large');

      await service.setAnalyticsCollectionEnabled(true);
      await service.setUserId(null);
      await service.setUserProperty(name: 'size', value: 'large');
      await service.setUserId('user-2');

      expect(
        postHogDevice.people['user-2'],
        {'size': 'large'},
        reason: 'The properties that wait belong to the user who leaves.',
      );
    });

    test(
        'setUserId(null) while PostHog collects starts a new anonymous user '
        'with the flavor, and the next start still collects', () async {
      final service = await _start();
      await service.setUserId('user-3');
      postHogDevice.calls.clear();

      await service.setUserId(null);

      expect(
        postHogDevice.methods,
        ['reset', 'register', ..._onAgain],
        reason: 'reset() forgets the registered properties and the setting of '
            'collection, so an app that collects nothing before its code '
            'chose has PostHog keep again that collection is on.',
      );
      expect(postHogDevice.distinctId, isNot('user-3'));
      expect(postHogDevice.registered, {'app_flavor': '{{default_flavor}}'});
      await service.logEvent('after_sign_out');
      expect(
        postHogDevice.events.last.properties['app_flavor'],
        '{{default_flavor}}',
        reason: 'Every event has the flavor of the build, after a reset too.',
      );
      expect(
        postHogDevice.events.last.properties.keys,
        ['app_flavor'],
        reason: 'The app showed no screen, as an app without a router never '
            'does for PostHog, so the event names none.',
      );
      await _startAgain();
      expect(
        postHogDevice.optedOut,
        isFalse,
        reason: 'A collection that the code turned on stays on at the next '
            'start, also after the user signed out.',
      );
    });

    test(
        'while collection is off, setUserId() neither resets PostHog nor '
        'identifies the user, the next start collects nothing, and PostHog '
        'gets the user once collection is on again', () async {
      final service = await _start();
      await service.setUserId('user-4');
      await service.setAnalyticsCollectionEnabled(false);
      postHogDevice.calls.clear();

      await service.setUserId(null);
      expect(
        postHogDevice.calls,
        isEmpty,
        reason: 'A reset would forget that collection is off on the device.',
      );
      await service.setUserId('user-5');
      await service.setUserProperty(name: 'plan', value: 'pro');
      expect(postHogDevice.calls, isEmpty);

      await service.setAnalyticsCollectionEnabled(true);
      expect(
        postHogDevice.methods,
        ['enable', 'reset', 'register', ..._onAgain, 'identify'],
        reason: 'PostHog has identified user-4, so the sign-out that waited '
            'resets it before it identifies user-5.',
      );
      expect(postHogDevice.callsOf('identify'), [
        [
          'user-5',
          {'plan': 'pro'},
        ],
      ]);

      await service.setAnalyticsCollectionEnabled(false);
      await service.setUserId(null);
      postHogDevice.calls.clear();
      await service.setAnalyticsCollectionEnabled(true);
      expect(
          postHogDevice.methods, ['enable', 'reset', 'register', ..._onAgain]);

      await service.setAnalyticsCollectionEnabled(false);
      await service.setUserId(null);
      await _startAgain();
      expect(
        postHogDevice.optedOut,
        isTrue,
        reason: 'A collection that the code turned off stays off at the next '
            'start, also after the user signed out.',
      );
    });

    test(
        'a direct change of the user resets PostHog before it identifies the '
        'next user, so that the events of that user do not join the user '
        'before', () async {
      final service = await _start();
      await service.setUserId('user-a');
      postHogDevice.calls.clear();

      await service.setUserId('user-b');
      await service.logEvent('of_user_b');

      expect(
        postHogDevice.events.last.distinctId,
        'user-b',
        reason: 'PostHog ignores an identify of another id while it has '
            'identified a user, so the events of user-b would join user-a.',
      );
      expect(
        postHogDevice.methods,
        ['reset', 'register', ..._onAgain, 'identify', 'capture'],
      );
    });

    test(
        'a sign-out and a sign-in of the next user while collection is off '
        'reset PostHog before it identifies that user, once collection is on '
        'again', () async {
      final service = await _start();
      await service.setUserId('user-a');
      await service.setAnalyticsCollectionEnabled(false);
      await service.setUserId(null);
      await service.setUserId('user-b');
      postHogDevice.calls.clear();

      await service.setAnalyticsCollectionEnabled(true);
      await service.logEvent('of_user_b');

      expect(
        postHogDevice.events.last.distinctId,
        'user-b',
        reason: 'The sign-out of user-a waited while collection was off, and '
            'PostHog ignores an identify of another id while it has '
            'identified a user, so the events of user-b would join user-a.',
      );
      expect(
        postHogDevice.methods,
        ['enable', 'reset', 'register', ..._onAgain, 'identify', 'capture'],
      );
    });

    test(
        'the events of an app that turns collection on at a later start and '
        'sets the user right after it have that user, though the user before '
        'signed out while collection was off', () async {
      for (final userId in ['user-b', null]) {
        var service = await _start();
        await service.setUserId('user-a');
        await service.setAnalyticsCollectionEnabled(false);
        await service.setUserId(null);

        service = await _startAgain();
        await Future.wait([
          service.setAnalyticsCollectionEnabled(true),
          service.setUserId(userId),
          service.logEvent('of_later_start'),
        ]);

        expect(
          postHogDevice.events.last.distinctId,
          userId ?? 'anonymous-2',
          reason: 'The sign-out is lost with the start before, and PostHog '
              'kept user-a on the device.',
        );
      }
    });

    test(
        'at a later start, a user other than the one that PostHog kept on the '
        'device gets PostHog reset, while an anonymous user and the same user '
        'keep their events', () async {
      var service = await _start();
      await service.setUserId('user-a');

      service = await _startAgain();
      postHogDevice.calls.clear();
      await service.setUserId('user-b');
      await service.logEvent('of_user_b');

      expect(
        postHogDevice.events.last.distinctId,
        'user-b',
        reason: 'PostHog keeps user-a on the device across starts and ignores '
            'an identify of another id, so the events of user-b would join '
            'user-a.',
      );
      expect(
        postHogDevice.methods,
        [
          'identify',
          'getDistinctId',
          'reset',
          'register',
          ..._onAgain,
          'identify',
          'capture',
        ],
      );

      service = await _start();
      await service.logEvent('before_sign_in');
      await service.setUserId('user-c');
      expect(
        postHogDevice.methods,
        ['capture', 'identify', 'getDistinctId'],
        reason: 'PostHog links the events of an anonymous user to the user '
            'whom it identifies, which a reset would cut.',
      );
      expect(postHogDevice.distinctId, 'user-c');

      service = await _startAgain();
      postHogDevice.calls.clear();
      await service.setUserId('user-c');
      expect(postHogDevice.methods, ['identify', 'getDistinctId']);
      expect(postHogDevice.distinctId, 'user-c');
    });

    test(
        'a property that PostHog has already is not sent to it again for the '
        'same user, and is for the next one and after collection was off',
        () async {
      final service = await _start();
      const values = {'theme': 'dark', 'size': 'large', 'team': null};

      /// Sets each property, as the service of the app does after each id of
      /// a user and once collection is on.
      Future<void> setAll() async {
        for (final MapEntry(key: name, :value) in values.entries) {
          await service.setUserProperty(name: name, value: value);
        }
      }

      /// The calls that gave PostHog properties, since it last asked.
      List<List<Object?>> takeSent() {
        final sent = [
          for (final call in postHogDevice.calls)
            if (call case ['setPersonProperties' || 'capture', ...]) call,
        ];
        postHogDevice.calls.clear();
        return sent;
      }

      const each = [
        [
          'setPersonProperties',
          {'theme': 'dark'},
        ],
        [
          'setPersonProperties',
          {'size': 'large'},
        ],
        [
          'capture',
          r'$set',
          {
            r'$unset': ['team'],
          },
        ],
      ];

      // They wait for the id, and go with it.
      await setAll();
      await service.setUserId('user-7');
      expect(
          postHogDevice.people['user-7'], {'theme': 'dark', 'size': 'large'});
      takeSent();
      await setAll();
      expect(
        takeSent(),
        [each.last],
        reason: 'PostHog got both values with the id. It may have a value of '
            'the third from an earlier start, so it gets that it is cleared.',
      );
      for (var i = 0; i < 2; i++) {
        await service.setUserId('user-7');
        await setAll();
      }
      expect(
        takeSent(),
        isEmpty,
        reason: 'Each property would be an event of its own, which PostHog '
            'bills and which says nothing new.',
      );

      await service.setUserProperty(name: 'theme', value: 'light');
      await service.setUserProperty(name: 'theme', value: 'dark');
      expect(takeSent(), [
        [
          'setPersonProperties',
          {'theme': 'light'},
        ],
        each.first,
      ]);

      await service.setUserId('user-8');
      await setAll();
      expect(takeSent(), each, reason: 'The next user has none of them.');

      await service.setAnalyticsCollectionEnabled(false);
      await service.setAnalyticsCollectionEnabled(true);
      await setAll();
      expect(
        takeSent(),
        each,
        reason: 'PostHog drops what it gets while collection turns off.',
      );
    });

    test(
        'a property that changes while another user signs in goes to that '
        'user, and not to the user whom PostHog kept from an earlier start',
        () async {
      var service = await _start();
      await service.setUserId('user-a');
      service = await _startAgain();
      final answer = Completer<void>();
      postHogDevice.hold = answer.future;

      // PostHog still has user-a until it tells its distinct id.
      final signIn = service.setUserId('user-b');
      await pumpEventQueue();
      final changes = [
        service.setUserProperty(name: 'theme', value: 'dark'),
        service.setUserProperty(name: 'theme', value: 'blue'),
        service.setUserProperty(name: 'team', value: null),
      ];
      await pumpEventQueue();
      answer.complete();
      await signIn;
      await Future.wait(changes);

      expect(
        postHogDevice.people,
        {
          'user-a': isEmpty,
          'user-b': {'theme': 'blue'},
        },
        reason: 'user-a left before the property changed.',
      );
      expect(postHogDevice.calls.last, [
        'capture',
        r'$set',
        {
          r'$unset': ['team'],
        },
      ]);
    });

    test(
        'a property that changes in the moment of a direct change of the user, '
        'or as collection turns on for another user, waits for that user',
        () async {
      final service = await _start();
      await service.setUserId('user-a');

      await Future.wait([
        service.setUserId('user-b'),
        service.setUserProperty(name: 'theme', value: 'blue'),
      ]);
      expect(
        postHogDevice.people,
        {
          'user-a': isEmpty,
          'user-b': {'theme': 'blue'},
        },
        reason: 'PostHog has an anonymous user between the two, and would '
            'make a person profile for it.',
      );

      await service.setAnalyticsCollectionEnabled(false);
      await service.setUserId('user-c');
      await Future.wait([
        service.setAnalyticsCollectionEnabled(true),
        service.setUserProperty(name: 'theme', value: 'green'),
      ]);
      expect(
        postHogDevice.people,
        {
          'user-a': isEmpty,
          'user-b': {'theme': 'blue'},
          'user-c': {'theme': 'green'},
        },
        reason: 'PostHog has user-b until the service gives it user-c.',
      );
    });

    test(
        'each event after setUserId() that the app did not await has the '
        'flavor and the new user, and each event before it the user before',
        () async {
      final service = await _start();
      await service.setUserId('user-a');
      postHogDevice
        ..events.clear()
        ..answersLate = true;

      await Future.wait([
        service.logEvent('of_user_a'),
        service.setUserId(null),
        service.logEvent('of_nobody'),
        service.logSignIn(method: 'email'),
        service.setUserId('user-b'),
        service.logEvent('of_user_b'),
        service.setUserId('user-c'),
        service.setUserId('user-d'),
        service.logSignUp(method: 'email'),
        service.logEvent('of_user_d', parameters: {'count': 1}),
      ]);

      expect(
        _usersOfEvents(),
        const [
          ('of_user_a', 'user-a', '{{default_flavor}}'),
          ('of_nobody', 'anonymous-2', '{{default_flavor}}'),
          ('login', 'anonymous-2', '{{default_flavor}}'),
          (r'$identify', 'user-b', '{{default_flavor}}'),
          ('of_user_b', 'user-b', '{{default_flavor}}'),
          (r'$identify', 'user-c', '{{default_flavor}}'),
          (r'$identify', 'user-d', '{{default_flavor}}'),
          ('sign_up', 'user-d', '{{default_flavor}}'),
          ('of_user_d', 'user-d', '{{default_flavor}}'),
        ],
        reason: 'A reset forgets the user and the flavor at once, and the '
            'service gives PostHog the next user only after it.',
      );
    });

    test(
        'an event right after the first setUserId() of a start, which the app '
        'did not await, belongs to that user and not to the one that PostHog '
        'kept from an earlier start', () async {
      var service = await _start();
      await service.setUserId('user-a');
      service = await _startAgain();
      postHogDevice
        ..events.clear()
        ..answersLate = true;

      await Future.wait([
        service.setUserId('user-b'),
        service.logEvent('of_user_b'),
      ]);

      expect(
        _usersOfEvents(),
        const [
          (r'$identify', 'user-b', '{{default_flavor}}'),
          ('of_user_b', 'user-b', '{{default_flavor}}'),
        ],
        reason: 'The service knows that PostHog kept user-a only once PostHog '
            'told its distinct id.',
      );
    });

    test(
        'an event that PostHog records on its own in the moment of a change '
        'of the user has the flavor', () async {
      final service = await _start();
      await service.setUserId('user-a');
      postHogDevice
        ..events.clear()
        ..hold = Completer<void>().future
        ..held = {'reset'};

      unawaited(service.setUserId(null));
      postHogDevice.recordOwn('Application Backgrounded');

      expect(
        _usersOfEvents(),
        const [
          ('Application Backgrounded', 'anonymous-2', '{{default_flavor}}'),
        ],
        reason: 'Such an event waits for nothing, so PostHog gets the flavor '
            'together with the reset that forgets it.',
      );
    });

    test(
        'an event that the app logs at any moment of a change of the user '
        'waits for the end of the change, and none is lost', () async {
      for (final next in [null, 'user-b']) {
        final service = await _start();
        await service.setUserId('user-a');
        postHogDevice
          ..events.clear()
          ..answersLate = true;

        var changed = false;
        final change =
            service.setUserId(next).whenComplete(() => changed = true);
        final logged = <Future<void>>[];
        while (!changed) {
          logged.add(service.logEvent('meanwhile'));
          await Future<void>.delayed(Duration.zero);
        }
        await change;
        await Future.wait(logged);

        expect(
          _usersOfEvents(),
          [
            if (next != null) (r'$identify', next, '{{default_flavor}}'),
            for (final _ in logged)
              ('meanwhile', next ?? 'anonymous-2', '{{default_flavor}}'),
          ],
          reason: 'After a reset, an app that collects nothing before its '
              'code chose turns collection off and on again, and PostHog '
              'drops an event that comes between.',
        );
      }
    });

    test(
        'collection that the app turns off and on while a change of the user '
        'is on its way loses only the events between the two, and the last '
        'call of the app holds at the next start', () async {
      final service = await _start();
      await service.setUserId('user-a');
      postHogDevice
        ..events.clear()
        ..answersLate = true;

      await Future.wait([
        service.setUserId('user-b'),
        service.logEvent('before_off'),
        service.setAnalyticsCollectionEnabled(false),
        service.logEvent('while_off'),
        service.setUserId('user-c'),
        service.setUserProperty(name: 'plan', value: 'pro'),
        service.setAnalyticsCollectionEnabled(true),
        service.logEvent('once_on'),
      ]);

      expect(_usersOfEvents(), const [
        (r'$identify', 'user-b', '{{default_flavor}}'),
        ('before_off', 'user-b', '{{default_flavor}}'),
        (r'$identify', 'user-c', '{{default_flavor}}'),
        ('once_on', 'user-c', '{{default_flavor}}'),
      ]);
      expect(postHogDevice.people['user-c'], {'plan': 'pro'});

      await Future.wait([
        service.setUserId(null),
        service.setAnalyticsCollectionEnabled(false),
      ]);
      await _startAgain();
      expect(
        postHogDevice.optedOut,
        isTrue,
        reason: 'The reset forgets the setting, so the one that the app chose '
            'after it is what PostHog keeps.',
      );
    });

    test(
        'the properties that the app sets around a change of the user go to '
        'the user whose they are, before the event after them, and those that '
        'wait in a row go together', () async {
      final service = await _start();
      await service.setUserId('user-a');
      postHogDevice
        ..calls.clear()
        ..events.clear()
        ..answersLate = true;

      Future<void> set(String name, String? value) =>
          service.setUserProperty(name: name, value: value);
      await Future.wait([
        set('theme', 'light'),
        set('size', 'small'),
        service.setUserId('user-b'),
        set('theme', 'dark'),
        set('size', 'medium'),
        set('team', null),
        set('size', 'large'),
        service.logEvent('of_user_b'),
        set('theme', 'blue'),
      ]);

      expect(postHogDevice.people, {
        'user-a': {'theme': 'light', 'size': 'small'},
        'user-b': {'theme': 'blue', 'size': 'large'},
      });
      expect(
        [
          for (final call in postHogDevice.calls)
            if (call case ['setPersonProperties' || 'capture', ...]) call,
        ],
        [
          [
            'setPersonProperties',
            {'theme': 'light'},
          ],
          [
            'setPersonProperties',
            {'size': 'small'},
          ],
          [
            'setPersonProperties',
            {'theme': 'dark', 'size': 'large'},
          ],
          [
            'capture',
            r'$set',
            {
              r'$unset': ['team'],
            },
          ],
          ['capture', 'of_user_b', anything],
          [
            'setPersonProperties',
            {'theme': 'blue'},
          ],
        ],
        reason: 'Each of these calls is an event of its own, which PostHog '
            'bills.',
      );

      // Each of those that went together learns that they failed, and one that
      // the app sets again goes out again.
      final first = set('theme', 'light');
      postHogDevice.failing = {'setPersonProperties'};
      final together = [set('theme', 'red'), set('size', 'tiny')];
      await Future.wait([
        first,
        for (final each in together) expectLater(each, throwsStateError),
      ]);
      postHogDevice.failing = {};
      await set('size', 'tiny');
      expect(
        postHogDevice.people['user-b'],
        {'theme': 'light', 'size': 'tiny'},
      );

      // One that comes once those that waited are out goes after them.
      postHogDevice.calls.clear();
      final sets = [set('theme', 'green'), set('size', 'small')];
      while (postHogDevice.callsOf('setPersonProperties').length < 2) {
        await Future<void>.delayed(Duration.zero);
      }
      sets.add(set('size', 'medium'));
      await Future.wait(sets);
      expect(
        postHogDevice.people['user-b'],
        {'theme': 'green', 'size': 'medium'},
      );
    });

    test(
        'a change of the user that PostHog refuses, or that fails, holds back '
        'no event, and only its own caller gets its error', () async {
      for (final method in ['reset', 'identify']) {
        for (final fails in [false, true]) {
          final service = await _start();
          await service.setUserId('user-a');
          postHogDevice
            ..events.clear()
            ..answersLate = true
            ..refused = {if (!fails) method}
            ..failing = {if (fails) method};

          final change = expectLater(
            service.setUserId('user-b'),
            fails ? throwsStateError : completes,
          );
          final logged = [
            service.logEvent('first'),
            service.logSignIn(method: 'email'),
          ];
          await change;
          await Future.wait(logged);

          final reason = '$method ${fails ? 'fails' : 'is refused'}.';
          expect(
            _usersOfEvents(),
            [
              for (final event in ['first', 'login'])
                (
                  event,
                  method == 'reset' ? 'user-a' : 'anonymous-2',
                  '{{default_flavor}}',
                ),
            ],
            reason: reason,
          );

          postHogDevice
            ..refused = {}
            ..failing = {};
          await Future.wait([
            service.setUserId('user-c'),
            service.logEvent('of_user_c'),
          ]);
          expect(
            _usersOfEvents().last,
            ('of_user_c', 'user-c', '{{default_flavor}}'),
            reason: 'The next user is right again. $reason',
          );
        }
      }
    });

    test(
        'an event reaches PostHog with the call itself while nothing is on '
        'its way, without waiting for the event before', () async {
      final service = await _start();
      await service.setUserId('user-a');
      await service.setUserProperty(name: 'plan', value: 'pro');
      postHogDevice
        ..calls.clear()
        ..hold = Completer<void>().future
        ..held = {'capture'};

      unawaited(service.logEvent('first'));
      unawaited(service.logSignIn(method: 'email'));
      expect(
        [for (final [name, ...] in postHogDevice.callsOf('capture')) name],
        ['first', 'login'],
      );

      // Nor does a change of the user wait for the answer to an event, which
      // PostHog has already.
      unawaited(service.setUserId(null));
      expect(
        postHogDevice.methods,
        ['capture', 'capture', 'reset', 'register'],
      );
      expect(postHogDevice.events.last.distinctId, 'user-a');
    });

    test(
        'an event waits neither for the answer to a property that PostHog has '
        'already nor for that to an event that waited, but it waits for a '
        'property or a change of the user that still waits', () async {
      final service = await _start();
      await service.setUserId('user-a');
      Future<void> set(String name) =>
          service.setUserProperty(name: name, value: 'new');
      var answer = Completer<void>();
      postHogDevice
        ..calls.clear()
        ..hold = answer.future
        ..held = {'setPersonProperties'};

      final made = [set('plan'), service.logEvent('after_plan')];
      expect(postHogDevice.methods, ['setPersonProperties', 'capture']);
      made.addAll([set('team'), service.logEvent('after_team')]);
      await pumpEventQueue();
      expect(postHogDevice.methods, ['setPersonProperties', 'capture']);
      answer.complete();
      await Future.wait(made);
      expect(
        postHogDevice.methods,
        [
          for (var i = 0; i < 2; i++) ...['setPersonProperties', 'capture'],
        ],
        reason: 'The order of the app holds.',
      );

      answer = Completer<void>();
      postHogDevice
        ..events.clear()
        ..hold = answer.future
        ..held = {'capture'};
      final change = service.setUserId(null);
      made.add(service.logEvent('waited'));
      await change;
      await pumpEventQueue();
      made.add(service.logEvent('at_once'));
      expect(
        [for (final (event, _, _) in _usersOfEvents()) event],
        ['waited', 'at_once'],
      );

      // The change waits for the answer to the event before it.
      postHogDevice.events.clear();
      final next = service.setUserId('user-b');
      made
        ..add(service.logEvent('of_user_b'))
        ..add(service.setUserId('user-c'));
      answer.complete();
      await next;
      answer = Completer<void>();
      postHogDevice.hold = answer.future;
      await pumpEventQueue();
      made.add(service.logEvent('of_user_c'));
      answer.complete();
      await Future.wait(made);
      expect(_usersOfEvents(), const [
        (r'$identify', 'user-b', '{{default_flavor}}'),
        ('of_user_b', 'user-b', '{{default_flavor}}'),
        (r'$identify', 'user-c', '{{default_flavor}}'),
        ('of_user_c', 'user-c', '{{default_flavor}}'),
      ]);
    });

    testWidgets(
        'an event waits for a change of the user however late PostHog '
        'answers, with no timer, which would fail a widget test that ends '
        'meanwhile, and the next start does not wait for that change',
        (tester) async {
      var service = await _start();
      await service.setUserId('user-a');
      final answer = Completer<void>();
      postHogDevice
        ..events.clear()
        ..hold = answer.future
        ..held = {'register'};

      final made = [service.setUserId('user-b'), service.logEvent('of_user_b')];
      // The time of a widget test is fake, so an hour takes none.
      await tester.pump(const Duration(hours: 1));
      expect(postHogDevice.events, isEmpty);
      answer.complete();
      await Future.wait(made);
      expect(
        _usersOfEvents().last,
        ('of_user_b', 'user-b', '{{default_flavor}}'),
      );

      // The device of this start never answers the change.
      postHogDevice.hold = Completer<void>().future;
      unawaited(service.setUserId(null));
      unawaited(service.logEvent('never'));
      await tester.pump();
      service = await _start();
      await service.logEvent('of_the_next_start');
      expect(
        _usersOfEvents(),
        const [('of_the_next_start', 'anonymous-1', '{{default_flavor}}')],
      );
    });

    test(
        'the calls that still wait when PostHog starts again in the same run, '
        'as in a test, are not made in the new start', () async {
      var service = await _start();
      await service.setUserId('user-a');
      postHogDevice.answersLate = true;
      final before = [
        service.setUserProperty(name: 'plan', value: 'pro'),
        service.setUserId('user-b'),
        service.logEvent('of_user_b'),
        service.setUserProperty(name: 'team', value: 'b'),
      ];

      service = await _start();
      await service.setUserId('user-c');
      await service.logEvent('first');
      await Future.wait(before);
      await service.logEvent('last');

      expect(_usersOfEvents(), const [
        (r'$identify', 'user-c', '{{default_flavor}}'),
        ('first', 'user-c', '{{default_flavor}}'),
        ('last', 'user-c', '{{default_flavor}}'),
      ]);
      expect(postHogDevice.people, {'user-c': isEmpty});
    });

    test('a sign-out that comes while collection turns off resets nothing',
        () async {
      final service = await _start();
      await service.setUserId('user-6');
      postHogDevice.calls.clear();

      await Future.wait([
        service.setAnalyticsCollectionEnabled(false),
        service.setUserId(null),
      ]);

      expect(postHogDevice.methods, ['disable']);
      expect(postHogDevice.storedOptOut, isTrue);
    });

    test('the next start keeps what the code chose', () async {
      var service = await _start();
      await service.setAnalyticsCollectionEnabled(false);

      service = await _startAgain();
      expect(postHogDevice.optedOut, isTrue);
      await service.logEvent('while_off');
      expect(postHogDevice.events, isEmpty);

      await service.setAnalyticsCollectionEnabled(true);
      service = await _startAgain();
      expect(postHogDevice.optedOut, isFalse);
      await service.logEvent('while_on');
      expect(
        [for (final event in postHogDevice.events) event.event],
        ['while_on'],
      );
    });
  }, skip: hasToken ? false : withoutToken);
}
