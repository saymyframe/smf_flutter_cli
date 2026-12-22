// A test that continuous integration runs in the apps with the
// firebase_messaging module, on the real Firebase packages, whose platform
// side is a device in memory (firebase_messaging_mocks.dart): what the push
// service of the module, which createFirebasePushService() creates, sends
// to Firebase Cloud Messaging, and what it makes of what Firebase answers
// and tells. On iOS the service sets the presentation options of a
// notification in the foreground to an alert, a badge and a sound when it
// is created, and on Android it makes no call then. It never asks for the
// permission to show notifications. The address is the registration token,
// and `null` where Firebase has none or fails, as on iOS before the token
// of the Apple Push Notification service comes. A message in the
// foreground, a tap on a message that the platform showed, a new token and
// the message whose tap launched the app reach the service with what they
// have, with a value of the data that is no text as its JSON. On Android the
// service asks for the token again after a registration that failed, a few
// times and then no more.
//
// It uses the service of the module and runs none of the start-up of the
// app but the start of Firebase (service.dart). The matrix sets up the
// mocks of the platform side of every module of the app before the tests,
// and each test takes a device of its own, which records what reaches it.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/push/firebase_push_service.dart';
import 'package:{{app_name}}/core/push/push_service.dart';

import '../firebase_messaging_mocks.dart';
import 'service.dart';

