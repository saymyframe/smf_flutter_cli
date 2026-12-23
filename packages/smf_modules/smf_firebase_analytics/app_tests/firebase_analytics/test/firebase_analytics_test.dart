// A test that continuous integration runs in the apps with Firebase
// Analytics, on the real Firebase packages, whose platform side answers
// without a Firebase project: what the analytics service of the module,
// which createFirebaseAnalyticsService() creates, records reaches Firebase
// Analytics, and creating it sends nothing, so the setting of collection
// that Firebase Analytics keeps on the device holds. A platform side that
// answers late shows that Firebase Analytics gets the calls one after
// another, in the order in which the app made them. The SDKs of Firebase
// Analytics drop the id of a user, and a sign-out, that they get while
// collection is off, so the service gives them the last one again once
// collection is on, before the events that come after. The test also reads
// the native projects of the app as smf create left them: an app that
// collects nothing before its code chose turns the collection of Firebase
// Analytics off by default there, since Firebase Analytics starts before any
// Dart code runs.
//
// The app may have other analytics services, which only the tests of their
// own modules know, so the test uses the service of the module rather than
// createAnalyticsService(), which forwards to all of them. It initializes
// Firebase as the start-up of the app does, and runs none of the rest of
// the start-up. The options of Firebase come with the tests of
// firebase_core, which every app with Firebase Analytics has, and the
// matrix sets up the mocks of the platform side of every module of the app
// before the tests, those of Firebase Analytics among them, which record
// what reaches it (firebase_analytics_mocks.dart).
import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';
import 'package:{{app_name}}/core/analytics/firebase_analytics_service.dart';
import 'package:{{app_name}}/firebase_options_of_flavor.dart';

import 'firebase_analytics_mocks.dart';

/// Whether the app collects analytics from its first start, as the
/// analytics role chose: `--analytics-collection` of `smf create`.
final bool _collectedFromFirstStart =
    bool.parse('{{collected_from_first_start}}');

const _manifest = '{{android_manifest}}';
const _infoPlist = '{{info_plist}}';

/// The values of the meta-data [name] of the application in the manifest of
/// Android.
List<String?> _metaData(String name) => [
      for (final element
          in XmlDocument.parse(File(_manifest).readAsStringSync())
              .rootElement
              .findElements('application')
              .single
              .findElements('meta-data'))
        if (element.getAttribute('android:name') == name)
          element.getAttribute('android:value'),
    ];

/// The elements of the values of the key [name] of Info.plist.
List<String> _plistValues(String name) {
  final entries = XmlDocument.parse(File(_infoPlist).readAsStringSync())
      .rootElement
      .findElements('dict')
      .single
      .childElements
      .toList();
  return [
    for (var index = 0; index + 1 < entries.length; index++)
      if (entries[index].name.local == 'key' &&
          entries[index].innerText == name)
        entries[index + 1].name.local,
  ];
}

