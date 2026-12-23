// A test that continuous integration runs in the apps with the
// firebase_messaging module, on the real Firebase packages, whose platform
// side is a device in memory (firebase_messaging_mocks.dart): when the first
// registration of the device with Firebase Cloud Messaging fails on Android,
// as it does for a moment without a connection of Google Play services,
// appPush gets the registration token of the device a moment later, while the
// app stays in the foreground. appPush itself asks for the address again only
// when the user comes back to the app.
//
// It has a file of its own, since the start-up of the app runs once in a test
// file, with the mocks of the platform side of every module of the app, which
// the matrix sets up before the tests of each test file
// (flutter_test_config.dart), and on a device of the test, whose first
// registration fails.
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/push/app_push.dart';

import '../firebase_messaging_mocks.dart';
import 'service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MockFirebaseMessaging device;

  setUpAll(() => device = mockFirebaseMessaging());

  testWidgets(
    'on Android, appPush gets the address of the device after a registration '
    'that failed, though the user never leaves the app',
    (tester) async {
      device.failNext(
        'getToken',
        code: 'unknown',
        message: 'java.io.IOException: FCM Registration failed!',
      );
      await startUp(tester);
      final atStart = appPush.address.value;
      await inRealTime(tester, 'waiting for the address', () async {
        final until = DateTime.now().add(const Duration(seconds: 5));
        while (
            appPush.address.value == null && DateTime.now().isBefore(until)) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      });

      expect(
        atStart,
        isNull,
        reason: 'The first registration of the device failed.',
      );
      expect(
        appPush.address.value,
        tokenOfTests,
        reason: 'The service asks Firebase again and tells appPush of the '
            'address: else no push message reaches the user until they leave '
            'the app and come back to it.',
      );
    },
    // A widget test fails after ten minutes by default; a test that hangs
    // fails sooner.
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
