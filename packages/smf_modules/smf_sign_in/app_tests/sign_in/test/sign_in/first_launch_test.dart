// A test that continuous integration runs in the apps with the sign-in
// module, in each mode of the auth role: what the app does on its first
// launch, with nobody signed in on the device, and from there on, with the
// module that provides the sign-in, whose mocks keep the accounts in
// memory.
//
// An app that asks for an account shows the sign-in in place of the screen that
// it starts on, which it does not build. The sign-in leads to the screen that
// creates an account and to the one that resets a password, and each leads back
// to it, as the user left it. A sign-up and a sign-in show the screen that the
// app starts on, the next launch has the account, and a sign-out shows the
// sign-in again. For a user with an account, a link to a route of the sign-in
// shows the screen that the app starts on. The next user after a sign-out
// starts on that screen too, wherever the last one was. And when code of the
// app signs the user out in the turn of the sign-in, before the router took the
// screen away, the form is back and takes the next sign-in.
//
// An app that everyone may use shows the screen that it starts on, and the
// sign-in once code asks for it, over that screen, with a button that leads
// back. The sign-in leads to its two other screens there too, and each leads
// back to it. Code of the app may show one of them over a page without the
// sign-in below it: its action that leads to the sign-in then shows the sign-in
// in its place. A sign-up closes the sign-in, and the user is back on the
// screen below. In an app that signs an anonymous user in, that user keeps the
// id with the account. A sign-out leaves the app open. After a sign-in over a
// screen, the user is on that same page, and no page of the sign-in is left.
//
// A link to a screen of the sign-in, a location that the platform asks the
// app for, depends on who uses the app. With nobody signed in, an app that
// asks for an account shows the sign-in in place of its screens, as before
// the link. In an app that everyone may use, a user without an account
// gets the screen of the link over the screen that the app starts on: the
// sign-in, or the screen that creates an account without the sign-in below
// it, whose action that leads to the sign-in shows the sign-in in its
// place, and the same goes for the screen that resets a password. The back
// button of the system leads into the app, a second link to the screen on
// top leaves it with what the user typed, and after a sign-in there the
// user is on the screen that the app starts on.
//
// Then the user signs in with each way to sign in of the app on each platform
// that it works on, through the module of the way to sign in and the module
// that provides the sign-in, each with its mocks: the router leaves the
// sign-in, an anonymous user keeps the id with the first identity of a way to
// sign in, and a later sign-in with that identity finds its account.
//
// The screens only change the session of the app: the router of the app,
// whichever module provides it, shows them and leaves them, as the router
// role says of the guards of the routes. The matrix writes of_app.dart next
// to this file, with the screen that the app starts on. The test starts the
// app once, since the start-up of an app may not run twice, and each
// expectation gives its reason.
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/auth/app_session.dart';
import 'package:{{app_name}}/core/router/navigation.dart';
import 'package:{{app_name}}/features/sign_in/sign_in_widgets.dart';

import '../sign_in_mocks.dart';
import 'app.dart';
import 'of_app.dart';

/// The email address and the password of the account that the test creates.
const _email = 'first-launch@sign-in-tests.example.com';
const _password = 'First-launch-2468';

/// Starts the session of the app again, as the next launch of the app does,
/// with the user who is signed in on the device.
Future<void> _nextLaunch(WidgetTester tester) async {
  await inRealTime(tester, 'initAuth()', initAuth);
  await tester.pumpAndSettle();
}

/// Signs the user out, as the code of the app does.
Future<void> _signOut(WidgetTester tester) async {
  await inRealTime(tester, 'signing out', appSession.signOut);
  await tester.pumpAndSettle();
}

/// Checks that the app shows the screen that it starts on and has built no
/// screen of the sign-in, [when].
void _expectApp(String when) {
  expect(
    find.byType(startScreen),
    findsOneWidget,
    reason: '$when, the app shows the screen that it starts on.',
  );
  expect(
    anySignInScreen,
    findsNothing,
    reason: '$when, the router has left the screens of the sign-in.',
  );
}