/// The call with which the event [name] without parameters reaches the
/// platform side of Firebase Analytics.
List<Object?> _event(String name) => [
      'logEvent',
      {'eventName': name, 'parameters': null},
    ];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Firebase.initializeApp(options: firebaseOptionsOfFlavor);
  });

  setUp(() {
    analyticsCalls.clear();
    analyticsDevice = FirebaseAnalyticsDevice();
  });

  test('the analytics service of the module reaches Firebase Analytics',
      () async {
    final analytics = createFirebaseAnalyticsService();

    await analytics.logEvent('smf_test', parameters: {'count': 1});
    await analytics.logSignIn(method: 'email');
    await analytics.logSignUp(method: 'email');
    await analytics.setUserId('user-1');
    await analytics.setUserProperty(name: 'plan', value: 'free');
    await analytics.setAnalyticsCollectionEnabled(false);

    expect(analyticsCalls, [
      [
        'logEvent',
        {
          'eventName': 'smf_test',
          'parameters': {'count': 1},
        },
      ],
      [
        'logEvent',
        {
          'eventName': 'login',
          'parameters': {'method': 'email'},
        },
      ],
      [
        'logEvent',
        {
          'eventName': 'sign_up',
          'parameters': {'method': 'email'},
        },
      ],
      ['setUserId', 'user-1'],
      ['setUserProperty', 'plan', 'free'],
      ['setAnalyticsCollectionEnabled', false],
    ]);
  });

  test(
      'each call reaches Firebase Analytics only once it answered the one '
      'before, so that it gets them in the order in which the app made them',
      () async {
    final analytics = createFirebaseAnalyticsService();
    var answer = holdAnalyticsAnswers();

    final made = [
      analytics.setAnalyticsCollectionEnabled(true),
      analytics.setUserId('user-1'),
      analytics.logSignIn(method: 'email'),
      analytics.setUserProperty(name: 'text_size', value: 'small'),
      analytics.setUserProperty(name: 'text_size', value: 'large'),
      analytics.logEvent('smf_test'),
      analytics.logSignUp(method: 'email'),
      // Another service of the app sends to the same Firebase Analytics.
      createFirebaseAnalyticsService()
          .setUserProperty(name: 'text_size', value: null),
      analytics.setAnalyticsCollectionEnabled(false),
    ];
    final inOrder = [
      ['setAnalyticsCollectionEnabled', true],
      ['setUserId', 'user-1'],
      [
        'logEvent',
        {
          'eventName': 'login',
          'parameters': {'method': 'email'},
        },
      ],
      ['setUserProperty', 'text_size', 'small'],
      ['setUserProperty', 'text_size', 'large'],
      [
        'logEvent',
        {'eventName': 'smf_test', 'parameters': null},
      ],
      [
        'logEvent',
        {
          'eventName': 'sign_up',
          'parameters': {'method': 'email'},
        },
      ],
      ['setUserProperty', 'text_size', null],
      ['setAnalyticsCollectionEnabled', false],
    ];
    for (var sent = 1; sent <= inOrder.length; sent++) {
      await pumpEventQueue();
      expect(
        analyticsCalls,
        inOrder.take(sent),
        reason: 'On Android each call runs on a thread of a pool, which keeps '
            'no order between two calls.',
      );
      // Answers this call, and holds back the answer to the next one.
      final answered = answer;
      answer = holdAnalyticsAnswers();
      answered.complete();
    }
    await Future.wait(made);
    expect(analyticsCalls, inOrder);
  });

  test(
      'a call that the app makes once an earlier one is answered still waits '
      'for a later one that is on its way', () async {
    final analytics = createFirebaseAnalyticsService();
    final answerToProperty = holdAnalyticsAnswers();

    final property =
        analytics.setUserProperty(name: 'text_size', value: 'large');
    final event = analytics.logEvent('smf_test');
    await pumpEventQueue();
    // The answer to the property sends the event, whose own answer is held
    // back.
    final answerToEvent = holdAnalyticsAnswers();
    answerToProperty.complete();
    await property;
    await pumpEventQueue();
    final id = analytics.setUserId('user-1');
    await pumpEventQueue();

    const inOrder = [
      ['setUserProperty', 'text_size', 'large'],
      [
        'logEvent',
        {'eventName': 'smf_test', 'parameters': null},
      ],
      ['setUserId', 'user-1'],
    ];
    expect(
      analyticsCalls,
      inOrder.take(2),
      reason: 'The answer to the property says nothing about the event, '
          'which the id could overtake on Android.',
    );

    answerToEvent.complete();
    await Future.wait([event, id]);
    expect(analyticsCalls, inOrder);
  });

  test(
      'a call reaches Firebase Analytics in the turn of the event loop in '
      'which the app makes it while no other is on its way', () async {
    final analytics = createFirebaseAnalyticsService();
    var turned = false;
    Timer.run(() => turned = true);

    // The second call finds none on its way either, since the first is
    // answered.
    await analytics.logEvent('first');
    await analytics.logEvent('second');

    expect(turned, isFalse);
    expect(analyticsCalls, hasLength(2));
  });

  test(
      'a call that Firebase Analytics refuses fails for its own caller and '
      'holds back no other', () async {
    final analytics = createFirebaseAnalyticsService();
    final answer = holdAnalyticsAnswers();

    final refused = expectLater(
      analytics.logEvent('smf_test'),
      throwsA(
        isA<PlatformException>()
            .having((error) => error.message, 'message', 'refused'),
      ),
    );
    // The package refuses this one before it reaches the platform side.
    final refusedByName = expectLater(
      analytics.setUserProperty(name: 'firebase_size', value: 'large'),
      throwsArgumentError,
    );
    final next = analytics.setUserProperty(name: 'text_size', value: 'large');
    await pumpEventQueue();
    answerAnalyticsAtOnce();
    answer.completeError(
      PlatformException(code: 'firebase_analytics', message: 'refused'),
    );

    await refused;
    await refusedByName;
    await next;
    expect(analyticsCalls, [
      [
        'logEvent',
        {'eventName': 'smf_test', 'parameters': null},
      ],
      ['setUserProperty', 'text_size', 'large'],
    ]);
  });

  testWidgets(
      'a call waits for the answer to the one before however late it is, and '
      'with no timer, which would fail a widget test that ends meanwhile',
      (tester) async {
    final analytics = createFirebaseAnalyticsService();
    final answer = holdAnalyticsAnswers();

    final made = [analytics.setUserId('user-1'), analytics.setUserId(null)];
    // The time of a widget test is fake, so an hour takes none.
    await tester.pump(const Duration(hours: 1));
    expect(analyticsCalls, [
      ['setUserId', 'user-1'],
    ]);

    answer.complete();
    await Future.wait(made);
    expect(analyticsCalls, [
      ['setUserId', 'user-1'],
      ['setUserId', null],
    ]);
  });

  test(
      'the events after collection is on again have the user who signed in '
      'while it was off, though the SDKs drop the id that they get then',
      () async {
    final analytics = createFirebaseAnalyticsService();

    await analytics.setAnalyticsCollectionEnabled(false);
    await analytics.setUserId('ann');
    await analytics.setUserProperty(name: 'text_size', value: 'large');
    await analytics.logEvent('while_off');
    expect(analyticsDevice.userId, isNull);
    expect(analyticsDevice.userProperties, isEmpty);
    expect(analyticsDevice.events, isEmpty);

    // The app need not await a call, so it logs the event before Firebase
    // Analytics has the user.
    await Future.wait([
      analytics.setAnalyticsCollectionEnabled(true),
      analytics.logEvent('of_ann'),
    ]);

    expect(analyticsDevice.events, [
      ['of_ann', 'ann', <String, Object?>{}],
    ]);
    expect(analyticsCalls, [
      ['setAnalyticsCollectionEnabled', false],
      ['setUserId', 'ann'],
      ['setUserProperty', 'text_size', 'large'],
      _event('while_off'),
      ['setAnalyticsCollectionEnabled', true],
      ['setUserId', 'ann'],
      _event('of_ann'),
    ]);

    // The analytics role sets the user properties of the app again once that
    // call completed.
    await analytics.setUserProperty(name: 'text_size', value: 'large');
    await analytics.logEvent('with_property');
    expect(analyticsDevice.events.last, [
      'with_property',
      'ann',
      {'text_size': 'large'},
    ]);
  });

  test(
      'the events after collection is on again have no user when the user '
      'signed out while it was off, rather than the user who left', () async {
    final analytics = createFirebaseAnalyticsService();
    await analytics.setAnalyticsCollectionEnabled(true);
    await analytics.setUserId('ann');

    await analytics.setAnalyticsCollectionEnabled(false);
    await analytics.setUserId(null);
    expect(analyticsDevice.userId, 'ann');
    await analytics.setAnalyticsCollectionEnabled(true);
    await analytics.logEvent('of_nobody');

    expect(analyticsDevice.events, [
      ['of_nobody', null, <String, Object?>{}],
    ]);
  });

  test(
      'the first events of an app that collects nothing before its code chose '
      'have the user who signed in before the code turned collection on',
      () async {
    // An app that collects from its first start has the user already, and
    // gives Firebase Analytics the same id a second time.
    final analytics = createFirebaseAnalyticsService();

    await analytics.setUserId('ann');
    await analytics.setAnalyticsCollectionEnabled(true);
    await analytics.logEvent('of_ann');

    expect(analyticsDevice.events, [
      ['of_ann', 'ann', <String, Object?>{}],
    ]);
  });

  test(
      'Firebase Analytics gets the user after it answered that collection is '
      'on, and a change of the user that comes later in its own turn',
      () async {
    final analytics = createFirebaseAnalyticsService();
    await analytics.setAnalyticsCollectionEnabled(false);
    await analytics.setUserId('ann');
    analyticsCalls.clear();
    var answer = holdAnalyticsAnswers();

    final made = [
      analytics.setAnalyticsCollectionEnabled(true),
      analytics.logEvent('of_ann'),
      analytics.setUserId('ben'),
      analytics.logEvent('of_ben'),
    ];
    final inOrder = [
      ['setAnalyticsCollectionEnabled', true],
      ['setUserId', 'ann'],
      _event('of_ann'),
      ['setUserId', 'ben'],
      _event('of_ben'),
    ];
    for (var sent = 1; sent <= inOrder.length; sent++) {
      await pumpEventQueue();
      expect(analyticsCalls, inOrder.take(sent));
      final answered = answer;
      answer = holdAnalyticsAnswers();
      answered.complete();
    }
    await Future.wait(made);

    expect(analyticsCalls, inOrder);
    expect(analyticsDevice.events, [
      ['of_ann', 'ann', <String, Object?>{}],
      ['of_ben', 'ben', <String, Object?>{}],
    ]);
  });

  test(
      'a second call that turns collection off or on loses no user, and the '
      'last of the users who changed while it was off counts', () async {
    final analytics = createFirebaseAnalyticsService();

    await analytics.setAnalyticsCollectionEnabled(false);
    await analytics.setUserId('ann');
    await analytics.setUserId(null);
    await analytics.setUserId('ben');
    await analytics.setAnalyticsCollectionEnabled(false);
    await analytics.setAnalyticsCollectionEnabled(true);
    await analytics.logEvent('first');
    await analytics.setAnalyticsCollectionEnabled(true);
    await analytics.logEvent('second');

    expect(analyticsDevice.events, [
      ['first', 'ben', <String, Object?>{}],
      ['second', 'ben', <String, Object?>{}],
    ]);
  });

  test(
      'the service gives Firebase Analytics no user while the code set none in '
      'this run, so an app that turns collection on at a later start sets the '
      'user right after it', () async {
    final before = createFirebaseAnalyticsService();
    await before.setAnalyticsCollectionEnabled(true);
    await before.setUserId('ann');
    await before.setAnalyticsCollectionEnabled(false);
    await before.setUserId(null);
    analyticsCalls.clear();

    // The next start: Firebase Analytics keeps on the device what it had, and
    // the new service knows nothing of the sign-out.
    final analytics = createFirebaseAnalyticsService();
    await analytics.setAnalyticsCollectionEnabled(true);
    expect(
      analyticsCalls,
      [
        ['setAnalyticsCollectionEnabled', true],
      ],
      reason: 'A user whom the code did not name may still be signed in, so '
          'the service clears none.',
    );
    expect(analyticsDevice.userId, 'ann');

    await analytics.setUserId(null);
    await analytics.logEvent('of_nobody');
    expect(analyticsDevice.events, [
      ['of_nobody', null, <String, Object?>{}],
    ]);
  });

  test(
      'a user whom Firebase Analytics refused goes to it again once collection '
      'is turned on, and none while that call fails', () async {
    final analytics = createFirebaseAnalyticsService();
    Future<void> refused(Future<void> Function() call) async {
      final answer = holdAnalyticsAnswers();
      final fails = expectLater(call(), throwsA(isA<PlatformException>()));
      await pumpEventQueue();
      answerAnalyticsAtOnce();
      answer.completeError(PlatformException(code: 'firebase_analytics'));
      await fails;
    }

    await analytics.setAnalyticsCollectionEnabled(false);
    await refused(() => analytics.setUserId('ann'));
    analyticsCalls.clear();
    await refused(() => analytics.setAnalyticsCollectionEnabled(true));
    expect(
      analyticsCalls,
      [
        ['setAnalyticsCollectionEnabled', true],
      ],
      reason: 'Collection is still off, so Firebase Analytics would drop the '
          'user.',
    );

    await analytics.setAnalyticsCollectionEnabled(true);
    await analytics.logEvent('of_ann');
    expect(analyticsDevice.events, [
      ['of_ann', 'ann', <String, Object?>{}],
    ]);
  });

  test(
      'creating the analytics service of the module sends nothing to Firebase '
      'Analytics, so the setting of collection that it keeps holds', () async {
    createFirebaseAnalyticsService();
    // A turn of the event loop, so that what the service would send once it
    // is created, without waiting, reaches the mocks too.
    await Future<void>.delayed(Duration.zero);

    expect(
      analyticsCalls,
      isEmpty,
      reason: 'Creating the service calls nothing of Firebase Analytics, so '
          'it changes no setting that Firebase Analytics keeps on the device, '
          'such as that of collection.',
    );
  });

  test(
      'the native projects turn the collection of Firebase Analytics off by '
      'default exactly when the app collects nothing before its code chose',
      () {
    expect(
      _metaData('firebase_analytics_collection_enabled'),
      _collectedFromFirstStart ? isEmpty : ['false'],
      reason: _collectedFromFirstStart
          ? 'An app that collects from its first start leaves the default '
              'of Firebase Analytics on Android.'
          : 'An app that collects nothing before its code chose turns the '
              'collection of Firebase Analytics off by default on Android.',
    );
    expect(
      _plistValues('FIREBASE_ANALYTICS_COLLECTION_ENABLED'),
      _collectedFromFirstStart ? isEmpty : ['false'],
      reason: _collectedFromFirstStart
          ? 'An app that collects from its first start leaves the default '
              'of Firebase Analytics on iOS.'
          : 'An app that collects nothing before its code chose turns the '
              'collection of Firebase Analytics off by default on iOS.',
    );
  });
}
