// A test that continuous integration runs in the apps with the push role,
// whichever module provides it: a reset of the provider takes the address
// away from the device, which gets another one, at once or a while later,
// as the role says. The service gives that one from then on, and so does a
// service that the function of the provider creates again, so the next
// start of the app has it, as a backend that keeps the address expects. And
// the reset asks for no permission to show notifications.
//
// It knows only the role, and the notifications role that it requires. The start-up of the app runs first, as on a
// device, with the mocks of the platform side of every module of the app,
// which the matrix sets up before the tests of each test file
// (flutter_test_config.dart). It is a file of its own, since the reset
// changes the address of the device for the tests that would come after it.
// No test sends a message to the former address: that a provider refuses
// it is for the tests of its own module. Each expectation gives its reason,
// which a provider of the role with a known bug fails the test with
// (brokenProviders of the fixture registry).
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/notifications/app_notifications.dart';
import 'package:{{app_name}}/core/push/app_push.dart';

import 'push_role.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  const timeout = Timeout(Duration(minutes: 2));

  testWidgets(
    'a reset gives the device another address, which the service gives from '
    'then on, and the next start too, and asks for no permission',
    (tester) async {
      await startUp(tester);
      final before = await addressOfApp(tester);
      String? after;
      String? answer;
      late bool enabled;
      await inRealTime(tester, 'resetting the address', () async {
        after = await addressAfterReset(createPushService());
        answer = await createPushService().address();
        enabled = await createNotificationsService().areEnabled();
      });
      await inRealTime(tester, 'initPush()', initPush);
      final next = await addressOfApp(tester);

      expect(
        before,
        isNotNull,
        reason: 'The mocks of the platform side of a provider give the '
            'device an address, as the push role says.',
      );
      expect(
        (after != null, after != before),
        (true, true),
        reason: 'A reset takes the address away from the device, which gets '
            'another one, at once or a while later, as the push role says: '
            'else the backend still reaches the device at the address that '
            'a former user of the app gave it.',
      );
      expect(
        (answer, next),
        (after, after),
        reason: 'The service gives the new address from then on, and so does '
            'the service of the next start of the app.',
      );
      expect(
        (appNotifications.permission.value, enabled),
        (NotificationPermission.notAsked, false),
        reason: 'A reset asks the user nothing and needs no permission, as '
            'the push role says: the permission to show notifications '
            'belongs to the notifications of the app, and nothing has asked.',
      );
    },
    timeout: timeout,
  );
}