/// Checks that the app shows the sign-in in place of its screens, [when].
void _expectSignInAlone(String when) {
  expect(
    signInScreen,
    findsOneWidget,
    reason: '$when, an app that asks for an account shows the sign-in.',
  );
  expect(
    builtStartScreen,
    findsNothing,
    reason: '$when, an app that asks for an account does not build the '
        'screen that it starts on.',
  );
  expect(
    find.byType(BackButton),
    findsNothing,
    reason: '$when, the sign-in is the only page of the app, so it has no '
        'button that leads back.',
  );
}

/// Creates the account of the test on the screen that creates an account,
/// which the user sees.
Future<void> _signUp(WidgetTester tester) async {
  await fill(tester, email: _email, password: _password);
  await tapInRealTime(
    tester,
    submitButton,
    until: () => appSession.hasAccount.value,
  );
}

/// Goes from the sign-in that the user sees to the screen that creates an
/// account and back with its action, and to the screen that resets a
/// password and back with the button below the sent message, [where]: each
/// leads back to that same sign-in, as the user left it, with what the user
/// typed, and no other screen of the sign-in is built then.
Future<void> _toOtherScreensAndBack(WidgetTester tester, String where) async {
  final session = sessionNow();
  await fill(tester, email: _email);
  final shown = tester.element(signInScreen);
  void expectBack(String after) => expect(
        (
          identical(tester.element(signInScreen), shown),
          anySignInScreen.evaluate().length,
          find
              .descendant(of: emailField, matching: find.text(_email))
              .evaluate()
              .length,
        ),
        (true, 1, 1),
        reason: '$after, $where, the user is back on the sign-in below, as '
            'the user left it, with what the user typed: no other screen of '
            'the sign-in is built.',
      );

  await tester.tap(otherScreenAction);
  await tester.pumpAndSettle();
  expect(
    signUpScreen,
    findsOneWidget,
    reason: 'The action below the button of the sign-in shows the screen '
        'that creates an account.',
  );
  expect(
    find.byType(BackButton),
    findsOneWidget,
    reason: 'The screen that creates an account is over the sign-in, so it '
        'has a button that leads back.',
  );
  await tester.tap(otherScreenAction);
  await tester.pumpAndSettle();
  expectBack('After the action below the button of the screen that creates '
      'an account');

  await tester.tap(find.widgetWithText(TextButton, texts['forgotPassword']!));
  await tester.pumpAndSettle();
  expect(
    resetScreen,
    findsOneWidget,
    reason: 'The action at the field of the password shows the screen that '
        'resets a password.',
  );
  await _sendResetLink(tester);
  expect(
    sessionNow(),
    session,
    reason: 'A password reset signs nobody in.',
  );
  await tester.tap(find.widgetWithText(FilledButton, texts['backToSignIn']!));
  await tester.pumpAndSettle();
  expectBack('After the button of the screen that tells of the message');
}

/// Sends the message of a password reset to the address of the test, on the
/// screen that resets a password, which the user sees.
Future<void> _sendResetLink(WidgetTester tester) async {
  await fill(tester, email: _email);
  await tapInRealTime(
    tester,
    submitButton,
    until: () => find.byType(EmailAddress).evaluate().isNotEmpty,
  );
  expect(
    (
      text('resetSentTitle').evaluate().length,
      find.widgetWithText(EmailAddress, _email).evaluate().length,
    ),
    (1, 1),
    reason: 'Once the message of a password reset is sent, the screen says '
        'so and shows the address that it went to, whether the address has '
        'an account or not.',
  );
}

