// A test that continuous integration runs in the apps with the posthog
// module and a router whose .env has a project token: every event that the
// app records has the name of the screen that the user sees, in the property
// $screen_name, also after setUserId() reset PostHog for another user, though
// the reset makes the SDKs of PostHog forget the screen.
//
// The screen did not change, so the service records it no second time: a
// second $screen event would count it twice. Nor does it register the name,
// which PostHog would keep on the device and give to the events that it
// records while the app starts again, before its first screen.
//
// A screen that the user sees while a change of the user is on its way, as
// the first one after a sign-out usually is, waits for that change as the
// events do, and is recorded for the new user, with the flavor. An event that
// waits keeps the name of the screen on which the app logged it.
//
// It runs over the mocks of the platform side of PostHog (posthog_mocks.dart
// of the test of the module), a device that forgets the screen at a reset, as
// the SDKs for Android and iOS do, and calls the listener of the module
// itself, as the router of the app does. Each test starts PostHog on a new
// device, as a new install does.
@Timeout(Duration(minutes: 2))
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:{{app_name}}/core/analytics/analytics_service.dart';
import 'package:{{app_name}}/core/analytics/posthog_analytics_service.dart';
import 'package:{{app_name}}/core/env/app_env.dart';

import 'posthog_mocks.dart';

/// Starts PostHog on a new device, as a new install of the app does, then
/// turns collection on, or off without [collecting], with the service where
/// the app does not start so, and forgets what reached the device.
Future<AnalyticsService> _start({bool collecting = true}) async {
  // posthog_flutter has a screen of the test before in memory until then.
  await Posthog().close();
  mockPostHog();
  final service = await initPostHogAnalytics();
  if (collecting != analyticsCollectedFromFirstStart) {
    await service.setAnalyticsCollectionEnabled(collecting);
  }
  postHogDevice.calls.clear();
  postHogDevice.events.clear();
  return service;
}

