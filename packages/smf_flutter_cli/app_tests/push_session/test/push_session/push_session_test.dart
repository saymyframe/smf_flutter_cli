// A test that continuous integration runs in the apps with the push role
// and the auth role, whichever modules provide them, in each mode of the
// auth role: the address of the device follows the session of the app, as
// the push role says. When another user, or nobody, takes the place of a
// user who may have had the address, the app resets it with the provider:
// the address is null until the device has another one. A user who comes
// after nobody keeps the address, and so does an anonymous user who gets an
// account in the mode anonymous. The listenable that the bridge of the
// state manager of the app follows tells of no address and then of the new
// one. The next start of the app, initPush() again, keeps the address of
// the user of the device.
//
// It knows only the two roles, and reads the mode of the app from authMode.
// The start-up of the app runs first, as on a device, since it starts the
// session and then the push messages, which follow it, with the mocks of
// the platform side of every module of the app, which the matrix sets up
// before the tests of each test file (flutter_test_config.dart). The mocks
// of a module may have signed a user up before the start-up, so the test
// first signs out, and it uses email addresses of its own. It uses the
// helpers of the test of the push role, which runs in every app with the
// role. Each expectation gives its reason, which a provider of the role
// with a known bug fails the test with (brokenProviders of the fixture
// registry).
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/auth/app_session.dart';
import 'package:{{app_name}}/core/push/app_push.dart';

import '../push_role/push_role.dart';

/// The password of the accounts of the tests.
const String _password = 'Push-session-2468';

/// How many email addresses the tests of the file made.
int _addresses = 0;

/// An email address that only the tests of the push messages with sign-in
/// use, and only once: that of [name], with the time and a number of its
/// own.
String _emailOf(String name) =>
    '$name-${DateTime.now().microsecondsSinceEpoch}-${++_addresses}'
    '@push-session-tests.example.com';

/// Runs [call] of the session, which [what] names, in real time, and
/// returns the address of the device once the app has one again.
Future<String?> _addressAfter(
  WidgetTester tester,
  String what,
  Future<void> Function() call,
) async {
  await inRealTime(tester, what, call);
  return addressOfApp(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  const timeout = Timeout(Duration(minutes: 2));

  testWidgets(
    'a sign-out gives the device a new address, which a user who signs up '
    'after nobody keeps, and a sign-in of another account gives it a new '
    'one again, in every mode',
    (tester) async {
      await startUp(tester);
      final ada = _emailOf('ada');
      final grace = _emailOf('grace');
      final first =
          await _addressAfter(tester, 'a sign-out', appSession.signOut);
      final signedUp = await _addressAfter(
        tester,
        'a sign-up',
        () => appSession.signUp(email: ada, password: _password),
      );
      final signedOut =
          await _addressAfter(tester, 'a sign-out', appSession.signOut);
      // What the listenable that the bridge of the state manager of the app
      // follows tells of: the address of appPush.
      final address = pushAddressListenable();
      final heard = <String?>[];
      void listener() => heard.add(address.value);
      address.addListener(listener);
      addTearDown(() => address.removeListener(listener));
      await _addressAfter(
        tester,
        'a sign-up of another account',
        () => appSession.signUp(email: grace, password: _password),
      );
      final beforeSignIn = appPush.address.value;
      heard.clear();
      final signedIn = await _addressAfter(
        tester,
        'a sign-in of the first account over the second',
        () => appSession.signIn(email: ada, password: _password),
      );
      await inRealTime(tester, 'initPush()', initPush);
      final nextStart = await addressOfApp(tester);

      expect(
        first,
        isNotNull,
        reason: 'The device has an address after a sign-out, at once or a '
            'while later.',
      );
      expect(
        signedUp,
        first,
        reason: 'A user who signs up after nobody, or an anonymous user who '
            'gets an account in the mode anonymous, keeps the address: '
            'nobody else may have had it.',
      );
      expect(
        (signedOut != null, signedOut != signedUp),
        (true, true),
        reason: 'A sign-out gives the device a new address, so what the '
            'backend sends to the user who signed out no longer reaches the '
            'device.',
      );
      expect(
        (heard.firstOrNull, signedIn != null, signedIn != beforeSignIn),
        (null, true, true),
        reason: 'A sign-in of another account over the one signed in gives '
            'the device a new address, and the address, which the state '
            'manager of the app follows, is null until it comes.',
      );
      expect(
        nextStart,
        signedIn,
        reason: 'The next start of the app keeps the address of the user of '
            'the device.',
      );
    },
    timeout: timeout,
  );
}