/// Has [open] show [location], the route of the screen that creates an
/// account or of the one that resets a password, over the screen that the
/// app starts on, without the sign-in below it, as [how] does, such as a
/// link; then the action of that screen that leads to the sign-in shows the
/// sign-in in its place, and [back] leads from there into the app.
///
/// In an app that everyone may use, code of the app may push such a route
/// from a page, and a link shows it over the screen that the app starts
/// on: the sign-in is the page below it only when the sign-in opened it.
Future<void> _leadsToSignIn(
  WidgetTester tester,
  AppLocation location, {
  required String how,
  required Future<void> Function() open,
  required Future<void> Function() back,
}) async {
  final signUp = location is SignInSignUpLocation;
  final screen = signUp ? signUpScreen : resetScreen;
  final what = signUp
      ? 'the screen that creates an account'
      : 'the screen that resets a password';
  await open();
  expect(
    (
      screen.evaluate().length,
      builtSignInScreen.evaluate().length,
      builtStartScreen.evaluate().length,
    ),
    (1, 0, 1),
    reason: 'After $how, $what shows over the screen that the app starts '
        'on alone: the sign-in is not built below it.',
  );
  if (signUp) {
    await tester.tap(otherScreenAction);
  } else {
    await _sendResetLink(tester);
    await tester.tap(
      find.widgetWithText(FilledButton, texts['backToSignIn']!),
    );
  }
  await tester.pumpAndSettle();
  expect(
    (
      signInScreen.evaluate().length,
      anySignInScreen.evaluate().length,
      builtStartScreen.evaluate().length,
      rootCanPop(tester),
    ),
    (1, 1, 1, true),
    reason: 'After $how, the action of $what that leads to the sign-in '
        'shows the sign-in in its place, over the screen that the app '
        'starts on, with a way back into the app: the sign-in was not the '
        'page below it.',
  );
  await back();
  _expectApp('After going back from the sign-in that $what led to');
}