/// What the plugin tells of any registration that failed on Android, one that
/// works a moment later and one on a device that never gets a token alike.
const failedForAMoment = 'java.io.IOException: FCM Registration failed!';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MockFirebaseMessaging device;

  setUpAll(() async {
    mockFirebaseMessaging();
    await initializeFirebase();
  });

  setUp(() => device = mockFirebaseMessaging());

  tearDown(onAndroid);

  test(
      'on iOS the service sets the presentation options of a notification in '
      'the foreground to an alert, a badge and a sound when it is created, '
      'and on Android it makes no call then', () async {
    final onAndroidService = createFirebasePushService();
    await aMoment();
    final ofAndroid = device.methods;
    // The service reads the platform each time it is asked.
    final showsOnAndroid = onAndroidService.platformShowsInForeground;
    onIOS();
    final onIOSService = createFirebasePushService();
    await aMoment();

    expect(ofAndroid, isEmpty);
    expect(
      showsOnAndroid,
      isFalse,
      reason: 'Android shows no message that arrives in the foreground, so '
          'the app shows it as a notification of its own.',
    );
    expect(device.methods, ['setForegroundNotificationPresentationOptions']);
    expect(
      device.calls.single.arguments,
      {'appName': '[DEFAULT]', 'alert': true, 'badge': true, 'sound': true},
      reason: 'firebase_messaging answers iOS for every notification that '
          'arrives in the foreground, the local notifications of the app '
          'too, with these options, and with none of them by default: the '
          'service sets them, as the push role asks of a provider.',
    );
    expect(onIOSService.platformShowsInForeground, isTrue);
  });

  test(
      'the address is the registration token of the device, for which the '
      'plugin asks iOS for the token of the Apple Push Notification service '
      'first', () async {
    final service = createFirebasePushService();
    final onAndroidAddress = await service.address();
    final ofAndroid = device.methods;
    device.calls.clear();
    onIOS();
    final onIOSAddress = await service.address();

    expect(onAndroidAddress, tokenOfTests);
    expect(ofAndroid, ['getToken']);
    expect(onIOSAddress, tokenOfTests);
    expect(device.methods, ['getAPNSToken', 'getToken']);
  });

  test(
      'the address is null where Firebase has none or fails, as on iOS '
      'before the token of the Apple Push Notification service comes, and '
      'the service does not throw', () async {
    final service = createFirebasePushService();
    device.failNext(
      'getToken',
      code: 'unknown',
      message: 'java.io.IOException: SERVICE_NOT_AVAILABLE',
    );
    final withoutPlayServices = await service.address();
    device.token = null;
    final withoutToken = await service.address();
    device
      ..token = tokenOfTests
      ..apnsToken = null
      ..calls.clear();
    onIOS();
    final withoutApnsToken = await service.address();

    expect(
      (withoutPlayServices, withoutToken),
      (null, null),
      reason: 'A device without Google Play services or a network gives no '
          'token, and the address never throws, as the push role says.',
    );
    expect(
      withoutApnsToken,
      isNull,
      reason: 'The plugin fails on iOS before it asks for the registration '
          'token while the device has no token of the Apple Push '
          'Notification service, as a build that is not signed for push '
          'messages never has: the address is null then.',
    );
    expect(device.methods, ['getAPNSToken']);
  });

  test(
      'the service never asks for the permission to show notifications, on '
      'Android and on iOS, whatever the app calls', () async {
    Future<void> callEveryMember() async {
      final service = createFirebasePushService();
      await service.address();
      await service.resetAddress();
      await service.launchMessage();
      final subscriptions = [
        service.messages.listen((_) {}),
        service.taps.listen((_) {}),
        service.addressChanges.listen((_) {}),
      ];
      await aMoment();
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
    }

    await callEveryMember();
    onIOS();
    await callEveryMember();

    expect(
      device.methods.toSet(),
      {
        'getToken',
        'deleteToken',
        'getAPNSToken',
        'getInitialMessage',
        'setForegroundNotificationPresentationOptions',
      },
      reason: 'The permission to show notifications belongs to the '
          'notifications of the app, as the push role says: the service '
          'never calls requestPermission() of the package, which shows the '
          'question of the system.',
    );
  });

  test(
      'a message in the foreground reaches the messages of the service with '
      'the title and the body of its notification, and its data as texts: a '
      'value that is no text is its JSON', () async {
    final service = createFirebasePushService();
    final messages = <String>[];
    final subscription =
        service.messages.listen((message) => messages.add(describe(message)));
    addTearDown(subscription.cancel);

    await device.deliver(
      messageOfPlatform(
        id: 'message-1',
        title: 'Title',
        body: 'Body',
        data: {
          'text': 'a text',
          'number': 1,
          'flag': true,
          'nested': {
            'list': [1, 'two'],
          },
          'none': null,
        },
      ),
    );
    await device.deliver(messageOfPlatform(data: {'only': 'data'}));
    await aMoment();

    expect(
      messages,
      [
        'message-1 | Title | Body | {text: a text, number: 1, flag: true, '
            'nested: {"list":[1,"two"]}, none: null}',
        'null | null | null | {only: data}',
      ],
      reason: 'iOS may give a value of the data of a message as something '
          'other than a text, and the push role says that such a value is '
          'its JSON. A message with data alone has no title or body.',
    );
  });

  test('a tap on a message that the platform showed reaches the taps',
      () async {
    final service = createFirebasePushService();
    final taps = <String>[];
    final subscription =
        service.taps.listen((message) => taps.add(describe(message)));
    addTearDown(subscription.cancel);

    await device.open(
      messageOfPlatform(
        id: 'message-2',
        title: 'Tapped',
        data: {'screen': 'inbox', 'count': 2},
      ),
    );
    await aMoment();

    expect(taps, ['message-2 | Tapped | null | {screen: inbox, count: 2}']);
  });

  test(
      'a new registration token reaches the address changes, and is the '
      'address from then on', () async {
    final service = createFirebasePushService();
    final changes = <String>[];
    final subscription = service.addressChanges.listen(changes.add);
    addTearDown(subscription.cancel);

    await device.refreshAddress('another token of the tests');
    await aMoment();

    expect(
      changes,
      ['another token of the tests'],
      reason: 'Firebase tells of a new token on the stream of the plugin, '
          'which the address changes forward.',
    );
    expect(await service.address(), 'another token of the tests');
  });

  testWidgets(
    'on Android, the service asks for the registration token again after a '
    'registration that failed, and the token reaches the address changes, '
    'while the app stays in the foreground',
    (tester) async {
      final service = createFirebasePushService();
      final changes = <String>[];
      final subscription = service.addressChanges.listen(changes.add);
      addTearDown(subscription.cancel);
      device.failNext('getToken', code: 'unknown', message: failedForAMoment);

      final before = await service.address();
      await tester.pump(const Duration(seconds: 1));

      expect(before, isNull);
      expect(
        changes,
        [tokenOfTests],
        reason: 'The Firebase SDK does not try a registration again that '
            'failed for a moment, and tells the app of no token then. The push '
            'role says that the address changes tell of the first address '
            'after the address was none: else the app has no address until '
            'the user comes back to it.',
      );
      expect(device.methods, ['getToken', 'getToken']);

      await tester.pump(const Duration(minutes: 10));
      expect(
        device.methods,
        hasLength(2),
        reason: 'The service asks no more once it has the token.',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  testWidgets(
    'on Android, the service asks for the registration token less and less '
    'often while the registration fails, and then no more, until the app asks '
    'for the address again',
    (tester) async {
      /// The seconds, from now on, at which the service asks for the token in
      /// the next [minutes].
      Future<List<double>> asksWithin(int minutes) async {
        final asks = <double>[];
        const step = Duration(milliseconds: 500);
        for (var time = step;
            time <= Duration(minutes: minutes);
            time += step) {
          device.calls.clear();
          await tester.pump(step);
          asks.addAll([
            for (final method in device.methods)
              if (method == 'getToken') time.inMilliseconds / 1000,
          ]);
        }
        return asks;
      }

      final service = createFirebasePushService();
      final changes = <String>[];
      final subscription = service.addressChanges.listen(changes.add);
      addTearDown(subscription.cancel);
      device.failAlways(
        'getToken',
        code: 'unknown',
        message: failedForAMoment,
      );

      await service.address();
      final asks = await asksWithin(10);
      // appPush asks for the address when the user comes back to the app.
      await service.address();
      final asksOnceBack = await asksWithin(10);

      const expected = [0.5, 1.5, 3.5, 7.5, 15.5, 31.5, 63.5, 95.5, 127.5];
      expect(
        asks,
        expected,
        reason: 'A device without Google Play services never gets a token, '
            'and the plugin tells of it as of a registration that failed for '
            'a moment. So the service waits twice as long each time, at most '
            'half a minute, and stops after two minutes, which neither loops '
            'for ever nor drains the battery.',
      );
      expect(asksOnceBack, expected);
      expect(changes, isEmpty);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  testWidgets(
    'on Android, the service does not ask for the registration token again '
    'while nothing listens to the address changes',
    (tester) async {
      final service = createFirebasePushService();
      device.failAlways(
        'getToken',
        code: 'unknown',
        message: failedForAMoment,
      );
      await service.address();
      await tester.pump(const Duration(minutes: 1));
      final beforeAnyListener = device.methods.length;
      final subscription = service.addressChanges.listen((_) {});
      await tester.pump(const Duration(seconds: 2));
      final whileListened = device.methods.length;
      // Its future completes outside the fake time of the test.
      unawaited(subscription.cancel());
      await tester.pump(const Duration(minutes: 1));

      expect(beforeAnyListener, 1);
      expect(whileListened, greaterThan(2));
      expect(
        device.methods,
        hasLength(whileListened),
        reason: 'No timer of the service outlives the listener, so the next '
            'start of the push messages leaves the service before it alone.',
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
      'on iOS, the first registration token reaches the address changes once '
      'the token of the Apple Push Notification service comes after the '
      'address was asked for, though the plugin tells of none then', () async {
    onIOS();
    device.apnsToken = null;
    final service = createFirebasePushService();
    final changes = <String>[];
    final subscription = service.addressChanges.listen(changes.add);
    addTearDown(subscription.cancel);

    final before = await service.address();
    // iOS registers the device a while after the app started, and the
    // plugin of firebase_messaging tells the app nothing then.
    device.apnsToken = 'an APNs token that came late';
    final until = DateTime.now().add(const Duration(seconds: 5));
    while (changes.isEmpty && DateTime.now().isBefore(until)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }

    expect(before, isNull);
    expect(
      changes,
      [tokenOfTests],
      reason: 'The push role says that the address changes tell of the first '
          'address that the device gets after the address was none, such as '
          'one that comes late on iOS: else the app has no address until the '
          'user comes back to it.',
    );
  });

  test(
      'the service stops asking iOS for the token of the Apple Push '
      'Notification service once nothing listens to the address changes',
      () async {
    onIOS();
    device.apnsToken = null;
    final service = createFirebasePushService();
    final subscription = service.addressChanges.listen((_) {});
    await service.address();
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    final whileListened = device.methods.length;
    await subscription.cancel();
    await Future<void>.delayed(const Duration(milliseconds: 1600));

    expect(
      whileListened,
      greaterThan(2),
      reason: 'While the app listens, the service asks for the token now '
          'and then.',
    );
    expect(
      device.methods.length,
      whileListened,
      reason: 'No timer of the service outlives the listener, so the next '
          'start of the push messages leaves the service before it alone.',
    );
  });

  test(
      'a reset deletes the registration token, so that Firebase refuses a '
      'message to it and the next address is a new token, on Android and on '
      'iOS', () async {
    final service = createFirebasePushService();
    final before = await service.address();
    device.calls.clear();
    await service.resetAddress();
    final onAndroid = device.methods;
    final afterOnAndroid = await service.address();
    onIOS();
    device.calls.clear();
    await service.resetAddress();
    final onIOSMethods = device.methods;
    final afterOnIOS = await service.address();

    expect(
      [onAndroid, onIOSMethods],
      [
        ['deleteToken'],
        ['getAPNSToken', 'deleteToken'],
      ],
      reason: 'A reset deletes the registration token of the device, which '
          'Firebase then refuses a message to, as the push role asks of a '
          'reset: on iOS the plugin asks for the token of the Apple Push '
          'Notification service first.',
    );
    expect(
      [before, afterOnAndroid, afterOnIOS],
      [tokenOfTests, tokenAfterDeletion(1), tokenAfterDeletion(2)],
      reason: 'After a reset, the address is a new token.',
    );
  });

  test(
      'on iOS, a reset fails before the token of the Apple Push Notification '
      'service comes, and the token reaches the address changes once it '
      'comes, so that the app resets it then', () async {
    onIOS();
    device.apnsToken = null;
    final service = createFirebasePushService();
    final changes = <String>[];
    final subscription = service.addressChanges.listen(changes.add);
    addTearDown(subscription.cancel);

    Object? failure;
    try {
      await service.resetAddress();
    } on Object catch (error) {
      failure = error;
    }
    device.apnsToken = 'an APNs token that came late';
    final until = DateTime.now().add(const Duration(seconds: 5));
    while (changes.isEmpty && DateTime.now().isBefore(until)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }

    expect(
      '$failure',
      contains('apns-token-not-set'),
      reason: 'The plugin deletes no token on iOS while the device has no '
          'token of the Apple Push Notification service, so the reset fails.',
    );
    expect(
      device.methods,
      isNot(contains('deleteToken')),
      reason: 'The device keeps its registration token then.',
    );
    expect(
      changes,
      [tokenOfTests],
      reason: 'Once iOS has the token, the service tells of the registration '
          'token that the device still has, so that the app, whose reset is '
          'due, resets it then.',
    );
  });

  test(
      'the message whose tap launched the app is the launch message, on '
      'Android and on iOS, and an app that no tap launched has none', () async {
    final service = createFirebasePushService();
    final none = await service.launchMessage();
    device.launchWith(
      messageOfPlatform(
        id: 'launch-1',
        title: 'Hello',
        body: 'World',
        data: {'screen': 'inbox'},
      ),
    );
    final onAndroidLaunch = await service.launchMessage();
    onIOS();
    device.launchWith(messageOfPlatform(id: 'launch-2', data: {'n': 1}));
    final onIOSLaunch = await service.launchMessage();

    expect(describe(none), 'none');
    expect(
      [describe(onAndroidLaunch), describe(onIOSLaunch)],
      [
        'launch-1 | Hello | World | {screen: inbox}',
        'launch-2 | null | null | {n: 1}',
      ],
    );
  });

  test(
      'the launch message is null where Firebase fails, and the service does '
      'not throw', () async {
    final service = createFirebasePushService();
    device.failNext(
      'getInitialMessage',
      code: 'unknown',
      message: 'The platform broke.',
    );

    PushMessage? launch;
    Object? error;
    try {
      launch = await service.launchMessage();
    } on Object catch (thrown) {
      error = thrown;
    }

    expect(
      (describe(launch), error),
      ('none', null),
      reason: 'A launch message that fails would keep the app from knowing '
          'how it was launched: the push role says that it never throws.',
    );
  });
}