/// The events that the device recorded, each with the name of its screen, or
/// `null` for one that names none, without those of PostHog itself but
/// `$screen`.
List<(String, Object?)> _screensOfEvents() => [
      for (final event in postHogDevice.events)
        if (event.event == r'$screen' || !event.event.startsWith(r'$'))
          (event.event, event.properties[r'$screen_name']),
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('With a project token', () {
    test(
        'the events after setUserId() of another user and after '
        'setUserId(null) have the name of the screen that the user still '
        'sees, and the screen is recorded once', () async {
      final service = await _start();
      await service.setUserId('user-a');
      logPostHogScreen('home.home', '/home');
      await service.logEvent('of_user_a');

      await service.setUserId('user-b');
      await service.logEvent('of_user_b');
      await service.logEvent('with_parameters', parameters: {'count': 1});
      await service.logSignIn(method: 'email');
      await service.logSignUp(method: 'email');
      await service.setUserId(null);
      await service.logEvent('after_sign_out');
      logPostHogScreen('settings.settings', '/settings');
      await service.logEvent('on_next_screen');

      expect(
        postHogDevice.callsOf('reset'),
        hasLength(2),
        reason: 'Each reset makes PostHog forget the screen.',
      );
      expect(_screensOfEvents(), [
        (r'$screen', 'home.home'),
        ('of_user_a', 'home.home'),
        ('of_user_b', 'home.home'),
        ('with_parameters', 'home.home'),
        ('login', 'home.home'),
        ('sign_up', 'home.home'),
        ('after_sign_out', 'home.home'),
        (r'$screen', 'settings.settings'),
        ('on_next_screen', 'settings.settings'),
      ]);
    });

    test(
        'the service itself remembers the screen: the events after a reset '
        'have its name also once posthog_flutter has none', () async {
      final service = await _start();
      await service.setUserId('user-a');
      logPostHogScreen('home.home', '/home');
      await service.setUserId(null);
      // posthog_flutter keeps a copy of the name, which a reset leaves, and
      // adds it to an event with properties, but documents neither. Only
      // close() makes it forget the copy, so PostHog closes here and starts
      // again with its config, while the service and the screen stay.
      final config = postHogDevice.config!;
      await Posthog().close();
      await Posthog().setup(config);

      await service.logEvent('without_parameters');
      await service.logEvent('with_parameters', parameters: {'count': 1});
      await service.logSignIn(method: 'email');
      await service.logSignUp(method: 'email');

      expect(_screensOfEvents(), [
        (r'$screen', 'home.home'),
        ('without_parameters', 'home.home'),
        ('with_parameters', 'home.home'),
        ('login', 'home.home'),
        ('sign_up', 'home.home'),
      ]);
    });

    test(
        'before the first screen, the events name none, after a reset too, '
        'and an event that names a screen itself keeps it', () async {
      final service = await _start();
      await service.setUserId('user-a');
      await service.setUserId(null);
      await service.logEvent('before_first_screen');

      expect(
        postHogDevice.events.last.properties.keys,
        ['app_flavor'],
        reason: 'The user has seen no screen yet.',
      );
      logPostHogScreen(null, '/');
      await service.logEvent('on_first_screen');
      await service.logEvent(
        'of_a_dialog',
        parameters: {r'$screen_name': 'home.offer'},
      );
      expect(_screensOfEvents().skip(1), [
        (r'$screen', '/'),
        ('on_first_screen', '/'),
        ('of_a_dialog', 'home.offer'),
      ]);
    });

    test('a screen that the user opens while PostHog resets names the events',
        () async {
      final service = await _start();
      await service.setUserId('user-a');
      logPostHogScreen('settings.settings', '/settings');
      final answer = Completer<void>();
      postHogDevice
        ..hold = answer.future
        ..held = {'reset'};

      final signOut = service.setUserId(null);
      await pumpEventQueue();
      logPostHogScreen('home.home', '/home');
      await pumpEventQueue();
      answer.complete();
      await signOut;
      await service.logEvent('after_sign_out');

      expect(_screensOfEvents(), [
        (r'$screen', 'settings.settings'),
        (r'$screen', 'home.home'),
        ('after_sign_out', 'home.home'),
      ]);
    });

    test(
        'a screen that the user opens right after a sign-out is recorded for '
        'the new user, with the flavor, and an event that waited has the name '
        'of the screen on which the app logged it', () async {
      final service = await _start();
      await service.setUserId('user-a');
      logPostHogScreen('settings.settings', '/settings');
      final flavor = postHogDevice.registered['app_flavor'];
      expect(flavor, isNotNull);
      postHogDevice.answersLate = true;

      // The app awaits none of them, and the router tells the screen itself.
      final made = [service.setUserId(null), service.logEvent('signed_out')];
      logPostHogScreen('home.home', '/home');
      made.add(service.logEvent('on_home'));
      logPostHogScreen(null, '/');
      await Future.wait(made);
      await pumpEventQueue();

      expect(
        [
          for (final event in postHogDevice.events.skip(1))
            (
              event.event,
              event.properties[r'$screen_name'],
              event.distinctId,
              event.properties['app_flavor'],
            ),
        ],
        [
          (r'$screen', 'settings.settings', 'user-a', flavor),
          ('signed_out', 'settings.settings', 'anonymous-2', flavor),
          (r'$screen', 'home.home', 'anonymous-2', flavor),
          ('on_home', 'home.home', 'anonymous-2', flavor),
          (r'$screen', '/', 'anonymous-2', flavor),
        ],
      );
    });

    test(
        'the error of a screen is printed, also of one that waited for a '
        'change of the user, and the next event is recorded', () async {
      final service = await _start();
      await service.setUserId('user-a');
      final lines = <String?>[];
      final print = debugPrint;
      debugPrint = (message, {wrapWidth}) => lines.add(message);
      try {
        postHogDevice
          ..answersLate = true
          ..failing = {'screen'};
        // The test would fail with an error that nothing catches.
        logPostHogScreen('settings.settings', '/settings');
        final signOut = service.setUserId(null);
        logPostHogScreen('home.home', '/home');
        final event = service.logEvent('on_home');
        await signOut;
        await event;
        await pumpEventQueue();
      } finally {
        debugPrint = print;
      }

      expect(
        lines,
        List.filled(
          2,
          allOf(startsWith('PostHog: '), contains('screen failed')),
        ),
      );
      expect(postHogDevice.events.last.event, 'on_home');
    });

    test(
        'once collection is on again, the events have the name of the screen '
        'that the user opened while it was off, which is not recorded, with '
        'and without a sign-out meanwhile', () async {
      for (final signOut in [false, true]) {
        final service = await _start(collecting: false);
        logPostHogScreen('onboarding.onboarding', '/onboarding');
        await service.setAnalyticsCollectionEnabled(true);
        await service.logEvent('once_on');
        await service.setUserId('user-a');
        logPostHogScreen('settings.settings', '/settings');

        await service.setAnalyticsCollectionEnabled(false);
        if (signOut) await service.setUserId(null);
        logPostHogScreen('home.home', '/home');
        await service.logEvent('while_off');
        await service.setAnalyticsCollectionEnabled(true);
        await service.logEvent('once_on_again');

        expect(
          _screensOfEvents(),
          [
            ('once_on', 'onboarding.onboarding'),
            (r'$screen', 'settings.settings'),
            ('once_on_again', 'home.home'),
          ],
          reason: signOut ? 'With a sign-out.' : 'Without a sign-out.',
        );
      }
    });

    test(
        'at the next start, no event has the name of the screen of the start '
        'before', () async {
      var service = await _start();
      await service.setUserId('user-a');
      logPostHogScreen('settings.settings', '/settings');
      await service.setUserId(null);
      await service.logEvent('after_sign_out');

      expect(
        postHogDevice.registered.keys,
        ['app_flavor'],
        reason: 'PostHog keeps a registered property on the device, and gives '
            'it to the events that it records while it starts again, such as '
            'Application Opened, before the app shows a screen.',
      );
      // What posthog_flutter and the SDK have in memory is gone.
      await Posthog().close();
      postHogDevice.startAgain();
      service = await initPostHogAnalytics();
      await service.logEvent('before_first_screen');
      expect(_screensOfEvents(), [
        (r'$screen', 'settings.settings'),
        ('after_sign_out', 'settings.settings'),
        ('before_first_screen', null),
      ]);
    });
  },
      skip: AppEnv.posthogProjectToken == null
          ? 'The app has no POSTHOG_PROJECT_TOKEN in .env, so PostHog does not '
              'start: posthog_listener_test.dart checks that.'
          : false);
}