/// The app asks for an account: the sign-in comes first.
Future<void> _asksForAccount(WidgetTester tester) async {
  expect(
    sessionNow(),
    'nobody',
    reason: 'On its first launch, the app has nobody signed in.',
  );
  _expectSignInAlone('On its first launch');

  // A link to the sign-in changes nothing: the gate shows it in place of
  // every screen already.
  await followLink(tester, const SignInSignInLocation());
  _expectSignInAlone('After a link to the sign-in, with nobody signed in');

  // The sign-in leads to its two other screens, and each leads back.
  await _toOtherScreensAndBack(tester, 'on the sign-in of the gate');
  _expectSignInAlone('Back from the two other screens of the sign-in');

  // A sign-up opens the app.
  await tester.tap(otherScreenAction);
  await tester.pumpAndSettle();
  await _signUp(tester);
  expect(
    sessionNow(),
    'the account of $_email',
    reason: 'The screen that creates an account signs the user up through '
        'the session of the app.',
  );
  _expectApp('Once the user has an account');
  final uid = appSession.value.uid;

  await _nextLaunch(tester);
  expect(
    (sessionNow(), appSession.value.uid),
    ('the account of $_email', uid),
    reason: 'The next launch of the app has the account that was signed in.',
  );
  _expectApp('On the next launch, with the account on the device');

  // A sign-out closes the app again.
  await _signOut(tester);
  _expectSignInAlone('Once the user has signed out');
  await _nextLaunch(tester);
  _expectSignInAlone('On a launch after a sign-out');

  // A sign-in with a wrong password says so, and one with the right
  // password opens the app.
  await fill(tester, email: _email, password: '$_password-wrong');
  await tapInRealTime(
    tester,
    submitButton,
    until: () => failureMessage(AuthFailureReason.invalidCredentials)
        .evaluate()
        .isNotEmpty,
  );
  expect(
    failureMessage(AuthFailureReason.invalidCredentials),
    findsOneWidget,
    reason: 'A sign-in with a wrong password says that the email or the '
        'password is wrong.',
  );
  _expectSignInAlone('After a sign-in that failed');
  await fill(tester, password: _password);
  await tapInRealTime(
    tester,
    submitButton,
    until: () => appSession.hasAccount.value,
  );
  expect(
    (sessionNow(), appSession.value.uid),
    ('the account of $_email', uid),
    reason: 'The sign-in signs the user in to the account, through the '
        'session of the app.',
  );
  _expectApp('Once the user has signed in');

  // The flow of the sign-in is over: a link to one of its routes shows the
  // app, and the screens need no code for that.
  await followLinksToSignIn(tester);
  _expectApp('After a link to each route of the sign-in, for a user with an '
      'account');

  // The next user after a sign-out starts on the screen that the app
  // starts on, not on the page that the last one was on.
  for (final (:location, :screen) in otherPages) {
    navigatorOf(tester).go(location);
    await tester.pumpAndSettle();
    expect(
      find.byType(screen),
      findsOneWidget,
      reason: 'The user goes to another page of the app: ${location.path}.',
    );
    await _signOut(tester);
    _expectSignInAlone('After a sign-out on another page of the app');
    await fill(tester, email: _email, password: _password);
    await tapInRealTime(
      tester,
      submitButton,
      until: () => appSession.hasAccount.value,
    );
    _expectApp('For the next user after a sign-out');
    expect(
      find.byType(screen),
      findsNothing,
      reason: 'The next user after a sign-out does not come to the page '
          'that the last one was on, ${location.path}.',
    );
  }

  // Code of the app signs the user out as soon as the session has the
  // account, as an app that lets only some accounts in does: the router has
  // not taken the screen of the sign-in away, and its form is back.
  await _signOut(tester);
  var turnedAway = false;
  void turnAway() {
    if (!appSession.hasAccount.value) return;
    appSession.removeListener(turnAway);
    unawaited(appSession.signOut().whenComplete(() => turnedAway = true));
  }

  appSession.addListener(turnAway);
  addTearDown(() => appSession.removeListener(turnAway));
  await fill(tester, email: _email, password: _password);
  await tapInRealTime(
    tester,
    submitButton,
    until: () => turnedAway,
    settle: false,
  );
  for (var frame = 0; frame < 20; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(
    (turnedAway, sessionNow(), signInScreen.evaluate().length),
    (true, 'nobody', 1),
    reason: 'A user whom code of the app signs out in the turn of the '
        'sign-in is on the sign-in.',
  );
  expect(
    submitSpins(),
    isFalse,
    reason: 'Once the user is signed out again, the button of the sign-in '
        'spins no more, also when the router has not taken the screen away '
        'in between: the form is back.',
  );
  await tester.pumpAndSettle();
  await fill(tester, email: _email, password: _password);
  await tapInRealTime(
    tester,
    submitButton,
    until: () => appSession.hasAccount.value,
  );
  expect(
    sessionNow(),
    'the account of $_email',
    reason: 'The form of a user who was signed out in the turn of the '
        'sign-in takes the next sign-in.',
  );
  _expectApp('Once that user has signed in');
}

/// Everyone may use the app: the sign-in comes when code asks for it.
Future<void> _opensForEveryone(WidgetTester tester) async {
  final withoutAccount = switch (authMode) {
    AuthMode.anonymous => 'an anonymous user',
    _ => 'nobody',
  };
  expect(
    sessionNow(),
    withoutAccount,
    reason: 'On its first launch, an app in the mode ${authMode.name} has '
        '$withoutAccount signed in.',
  );
  _expectApp('On its first launch, in an app that everyone may use');
  final guest = appSession.value.uid;

  // The sign-in over the screen, and back.
  await pushSignIn(tester);
  expect(
    signInScreen,
    findsOneWidget,
    reason: 'For a user without an account, a navigation to the sign-in '
        'shows it.',
  );
  expect(
    builtStartScreen,
    findsOneWidget,
    reason: 'The sign-in is over the screen that the user was on.',
  );
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
  _expectApp('Once the user went back from the sign-in');
  expect(
    (sessionNow(), appSession.value.uid),
    (withoutAccount, guest),
    reason: 'Going back from the sign-in changes nothing of the session.',
  );

  // The sign-in leads to its two other screens, and each leads back to it.
  await pushSignIn(tester);
  await _toOtherScreensAndBack(
    tester,
    'on a sign-in over the screen that the app starts on',
  );
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
  _expectApp('Once the user went back from that sign-in');

  // Code of the app may show the two other screens over a page, without
  // the sign-in below them. Each still leads to the sign-in.
  for (final AppLocation location in const [
    SignInSignUpLocation(),
    SignInResetPasswordLocation(),
  ]) {
    await _leadsToSignIn(
      tester,
      location,
      how: 'a push of its route from the screen that the app starts on',
      open: () async {
        unawaited(navigatorOf(tester).push<void>(location));
        await tester.pumpAndSettle();
      },
      back: () async {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      },
    );
  }

  // A sign-up closes the sign-in.
  await pushSignIn(tester);
  await tester.tap(otherScreenAction);
  await tester.pumpAndSettle();
  expect(
    signUpScreen,
    findsOneWidget,
    reason: 'The action below the button of the sign-in shows the screen '
        'that creates an account.',
  );
  await _signUp(tester);
  expect(
    sessionNow(),
    'the account of $_email',
    reason: 'The screen that creates an account signs the user up through '
        'the session of the app.',
  );
  final uid = appSession.value.uid;
  if (authMode == AuthMode.anonymous) {
    expect(
      uid,
      guest,
      reason: 'An anonymous user who signs up keeps the id: the session of '
          'the app gives the account to that user.',
    );
  }
  _expectApp('Once the user has an account');

  await pushSignIn(tester);
  _expectApp('After a navigation to the sign-in by a user with an account');
  await followLinksToSignIn(tester);
  _expectApp('After a link to each route of the sign-in, for a user with an '
      'account');

  await _nextLaunch(tester);
  expect(
    (sessionNow(), appSession.value.uid),
    ('the account of $_email', uid),
    reason: 'The next launch of the app has the account that was signed in.',
  );
  _expectApp('On the next launch, with the account on the device');

  // A sign-out leaves the app open, and the sign-in signs in again.
  await _signOut(tester);
  expect(
    sessionNow(),
    withoutAccount,
    reason: 'After a sign-out, an app in the mode ${authMode.name} has '
        '$withoutAccount signed in.',
  );
  _expectApp('After a sign-out, in an app that everyone may use');
  final page = tester.element(find.byType(startScreen));
  final couldPop = rootCanPop(tester);
  await pushSignIn(tester);
  expect(
    signInScreen,
    findsOneWidget,
    reason: 'After a sign-out, a navigation to the sign-in shows it again.',
  );
  await fill(tester, email: _email, password: _password);
  await tapInRealTime(
    tester,
    submitButton,
    until: () => appSession.hasAccount.value,
  );
  expect(
    (sessionNow(), appSession.value.uid),
    ('the account of $_email', uid),
    reason: 'The sign-in signs the user in to the account, through the '
        'session of the app.',
  );
  _expectApp('Once the user has signed in');
  expect(
    (
      identical(tester.element(find.byType(startScreen)), page),
      rootCanPop(tester)
    ),
    (true, couldPop),
    reason: 'Once the user has signed in, the router has closed the page of '
        'the sign-in, and the user is on the page that it was opened over, '
        'with the pages that were below it.',
  );

  await _signOut(tester);
  await _followsLinks(tester, uid);
}

/// A user without an account follows links to the screens of the sign-in,
/// in an app that everyone may use, and signs in to the account of the
/// test, whose id is [uid], on the sign-in that a link opened.
///
/// The flow of the guard of the account is not over for such a user, so its
/// pages show. A location from the platform takes the place of the stack,
/// which would leave a page of the sign-in alone, with no way back into
/// the app: the router shows it over the screen that the app starts on.
Future<void> _followsLinks(WidgetTester tester, String? uid) async {
  _expectApp('After a sign-out, before a link');
  final couldPop = rootCanPop(tester);
  await followLink(tester, const SignInSignInLocation());
  if (signInScreen.evaluate().isEmpty) {
    await expectRouterTakesNoLinks(
      tester,
      'For a link to the sign-in, for a user without an account',
    );
    return;
  }
  expect(
    (
      signInScreen.evaluate().length,
      builtStartScreen.evaluate().length,
      rootCanPop(tester),
    ),
    (1, 1, true),
    reason: 'A link to the sign-in, for a user without an account, shows '
        'the sign-in over the screen that the app starts on, which is '
        'built below it, with a way back into the app.',
  );
  expect(
    await pressSystemBack(tester),
    isTrue,
    reason: 'The app handles the back button of the system on a sign-in '
        'that a link opened: it does not close the app.',
  );
  _expectApp('After the back button of the system on that sign-in');

  await followLink(tester, const SignInSignUpLocation());
  expect(
    (
      signUpScreen.evaluate().length,
      builtSignInScreen.evaluate().length,
      builtStartScreen.evaluate().length,
    ),
    (1, 0, 1),
    reason: 'A link to the screen that creates an account shows it over '
        'the screen that the app starts on alone: the sign-in is not built '
        'below it.',
  );
  expect(
    await pressSystemBack(tester),
    isTrue,
    reason: 'The app handles the back button of the system on a screen '
        'that creates an account that a link opened.',
  );
  _expectApp('After the back button of the system on that screen');

  // Each of the two other screens that a link opened leads to the sign-in.
  for (final AppLocation location in const [
    SignInSignUpLocation(),
    SignInResetPasswordLocation(),
  ]) {
    await _leadsToSignIn(
      tester,
      location,
      how: 'a link to its route',
      open: () => followLink(tester, location),
      back: () async {
        expect(
          await pressSystemBack(tester),
          isTrue,
          reason: 'The app handles the back button of the system on the '
              'sign-in that the screen of a link led to.',
        );
      },
    );
  }

  // A second link to the screen on top leaves it as it is.
  await followLink(tester, const SignInSignInLocation());
  await fill(tester, email: _email);
  final opened = tester.element(signInScreen);
  await followLink(tester, const SignInSignInLocation());
  expect(
    (
      identical(tester.element(signInScreen), opened),
      anySignInScreen.evaluate().length,
      find
          .descendant(of: emailField, matching: find.text(_email))
          .evaluate()
          .length,
      builtStartScreen.evaluate().length,
    ),
    (true, 1, 1, 1),
    reason: 'A second link to the sign-in while it is on top leaves the '
        'screen as it is, with what the user typed, over the screen that '
        'the app starts on.',
  );

  // A sign-in there closes the flow: the user is in the app.
  await fill(tester, password: _password);
  await tapInRealTime(
    tester,
    submitButton,
    until: () => appSession.hasAccount.value,
  );
  expect(
    (sessionNow(), appSession.value.uid),
    ('the account of $_email', uid),
    reason: 'The sign-in that a link opened signs the user in to the '
        'account, through the session of the app.',
  );
  _expectApp('Once a user has signed in on a sign-in that a link opened');
  expect(
    rootCanPop(tester),
    couldPop,
    reason: 'Once that user has signed in, no page of the link is left '
        'over the screen that the app starts on.',
  );
}

/// Signs in with each way to sign in of the app on each platform that it
/// works on, with the mocks of its module and of the module that provides
/// the sign-in: the router leaves the sign-in, an anonymous user keeps the
/// id with the first identity of a way to sign in, and a later sign-in with
/// that identity finds its account.
Future<void> _signInWithEachWay(WidgetTester tester) async {
  // The account of each identity, by the issuer of its way to sign in.
  final accounts = <String, String>{};
  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    await usePlatform(tester, platform);
    for (final method in methodsHere()) {
      await _signOut(tester);
      if (authMode != AuthMode.required) await pushSignIn(tester);
      final before = appSession.value;
      await tapInRealTime(
        tester,
        methodButton(method),
        until: () => appSession.hasAccount.value,
      );
      final after = appSession.value;
      final where = 'the way to sign in of ${method.issuer} on '
          '${platform.name}';
      expect(
        after is AccountSession && after.issuers.contains(method.issuer),
        isTrue,
        reason: 'A tap on the button of $where signs in to the account of '
            'its identity, through the session of the app: it is '
            '${sessionNow()}.',
      );
      final account = accounts[method.issuer];
      if (account == null) {
        accounts[method.issuer] = after.uid!;
        expect(
          after.uid == before.uid,
          before is AnonymousSession,
          reason: 'The first sign-in with $where gives an anonymous user '
              'the identity with the same id.',
        );
      } else {
        expect(
          after.uid,
          account,
          reason: 'A later sign-in with $where finds the account of its '
              'identity.',
        );
      }
      _expectApp('Once the user has signed in with $where');
    }
  }
  await usePlatform(tester, null);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // A tap that reaches no widget fails the test where it misses.
  WidgetController.hitTestWarningShouldBeFatal = true;
  // The app starts as its first launch finds it: the mocks of the module
  // sign no account up for the tests of this file.
  signInIsUnderTest = true;

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  testWidgets(
    'on its first launch, an app that asks for an account shows the sign-in '
    'in place of the screen that it starts on, and an app that everyone may '
    'use shows it once code asks for it; a sign-up and a sign-in show the '
    'app, the next launch has the account, and a sign-out does what the '
    'mode of the app says; a sign-in with each way to sign in of the app '
    'shows the app, and an anonymous user keeps the id with the first '
    'identity',
    (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      useTallPhone(tester);
      await useLanguage(tester, signInTexts.keys.first);
      await startApp(tester);

      switch (authMode) {
        case AuthMode.required:
          await _asksForAccount(tester);
        case AuthMode.guest || AuthMode.anonymous:
          await _opensForEveryone(tester);
      }
      await _signInWithEachWay(tester);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
