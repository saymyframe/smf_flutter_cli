/// The tests that the matrix of CI adds to the apps of the modules of
/// `smf create`, for `tool/matrix.dart` and for the app of several
/// providers of the fixture registry. No library of the binary imports it.
library;

import 'package:smf_admob/smf_admob.dart';
import 'package:smf_apple_sign_in/smf_apple_sign_in.dart';
import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_dio/smf_dio.dart';
import 'package:smf_email_feedback/smf_email_feedback.dart';
import 'package:smf_firebase_analytics/smf_firebase_analytics.dart';
import 'package:smf_firebase_auth/smf_firebase_auth.dart';
import 'package:smf_firebase_core/smf_firebase_core.dart';
import 'package:smf_firebase_crashlytics/smf_firebase_crashlytics.dart';
import 'package:smf_firebase_messaging/smf_firebase_messaging.dart';
import 'package:smf_firebase_remote_config/smf_firebase_remote_config.dart';
import 'package:smf_flutter_cli/matrix.dart';
import 'package:smf_google_sign_in/smf_google_sign_in.dart';
import 'package:smf_home_flutter/smf_home_flutter.dart';
import 'package:smf_in_app_review/smf_in_app_review.dart';
import 'package:smf_launcher_icons/smf_launcher_icons.dart';
import 'package:smf_local_notifications/smf_local_notifications.dart';
import 'package:smf_material_theme/smf_material_theme.dart';
import 'package:smf_native_splash/smf_native_splash.dart';
import 'package:smf_onboarding/smf_onboarding.dart';
import 'package:smf_paywall/smf_paywall.dart';
import 'package:smf_posthog/smf_posthog.dart';
import 'package:smf_revenuecat/smf_revenuecat.dart';
import 'package:smf_sentry/smf_sentry.dart';
import 'package:smf_settings/smf_settings.dart';
import 'package:smf_shared_preferences/smf_shared_preferences.dart';
import 'package:smf_sign_in/smf_sign_in.dart';
import 'package:smf_update_required/smf_update_required.dart';

/// The tests that the matrix of the modules of `smf create` adds to its
/// apps, which the CLI and the packages of its modules keep in their
/// `app_tests`, and the roles whose contract they check with every
/// provider; `tool/matrix.dart` runs them in CI.
///
/// Only that tool, the tests of the CLI and the app of several providers of
/// the fixture registry, which runs them next to other providers of their
/// roles, use them: they name the modules whose app tests they register and
/// the roles whose contract those check, which the binary knows nothing of.
Future<MatrixAppTests> smfAppTests() async {
  final cli = await appTestsDirectoryOf('smf_flutter_cli');
  final admob = await appTestsDirectoryOf('smf_admob');
  final firebaseCore = await appTestsDirectoryOf('smf_firebase_core');
  final crashlytics = await appTestsDirectoryOf('smf_firebase_crashlytics');
  final analytics = await appTestsDirectoryOf('smf_firebase_analytics');
  final firebaseAuth = await appTestsDirectoryOf('smf_firebase_auth');
  final dio = await appTestsDirectoryOf('smf_dio');
  final emailFeedback = await appTestsDirectoryOf('smf_email_feedback');
  final googleSignIn = await appTestsDirectoryOf('smf_google_sign_in');
  final appleSignIn = await appTestsDirectoryOf('smf_apple_sign_in');
  final messaging = await appTestsDirectoryOf('smf_firebase_messaging');
  final remoteConfig = await appTestsDirectoryOf('smf_firebase_remote_config');
  final home = await appTestsDirectoryOf('smf_home_flutter');
  final inAppReview = await appTestsDirectoryOf('smf_in_app_review');
  final launcherIcons = await appTestsDirectoryOf('smf_launcher_icons');
  final localNotifications = await appTestsDirectoryOf(
    'smf_local_notifications',
  );
  final materialTheme = await appTestsDirectoryOf('smf_material_theme');
  final nativeSplash = await appTestsDirectoryOf('smf_native_splash');
  final onboarding = await appTestsDirectoryOf('smf_onboarding');
  final paywall = await appTestsDirectoryOf('smf_paywall');
  final posthog = await appTestsDirectoryOf('smf_posthog');
  final revenueCat = await appTestsDirectoryOf('smf_revenuecat');
  final sentry = await appTestsDirectoryOf('smf_sentry');
  final settings = await appTestsDirectoryOf('smf_settings');
  final sharedPreferences = await appTestsDirectoryOf(
    'smf_shared_preferences',
  );
  final signIn = await appTestsDirectoryOf('smf_sign_in');
  final updateRequired = await appTestsDirectoryOf('smf_update_required');
  return MatrixAppTests(
    [
      // The app starts and shows its first screen: a check that CI builds
      // as the entry of the app and starts on an Android emulator and on an
      // iOS simulator with .github/scripts/start_app.sh, in the apps that
      // it adds it to with --add-app-tests. It knows no module, only main()
      // of lib/main.dart, which the app entry role puts into every app
      // whichever module provides it, so the CLI keeps it and it applies to
      // every app. In the apps of the matrix it is only analyzed, and
      // flutter test runs the tests that the modules put into each app.
      // Once the first screen settled, it runs the probes of the tests that
      // go into the app with it, which go through the roles of the app,
      // such as the walk of its routes.
      MatrixAppTest(
        '$cli/start',
        appliesTo: (_) => true,
        readsStartProbes: true,
      ),
      // What the start check makes of the first screen of an app, on screens
      // that it shows itself, in the apps whose only role is the app entry.
      await startScreenAppTest(),
      // The start-up of the app initializes Firebase, with the options of the
      // flavor of the tests as flutterfire would write them, and the mocks of
      // Firebase Core, which the matrix sets up for the tests of every module
      // of the app.
      MatrixAppTest(
        '$firebaseCore/firebase_core',
        appliesTo: _has(FirebaseCoreModule.id),
        devDependencies: const ['firebase_core_platform_interface'],
        mocks: const MatrixMocks(
          'test/firebase_core_mocks.dart',
          'mockFirebaseCore',
        ),
      ),
      // The crash reporter of the module reaches Crashlytics, and the
      // errors that nothing catches reach it through the handlers that the
      // start-up of the app installs. The tests look only at what reaches
      // Crashlytics, not at the other crash reporters that the app may
      // have.
      MatrixAppTest(
        '$crashlytics/firebase_crashlytics',
        appliesTo: _has(FirebaseCrashlyticsModule.id),
        devDependencies: const ['firebase_crashlytics_platform_interface'],
        mocks: const MatrixMocks(
          'test/firebase_crashlytics_mocks.dart',
          'mockFirebaseCrashlytics',
        ),
      ),
      // The crash reporter of the sentry module reaches Sentry, with the
      // environment of the flavor of the build (see _defaultFlavorOf); its
      // start leaves the handlers of the errors as it found them, so that the
      // errors that nothing catches reach Sentry once, through the handlers
      // that the start-up of the app installs; and without a DSN, the app
      // starts without Sentry. The tests look only at what reaches Sentry,
      // whose mocks keep the events and send none, and which the matrix sets
      // up for the tests of every module of the app, since the start-up of
      // the app starts Sentry. The matrix gives SENTRY_DSN a DSN that reaches
      // no server in the apps with a DI container and none in the others, so
      // that both paths run (see _sentryDsnOf). Its probe sees on a device
      // that Sentry runs exactly when the build has a DSN, and then sends an
      // event through the reporter of the module and asks the script of CI
      // that started the app for the answer sentry, whose exit code tells
      // whether Sentry got the event.
      MatrixAppTest(
        '$sentry/sentry',
        appliesTo: _has(SentryModule.id),
        values: _defaultFlavorOf,
        envValues: _sentryDsnOf,
        mocks: const MatrixMocks('test/sentry_mocks.dart', 'mockSentry'),
        startProbe: const MatrixStartProbe(
          'integration_test/sentry/probe.dart',
          'probeSentry',
          answer: 'sentry',
          verdict: MatrixAnswerVerdict.exitCode,
        ),
      ),
      // The analytics service of the module reaches Firebase Analytics, and
      // creating it sends nothing, so the setting of collection that Firebase
      // Analytics keeps holds, and each call waits until Firebase Analytics
      // answered the one before. The events after collection is on again have
      // the user who signed in while it was off, and none after a sign-out:
      // the mocks are a device in memory that drops what the SDKs drop then.
      // The test leaves out the other analytics services that the app may
      // have. It also reads the native projects: they turn the collection of
      // Firebase Analytics off by default exactly when the analytics role
      // chose that the app collects nothing before its code chose (see
      // _collectedFromFirstStartOf).
      MatrixAppTest(
        '$analytics/firebase_analytics',
        appliesTo: _has(FirebaseAnalyticsModule.id),
        devDependencies: const ['xml'],
        values: (app) => {
          'collected_from_first_start': '${_collectedFromFirstStartOf(app)}',
          'android_manifest': AppEntryRole.androidManifestFile,
          'info_plist': AppEntryRole.infoPlistFile,
        },
        mocks: const MatrixMocks(
          'test/firebase_analytics_mocks.dart',
          'mockFirebaseAnalytics',
        ),
      ),
      // The first screen of an app with a router is logged once, under the
      // name of the screen that the app starts on (see _startScreenOf), and
      // a page route with a name that code shows on the root navigator past
      // the router under that name, after the event that the app logged
      // before it, whichever module provides the router, which calls the
      // listener of the screen of Firebase Analytics: a test of the router
      // role too, so it finds the apps with a router by their roles.
      MatrixAppTest(
        '$analytics/screen_views',
        appliesTo: (app) =>
            _has(FirebaseAnalyticsModule.id)(app) &&
            app.hook!.presentRoles.contains(routerRole),
        values: (app) => {'start_screen': _startScreenOf(app)},
        roles: {routerRole},
      ),
      // The analytics service of the posthog module: the start sets PostHog
      // up with the project token and the host of .env, the setting of
      // collection that the app starts with and the private defaults of the
      // module, and registers the flavor of the build (see
      // _posthogValuesOf); each call reaches PostHog as PostHog names it; and
      // setUserId(null) resets PostHog only while it collects, so that the
      // setting of collection that PostHog keeps holds at the next start. A
      // property goes only to the user whose it is, and once, and an event
      // that the app logs while the user changes has the new user and the
      // flavor.
      // Without a project token, the app starts without PostHog. The tests
      // leave out the other analytics services that the app may have. The
      // mocks give posthog_flutter a device in memory, with the semantics of
      // the SDK of PostHog for iOS, and the matrix sets them up for the tests
      // of every module of the app, since the start-up of the app starts
      // PostHog. The matrix gives POSTHOG_PROJECT_TOKEN a token of the tests
      // in the apps with a DI container and none in the others, so that both
      // paths run (see _posthogTokenOf). Its probe sees on a device that
      // PostHog runs exactly when the build has a token, with the setting of
      // collection of a new install, and then records an event through the
      // service of the module and asks the script of CI that started the app
      // for the answer posthog, whose exit code tells whether PostHog got the
      // event.
      MatrixAppTest(
        '$posthog/posthog',
        appliesTo: _has(PostHogModule.id),
        values: _defaultFlavorOf,
        envValues: _posthogTokenOf,
        mocks: const MatrixMocks('test/posthog_mocks.dart', 'mockPostHog'),
        startProbe: const MatrixStartProbe(
          'integration_test/posthog/probe.dart',
          'probePostHog',
          answer: 'posthog',
          verdict: MatrixAnswerVerdict.exitCode,
        ),
      ),
      // The listener of the screen of the posthog module records nothing
      // before PostHog started, nor without a project token, and the app
      // records its first screen once, under the name of the screen that the
      // app starts on (see _startScreenOf), whichever module provides the
      // router, which calls the listener: a test of the router role too, so
      // it finds the apps with a router by their roles. The events of the app
      // have the name of the screen that the user sees, also after PostHog
      // was reset for another user, which records the screen no second time,
      // and the first screen after a sign-out has the new user.
      MatrixAppTest(
        '$posthog/posthog_screens',
        appliesTo: (app) =>
            _has(PostHogModule.id)(app) &&
            app.hook!.presentRoles.contains(routerRole),
        values: (app) => {'start_screen': _startScreenOf(app)},
        roles: {routerRole},
      ),
      // The sign-in service of the module on Firebase Authentication: what
      // each of its calls sends to Firebase, with a password and with the
      // credentials of Google and Apple; the credential that Firebase gave
      // with a refused link, which the sign-in after it takes; the
      // revocation of the tokens of Apple before a deletion; the reason
      // that it gives each code of Firebase, in the form in which Android
      // and iOS send it; the user whom it finds on the device when it is
      // created; a call for a user whose session has ended on the server,
      // which signs that user out; and the language in which it asks
      // Firebase for the message of a password reset, the one that the app
      // is in (see _messageLanguagesOf). The tests use the service of the
      // module, and leave what every provider of the auth role does to the
      // test of the role. The mocks are a backend in memory with no account
      // and nobody signed in, which takes the test tokens of Google and
      // Apple, and the matrix sets them up for the tests of every module of
      // the app, since the start-up of the app starts the session of the
      // app on Firebase Authentication. Its probe compares, on a device, the
      // user of the session with the one that the Firebase SDK has there.
      MatrixAppTest(
        '$firebaseAuth/firebase_auth',
        appliesTo: _has(FirebaseAuthModule.id),
        devDependencies: const ['firebase_auth_platform_interface'],
        generatedFiles: _messageLanguagesOf,
        mocks: const MatrixMocks(
          'test/firebase_auth_mocks.dart',
          'mockFirebaseAuth',
        ),
        startProbe: const MatrixStartProbe(
          'integration_test/firebase_auth/probe.dart',
          'probeFirebaseAuth',
        ),
      ),
      // The way to sign in with Google of the module, on the real
      // google_sign_in package: the package is started once, without the
      // ids of the clients of Google, and the credential is the ID token of
      // the Google account; a closed sheet returns null, the errors with
      // which Google refuses an app that is not set up for it fail with
      // notConfigured, and any other error with unknown; on iOS, the app
      // asks its app delegate first and fails with notConfigured, without
      // asking the Google Sign-In SDK, where the SDK would stop the app; and
      // the app lists it on Android and iOS, with the logo of Google from
      // its assets. The mocks replace the platform implementation of the
      // package with Google for one account, and answer for the app
      // delegate of an iOS app that is set up, and the matrix sets them up
      // for the tests of every module of the app, such as the test of the
      // ways to sign in of the auth role. Its probe signs nobody in: on an
      // iOS device it checks that the app delegate answers, and that an app
      // with an iOS client of Google has its URL scheme.
      MatrixAppTest(
        '$googleSignIn/google_sign_in',
        appliesTo: _has(GoogleSignInModule.id),
        devDependencies: const ['google_sign_in_platform_interface'],
        mocks: const MatrixMocks(
          'test/google_sign_in_mocks.dart',
          'mockGoogleSignIn',
        ),
        startProbe: const MatrixStartProbe(
          'integration_test/google_sign_in/probe.dart',
          'probeGoogleSignIn',
        ),
      ),
      // The way to sign in with Apple of the module, on the real
      // sign_in_with_apple package: on iOS, the request has the SHA-256
      // hash of a new raw nonce, and the credential is the ID token of
      // Apple with that raw nonce, the authorization code of the request
      // and the name, which only the first sign-in has; a closed sheet
      // returns null, the unknown error of an app without the capability
      // fails with notConfigured, and any other error with unknown; on
      // another platform it fails with notConfigured without asking Apple;
      // and the app lists it on iOS only, with an icon in the colour of the
      // label. The mocks answer the method channel of the package as Apple
      // does on iOS, for one user and with the nonce of the request in the
      // ID token, and the matrix sets them up for the tests of every module
      // of the app, such as the test of the ways to sign in of the auth
      // role. The test has no probe for the start check: nobody can sign in
      // on a device.
      MatrixAppTest(
        '$appleSignIn/apple_sign_in',
        appliesTo: _has(AppleSignInModule.id),
        mocks: const MatrixMocks(
          'test/apple_sign_in_mocks.dart',
          'mockSignInWithApple',
        ),
      ),
      // The push service of the module on Firebase Cloud Messaging: what
      // each of its calls sends to Firebase, on Android and on iOS, such as
      // the presentation options of iOS, which let a notification show in
      // the foreground, and never a request for the permission to show
      // notifications; the address, which is the registration token, and
      // none where Firebase has none or fails; and a message in the
      // foreground, a tap, a new token and the message whose tap launched
      // the app, with the data of a message as texts, through the service
      // and through appPush. The tests use the service of the module, and
      // leave what every provider of the push role does to the test of the
      // role. The mocks are a device in memory with a registration token
      // that stays the same, and the matrix sets them up for the tests of
      // every module of the app, since the start-up of the app starts the
      // push messages. Its probe compares, on a device, the address of the
      // app with the token that the Firebase SDK has there, and then asks
      // the script of CI that started the app for a push message to that
      // address, the answer firebase_messaging, which CI gives the app with
      // Firebase on Android.
      MatrixAppTest(
        '$messaging/firebase_messaging',
        appliesTo: _has(FirebaseMessagingModule.id),
        mocks: const MatrixMocks(
          'test/firebase_messaging_mocks.dart',
          'mockFirebaseMessaging',
        ),
        startProbe: const MatrixStartProbe(
          'integration_test/firebase_messaging/probe.dart',
          'probeFirebaseMessaging',
          answer: 'firebase_messaging',
        ),
      ),
      // The purchases service of the module on RevenueCat: the key of .env
      // that a build takes, the key of the Test Store only in a debug build,
      // and no call of RevenueCat without a key or before RevenueCat is
      // configured; what each call sends to RevenueCat, on Android and on
      // iOS, and the reason that each code of RevenueCat gets, also a code
      // that is no number, and a cancel, which is no failure; the plans from
      // the current offering, with the intro offers that the user may take,
      // and the access from the entitlement premium; and a grant of the
      // backend, which reaches appPurchases once the cache of the customer
      // info is emptied. The tests use the service of the module, and leave
      // what every provider of the purchases role does to the tests of the
      // role. The mocks are RevenueCat, its backend and the store account of
      // a device in memory, which the matrix sets up for the tests of every
      // module of the app, since the start-up of the app starts the
      // purchases, and the matrix writes the keys of the tests into .env for
      // the platforms, with that of the Test Store empty, so that the
      // service is configured in every test of the app (see
      // _revenueCatKeysOf). Its probe compares, on a device, the access and
      // the plans of the app with what the RevenueCat SDK gives there, and
      // then asks the script of CI that started the app for premium access,
      // the answer revenuecat, which CI grants in the RevenueCat project of
      // CI to the apps that it starts without external services.
      MatrixAppTest(
        '$revenueCat/revenuecat',
        appliesTo: _has(RevenueCatModule.id),
        envValues: _revenueCatKeysOf,
        mocks: const MatrixMocks(
          'test/revenuecat_mocks.dart',
          'mockRevenueCat',
        ),
        startProbe: const MatrixStartProbe(
          'integration_test/revenuecat/probe.dart',
          'probeRevenueCat',
          answer: 'revenuecat',
        ),
      ),
      // The onboarding of the module: on its first launch, the app shows
      // it in place of the screen that it starts on (see
      // _startScreenFileOf), and the button of its last page or Skip saves
      // that it is finished and shows that screen; an app that finds it
      // finished goes straight there. The onboarding has its texts in each
      // language of the app, as the device asks for it (see
      // _onboardingTextsFileOf). The router
      // leaves the onboarding, whichever module provides it, as the router
      // role says of the guards of the routes: a test of the router role
      // too. The mocks finish the onboarding before the app starts, in
      // memory, and the matrix sets them up for the tests of every module
      // of the app, which expect the screens that the guard of the
      // onboarding would keep them from. Its probe goes through the
      // onboarding on a device, where a first launch finds nothing saved,
      // unless the onboarding is finished there. The test comes before the
      // walk of the routes in this list, whose probe then goes through the
      // routes of an app past its onboarding. For the route of the
      // onboarding, whose flow is over by then, the walk expects the screen
      // that the app starts on, or the target of a guard that does not
      // allow there. So on a device the start check leaves the app with the
      // onboarding finished.
      MatrixAppTest(
        '$onboarding/onboarding',
        appliesTo: _has(OnboardingModule.id),
        generatedFiles: (app, packageName) => {
          ..._startScreenFileOf(app, packageName),
          ..._onboardingTextsFileOf(app),
        },
        roles: {routerRole},
        mocks: const MatrixMocks(
          'test/onboarding_mocks.dart',
          'finishOnboarding',
        ),
        startProbe: const MatrixStartProbe(
          'integration_test/onboarding/probe.dart',
          'probeOnboarding',
        ),
      ),
      // The answers to the questions of the onboarding in the apps with the
      // module and the analytics role, whichever modules provide the role: the
      // module only feeds the role, so no app of the matrix but those with
      // every module has both. The answer that the user chooses is a user
      // property, at once and as the next launch starts, and each time the user
      // finishes the onboarding, the app logs the answer as an event, once, and
      // before the screen that the app shows next (see _startScreenOf), whose
      // name the event does not have. The test reads what the app sends to its
      // platform side, and asks for one provider that sends it there; that each
      // provider gets what a module gives the role is for the tests of the role
      // to check, so this one names no role. It uses the helpers of the test of
      // the onboarding, which every app with the module has. It has no probe
      // for the start check: an event of a device would reach the analytics of
      // the project of CI.
      MatrixAppTest(
        '$onboarding/onboarding_analytics',
        appliesTo: (app) =>
            _has(OnboardingModule.id)(app) &&
            app.hook!.presentRoles.contains(analyticsRole),
        values: (app) => {'start_screen': _startScreenOf(app)},
      ),
      // The settings screen of the module. Its title is in the language of
      // the app: the test goes through the languages of the app that the
      // module has its title in, which the matrix writes from the
      // localization role of the app, English alone for an app without the
      // role. In each of them, a screen reader reads the entries in the
      // order of the screen. Below the title it shows the entries of the
      // app in one group, also on iOS, where an entry may not show, or,
      // while it has none to show, a note for its developer with the path
      // of the file of the screen, which a tap copies. And it has a back
      // button only on top of another screen, where the button leads back.
      // For these, the matrix writes how many entries the screen shows and
      // whether it is a destination of the main navigation, where code
      // cannot push it (see _settingsOfAppOf).
      MatrixAppTest(
        '$settings/settings',
        appliesTo: _has(SettingsModule.id),
        generatedFiles: (app, packageName) => {
          ..._settingsLanguagesOf(app, packageName),
          ..._settingsOfAppOf(app, packageName),
        },
      ),
      // The preferences of the module reach shared_preferences, and read
      // what it has when they are opened, lists in the form that each
      // platform returns them in. The mocks keep the platform side of the
      // package in memory, and the matrix sets them up for the tests of
      // every module of the app, since the start-up of the app opens the
      // preferences. Its probe opens the preferences again on a device,
      // where the platform side is the real one, and reads back what it
      // saved.
      MatrixAppTest(
        '$sharedPreferences/shared_preferences',
        appliesTo: _has(SharedPreferencesModule.id),
        devDependencies: const ['shared_preferences_platform_interface'],
        mocks: const MatrixMocks(
          'test/shared_preferences_mocks.dart',
          'mockSharedPreferences',
        ),
        startProbe: const MatrixStartProbe(
          'integration_test/shared_preferences/probe.dart',
          'probeSharedPreferences',
        ),
      ),
      // The notifications service of the module on
      // flutter_local_notifications: what each of its calls sends to the
      // plugin, on Android and on iOS, such as the channel of the app with a
      // high importance, the cancel of the scheduled notification of an id
      // that is shown, and an inexact alarm at a time in UTC; a request that
      // shows the question of the system, or opens the settings of the
      // system where the system shows none; and the taps on a notification,
      // the one that launched the app included, with the data of the
      // notification. The tests use the service of the module, and leave
      // what every provider of the notifications role does to the test of
      // the role. The mocks are a device in memory on which the app may not
      // show notifications and has not asked, and the matrix sets them up
      // for the tests of every module of the app, since the start-up of the
      // app opens the notifications. Its probe checks, on an Android
      // device, the channel of the app that the service created.
      MatrixAppTest(
        '$localNotifications/local_notifications',
        appliesTo: _has(LocalNotificationsModule.id),
        mocks: const MatrixMocks(
          'test/local_notifications_mocks.dart',
          'mockLocalNotifications',
        ),
        startProbe: const MatrixStartProbe(
          'integration_test/local_notifications/probe.dart',
          'probeLocalNotifications',
        ),
      ),
      // The start screen of the module, a welcome to the developer of the
      // app, wherever the app starts: it names the app, greets by the time
      // of the day and lists the next steps with their paths, with its
      // texts in each language of the app (see _homeTextsFileOf); a tap on
      // a step copies its path and says so; its parts come in once, at
      // once in an app that asks for less motion; and it fits a small
      // phone with a large text size. The tests go to the route of the
      // module through the navigation of the router role, so they hold in
      // an app that starts on another screen too.
      MatrixAppTest(
        '$home/home',
        appliesTo: _has(HomeModule.id),
        generatedFiles: (app, packageName) => _homeTextsFileOf(app),
      ),
      // The screens of sign-in of the module, in each mode of the auth
      // role, which the app has as a constant: an app that asks for an
      // account shows the sign-in on its first launch in place of the
      // screen that it starts on (see _signInOfAppOf), and an app that
      // everyone may use shows it once code asks for it; a sign-up, a
      // sign-in and a sign-out go through the session of the app, and an
      // anonymous user keeps the id with the account; the forms show what
      // is wrong with an email address and a password, the text of each
      // failure of a call in each language of the app, and that a call is
      // on its way; a password reset tells where the message went; and the
      // screens fit a small phone with a large text size. The sign-in and
      // the sign-up have a button for each way to sign in of the app that
      // works on the platform, from appSignInMethods of the auth role, which
      // signs in through the session with the mocks of the module of the way
      // to sign in, spins while its call is on its way and shows its failure
      // below the buttons, on Android and on iOS. The screen of
      // the account signs out and deletes the account, which it asks about
      // first in a sheet, with texts of its own for a deletion that the
      // provider refused, and the entry of the settings screen leads to
      // it, through the sign-in for a user without an account. For them
      // the matrix writes the settings screen of the app, whether it is a
      // destination of the main navigation, and the entry that the module
      // gave it, from the settings screen role and the layout role (see
      // _signInOfAppOf). The screens only change the session: the router
      // shows them and leaves them, whichever module provides it, as the
      // router role says of the guards of the routes and of the routes that
      // ask for a condition, so this is a test of the router role too.
      // The mocks sign a test account up before the app starts, through
      // the session, and the matrix sets them up for the tests of every
      // module of the app, which expect the screens that the guards of the
      // sign-in would keep them from. The test has no probe for the start
      // check: nobody can sign in on a device, and the walk of the routes
      // shows the screens there.
      MatrixAppTest(
        '$signIn/sign_in',
        appliesTo: _has(SignInModule.id),
        generatedFiles: _signInOfAppOf,
        roles: {routerRole},
        mocks: const MatrixMocks(
          'test/sign_in_mocks.dart',
          'signUpTestAccount',
        ),
      ),
      // The paywall of the module, over the purchases of the app,
      // whichever module provides them: a request for the screen of the
      // subscription, whose route needs premium access, opens the paywall
      // over the page, a restore that finds nothing says so, the close
      // button drops the request, and once the user bought a plan with the
      // mocks of the provider, the router closes the paywall and shows the
      // screen of the subscription; the paywall that code pushes closes the
      // same way. Over a service of the test, the paywall shows grey cards
      // while the plans load, a card for each plan with its price and its
      // intro offer, the button, what the plan costs after its trial and
      // the terms of the selected plan, the text of each failure, a busy
      // button, plans that are not available with a note for the developer,
      // also after a restore there, the link to the address of .env and the
      // key that has none (see _paywallLinksOf); the
      // screen of the subscription tells the plan and when it renews or
      // ends, opens the page of the store and closes once the access ends;
      // the paywall fits a small phone with a large text size; and the looks
      // `compare` and `trial`, which the app of the test does not ask for,
      // show the table with two plans side by side and the steps of the free
      // trial, and fit that phone too. For them
      // the matrix writes the screen that the app starts on, the settings
      // screen of the app with the entry of the module, if the app has one,
      // whether that screen is a destination of the main navigation, and
      // the texts of the module in each language of the app (see
      // _paywallOfAppOf). The router shows the paywall and closes it,
      // whichever module provides it, as the router role says of the routes
      // that ask for a condition, so this is a test of the router role too.
      // The mocks buy the first plan of the offer before the app starts,
      // through the purchases of the app, and the matrix sets them up for
      // the tests of every module of the app, which expect the screens that
      // the guard of premium access would keep them from. The test has no
      // probe for the start check: the walk of the routes shows the paywall
      // on a device, where nothing is bought.
      MatrixAppTest(
        '$paywall/paywall',
        appliesTo: _has(PaywallModule.id),
        devDependencies: const ['url_launcher_platform_interface'],
        envValues: _paywallLinksOf,
        generatedFiles: _paywallOfAppOf,
        roles: {routerRole},
        mocks: const MatrixMocks('test/paywall_mocks.dart', 'grantPremium'),
      ),
      // The step of the paywall module in the onboarding, in the apps with
      // the module and the onboarding screen role, whichever module
      // provides it: the list of the steps of the app has the step once, a
      // new onboarding screen shows it while the user has no premium access,
      // in each language of the app, and its button shows the paywall over
      // the onboarding, as a page route with the name of the route of the
      // paywall, under which the listeners of the screen hear of it. The
      // close button and back close the paywall, and once the user bought a
      // plan with the mocks of the provider of purchases, the step closes
      // the paywall itself, since the router does not know its route; each
      // time the onboarding goes on, and the page below it stays. Then a new
      // onboarding screen leaves the step out. For it the matrix writes the
      // onboarding screen of the app (see _paywallStepOf), and the texts of
      // the step among those of the test of the paywall, whose helpers it
      // uses and which runs in every app that this test runs in. The
      // onboarding shows the step and goes on, and the router leaves the
      // routes without a page over its pages as they are while the guard of
      // premium access notifies, whichever modules provide the two roles, so
      // this is a test of both roles too. It has no probe for the start
      // check: nothing is bought on a device.
      MatrixAppTest(
        '$paywall/paywall_step',
        appliesTo: (app) =>
            app.modules.contains(PaywallModule.id) &&
            app.hook!.presentRoles.contains(onboardingScreenRole),
        generatedFiles: _paywallStepOf,
        roles: {routerRole, onboardingScreenRole},
      ),
      // The look of the paywall that remote config asks for, in the apps with
      // the module and the remote config role, whichever module provides it:
      // with a service of remote config and one of purchases of the test,
      // the paywall has the look of each value of the parameter of the
      // module, and `cards` for a value that is no look and for a trial that
      // no plan has; it reads the value once, when its first plans arrive, so
      // one that the backend publishes while they load, or before they load
      // again after a failure, counts, and a later one is for the next
      // paywall. It tells the analytics the look that was asked for and the
      // one that the user sees, also in an app without them. It uses the
      // helpers, the texts and the mocks of the test of the paywall, which
      // runs in every app that this test runs in. It has no probe for the
      // start check: the backend of the apps of the checks asks for no look,
      // and the walk of the routes shows the paywall on a device.
      MatrixAppTest(
        '$paywall/paywall_look',
        appliesTo: (app) =>
            app.modules.contains(PaywallModule.id) &&
            app.hook!.presentRoles.contains(remoteConfigRole),
        roles: {remoteConfigRole},
      ),
      // What the paywall tells of its look and of a purchase, in the apps
      // with the module and the analytics role, whichever modules provide the
      // role: the module only feeds the role, so no app of the matrix but
      // those with every module has both. Once the plans arrive, the app logs
      // one event, and once the user bought a plan another one, though the
      // router closes the paywall. The test reads what the app sends to its
      // platform side, and asks for one provider that sends it there; that
      // each provider gets what a module gives the role is for the tests of
      // the role to check, so this one names no role. It uses the helpers,
      // the texts and the mocks of the test of the paywall, which checks the
      // events themselves in every app with the module. It has no probe for
      // the start check: an event of a device would reach the analytics of
      // the project of CI.
      MatrixAppTest(
        '$paywall/paywall_analytics',
        appliesTo: (app) =>
            app.modules.contains(PaywallModule.id) &&
            app.hook!.presentRoles.contains(analyticsRole),
      ),
      // The reviews of the module on in_app_review: what each call of its
      // service sends to the platform side of in_app_review and of
      // url_launcher, on Android and on iOS, such as a request for the
      // dialog, a refusal of the platform, which the service lets through,
      // and the page of the store, which it opens with url_launcher outside
      // the app; the version of the app; and appReview over the service of
      // the module, which asks the platform only where the code of the app
      // calls it, saves the request, and asks again after a refusal. The
      // tests use the service of the module, and leave what every provider
      // of the review role does to the tests of the role; the matrix fills
      // in the keys of the role.
      // The mocks are a device with the store of its platform, whose dialog
      // shows nothing, on which a page of the store opens and the version of
      // the app is 1.0.0, and the matrix sets them up for the tests of every
      // module of the app, since the start-up of the app starts the reviews.
      // The test has no probe: the probe of the review role reaches the
      // platform side of the provider on a device.
      MatrixAppTest(
        '$inAppReview/in_app_review',
        appliesTo: _has(InAppReviewModule.id),
        devDependencies: const ['url_launcher_platform_interface'],
        values: _reviewValuesOf,
        mocks: const MatrixMocks(
          'test/in_app_review_mocks.dart',
          'mockInAppReview',
        ),
      ),
      // The mail of the module on url_launcher, package_info_plus and
      // device_info_plus, what reaches the developer, which is a duty of
      // the provider of the feedback role: on Android and on iOS, in each
      // language of the app, one new mail outside the app to the address of
      // .env, without asking the device first whether it can, with %20 for a
      // space and never +, the subject and the body in the language of the
      // app, and the app and the device in the body; a device or a version
      // that the platform does not give leaves its part out, and the mail
      // still opens. Where no mail app opens it, a sheet on the root of the
      // app shows the address and copies it, and fits a small phone with a
      // large text size. For them the matrix writes the texts of the module
      // in each language of the app (see _emailFeedbackOfAppOf), and gives
      // the key of the module an address in .env (see
      // _emailFeedbackAddressOf), so the provider has what it needs in the
      // tests of every app. The tests use the service of the module, and
      // leave what every provider of the feedback role does to the tests of
      // the role. The mocks are a device with a mail app, which opens every
      // mail and says no when it is asked whether it can, the version 1.0.0
      // of the app and a device of each platform, and the matrix sets them
      // up for the tests of every module of the app, since the tests of the
      // role open a mail through the provider. Its probe sees on a device
      // that the mail tells the version and the device that the platform
      // gives, also in a release build, and that the app offers the way to
      // write exactly with an address.
      MatrixAppTest(
        '$emailFeedback/email_feedback',
        appliesTo: _has(EmailFeedbackModule.id),
        devDependencies: const ['url_launcher_platform_interface'],
        envValues: _emailFeedbackAddressOf,
        generatedFiles: _emailFeedbackOfAppOf,
        mocks: const MatrixMocks(
          'test/email_feedback_mocks.dart',
          'mockEmailFeedback',
        ),
        startProbe: const MatrixStartProbe(
          'integration_test/email_feedback/probe.dart',
          'probeEmailFeedback',
        ),
      ),
      // The services of the apps whose modules register some in the DI
      // container, whichever module provides it.
      await diRoleAppTest(),
      // The events of the apps with the events role, whichever module
      // provides it.
      await eventsRoleAppTest(),
      // The preferences of the apps with the preferences role, whichever
      // module provides it.
      await preferencesRoleAppTest(),
      // The values of the apps with the env role whose modules give it
      // keys, whichever module provides it: each getter of AppEnv returns
      // the value that .env gives its key, and null for a key that .env
      // leaves empty. The values are those that the tests of the modules of
      // the app give their keys, such as those of the test of revenuecat.
      await envRoleAppTest(),
      // The sign-in of the apps with the auth role, whichever module
      // provides it, in the mode that the role chose for each: the service
      // of the provider keeps its contract, and the session of the app
      // does what the mode says.
      await authRoleAppTest(),
      // The ways to sign in of the apps whose modules give the auth role
      // one, whichever modules provide the role and the ways to sign in:
      // the service takes the credentials of identities of each issuer of
      // the app as the role says, and the session signs in with the
      // credential that the function of each way to sign in returns, under
      // the mocks of its module, in each mode of the role.
      await authMethodsAppTest(),
      // The notifications of the apps with the notifications role,
      // whichever module provides it: the permission follows what the
      // service says and what the app asked, a request asks once, the taps
      // of the app and of an owner go apart, a scheduled notification is
      // listed until it is cancelled or shown, and the next start keeps
      // what was scheduled and the permission.
      await notificationsRoleAppTest(),
      // The entry of the notifications on the settings screen of the apps
      // with the notifications role and the settings screen role, whichever
      // modules provide them: it shows whether the app may show
      // notifications in the language of the app, a tap asks while the app
      // has not asked and opens the settings of the system after that, and
      // the entry follows what the user changed there.
      await notificationsSettingAppTest(),
      // The step of the onboarding that asks for the permission to show
      // notifications, in the apps with the notifications role and the
      // onboarding screen role, whichever modules provide them: the
      // onboarding shows it only while the app has not asked, and its action
      // asks.
      await notificationsStepAppTest(),
      // The push messages of the apps with the push role, whichever module
      // provides it: the app follows the address of the service, shows a
      // message in the foreground where the platform does not, gives each
      // tap once, and the next start has the same address.
      await pushRoleAppTest(),
      // The address of the device that follows the session, in the apps
      // with the push role and the auth role, whichever modules provide
      // them, in each mode of the auth role.
      await pushSessionAppTest(),
      // The purchases of the apps with the purchases role, whichever module
      // provides it: appPurchases over a scripted service and over the
      // service of the provider, the purchases of each user apart, and the
      // next start with what a user bought.
      await purchasesRoleAppTest(),
      // The purchases of the users of the session, in the apps with the
      // purchases role and the auth role, whichever modules provide them,
      // in each mode of the auth role.
      await purchasesSessionAppTest(),
      // The purchases of the user of the device at the next start, in the
      // apps with the purchases role and without the auth role.
      await purchasesDeviceAppTest(),
      // The entry that restores purchases on the settings screen of the
      // apps with the purchases role and the settings screen role,
      // whichever modules provide them: a tap restores once and shows what
      // the restore found in the language of the app, and the entry takes
      // no second tap while a restore is on its way.
      await purchasesSettingAppTest(),
      // The routes of the apps with a router, whichever module provides
      // it: the test starts the app and goes to each location that needs
      // no values.
      await routerWalkAppTest(),
      // The settings screen of the apps with the settings screen role,
      // whichever module provides it: the route that the provider names
      // shows the screen, and the screen shows every entry that the
      // modules of the app give the role once, one below the other in the
      // order of the role, also for a screen reader, and also on iOS, where
      // it shows no entry whose function says that it does not show there.
      MatrixAppTest(
        '$cli/settings_screen_role',
        appliesTo: (app) => app.hook!.presentRoles.contains(settingsScreenRole),
        generatedFiles: _settingsOf,
        roles: {settingsScreenRole},
      ),
      // The theme mode of the apps with the theme role, whichever module
      // provides it: the root of the app takes the mode that is chosen, and
      // the screen below it gets the light or the dark theme of the
      // provider; a choice is saved under the key of the role; and the next
      // start has the mode that is saved. A test of the app entry role too,
      // whose provider builds the root.
      await themeRoleAppTest(),
      // The entry of the theme mode on the settings screen, in the apps
      // with the theme role and the settings screen role, whichever modules
      // provide them: the screen shows the entry, which shows the mode of
      // the app, also one that other code chose, and a tap on a mode
      // chooses it, also for a screen reader, which stops at each mode. On
      // a small phone with a large text size, its title keeps its words
      // whole.
      MatrixAppTest(
        '$cli/theme_setting',
        appliesTo: (app) => app.hook!.presentRoles
            .containsAll(const [themeRole, settingsScreenRole]),
        values: _themeValuesOf,
        generatedFiles: _themeSettingOf,
        roles: {themeRole},
      ),
      // The buttons of the themes of the module, on their own: a filled button
      // leaves room above and below its label, whatever the text size of the
      // device and the lines of the label, and one whose label has the room
      // keeps its height. Only the real Flutter tells the height of a button,
      // which the tests of the package run without.
      MatrixAppTest(
        '$materialTheme/material_theme',
        appliesTo: _has(MaterialThemeModule.id),
      ),
      // The languages and the texts of the apps with the localization
      // role, whichever module provides it: the root supports the languages
      // of the app, with a delegate of each kind for each of them, the app
      // and its texts follow the language that the user chose, and the
      // choice is saved and restored. Its probe goes through the languages
      // on a device.
      await localizationRoleAppTest(),
      // The flavor of a running app, whichever module provides the app
      // entry: a command without --flavor builds the default flavor of the
      // role, which only a run of the flutter tool shows. Its probe sees on
      // a device the flavor that the build asked for: the default flavor in
      // the debug start of CI, and the one for a release in its release
      // start. Only in the apps with every module, which run flutter test
      // for other tests already.
      await flavorsAppTest(among: (app) => app.everyModuleWith != null),
      // Less motion in the whole app for a user who asked the device for it,
      // whichever module provides the app entry: Reduce Motion of iOS, which
      // Flutter does not tell of where the code of the app asks, does as
      // "Remove animations" of Android, on every screen and over them, also
      // when it changes while the app runs. Only in the apps with every
      // module, which run flutter test for other tests already.
      await reducedMotionAppTest(among: (app) => app.everyModuleWith != null),
      // The setting of the language on the settings screen of the apps
      // with the localization role and the settings screen role, whichever
      // modules provide them: its sheet chooses a language of the app,
      // which the app is then in and remembers, or the languages of the
      // device.
      await languageSettingAppTest(),
      // The reviews of the apps with the review role, whichever module
      // provides it: when a review is due, the pages of the app in its
      // store, a launch that asks for nothing on its own, and a request
      // through the provider, which asks the store at once and shows nothing
      // around its dialog. Its probe reads on a device whether the store can
      // show its dialog and that the launch counted itself. It comes before
      // the test of the REST role, whose probe may take the longest.
      await reviewRoleAppTest(),
      // The entry that opens the page of the app in its store, on the
      // settings screen of the apps with the review role and the settings
      // screen role, whichever modules provide them: it shows its title in
      // the language of the app where the app has a store page, and a tap
      // opens the page for a review and never asks for the review dialog.
      await reviewSettingAppTest(),
      // The way through which the users of the apps with the feedback role
      // write to the developer, whichever module provides it: appFeedback
      // over a service of the test, and the service of the provider on the
      // device of its mocks, which has what the provider opens and says no
      // when it is asked whether it has it.
      await feedbackRoleAppTest(),
      // The entry "Write to us" on the settings screen of the apps with the
      // feedback role and the settings screen role, whichever modules
      // provide them: it shows its title in the language of the app, a tap
      // opens the way of the provider once, and the screen leaves it out
      // while the provider has not what it needs.
      await feedbackSettingAppTest(),
      // The ads of the apps with the ads role, whichever module provides it:
      // appAds over a scripted service, the service of the provider on a
      // first launch in the European Economic Area, the next start, the
      // banner, and the strip of the main navigation of an app that starts
      // in one. Its probe reads on a device that appAds tells what the
      // consent framework tells. It comes before the test of the REST role,
      // whose probe may take the longest.
      await adsRoleAppTest(),
      // A user with premium access sees no ads, in the apps with the ads role
      // and the purchases role, whichever modules provide them.
      await adsPremiumAppTest(),
      // The entry that opens the privacy options of the ads on the settings
      // screen of the apps with the ads role and the settings screen role,
      // whichever modules provide them: it shows while the privacy options
      // are required, in the language of the app, a tap opens them, and a
      // failure says so.
      await adsSettingAppTest(),
      // The ads of the module on google_mobile_ads: what each call of its
      // service sends to the platform side of google_mobile_ads and of UMP,
      // on Android and on iOS, such as the consent before the start of the
      // SDK, no ad before UMP allows ads, the large anchored adaptive banner
      // of its width, Google's test units unless the build has live ads, an
      // interstitial ad that shows once, and failures that answer no ad; and
      // what the module puts into the native files of the app, which only a
      // build reads: the sample App IDs, the delay of the app measurement,
      // the SKAdNetwork identifiers, the purpose of App Tracking
      // Transparency in each language of the app (see _admobOfAppOf), the
      // keep rule of R8 and the checks of a build for a store. The tests use
      // the service of the module, and leave what every provider of the ads
      // role does to the tests of the role, whose helpers they use. The mocks
      // are AdMob, its consent framework and a device of the European
      // Economic Area in memory, and the matrix sets them up for the tests of
      // every module of the app, since the start-up of the app starts the
      // ads, and the matrix writes ad units and a test device into .env (see
      // _admobValuesOf). Its probe waits on a device for the consent
      // framework to answer, and loads a test banner through the service of
      // the module once the framework allows ads, also in the release start,
      // where R8 shrank the app. It comes before that of the REST role,
      // whose worst case takes longest.
      MatrixAppTest(
        '$admob/admob',
        appliesTo: _has(AdMobModule.id),
        devDependencies: const ['xml'],
        envValues: _admobValuesOf,
        generatedFiles: _admobOfAppOf,
        mocks: const MatrixMocks('test/admob_mocks.dart', 'mockAdMob'),
        startProbe: const MatrixStartProbe(
          'integration_test/admob/probe.dart',
          'probeAdMob',
        ),
      ),
      // The bridges of the state manager of the apps whose modules and
      // roles give the state management role values that their controllers
      // keep, whichever modules provide the roles: each bridge has the value
      // of its controller, at the start and once the controller changed it.
      await stateManagementRoleAppTest(),
      // The values of remote config of the apps with the remote config role,
      // whichever module provides it: the parameters of the app read their
      // defaults until values are activated, the start waits at most a
      // second, an app with parameters follows the backend and one without
      // asks it nothing, and the device keeps what was activated.
      await remoteConfigRoleAppTest(),
      // The remote config service of the module on Firebase Remote Config:
      // what each of its calls sends to Firebase, on Android and on iOS, with
      // the timeout and the interval of a fetch of the role and the defaults
      // of the app; its values, which are those of the project and never a
      // default; a value that the project publishes while an app with
      // parameters runs, which becomes active through appRemoteConfig; and
      // what an earlier launch activated, which the next start finds without
      // the network. The tests use the service of the module, and leave what
      // every provider of the remote config role does to the test of the
      // role. The mocks are a device and a project in memory, which the
      // matrix sets up for the tests of every module of the app, since the
      // start-up of the app starts remote config. Its probe fetches on a
      // device through the service of the app, and then asks the script of
      // CI that started the app for a value published in Remote Config of
      // the Firebase project, the answer firebase_remote_config, which it
      // sees become active. The probe comes before that of the REST role,
      // whose worst case takes longest.
      MatrixAppTest(
        '$remoteConfig/firebase_remote_config',
        appliesTo: _has(FirebaseRemoteConfigModule.id),
        devDependencies: const ['firebase_remote_config_platform_interface'],
        mocks: const MatrixMocks(
          'test/firebase_remote_config_mocks.dart',
          'mockFirebaseRemoteConfig',
        ),
        startProbe: const MatrixStartProbe(
          'integration_test/firebase_remote_config/probe.dart',
          'probeFirebaseRemoteConfig',
          answer: 'firebase_remote_config',
        ),
      ),
      // The screen "Update required" of the module, in place of the app while
      // its version is below the lowest version that may run in remote
      // config: the defaults never show it, a lowest version above the
      // version of the app shows it at once in place of the screen that the
      // app starts on (see _updateRequiredOfAppOf), and one that the version
      // is not below, or that is no version, does not; the screen is hard
      // until "Update" opened the store page through the reviews of the app,
      // and then offers "Not now", which lets the user in for this launch;
      // another lowest version, and the next launch, show it again; and on
      // iOS without the App Store ID of the app it never shows. The screen
      // fits a small phone with a large text size, in each language of the
      // app. The router shows the screen and leaves it, whichever module
      // provides it, as the router role says of the guards of the routes:
      // a test of the router role too. The tests give remote config and the
      // reviews services of their own. The mocks give package_info_plus the
      // version 1.0.0 of the tests, and the matrix sets them up for the tests
      // of every module of the app, since the start-up of the app reads the
      // version; the backend of the mocks of every provider of remote config
      // has no value, so the app runs in the tests of the other modules. Its
      // probe only reads, in well under a second: the version that the app
      // read on a device, and whether the version may run, which must agree
      // with remote config and the reviews. It comes before that of the REST
      // role, whose worst case takes longest.
      MatrixAppTest(
        '$updateRequired/update_required',
        appliesTo: _has(UpdateRequiredModule.id),
        generatedFiles: _updateRequiredOfAppOf,
        roles: {routerRole},
        mocks: const MatrixMocks(
          'test/update_required_mocks.dart',
          'mockUpdateRequired',
        ),
        startProbe: const MatrixStartProbe(
          'integration_test/update_required/probe.dart',
          'probeUpdateRequired',
        ),
      ),
      // The requests of the apps with the REST role, whichever module provides
      // it: an address, the failures, the token, the repeats, the stops and
      // the log. Its probe sees on a device that the stack of the provider
      // works there, also over http:// and in a release build.
      await restRoleAppTest(),
      // The requests of the users of the session, in the apps with the REST
      // role and the auth role, whichever modules provide them.
      await restSessionAppTest(),
      // What only dio does: one exchange on a Dio, which keeps a connection
      // open for the next request, and what an error of Dio ends it with.
      MatrixAppTest(
        '$dio/dio',
        appliesTo: _has(DioModule.id),
      ),
      // The native projects of the apps with the app icon role, whichever
      // module provides it, once the step of the provider has run: an image
      // for each density and an adaptive icon on Android, and on iOS an icon
      // set for each name of the build configurations, whose icon for the
      // App Store has no alpha and the pixels of the source.
      MatrixAppTest(
        '$cli/app_icon_role',
        appliesTo: (app) => app.hook!.presentRoles.contains(appIconRole),
        devDependencies: const ['xml'],
        values: (_) => const {
          'image_file': AppIconRole.imageFile,
          'foreground_file': AppIconRole.foregroundFile,
          'android_manifest_file': AppEntryRole.androidManifestFile,
          'xcode_project_file': AppEntryRole.xcodeProjectFile,
        },
        roles: {appIconRole},
      ),
      // What the real flutter_launcher_icons leaves in the Xcode project,
      // with the script of the module: the setting that it damages is back,
      // and one icon has every build configuration. A later version of the
      // tool that damages another line fails here.
      MatrixAppTest(
        '$launcherIcons/launcher_icons',
        appliesTo: _has(LauncherIconsModule.id),
        values: (_) => const {
          'xcode_project_file': AppEntryRole.xcodeProjectFile,
        },
      ),
      // The splash screen of the apps with the splash role, whichever module
      // provides it: the step of the provider made it in the native projects
      // of the app, for each mode of the device, on Android below 12 and
      // from 12 on and on iOS.
      await splashRoleAppTest(),
      // What flutter_native_splash leaves in an app: the colours of the
      // module, and an Info.plist that it wrote anew and that still has the
      // keys of the app entry.
      MatrixAppTest(
        '$nativeSplash/native_splash',
        appliesTo: (app) => app.modules.contains(NativeSplashModule.id),
        devDependencies: const ['xml'],
        values: (app) => const {
          'light_background': splashLightBackground,
          'dark_background': splashDarkBackground,
          'info_plist': AppEntryRole.infoPlistFile,
          'android_manifest': AppEntryRole.androidManifestFile,
        },
      ),
    ],
    // Each provider of the router role gets a test of the listeners of the
    // screen, the fixture registry tests the rest of the role, and each
    // provider of the DI role, of the events role, of the preferences
    // role, of the env role, of the auth role, of the notifications role,
    // of the push role, of the purchases role, of the review role, of the
    // feedback role, of the ads role, of the REST role, of the remote config
    // role, of the settings screen role, of the theme role, of the
    // localization role, of the app icon role, of the splash role and of the
    // state management role gets the tests of its role. Each provider of the
    // app entry role gets the test of the theme role, which checks that its
    // root rebuilds.
    testedRoles: {
      routerRole,
      diRole,
      eventsRole,
      preferencesRole,
      envRole,
      authRole,
      notificationsRole,
      pushRole,
      purchasesRole,
      reviewRole,
      feedbackRole,
      adsRole,
      restRole,
      remoteConfigRole,
      settingsScreenRole,
      themeRole,
      appEntryRole,
      localizationRole,
      appIconRole,
      splashRole,
      stateManagementRole,
    },
  );
}

/// The test of the start check that the CLI keeps in its
/// `app_tests/start_screen`: what the check makes of the first screen of an
/// app (`problemsOfFirstScreen()` of `integration_test/start_screen.dart` of
/// its app test `start`, which every app has). The screen of a failed start,
/// `FailedStartApp` of the app entry role, which `main()` shows when
/// `bootstrap()` throws, is a problem with the first line of the error, and
/// no probe runs after it; a screen without a `WidgetsApp` and an
/// `ErrorWidget` are problems too.
///
/// A widget test that shows those screens itself, since the check runs on a
/// device, where no test framework sees it. It needs no module and starts
/// no app, so it runs in the apps whose only role is the app entry,
/// whichever module provides it, such as the app of `flutter_core` alone.
/// For the same reason the app of several providers of the fixture registry
/// leaves it out.
Future<MatrixAppTest> startScreenAppTest() async => MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/start_screen',
      appliesTo: (app) =>
          app.hook!.presentRoles.difference({appEntryRole}).isEmpty,
    );

/// The test of the splash role that the CLI keeps in its
/// `app_tests/splash_role`, for the apps with the role, whichever module
/// provides it: the two images of the role are in the app, and the step of
/// the provider made the screen in the native projects. Below Android 12, the
/// window background of the activity has an image in each mode and at each
/// version of the system. From Android 12 on, the theme of the activity names
/// a background and an icon of the splash screen of the system in each mode.
/// On iOS, the launch storyboard shows an image for the dark mode too, whose
/// files are larger than the image of one pixel of a new project and in the
/// ratio of their scales.
///
/// The test reads the files of the app as `smf create` left them. It follows
/// what the system follows and names no tool, so a provider without any
/// package gets it too. The paths come from the roles. It has no mocks and no
/// probe for the start check: nothing of the screen shows in Dart, and a
/// launch from a command hides the icon of the splash screen of Android 12.
/// The fixtures have no provider of the role: the real module shows the bug
/// that the test catches (`brokenProviders` of the fixture registry).
Future<MatrixAppTest> splashRoleAppTest() async => MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/splash_role',
      appliesTo: (app) => app.hook!.presentRoles.contains(splashRole),
      devDependencies: const ['xml'],
      values: (app) => const {
        'light_image': SplashRole.lightImageFile,
        'dark_image': SplashRole.darkImageFile,
        'android_manifest': AppEntryRole.androidManifestFile,
        'info_plist': AppEntryRole.infoPlistFile,
      },
      roles: {splashRole},
    );

/// The test of the events role that the CLI keeps in its
/// `app_tests/events_role`, for the apps with the role, whichever module
/// provides it, that [among] accepts, or all of them: once the start-up of
/// the app ran, every listener of a type gets each event of that type once,
/// in the order the events were fired; a listener of another type gets none
/// of them, and no error; an event fired before the stream of `on<T>()` is
/// listened to is not in it, even after `on<T>()` returned the stream; and a
/// cancelled subscription gets no more events.
///
/// The test knows only the role and fires events of its own through
/// `createCommunicationService()` of the role. The matrix of the fixtures
/// runs it too, only in the apps with every module, which run other tests
/// already.
Future<MatrixAppTest> eventsRoleAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/events_role',
      appliesTo: (app) =>
          app.hook!.presentRoles.contains(eventsRole) &&
          (among?.call(app) ?? true),
      roles: {eventsRole},
    );

/// The test of the preferences role that the CLI keeps in its
/// `app_tests/preferences_role`, for the apps with the role, whichever
/// module provides it, that [among] accepts, or all of them: once the
/// start-up of the app opened the preferences, a value of each type is read
/// back as it was saved, and as `null` by the reads of the other types,
/// which do not throw; a key that was removed has no value; a write
/// replaces what its key had, a value of another type too; the preferences
/// keep a copy of a list that they are given, and a read returns a copy of
/// it; and the next start, `initPreferences()` again, reads what was saved
/// and nothing that was removed.
///
/// The test knows only the role, and writes keys of its own. Its probe,
/// `probePreferences()` of `integration_test/preferences_role/probe.dart`,
/// runs the checks of one run on a device for the start check, where the
/// platform side of the provider is the real one, and the test runs the
/// probe too. The matrix of the fixtures runs the test only in its apps
/// with every module, which run other tests already.
Future<MatrixAppTest> preferencesRoleAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/preferences_role',
      appliesTo: (app) =>
          app.hook!.presentRoles.contains(preferencesRole) &&
          (among?.call(app) ?? true),
      roles: {preferencesRole},
      startProbe: const MatrixStartProbe(
        'integration_test/preferences_role/probe.dart',
        'probePreferences',
      ),
    );

/// The test of the localization role that the CLI keeps in its
/// `app_tests/localization_role`, for the apps with the role, whichever
/// module provides it, that [among] accepts, or all of them: the root of
/// the app supports the languages of the app and no other, and has, for
/// each of them, a delegate of each kind of localizations that supports
/// it; once the user chose a language, the app is in it, and each text of
/// the app reads in it, or in English when it has no translation into it;
/// while the user chose none, the app and its texts are in the language
/// that the device prefers among those of the app; a choice is saved under
/// [LocalizationRole.localeKey], and removed when the app follows the
/// device again; and the next start, `initPreferences()` again, restores
/// the language that was saved.
///
/// The test knows only the role. The matrix writes the languages and the
/// texts of each app for it, from the data of its localization role, into
/// [languagesAndTextsFile], next to the probe of the test in
/// `integration_test/localization_role/probe.dart`, `probeLanguages()`. On
/// a device, for the start check, the probe checks the texts in the
/// language that it finds, goes through the first languages of the app, at
/// most [languagesProbeLimit], and puts back the choice that it found. The
/// matrix of the fixtures runs the test only in its apps with every module,
/// which run other tests already.
Future<MatrixAppTest> localizationRoleAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/localization_role',
      appliesTo: (app) =>
          app.hook!.presentRoles.contains(localizationRole) &&
          (among?.call(app) ?? true),
      generatedFiles: _languagesAndTextsOf,
      roles: {localizationRole},
      startProbe: const MatrixStartProbe(
        'integration_test/localization_role/probe.dart',
        'probeLanguages',
      ),
    );

/// The path in an app of the languages and the texts of the app, which the
/// matrix writes for the test of the localization role: `appLanguages`, the
/// codes of the languages that the role chose, in their order;
/// `probedLanguages`, the first of them, at most [languagesProbeLimit],
/// which the probe of the role goes through on a device;
/// `savedLanguageKey`, the key of the role in the preferences of the app
/// ([LocalizationRole.localeKey]); and `appTextChecks`, the texts of the
/// app in the order of the role ([LocalizationRole.textsIn]), each with its
/// name, such as `text title of the module settings`, a function that reads
/// it through `context.l10n` of the role, and what it reads in each
/// language of the app: its translation, or its English text.
const languagesAndTextsFile = 'integration_test/localization_role/texts.dart';

/// The most languages that the probe of the test of the localization role
/// goes through on a device, the first of the app: for each, the screen
/// settles once, and the probes of an app share a minute.
const languagesProbeLimit = 10;

/// The file at [languagesAndTextsFile] of [app], an app of the matrix with
/// the localization role, whose package is [packageName].
///
/// It imports the file of the texts of the role only in an app with texts,
/// where it reads them.
Map<String, String> _languagesAndTextsOf(MatrixApp app, String packageName) {
  final input = localizationRole.hookInput(app.hook!);
  final languages = localizationRole.localesIn(input);
  final checks = StringBuffer();
  for (final text in localizationRole.textsIn(input)) {
    checks
      ..writeln('  (')
      ..writeln('    name: ${SmfNames.dartString('$text')},')
      ..writeln('    read: (context) => context.l10n.${text.getter},')
      ..writeln('    expected: {');
    for (final language in languages) {
      final expected = text.text.textIn(language) ?? text.text.en;
      checks.writeln(
        "      '$language': ${SmfNames.dartString(expected)},",
      );
    }
    checks
      ..writeln('    },')
      ..writeln('  ),');
  }
  final texts = LocalizationRole.appTexts.importRef.resolveUri(packageName);
  final imports = [
    "import 'package:flutter/widgets.dart';",
    if (checks.isNotEmpty) "import '$texts';",
  ];
  String codesOf(Iterable<String> languages) =>
      [for (final language in languages) "'$language'"].join(', ');
  final key = SmfNames.dartString(LocalizationRole.localeKey);
  final list = checks.isEmpty
      ? 'const List<AppTextCheck> appTextChecks = [];'
      : 'final List<AppTextCheck> appTextChecks = [\n$checks];';
  return {
    languagesAndTextsFile: '''
// The languages and the texts of the app, and the key of the language that
// the user chose, which the matrix of SMF writes from the data of the
// localization role of the app for the tests of the role, in
// test/localization_role, and their probe.
${imports.join('\n')}

/// The codes of the languages of the app, in their order.
const List<String> appLanguages = [${codesOf(languages)}];

/// The codes of the languages that the probe of the role goes through on a
/// device: the first of the app, at most $languagesProbeLimit.
const List<String> probedLanguages = [${codesOf(languages.take(languagesProbeLimit))}];

/// The key of the preferences of the app under which the app saves the
/// language that the user chose, as the localization role has it.
const String savedLanguageKey = $key;

/// A text of the app: its name, a function that reads it at a context below
/// the root of the app, and what it reads in each language of the app, by
/// the code of the language.
typedef AppTextCheck = ({
  String name,
  String Function(BuildContext context) read,
  Map<String, String> expected,
});

/// The texts of the app, in the order of the localization role.
$list
''',
  };
}

/// The test of the setting of the language, the entry that the template of
/// the localization role gives the settings screen, which the CLI keeps in
/// its `app_tests/language_setting`, for the apps with the localization
/// role and the settings screen role, whichever modules provide them. On
/// the settings screen, the setting shows its title and, as the value of
/// its row, the choice of the user, the languages of the device while the
/// user chose none. A tap opens a sheet over the main navigation of the
/// app, with an option for the languages of the device and one for each
/// language of the app, by its name in that language, or its code, with
/// the chosen one selected and checked. The semantics of the app mark the
/// whole name of each language, in the sheet and in the row, with that
/// language, and nothing marks the option of the device with a language
/// other than that of the app. A tap on an option closes the sheet: the app
/// and the texts of the setting are in the language of the option, which
/// is saved under [LocalizationRole.localeKey], and the option of the
/// device removes what was saved. On a small phone with a large text size,
/// the choice is below the title of the setting, and the sheet scrolls; the
/// texts of the setting and of its sheet stay in their rows, in full, and
/// keep their words whole, in each language and with each choice. A second
/// file of the test starts the app on a device that prefers the last
/// language of the app: the app and the setting follow the device, the
/// setting names a choice of that same language that code makes, the next
/// start restores the language that was saved, and the sheet has no option
/// but those of the app and of the device.
///
/// The test knows only the two roles. The matrix writes the widget of the
/// entry for it into [languageSettingFile], from the entries of the
/// settings screen role of the app, with the labels of the languages of the
/// app and the texts of the setting in each of them, from the localization
/// role. It opens the settings screen with the helper of the tests of the
/// settings screen role that the CLI keeps, which every app with the
/// settings screen role has too.
Future<MatrixAppTest> languageSettingAppTest() async => MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/language_setting',
      appliesTo: (app) => app.hook!.presentRoles
          .containsAll({localizationRole, settingsScreenRole}),
      generatedFiles: _languageSettingOf,
      roles: {localizationRole},
    );

/// The path in an app of what the matrix writes for the test of the setting
/// of the language: `languageSetting`, the type of the widget of the entry
/// that the template of the localization role gives the settings screen
/// role; `savedLanguageKey`, the key of the role in the preferences of the
/// app ([LocalizationRole.localeKey]); `languageLabels`, what the setting
/// shows for each language of the app, by the code of the language, its
/// name in that language ([LocalizationRole.languageNames]) or its code;
/// and `settingTitles` and `deviceOptions`, the title of the setting and
/// its option of the languages of the device in each language of the app.
const languageSettingFile = 'test/language_setting/setting.dart';

/// The file at [languageSettingFile] of [app], an app of the matrix with
/// the localization role and the settings screen role, whose package is
/// [packageName].
///
/// It imports the file of the entry with the prefix `entry`. The entry is
/// the one of the settings screen role whose widget is in
/// [LocalizationRole.languageSettingFile]. Throws a [StateError] if the
/// role has no such entry, which the template of the localization role
/// gives it in every app with both roles.
Map<String, String> _languageSettingOf(MatrixApp app, String packageName) {
  final languages =
      localizationRole.localesIn(localizationRole.hookInput(app.hook!));
  final entries = [
    for (final entry in settingsScreenRole
        .entriesIn(settingsScreenRole.hookInput(app.hook!)))
      if (entry.file == LocalizationRole.languageSettingFile) entry,
  ];
  if (entries.length != 1) {
    throw StateError(
      'The settings screen of ${app.name} has ${entries.length} entries in '
      '${LocalizationRole.languageSettingFile}, the file of the setting of '
      'the language, rather than one.',
    );
  }
  final widget = entries.single.widget;
  String byLanguage(String Function(String language) text) => [
        for (final language in languages)
          "  '$language': ${SmfNames.dartString(text(language))},\n",
      ].join();
  String Function(String language) textOf(LocalizedText text) =>
      (language) => text.textIn(language) ?? text.en;
  final key = SmfNames.dartString(LocalizationRole.localeKey);
  final labels = byLanguage(
    (language) => LocalizationRole.languageNames[language] ?? language,
  );
  final titles = byLanguage(textOf(LocalizationRole.languageSettingTitle));
  final ofDevice = byLanguage(textOf(LocalizationRole.languageOfDevice));
  return {
    languageSettingFile: '''
// The setting of the language of the app, which the matrix of SMF writes
// from the data of the settings screen role and of the localization role
// of the app for the test of the setting, language_setting_test.dart.
import '${widget.import!.resolveUri(packageName)}' as entry;

/// The type of the widget of the setting, an entry of the settings screen.
const Type languageSetting = ${widget.codeWith('entry')};

/// The key of the preferences of the app under which the app saves the
/// language that the user chose, as the localization role has it.
const String savedLanguageKey = $key;

/// What the setting shows for each language of the app, by the code of the
/// language: its name in that language, or its code.
const Map<String, String> languageLabels = {
$labels};

/// The title of the setting in each language of the app, by the code of
/// the language.
const Map<String, String> settingTitles = {
$titles};

/// The option of the setting with which the app follows the languages of
/// the device, in each language of the app, by the code of the language.
const Map<String, String> deviceOptions = {
$ofDevice};
''',
  };
}

/// The test of the auth role that the CLI keeps in its
/// `app_tests/auth_role`, for the apps with the role, whichever module
/// provides it, in each mode of the role. Each of its five files runs the
/// start-up of the app once, with `bootstrap()`:
/// - the service of the provider keeps the contract of `AuthService`, the
///   same in every mode. When a call completes, the user of the service is
///   its result; signing up creates an account, whose user has the same id
///   each time; a wrong password and an address without an account fail
///   alike; a call that fails leaves whoever is signed in; the user of a
///   call replaces the user who was signed in; each anonymous user has an
///   id of its own, and keeps it with an account; deleting removes the
///   account; a call for the user who is signed in fails when nobody is;
///   and the stream of the changes tells every listener of each change,
///   once the user has changed;
/// - the session of the app does what the mode of the app says: the app is
///   in the mode that the role chose, and without an account nobody uses it
///   in the modes `required` and `guest`, and an anonymous user in the mode
///   `anonymous`, who keeps the id with an account. The session follows a
///   change that none of its calls made, and only an app in the mode
///   `anonymous` signs a user in when the user comes back to it;
/// - the next start, `initAuth()` again, has the user of the device as soon
///   as it is over, after a sign-up, a sign-in and a link, and so has a
///   session of the test that never had a user; a start that finds nobody
///   has nobody, and in the mode `anonymous` a new anonymous user, also
///   after a deletion; and the account of a user whom a start found can be
///   deleted, at the latest once the user has signed in again;
/// - an account that is signed up before the app starts is signed in when
///   the start-up is over, as the mocks of a module with a guard that asks
///   for an account rely on;
/// - the token of the user: nobody has none, the user of an account and an
///   anonymous user each have one, a forced refresh gives another one with
///   the same user, and a read tells nobody of a change. The session gives
///   the token of its user, refreshes a token that a server refused once for
///   all the reads at the same time and for those that come later, and the
///   next start has a token for the user of the device.
///
/// The test knows only the role. The matrix fills in the mode of each app,
/// which the test expects the app to be in: the choice of the role
/// ([AuthRole.modeIn]), which an app that got no value of
/// [AuthRole.modeOption] has too. So the same files hold in an app of every
/// mode, and the test applies to every app with the role. No file expects
/// anything of who is signed in right after the start-up, since the mocks
/// of a module of the app may have signed a user up before it: each test
/// signs out first and uses email addresses of its own. It has no probe for
/// the start check: nobody can sign in on a device.
Future<MatrixAppTest> authRoleAppTest() async => MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/auth_role',
      appliesTo: (app) => app.hook!.presentRoles.contains(authRole),
      values: (app) => {
        'auth_mode': authRole.modeIn(authRole.hookInput(app.hook!)).name,
      },
      roles: {authRole},
    );

/// The test of the ways to sign in of the auth role that the CLI keeps in
/// its `app_tests/auth_methods`, for the apps whose modules give the role a
/// way to sign in with an identity provider ([AuthRole.methodsIn]),
/// whichever modules provide the role and the ways to sign in, in each mode
/// of the role. Each of its two files runs the start-up of the app once,
/// with `bootstrap()`:
/// - the service of the provider keeps the contract of `AuthService` for
///   credentials, with each issuer of the ways to sign in of the app:
///   signing in with the credential of a new identity creates its user,
///   whom signing in with it again finds, in place of whoever is signed in;
///   `linkWith` gives the anonymous user who is signed in the identity with
///   the same id; `linkWith` of an identity that another user has fails
///   with `credentialInUse`, and `signInWith` takes the identical credential
///   then; for an identity whose email address has an account that signs
///   in with a password, `linkWith` fails with
///   `accountExistsWithOtherMethod`, and `signInWith` fails so too or signs
///   in to that account; a call for the user who is signed in fails when
///   nobody is; and `deleteAccount` with a fresh credential deletes the user
///   whom a start found on the device, and one of another user fails with
///   `invalidCredentials`;
/// - the session of the app signs in with the credential that the function
///   of each way to sign in returns, on a platform that the way to sign in
///   works on: an anonymous user gets the identity and keeps the id, a
///   later anonymous user and a sign-in without a user sign in to the
///   account of that identity, and once the next start found that account
///   on the device, `appSession.deleteAccount()` deletes it, for a way to
///   sign in with `revokesOnDeletion` with a credential that it asks the
///   way to sign in for again, after which the identity has another user.
///
/// The test knows only the role, and reads the ways to sign in of the app
/// from `appSignInMethods`, which the template of the role generates, so the
/// matrix writes no file for it. It builds test tokens of identities of its
/// own for each issuer: JSON Web Tokens without a signature, whose payload
/// has `iss`, `sub`, maybe `email`, and a `nonce` of its own, which is the
/// `rawNonce` of the credential. A credential of the issuer of a way to sign
/// in with `revokesOnDeletion` has an `authorizationCode` of its own too. A
/// token with a nonce may be taken once, so each call gets a credential of
/// its own, but for the sign-in with the identical object that `linkWith`
/// refused just before. The mocks of the module of a way to sign in issue
/// test tokens too, of one identity of their own and the same each time,
/// each with the nonce of its request: the raw nonce, or the SHA-256 hash
/// of that raw nonce for a way to sign in whose request has the hash, as
/// Sign in with Apple, and none for a request without a nonce, as that of
/// Google sign-in. A provider takes each form in the tests of an app,
/// whatever the issuer. It uses the helpers of the test of the auth role
/// ([authRoleAppTest]), which every app with the role has. It has no probe
/// for the start check: nobody can sign in on a device.
Future<MatrixAppTest> authMethodsAppTest() async => MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/auth_methods',
      appliesTo: (app) {
        final hook = app.hook!;
        return hook.presentRoles.contains(authRole) &&
            authRole.methodsIn(authRole.hookInput(hook)).isNotEmpty;
      },
      roles: {authRole},
    );

/// The test of the notifications role that the CLI keeps in its
/// `app_tests/notifications_role`, for the apps with the role, whichever
/// module provides it, that [among] accepts, or all of them:
/// - `appNotifications`, over a service of the test that scripts what a
///   provider answers: the permission follows what the service says, and
///   is denied once the app asked, which the preferences remember under
///   [NotificationsRole.askedKey]; a request asks the user only while the
///   app may not show notifications, once for two requests at once, and the
///   app saves that it asked only once the user answered; on a system
///   without a question, the request opens its settings, and the
///   app sees what the user did there once the user comes back; each tap
///   on a notification of the app reaches every listener of the taps, and
///   a tap on a notification of an owner reaches only that owner; and an
///   id that the app does not take, or a time that passed, never reaches
///   the service;
/// - `appNotifications` over the service of the provider: the app starts
///   as on a first launch, as the role asks of the mocks of a provider, and
///   `show()` and `schedule()` complete without the permission; one request
///   turns the notifications on, and `openSettings()` completes; a
///   scheduled notification is listed with what it has until it is
///   cancelled or a notification of its id is shown, and one scheduled with
///   its id takes its place; a notification of an owner, with a negative
///   id, keeps its data
///   and takes the place of no notification of the app; and the service
///   tells of the taps on a broadcast stream;
/// - the next start, `initNotifications()` again, keeps the notifications
///   that the app scheduled and the permission that the user gave, and
///   `initPreferences()` again the permission denied once the app asked.
///
/// The test knows only the role. The matrix fills in the key, which the
/// role publishes. Its probe, `probeNotifications()` of
/// `integration_test/notifications_role/probe.dart`, only reads, for the
/// start check on a device: the permission of the app agrees with the
/// service, the service lists the scheduled notifications, and the app has
/// no tap that launched it. The test runs the probe too.
Future<MatrixAppTest> notificationsRoleAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/notifications_role',
      appliesTo: (app) =>
          app.hook!.presentRoles.contains(notificationsRole) &&
          (among?.call(app) ?? true),
      values: _notificationsValuesOf,
      roles: {notificationsRole},
      startProbe: const MatrixStartProbe(
        'integration_test/notifications_role/probe.dart',
        'probeNotifications',
      ),
    );

/// The values of the files of the test of the notifications role, the same
/// in every app: `asked_key`, the key under which the app remembers that it
/// asked for the permission, as the role publishes it.
Map<String, String> _notificationsValuesOf(MatrixApp app) =>
    const {'asked_key': NotificationsRole.askedKey};

/// The test of the entry of the notifications on the settings screen, which
/// the template of the notifications role contributes, that the CLI keeps in
/// its `app_tests/notifications_setting`, for the apps with the
/// notifications role and the settings screen role, whichever modules
/// provide them:
/// - the settings screen shows the entry once, with its title and whether
///   the app may show notifications, Off or On, in each language of the
///   app; a tap on a first launch asks for the permission through the
///   provider, whose mocks grant it, and the entry shows On; and on a small
///   phone with a large text size, once the list of the screen scrolled to
///   the entry, the state is below the title, and the texts stay in the row
///   of the entry, in full, and keep their words whole, in each language;
/// - over a service of the test that scripts what a provider answers: a tap
///   asks the user while the app has not asked, once, and the entry shows
///   what the user answered; once the app asked, or while it may show
///   notifications, a tap opens the settings of the system and asks
///   nothing; and the entry follows what the user changed there once the
///   user comes back to the app.
///
/// The test knows only the two roles. The matrix writes the type of the
/// widget of the entry for it into [notificationsSettingFile], from the
/// entries of the settings screen role of the app, with the texts of the
/// entry in each language of the app, from the localization role. It opens
/// the settings screen with the helper of the tests of the settings screen
/// role, and takes the service of the test from the files of the test of the
/// notifications role, which runs in every app that this test runs in. It
/// has no probe for the start check: a tap would show the question of the
/// system on a device, and the walk of the routes goes to the settings
/// screen there.
Future<MatrixAppTest> notificationsSettingAppTest() async => MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/notifications_setting',
      appliesTo: (app) => app.hook!.presentRoles
          .containsAll({notificationsRole, settingsScreenRole}),
      generatedFiles: _notificationsSettingOf,
      roles: {notificationsRole},
    );

/// The path in an app of what the matrix writes for the test of the entry
/// of the notifications on the settings screen: `notificationsSetting`, the
/// type of the widget of the entry that the template of the notifications
/// role gives the settings screen role, and `settingTexts`, the texts of the
/// entry in each language of the app, by the code of the language: its
/// title ([NotificationsRole.settingTitle]) and what it shows while the app
/// may show notifications and while it may not
/// ([NotificationsRole.settingOn] and [NotificationsRole.settingOff]). The
/// languages are those of the localization role of the app
/// ([LocalizationRole.localesIn]), in its order, and English alone in an
/// app without the role, whose entry has the English texts.
const notificationsSettingFile = 'test/notifications_setting/setting.dart';

/// The file at [notificationsSettingFile] of [app], an app of the matrix
/// with the notifications role and the settings screen role, whose package
/// is [packageName].
///
/// It imports the file of the entry with the prefix `entry`. A text without
/// a translation into a language of the app is the English one there, as
/// the localization role says of the texts of an app. Throws a
/// [StateError] if the template of the notifications role gives the
/// settings screen no entry or more than one: the test taps one entry.
Map<String, String> _notificationsSettingOf(
  MatrixApp app,
  String packageName,
) {
  final hook = app.hook!;
  final entries = [
    for (final RoleData(:value, :origin)
        in settingsScreenRole.hookInput(hook).data)
      if (value is SettingsEntry &&
          origin == const RoleTemplateOrigin(notificationsRole))
        value,
  ];
  if (entries.length != 1) {
    throw StateError(
      'The template of the $notificationsRole gives the settings screen of '
      '${app.name} ${entries.length} entries, rather than the entry of the '
      'notifications alone.',
    );
  }
  final widget = entries.single.widget;
  final languages = hook.presentRoles.contains(localizationRole)
      ? localizationRole.localesIn(localizationRole.hookInput(hook))
      : const ['en'];
  String textOf(LocalizedText text, String language) =>
      SmfNames.dartString(text.textIn(language) ?? text.en);
  final texts = StringBuffer();
  for (final language in languages) {
    final fields = [
      'title: ${textOf(NotificationsRole.settingTitle, language)}',
      'on: ${textOf(NotificationsRole.settingOn, language)}',
      'off: ${textOf(NotificationsRole.settingOff, language)}',
    ];
    texts.writeln(
      '  ${SmfNames.dartString(language)}: (${fields.join(', ')}),',
    );
  }
  return {
    notificationsSettingFile: '''
// The entry of the notifications on the settings screen and its texts,
// which the matrix of SMF writes from the data of the settings screen role
// and of the localization role of the app for the tests of the entry, in
// test/notifications_setting.
import '${widget.import!.resolveUri(packageName)}' as entry;

/// The type of the widget of the entry of the notifications, an entry of the
/// settings screen.
const Type notificationsSetting = ${widget.codeWith('entry')};

/// The texts of the entry in one language: its title, and what it shows
/// while the app may show notifications and while it may not.
typedef SettingTexts = ({String title, String on, String off});

/// The texts of the entry by the code of each language of the app, the first
/// of which the app uses when the device asks for none of them. An app
/// without the localization role has the English texts alone.
const Map<String, SettingTexts> settingTexts = {
$texts};
''',
  };
}

/// The test of the step of the onboarding that asks for the permission to
/// show notifications, which the template of the notifications role gives
/// the onboarding screen role, that the CLI keeps in its
/// `app_tests/notifications_step`, for the apps with the notifications role
/// and the onboarding screen role, whichever modules provide them, that
/// [among] accepts, or all of them. Its file runs the start-up of the app
/// once, with `bootstrap()`:
/// - on a first launch, the condition of the step holds, so the onboarding
///   shows it, and its action asks for the permission through the provider,
///   whose mocks grant it; then the condition holds no more;
/// - over a service of the test that scripts what a provider answers: the
///   condition holds only while the app may not show notifications and has
///   not asked, and reads the permission without a call of the service; the
///   action makes one request and no other call, after a no and on a system
///   without a question, whose request opens its settings, and while the app
///   may show notifications it asks the user nothing; once the app asked,
///   whatever the user answered, the condition holds no more, also at the
///   next start;
/// - the list of the steps of the onboarding of the app has the step once,
///   with those two functions.
///
/// The page of the step is for the test of the onboarding screen role, which
/// checks how a provider of the onboarding shows any step. The test knows
/// only the two roles. The matrix writes the two functions of the step for
/// it into [notificationsStepFile], from the data of the onboarding screen
/// role of the app, and the test takes the service of the test from the
/// files of the test of the notifications role, which runs in every app
/// that this test runs in. It has no probe for the start check: the action
/// would show the question of the system on a device. The matrix of the
/// fixtures runs it only in its apps with every module, which run other
/// tests already.
Future<MatrixAppTest> notificationsStepAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/notifications_step',
      appliesTo: (app) =>
          app.hook!.presentRoles
              .containsAll({notificationsRole, onboardingScreenRole}) &&
          (among?.call(app) ?? true),
      generatedFiles: _notificationsStepOf,
      roles: {notificationsRole},
    );

/// The path in an app of what the matrix writes for the test of the step of
/// the onboarding that asks for the permission to show notifications:
/// `stepShows`, the function that says whether the onboarding shows the step
/// ([OnboardingStep.showIf]), and `stepAction`, the function that its button
/// calls ([OnboardingStep.run]), both of the step [NotificationsRole.stepName]
/// that the template of the notifications role gives the onboarding screen
/// role ([OnboardingScreenRole.stepsIn]).
const notificationsStepFile = 'test/notifications_step/step.dart';

/// The file at [notificationsStepFile] of [app], an app of the matrix with
/// the notifications role and the onboarding screen role, whose package is
/// [packageName].
///
/// It imports the file of each function of the step once, with a prefix of
/// its own, `step0`, `step1`, .... Throws a [StateError] unless the template
/// of the notifications role gives the onboarding one step
/// [NotificationsRole.stepName] with a condition, as it does in every app
/// with both roles.
Map<String, String> _notificationsStepOf(MatrixApp app, String packageName) {
  final steps = [
    for (final placed in onboardingScreenRole
        .stepsIn(onboardingScreenRole.hookInput(app.hook!)))
      if (placed.owner == const RoleTemplateOrigin(notificationsRole) &&
          placed.step.name == NotificationsRole.stepName)
        placed.step,
  ];
  if (steps.length != 1) {
    throw StateError(
      'The template of the $notificationsRole gives the onboarding of '
      '${app.name} ${steps.length} steps "${NotificationsRole.stepName}", '
      'rather than one.',
    );
  }
  final showIf = steps.single.showIf;
  if (showIf == null) {
    throw StateError(
      'The step "${NotificationsRole.stepName}" that the template of the '
      '$notificationsRole gives the onboarding of ${app.name} has no '
      'condition.',
    );
  }
  final prefixes = <String, String>{};
  String codeOf(FunctionRef function) => function.codeWith(
        prefixes.putIfAbsent(
          function.import.resolveUri(packageName),
          () => 'step${prefixes.length}',
        ),
      );
  final shows = codeOf(showIf);
  final action = codeOf(steps.single.run);
  final imports = [
    "import 'package:flutter/widgets.dart';",
    for (final MapEntry(key: uri, value: prefix) in prefixes.entries)
      "import '$uri' as $prefix;",
  ]..sort();
  return {
    notificationsStepFile: '''
// The functions of the step of the onboarding that asks for the permission
// to show notifications, which the matrix of SMF writes from the data of the
// onboarding screen role of the app for the test of the step,
// notifications_step_test.dart.
${imports.join('\n')}

/// Whether the onboarding shows the step: its condition, which the
/// onboarding asks each time it shows.
const bool Function() stepShows = $shows;

/// What the button of the step does: its action, which asks for the
/// permission, for the context of the onboarding screen.
const Future<void> Function(BuildContext context) stepAction = $action;
''',
  };
}

/// The test of the push role that the CLI keeps in its `app_tests/push_role`,
/// for the apps with the role, whichever module provides it, that [among]
/// accepts, or all of them:
/// - `appPush`, over a service of push messages of the test that scripts
///   what a provider answers: the address is `null` until the service gives
///   one, follows each address that the service tells of, the first one
///   after none too, and is asked for again when the user comes back while
///   the app has none; each message in the foreground reaches every
///   listener of the messages once; where the platform does not show a
///   message, the app shows each one with a title or a body as one
///   notification whose owner is the role, through a service of
///   notifications of the test, and a tap on it reaches `appPush.taps` and
///   not `appNotifications.taps`; where the platform shows it, the app
///   shows none, and the taps of the service reach `appPush.taps`; and the
///   message whose tap launched the app is the launch message, whether the
///   platform or the app showed it, and not among the taps;
/// - `appPush` over the service of the provider: the app gets the address
///   that the provider gives, which the mocks of a provider give the device
///   as the role asks, an app that the test launched has no launch message,
///   the service tells of the messages, the taps and the addresses on
///   broadcast streams, and the provider never asks for the permission to
///   show notifications through the notifications of the app, while a
///   request through its own SDK is for the tests of its module; the probe
///   reports an app with a launch message and an address that the service
///   does not give, and never the address;
/// - the next start, `initPush()` again, creates a service that has the
///   address that the device kept.
///
/// The test knows only the role, and the notifications role that it
/// requires. The matrix fills in the owner of the notifications that show
/// messages, the id of the role. Its probe, `probePush()` of
/// `integration_test/push_role/probe.dart`, only reads, for the start check
/// on a device: the app has no launch message, and once it has an address,
/// the service gives the same one. The test runs the probe too.
Future<MatrixAppTest> pushRoleAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/push_role',
      appliesTo: (app) =>
          app.hook!.presentRoles.contains(pushRole) &&
          (among?.call(app) ?? true),
      values: _pushValuesOf,
      roles: {pushRole},
      startProbe: const MatrixStartProbe(
        'integration_test/push_role/probe.dart',
        'probePush',
      ),
    );

/// The test of the address of the device with sign-in that the CLI keeps in
/// its `app_tests/push_session`, for the apps with the push role and the
/// auth role, whichever modules provide them, that [among] accepts, or all
/// of them, in each mode of the auth role: a sign-out gives the device a new
/// address, which a user who signs up after nobody keeps, a sign-in of
/// another account over the one signed in gives it a new one again, with no
/// address until it comes, and the next start keeps the address of the user
/// of the device.
///
/// It is a test of the push role, whose template makes `appPush` follow the
/// session of the app, and whose contract says what a reset of the address
/// does. It uses the helpers of the test of the push role
/// ([pushRoleAppTest]), which every such app among those that [among]
/// accepts has, and so the values of that test. It has no probe for the
/// start check: nobody can sign in on a device.
Future<MatrixAppTest> pushSessionAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/push_session',
      appliesTo: (app) =>
          app.hook!.presentRoles.containsAll(const [pushRole, authRole]) &&
          (among?.call(app) ?? true),
      roles: {pushRole},
    );

/// The values that the test of the revenuecat module gives the keys of the
/// module in .env, the same in every app: keys of the tests for the stores
/// of the platforms, which only the mocks take, and none for the Test
/// Store, which a debug build would take in their place.
Map<String, String?> _revenueCatKeysOf(MatrixApp app) => {
      RevenueCatModule.appleKey.name: 'appl_tests',
      RevenueCatModule.googleKey.name: 'goog_tests',
      RevenueCatModule.testKey.name: '',
    };

/// The values of the files of the tests of the sentry module and of the
/// posthog module, the same in every app: `default_flavor`, the flavor that
/// `flutter test` builds, which is the environment of the events of Sentry
/// and a property of every event of PostHog there.
Map<String, String> _defaultFlavorOf(MatrixApp app) =>
    {'default_flavor': AppEntryRole.defaultFlavor.name};

/// The value that the test of the sentry module gives its key in .env: a DSN
/// whose host is in the reserved domain `invalid`, which reaches no server, in
/// the apps with the DI role, such as the app of the module with a DI
/// container and the apps with every module, and none in the others, whose
/// tests check the app without Sentry.
Map<String, String?> _sentryDsnOf(MatrixApp app) => {
      SentryModule.dsnKey.name: app.hook!.presentRoles.contains(diRole)
          ? 'https://0123456789abcdef0123456789abcdef@o1.ingest.sentry.invalid/1'
          : '',
    };

/// The values of the files of the test of the push role, the same in every
/// app: `push_owner`, the owner of the notifications through which the app
/// shows a message, which is the id of the role.
Map<String, String> _pushValuesOf(MatrixApp app) => {'push_owner': pushRole.id};

/// The test of the purchases role that the CLI keeps in its
/// `app_tests/purchases_role`, for the apps with the role, whichever module
/// provides it, that [among] accepts, or all of them:
/// - `appPurchases`, over a service of purchases of the test that scripts
///   what a provider answers, and with a controller of its own: a call made
///   before the first start waits for it, and the start completes after it
///   and after the purchase that its completion makes; the start waits for
///   the access at most `startWait`, and a later access still becomes the
///   value; the controller asks again when the user comes back to the app,
///   and takes each change that the service tells of; a change of the user
///   waits for the purchase on its way, which belongs to the user who made
///   it; a provider without what it needs leaves the app without purchases,
///   prints its hint once and stops nothing; and a call fails only with a
///   `PurchasesFailure`, a cancel completes with `false`, and an answer that
///   gives no premium access fails with `notConfigured`;
/// - `appPurchases` over the service of the provider, with users of the
///   test: the offer has at least one plan, each with an id of its own, a
///   title, a price in a currency and periods of one unit or more; a fresh
///   user who buys a plan has premium access as the plan gives it, which the
///   listeners hear of once, with no other change right after it, and a
///   restore gives; a fresh user who restores gets what the device bought;
///   and the purchases of each user stay apart;
/// - the next start, `initPurchases()` again, gives a user the premium
///   access that the user bought.
///
/// The test knows only the role. It relies on the convention that the mocks
/// of every provider keep to, as the role says, and identifies a throwaway
/// user before its fresh users, so that none of them takes over what the
/// user of the device bought. Its probe, `probePurchases()` of
/// `integration_test/purchases_role/probe.dart`, only reads, for the start
/// check on a device: the access of the app is the one that the service of
/// the provider gives, and a provider that is not set up, or a store that
/// does not answer, is no problem while the app shows no premium access.
/// The test runs the probe too.
Future<MatrixAppTest> purchasesRoleAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/purchases_role',
      appliesTo: (app) =>
          app.hook!.presentRoles.contains(purchasesRole) &&
          (among?.call(app) ?? true),
      roles: {purchasesRole},
      startProbe: const MatrixStartProbe(
        'integration_test/purchases_role/probe.dart',
        'probePurchases',
      ),
    );

/// The test of the purchases of the users of the session that the CLI keeps
/// in its `app_tests/purchases_session`, for the apps with the purchases
/// role and the auth role, whichever modules provide them, that [among]
/// accepts, or all of them, in each mode of the auth role: a user without
/// an account who buys a plan keeps the premium access after a sign-up;
/// after a sign-out the next user of the device has none of the purchases
/// of the user who signed out, whose account has them again after a
/// sign-in; the user without an account keeps what it bought at the next
/// start; and a sign-in to an account that exists already leaves the
/// purchases with the user of the device, while the next user of the device
/// after that account signs out has none of them.
///
/// It is a test of the purchases role, whose template makes `appPurchases`
/// follow the session of the app, and whose contract says whose purchases
/// they are. It reads the mode of the app from `authMode` of the app, so
/// the matrix fills in nothing. It uses the helpers of the test of the
/// purchases role ([purchasesRoleAppTest]), which every such app among
/// those that [among] accepts has. It has no probe for the start check:
/// nobody can sign in on a device.
Future<MatrixAppTest> purchasesSessionAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/purchases_session',
      appliesTo: (app) =>
          app.hook!.presentRoles.containsAll(const [purchasesRole, authRole]) &&
          (among?.call(app) ?? true),
      roles: {purchasesRole},
    );

/// The test of the purchases of the user of the device that the CLI keeps in
/// its `app_tests/purchases_device`, for the apps with the purchases role and
/// without the auth role, whichever module provides the purchases: the next
/// start of the app, `initPurchases()` again, gives the user of the device
/// the premium access that it bought, which the device keeps with its user
/// from one launch to the next.
///
/// It is a test of the purchases role, for the apps whose purchases belong
/// to the user of the device alone; the test of the purchases of the users
/// of the session ([purchasesSessionAppTest]) checks the user of the device
/// in the apps with sign-in. It has helpers of its own, since the test of
/// the role need not run in its apps, and no probe for the start check: a
/// purchase would show the sheet of the store on a device.
Future<MatrixAppTest> purchasesDeviceAppTest() async => MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/purchases_device',
      appliesTo: (app) {
        final roles = app.hook!.presentRoles;
        return roles.contains(purchasesRole) && !roles.contains(authRole);
      },
      roles: {purchasesRole},
    );

/// The test of the review role that the CLI keeps in its
/// `app_tests/review_role`, for the apps with the role, whichever module
/// provides it, that [among] accepts, or all of them:
/// - controllers of the test over the preferences of the app, each with a
///   clock of its own and a service of the test that scripts what a
///   provider answers: no review is due before the third launch of the app,
///   nor before three days have passed since its first launch; the app asks
///   once a version, and not again within 14 days, also in a new version; a
///   request that the store does not take saves nothing, nor does one in an
///   unknown version; two calls at once make one request; a time that is
///   to come, after the clock of the device went back, counts as recent;
///   and the next launch counts one more launch and keeps the rest;
/// - the pages of the app in its store: on Android the Google Play page of
///   the id of the flavor for a release, also in the build of another
///   flavor, and on iOS the App Store page of an App Store ID of digits,
///   which `appReview` reads from `.env`, and none without one; opening a
///   page gives the service exactly that page;
/// - a launch of the app counts itself, and asks for no review on its own,
///   also a launch through `main()` on which a review is due, once its first
///   screen is shown: the app asks only where its code calls
///   `appReview.requestIfDue()`;
/// - `appReview.requestIfDue()` over the service of the provider, on a
///   launch on which a review is due, asks the store at once, and the app
///   saves the request once the store took it;
/// - the provider shows nothing of its own around the review dialog: no new
///   text and no new modal barrier, and neither does a request of
///   `appReview`.
///
/// The test knows only the role. It relies on the convention of the mocks of
/// every provider, which the role writes down: the store of the device can
/// show its dialog, a request completes at once and shows nothing, and the
/// version of the app is `1.0.0`. The matrix fills in the keys of the role
/// and what the ids of the flavors of the app entry add to the id of the
/// app, which the roles publish. Its probe, `probeReview()` of
/// `integration_test/review_role/probe.dart`, only reads, for the start
/// check on a device: the service of the provider tells within five seconds
/// whether the store can show its dialog, which it may not, and the launch
/// counted itself, with the time of the first launch, which is not to come,
/// and asked for no review on a first launch. The test runs the probe too.
Future<MatrixAppTest> reviewRoleAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/review_role',
      appliesTo: (app) =>
          app.hook!.presentRoles.contains(reviewRole) &&
          (among?.call(app) ?? true),
      values: _reviewValuesOf,
      roles: {reviewRole},
      startProbe: const MatrixStartProbe(
        'integration_test/review_role/probe.dart',
        'probeReview',
      ),
    );

/// The values of the files of the test of the review role, the same in
/// every app: the keys of the role, and `flavor_suffixes`, what the ids of
/// the flavors of the app entry add to the id of the app, but for the flavor
/// for a release, separated by commas.
Map<String, String> _reviewValuesOf(MatrixApp app) => {
      'launches_key': ReviewRole.launchesKey,
      'first_launch_key': ReviewRole.firstLaunchKey,
      'asked_at_key': ReviewRole.askedAtKey,
      'asked_version_key': ReviewRole.askedVersionKey,
      'flavor_suffixes': [
        for (final flavor in AppEntryRole.flavors)
          if (flavor.idSuffix.isNotEmpty) flavor.idSuffix,
      ].join(','),
    };

/// The test of the entry that opens the page of the app in its store on the
/// settings screen, which the template of the review role contributes, that
/// the CLI keeps in its `app_tests/review_setting`, for the apps with the
/// review role and the settings screen role, whichever modules provide them.
/// Over a service of reviews of the test that scripts what a provider
/// answers, while a review is due:
/// - on Android, the settings screen shows the entry once, with its title in
///   each language of the app;
/// - a tap opens exactly the Google Play page of the app, for a review, and
///   never asks for the review dialog, which the stores forbid from a
///   button, though `appReview.requestIfDue()` asks for it after the taps;
///   when no app of the device opens the page, a snack bar says so in the
///   language of the app;
/// - on iOS the entry shows exactly when the App Store ID of the app in
///   `.env` is all digits, which the tests of the apps leave empty, so there
///   the screen shows no entry;
/// - on a small phone with a large text size, the title keeps its words
///   whole and stays in the row of the entry, in full: it is as large as the
///   text size asks, or, where its longest word would not fit, as large as
///   that word allows.
///
/// The test knows only the two roles, and the env role and the preferences
/// role that the review role requires. The matrix writes the type of the
/// widget of the entry for it into [reviewSettingFile], from the entries of
/// the settings screen role of the app, with the texts of the entry in each
/// language of the app, from the localization role. It opens the settings
/// screen with the helper of the tests of the settings screen role, and
/// takes the service of the test and the state of a review that is due,
/// which it saves through the preferences of the app, from the files of the
/// test of the review role ([reviewRoleAppTest]), which runs in every app
/// that this test runs in. It has no probe for the start check: a tap would
/// open the store on a device, and the walk of the routes goes to the
/// settings screen there.
Future<MatrixAppTest> reviewSettingAppTest() async => MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/review_setting',
      appliesTo: (app) => app.hook!.presentRoles
          .containsAll(const [reviewRole, settingsScreenRole]),
      generatedFiles: _reviewSettingOf,
      roles: {reviewRole},
    );

/// The path in an app of what the matrix writes for the test of the entry
/// that opens the page of the app in its store on the settings screen:
/// `reviewSetting`, the type of the widget of the entry that the template of
/// the review role gives the settings screen role, and `reviewTexts`, the
/// texts of the entry in each language of the app, by the code of the
/// language: its title ([ReviewRole.settingTitle]) and what it shows when
/// no app of the device opened the page ([ReviewRole.settingFailed]). The
/// languages are those of the localization role of the app
/// ([LocalizationRole.localesIn]), in its order, and English alone in an
/// app without the role, whose entry has the English texts.
const reviewSettingFile = 'test/review_setting/setting.dart';

/// The file at [reviewSettingFile] of [app], an app of the matrix with the
/// review role and the settings screen role, whose package is
/// [packageName].
///
/// It imports the file of the entry with the prefix `entry`. A text without
/// a translation into a language of the app is the English one there, as
/// the localization role says of the texts of an app. Throws a
/// [StateError] if the template of the review role gives the settings
/// screen no entry or more than one: the test taps one entry.
Map<String, String> _reviewSettingOf(MatrixApp app, String packageName) {
  final hook = app.hook!;
  final entries = [
    for (final RoleData(:value, :origin)
        in settingsScreenRole.hookInput(hook).data)
      if (value is SettingsEntry &&
          origin == const RoleTemplateOrigin(reviewRole))
        value,
  ];
  if (entries.length != 1) {
    throw StateError(
      'The template of the $reviewRole gives the settings screen of '
      '${app.name} ${entries.length} entries, rather than the entry that '
      'opens the page of the app in its store alone.',
    );
  }
  final widget = entries.single.widget;
  final languages = hook.presentRoles.contains(localizationRole)
      ? localizationRole.localesIn(localizationRole.hookInput(hook))
      : const ['en'];
  final texts = StringBuffer();
  for (final language in languages) {
    texts.writeln('  ${SmfNames.dartString(language)}: (');
    for (final (field, text) in const [
      ('title', ReviewRole.settingTitle),
      ('failed', ReviewRole.settingFailed),
    ]) {
      final value = SmfNames.dartString(text.textIn(language) ?? text.en);
      texts.writeln('    $field: $value,');
    }
    texts.writeln('  ),');
  }
  return {
    reviewSettingFile: '''
// The entry that opens the page of the app in its store on the settings
// screen and its texts, which the matrix of SMF writes from the data of the
// settings screen role and of the localization role of the app for the test
// of the entry, in test/review_setting.
import '${widget.import!.resolveUri(packageName)}' as entry;

/// The type of the widget of the entry that opens the page of the app in its
/// store, an entry of the settings screen.
const Type reviewSetting = ${widget.codeWith('entry')};

/// The texts of the entry in one language: its title, and what it shows when
/// no app of the device opened the page.
typedef ReviewTexts = ({String title, String failed});

/// The texts of the entry by the code of each language of the app, the first
/// of which the app uses when the device asks for none of them. An app
/// without the localization role has the English texts alone.
const Map<String, ReviewTexts> reviewTexts = {
$texts};
''',
  };
}

/// The test of the env role that the CLI keeps in its `app_tests/env_role`,
/// for the apps with the role that have keys, whichever module provides the
/// role, that [among] accepts, or all of them: for each key of
/// the app, the getter of `AppEnv` returns the value that `.env` gives the
/// key, and `null` when `.env` leaves the value empty or lacks the key; and
/// `AppEnv.supplied` is `true`, since `flutter test` has the tool arguments
/// of the provider and `.env` has a line of a key.
///
/// The test only reads: it parses the file of the values of the app
/// ([EnvRole.dotEnvFile]), in the forms of a value that the role names, as
/// the matrix wrote it with the values that the tests of the modules of the
/// app give their keys (`MatrixAppTest.envValues`), and it gives no value
/// itself. The matrix writes the keys of the app for it into [envKeysFile],
/// from the data of the role. It has no probe for the start check: the
/// values of an app on a device are those of its developer.
///
/// Only the apps of the fixtures have a key that `.env` lacks, whose line
/// the test of a fixture module removes. In an app of the CLI, the template
/// of the role writes a line for every key and no test of a module removes
/// one, so the test of the missing keys is skipped there, and only the
/// fixture provider of the role is checked for them.
Future<MatrixAppTest> envRoleAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/env_role',
      appliesTo: (app) =>
          _envKeysOf(app).isNotEmpty && (among?.call(app) ?? true),
      generatedFiles: _envKeysFileOf,
      roles: {envRole},
    );

/// The keys of the env role of [app], an app of the matrix, in the order of
/// the role ([EnvRole.keysIn]), or none in an app without the role.
List<AppEnvKey> _envKeysOf(MatrixApp app) {
  final hook = app.hook!;
  return hook.presentRoles.contains(envRole)
      ? envRole.keysIn(envRole.hookInput(hook))
      : const [];
}

/// The path in an app of what the matrix writes for the test of the env
/// role: `dotEnvFile`, the path of the file of the values of the app from
/// its root ([EnvRole.dotEnvFile]), `appKeys`, the keys of the app in the
/// order of the role ([EnvRole.keysIn]), each an `AppKey` with its name, the
/// name of its getter of `AppEnv` and a function that reads the getter, and
/// `envSupplied`, what `AppEnv.supplied` is (see [EnvRole.appEnv]).
const envKeysFile = 'test/env_role/keys.dart';

/// The file at [envKeysFile] of [app], an app of the matrix with the env
/// role, whose package is [packageName].
Map<String, String> _envKeysFileOf(MatrixApp app, String packageName) {
  final keys = StringBuffer();
  for (final key in _envKeysOf(app)) {
    keys
      ..writeln('  (')
      ..writeln('    name: ${SmfNames.dartString(key.name)},')
      ..writeln('    getter: ${SmfNames.dartString(key.getter)},')
      ..writeln('    read: () => AppEnv.${key.getter},')
      ..writeln('  ),');
  }
  return {
    envKeysFile: '''
// The keys of the values of the app, which the matrix of SMF writes from the
// data of the env role of the app for the test of the env role.
import '${EnvRole.appEnv.importRef.resolveUri(packageName)}';

/// The path of the file of the values of the app, from its root.
const String dotEnvFile = ${SmfNames.dartString(EnvRole.dotEnvFile)};

/// A key of the app: its name, the name of its getter of `AppEnv`, and a
/// function that reads the getter.
typedef AppKey = ({String name, String getter, String? Function() read});

/// The keys of the app, in the order of the env role.
final List<AppKey> appKeys = [
$keys];

/// Whether the command that built the app gave AppEnv the values of the file
/// of the values.
final bool envSupplied = AppEnv.supplied;
''',
  };
}

/// The test of the remote config role that the CLI keeps in its
/// `app_tests/remote_config_role`, for the apps with the role, whichever
/// module provides it, that [among] accepts, or all of them:
/// - `appRemoteConfig`, over a service of remote config of the test that
///   scripts what a provider answers: the parameters of the app read their
///   defaults until the service activated values, then those values as their
///   types take them, and the default for a text that the type does not
///   take; the start waits at most `startWait` for a service that hangs, and
///   takes the values that come later; an app with parameters fetches at the
///   start and each time the user comes back to it, and follows the values
///   that the backend publishes where the service tells of them, while an app
///   without parameters asks the backend nothing; and the listeners hear only
///   of a change, from the service of the last start alone;
/// - `appRemoteConfig` over the service of the provider: on a first launch
///   the service has no value of a parameter of the app, and each parameter
///   reads its default; `activate()` and `fetch()` end within their bounds;
///   and the service tells of the values that the backend publishes on a
///   broadcast stream;
/// - the next start, `initRemoteConfig()` again, ends within `startWait` with
///   a new service of the provider, after which each parameter still reads
///   its default; and the device keeps what was activated: the parameter
///   outside the app that the mocks of every provider have
///   ([RemoteConfigRole.checkParameter]), which the test fetches and
///   activates, is among the values of the service right after the next
///   start, before any fetch.
///
/// The test knows only the role. It relies on the convention that the mocks
/// of every provider keep to, as the role says, and selects its expectations
/// by the parameters of the app, which the matrix writes for it into
/// [remoteConfigKeysFile], from the data of the role. It has no probe for the
/// start check: on a device, the provider of the app checks itself with a
/// probe of its own module.
Future<MatrixAppTest> remoteConfigRoleAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/remote_config_role',
      appliesTo: (app) =>
          app.hook!.presentRoles.contains(remoteConfigRole) &&
          (among?.call(app) ?? true),
      generatedFiles: _remoteConfigKeysFileOf,
      roles: {remoteConfigRole},
    );

/// The path in an app of what the matrix writes for the test of the remote
/// config role: `checkParameter`, the parameter outside the app that the
/// mocks of every provider have ([RemoteConfigRole.checkParameter]), and
/// `appParameters`, the parameters of the app in the order of the role
/// ([RemoteConfigRole.keysIn]), each an `AppParameter` with its name, its
/// type, its default and a function that reads its getter.
const remoteConfigKeysFile = 'test/remote_config_role/keys.dart';

/// The file at [remoteConfigKeysFile] of [app], an app of the matrix with
/// the remote config role, whose package is [packageName].
Map<String, String> _remoteConfigKeysFileOf(
  MatrixApp app,
  String packageName,
) {
  final hook = app.hook!;
  final keys = remoteConfigRole.keysIn(remoteConfigRole.hookInput(hook));
  final parameters = StringBuffer();
  for (final key in keys) {
    parameters
      ..writeln('  (')
      ..writeln('    name: ${SmfNames.dartString(key.name)},')
      ..writeln("    type: '${key.type.name}',")
      ..writeln('    defaultValue: ${key.key.defaultCode},')
      ..writeln('    read: (values) => values.${key.getter},')
      ..writeln('  ),');
  }
  // A list of functions is no constant, and an empty one is.
  final declaration = keys.isEmpty
      ? 'const List<AppParameter> appParameters = [];'
      : 'final List<AppParameter> appParameters = [\n$parameters];';
  final controller = ImportRef.app(
    RemoteConfigRole.controllerFile.substring('lib/'.length),
  );
  return {
    remoteConfigKeysFile: '''
// The parameters of remote config of the app, which the matrix of SMF writes
// from the data of the remote config role of the app for the test of the
// role.
import '${controller.resolveUri(packageName)}';

/// The parameter that the backend of the mocks of every provider has, which
/// is no parameter of the app.
const String checkParameter =
    ${SmfNames.dartString(RemoteConfigRole.checkParameter)};

/// A parameter of the app: its name, its type (`text`, `boolean`, `integer`
/// or `decimal`), its default, and a function that reads its getter from the
/// values of the app.
typedef AppParameter = ({
  String name,
  String type,
  Object defaultValue,
  Object Function(RemoteValues values) read,
});

/// The parameters of the app, in the order of the remote config role.
$declaration
''',
  };
}

/// The test of the feedback role that the CLI keeps in its
/// `app_tests/feedback_role`, for the apps with the role, whichever module
/// provides it, that [among] accepts, or all of them:
/// - `appFeedback`, over a service of feedback of the test that scripts what
///   a provider answers: it asks the service only while the service has what
///   it needs and the context is mounted, gives it the context below the root
///   of the app that it got, which reaches the theme, the language and the
///   navigator at the root of the app, completes with its answer, runs one
///   call at a time, and reports an error of the service once, which counts
///   as false;
/// - the service of the provider, on the device of its mocks, which has what
///   the provider opens and says no when it is asked whether it has it: it
///   has what it needs, and its open completes with true within two seconds
///   of frames, with nothing for the handlers of the errors.
///
/// The test knows only the role. It relies on the convention that the mocks
/// of every provider keep to, as the role says, and has no probe for the
/// start check: an open on a device would leave the app.
Future<MatrixAppTest> feedbackRoleAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/feedback_role',
      appliesTo: (app) =>
          app.hook!.presentRoles.contains(feedbackRole) &&
          (among?.call(app) ?? true),
      roles: {feedbackRole},
    );

/// The test of the entry "Write to us" on the settings screen, which the
/// template of the feedback role contributes, that the CLI keeps in its
/// `app_tests/feedback_setting`, for the apps with the feedback role and the
/// settings screen role, whichever modules provide them. Over a service of
/// feedback of the test that scripts what a provider answers:
/// - the settings screen shows the entry once, with its title in each
///   language of the app, as one button for a screen reader;
/// - a tap opens the way of the service once, with a context below the root
///   of the app, and a second tap while the first is on its way opens
///   nothing more;
/// - while the service has not what it needs, a new settings screen leaves
///   the entry out;
/// - on a small phone with a large text size, the title stays in the row of
///   the entry, in full, and keeps its words whole.
///
/// The test knows only the two roles. The matrix writes the type of the
/// widget of the entry for it into [feedbackSettingFile], from the entries
/// of the settings screen role of the app, with the title of the entry in
/// each language of the app, from the localization role. It opens the
/// settings screen with the helper of the tests of the settings screen role,
/// and takes the service of the test from the files of the test of the
/// feedback role ([feedbackRoleAppTest]), which runs in every app that this
/// test runs in. It has no probe for the start check: a tap would leave the
/// app on a device, and the walk of the routes goes to the settings screen
/// there.
Future<MatrixAppTest> feedbackSettingAppTest() async => MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/feedback_setting',
      appliesTo: (app) => app.hook!.presentRoles
          .containsAll(const [feedbackRole, settingsScreenRole]),
      generatedFiles: _feedbackSettingOf,
      roles: {feedbackRole},
    );

/// The path in an app of what the matrix writes for the test of the entry
/// "Write to us" on the settings screen: `feedbackSetting`, the type of the
/// widget of the entry that the template of the feedback role gives the
/// settings screen role, and `feedbackTitles`, the title of the entry
/// ([FeedbackRole.settingTitle]) in each language of the app, by the code
/// of the language. The languages are those of the localization role of the
/// app ([LocalizationRole.localesIn]), in its order, and English alone in an
/// app without the role, whose entry has the English title.
const feedbackSettingFile = 'test/feedback_setting/setting.dart';

/// The file at [feedbackSettingFile] of [app], an app of the matrix with
/// the feedback role and the settings screen role, whose package is
/// [packageName].
///
/// It imports the file of the entry with the prefix `entry`. A title
/// without a translation into a language of the app is the English one
/// there, as the localization role says of the texts of an app. Throws a
/// [StateError] if the template of the feedback role gives the settings
/// screen no entry or more than one: the test taps one entry.
Map<String, String> _feedbackSettingOf(MatrixApp app, String packageName) {
  final hook = app.hook!;
  final entries = [
    for (final RoleData(:value, :origin)
        in settingsScreenRole.hookInput(hook).data)
      if (value is SettingsEntry &&
          origin == const RoleTemplateOrigin(feedbackRole))
        value,
  ];
  if (entries.length != 1) {
    throw StateError(
      'The template of the $feedbackRole gives the settings screen of '
      '${app.name} ${entries.length} entries, rather than the entry "Write '
      'to us" alone.',
    );
  }
  final widget = entries.single.widget;
  final languages = hook.presentRoles.contains(localizationRole)
      ? localizationRole.localesIn(localizationRole.hookInput(hook))
      : const ['en'];
  final titles = StringBuffer();
  for (final language in languages) {
    const title = FeedbackRole.settingTitle;
    titles.writeln(
      '  ${SmfNames.dartString(language)}: '
      '${SmfNames.dartString(title.textIn(language) ?? title.en)},',
    );
  }
  return {
    feedbackSettingFile: '''
// The entry "Write to us" on the settings screen and its title, which the
// matrix of SMF writes from the data of the settings screen role and of the
// localization role of the app for the test of the entry, in
// test/feedback_setting.
import '${widget.import!.resolveUri(packageName)}' as entry;

/// The type of the widget of the entry "Write to us", an entry of the
/// settings screen.
const Type feedbackSetting = ${widget.codeWith('entry')};

/// The title of the entry by the code of each language of the app, the
/// first of which the app uses when the device asks for none of them. An app
/// without the localization role has the English title alone.
const Map<String, String> feedbackTitles = {
$titles};
''',
  };
}

/// The test of the ads role that the CLI keeps in its `app_tests/ads_role`,
/// for the apps with the role, whichever module provides it, that [among]
/// accepts, or all of them:
/// - controllers of the test over a service of the test that scripts what a
///   provider answers: no SDK starts, no ad loads and no consent form shows
///   before the consent framework allows ads, no form shows before the first
///   frame or while the app is ad-free, the SDK starts once, an interstitial
///   ad shows as `AdsPolicy` says, one at a time, the ad-free state stops the
///   banners and the interstitial ads, and a failure counts as no ads;
/// - the service of the provider, on a first launch in the European Economic
///   Area: no ad is allowed or loads before the user answered the consent
///   form, and once the user consented a banner of the width loads with the
///   height that the provider told before, an interstitial ad shows, and the
///   privacy options open;
/// - the next start allows ads at once from what the consent framework
///   kept;
/// - `AppBannerAd`, over a service of the test: it takes no room before the
///   app shows ads, keeps the room of a banner while it loads, shows it as
///   wide as its room without the insets of the device at its sides and
///   above the inset at the bottom, and takes no room while the app is
///   ad-free or without fill;
/// - in an app that starts in a main navigation, the strip of the main
///   navigation shows the banner of the provider once the user consented.
///
/// The test knows only the role. It relies on the convention of the mocks of
/// every provider, which the role writes down: a first launch in the
/// European Economic Area, a consent form that the user answers with a yes,
/// banners and interstitial ads that fill. The matrix writes the strip of
/// the main navigation for it into [adsOfAppFile], from the layout role and
/// the router role of the app. Its probe, `probeAds()` of
/// `integration_test/ads_role/probe.dart`, only reads, for the start check
/// on a device: `appAds` tells whether the consent framework allows ads as
/// the service of the provider tells, within four seconds. The test runs the
/// probe too.
Future<MatrixAppTest> adsRoleAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/ads_role',
      appliesTo: (app) =>
          app.hook!.presentRoles.contains(adsRole) &&
          (among?.call(app) ?? true),
      generatedFiles: _adsOfAppOf,
      roles: {adsRole},
      startProbe: const MatrixStartProbe(
        'integration_test/ads_role/probe.dart',
        'probeAds',
      ),
    );

/// The path in an app of what the matrix writes for the test of the ads
/// role: `shellStrip`, a finder of the strip of the main navigation
/// ([LayoutRole.appShellStrip]) in an app that starts in its main
/// navigation, whose strip shows the banner of the app, and `null` in any
/// other app.
const adsOfAppFile = 'test/ads_role/of_app.dart';

/// The file at [adsOfAppFile] of [app], an app of the matrix with the ads
/// role, whose package is [packageName]: an app starts in its main
/// navigation when it has the layout role and the route that it starts on
/// ([RouterRole.startIn]) is a destination of the layout
/// ([LayoutRole.destinationsIn]).
Map<String, String> _adsOfAppOf(MatrixApp app, String packageName) {
  final hook = app.hook!;
  final start = hook.presentRoles.contains(layoutRole)
      ? routerRole.startIn(routerRole.hookInput(hook))
      : null;
  final inMainNavigation = start != null &&
      layoutRole
          .destinationsIn(layoutRole.hookInput(hook))
          .any((destination) => destination.fullPath == start.fullPath);
  const head = '''
// The strip of the main navigation of the app, which the matrix of SMF
// writes from the data of the layout role and of the router role of the
// app for the test of the ads role, in test/ads_role.
import 'package:flutter_test/flutter_test.dart';
''';
  const strip = LayoutRole.appShellStrip;
  final body = inMainNavigation
      ? '''

import '${strip.importRef.resolveUri(packageName)}';

/// The strip of the main navigation, which the app starts in.
Finder? get shellStrip => find.byType(${strip.name});
'''
      : '''

/// None: the app does not start in a main navigation.
Finder? get shellStrip => null;
''';
  return {adsOfAppFile: '$head$body'};
}

/// The test of the ads role and of the purchases role that the CLI keeps in
/// its `app_tests/ads_premium`, for the apps with both roles, whichever
/// modules provide them, that [among] accepts, or all of them: a user with
/// premium access sees no ads. Once the user bought a plan through
/// `appPurchases`, or the mocks of a module bought one before the start,
/// `appAds` is ad-free, a banner takes no room, and no interstitial ad shows.
///
/// The template of the purchases role feeds the ads role premium access as a
/// source of ad-free, so this test sees that the two templates work together
/// whichever modules provide the roles. It takes its helpers from the test
/// of the ads role ([adsRoleAppTest]), so [among] accepts only apps that
/// that test applies to.
Future<MatrixAppTest> adsPremiumAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/ads_premium',
      appliesTo: (app) =>
          app.hook!.presentRoles.containsAll(const [adsRole, purchasesRole]) &&
          (among?.call(app) ?? true),
      roles: {adsRole, purchasesRole},
    );

/// The test of the entry "Privacy" on the settings screen, which the
/// template of the ads role contributes, that the CLI keeps in its
/// `app_tests/ads_setting`, for the apps with the ads role and the settings
/// screen role, whichever modules provide them. Over a service of the ads of
/// the test that scripts what a provider answers:
/// - the settings screen shows the entry once, with its title in each
///   language of the app, while the privacy options are required, and leaves
///   it out otherwise;
/// - a tap opens the privacy options once, and when they do not open, a
///   snack bar says so in the language of the app;
/// - on a small phone with a large text size, the title stays in the row of
///   the entry, in full, and keeps its words whole.
///
/// The test knows only the two roles. The matrix writes the type of the
/// widget of the entry for it into [adsSettingFile], from the entries of the
/// settings screen role of the app, with the texts of the entry in each
/// language of the app, from the localization role. It opens the settings
/// screen with the helper of the tests of the settings screen role, and
/// takes the service of the test from the files of the test of the ads role
/// ([adsRoleAppTest]), which runs in every app that this test runs in. It has
/// no probe for the start check: a tap would open the privacy options of the
/// provider on a device, and the walk of the routes goes to the settings
/// screen there.
Future<MatrixAppTest> adsSettingAppTest() async => MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/ads_setting',
      appliesTo: (app) => app.hook!.presentRoles
          .containsAll(const [adsRole, settingsScreenRole]),
      generatedFiles: _adsSettingOf,
      roles: {adsRole},
    );

/// The path in an app of what the matrix writes for the test of the entry
/// "Privacy" on the settings screen: `adsPrivacySetting`, the type of the
/// widget of the entry that the template of the ads role gives the settings
/// screen role, and `privacyTexts`, the texts of the entry in each language
/// of the app, by the code of the language: its title
/// ([AdsRole.privacySettingTitle]) and what it shows when the privacy options
/// did not open ([AdsRole.privacySettingFailed]). The languages are those of
/// the localization role of the app ([LocalizationRole.localesIn]), in its
/// order, and English alone in an app without the role, whose entry has the
/// English texts.
const adsSettingFile = 'test/ads_setting/setting.dart';

/// The file at [adsSettingFile] of [app], an app of the matrix with the ads
/// role and the settings screen role, whose package is [packageName].
///
/// It imports the file of the entry with the prefix `entry`. A text without
/// a translation into a language of the app is the English one there, as
/// the localization role says of the texts of an app. Throws a
/// [StateError] if the template of the ads role gives the settings screen
/// no entry or more than one: the test taps one entry.
Map<String, String> _adsSettingOf(MatrixApp app, String packageName) {
  final hook = app.hook!;
  final entries = [
    for (final RoleData(:value, :origin)
        in settingsScreenRole.hookInput(hook).data)
      if (value is SettingsEntry && origin == const RoleTemplateOrigin(adsRole))
        value,
  ];
  if (entries.length != 1) {
    throw StateError(
      'The template of the $adsRole gives the settings screen of ${app.name} '
      '${entries.length} entries, rather than the entry that opens the '
      'privacy options alone.',
    );
  }
  final widget = entries.single.widget;
  final languages = hook.presentRoles.contains(localizationRole)
      ? localizationRole.localesIn(localizationRole.hookInput(hook))
      : const ['en'];
  final texts = StringBuffer();
  for (final language in languages) {
    texts.writeln('  ${SmfNames.dartString(language)}: (');
    for (final (field, text) in const [
      ('title', AdsRole.privacySettingTitle),
      ('failed', AdsRole.privacySettingFailed),
    ]) {
      final value = SmfNames.dartString(text.textIn(language) ?? text.en);
      texts.writeln('    $field: $value,');
    }
    texts.writeln('  ),');
  }
  return {
    adsSettingFile: '''
// The entry "Privacy" on the settings screen and its texts, which the matrix
// of SMF writes from the data of the settings screen role and of the
// localization role of the app for the test of the entry, in
// test/ads_setting.
import '${widget.import!.resolveUri(packageName)}' as entry;

/// The type of the widget of the entry that opens the privacy options of the
/// ads, an entry of the settings screen.
const Type adsPrivacySetting = ${widget.codeWith('entry')};

/// The texts of the entry in one language: its title, and what it shows when
/// the privacy options did not open.
typedef PrivacyTexts = ({String title, String failed});

/// The texts of the entry by the code of each language of the app, the first
/// of which the app uses when the device asks for none of them. An app
/// without the localization role has the English texts alone.
const Map<String, PrivacyTexts> privacyTexts = {
$texts};
''',
  };
}

/// The values that the tests of the admob module give its keys in .env, the
/// same in every app: an ad unit of each kind and platform but the
/// interstitial ad of iOS, which stays empty, so that a test sees which unit
/// a build with live ads takes and what it does without one, and a test
/// device of the consent framework, which a debug build reads.
Map<String, String?> _admobValuesOf(MatrixApp app) => {
      AdMobModule.androidBannerKey.name:
          'ca-app-pub-1234567890123456/1000000001',
      AdMobModule.iosBannerKey.name: 'ca-app-pub-1234567890123456/1000000002',
      AdMobModule.androidInterstitialKey.name:
          'ca-app-pub-1234567890123456/1000000003',
      AdMobModule.iosInterstitialKey.name: '',
      AdMobModule.consentTestDeviceKey.name: '33BE2250B43518CCDA7DE426D04EE231',
    };

/// The path in an app of what the matrix writes for the tests of the admob
/// module: what the module puts into the native files of the app, with the
/// paths of those files from the app entry role, and `trackingPurposes`, the
/// purpose of App Tracking Transparency ([AdMobModule.trackingPurpose]) in
/// each language of the app, by the code of the language: its translation,
/// or `null` where it has none, and its English text for English. The
/// languages are those of the localization role of the app
/// ([LocalizationRole.localesIn]), in its order, and English alone in an app
/// without the role.
const admobOfAppFile = 'test/admob/of_app.dart';

/// The file at [admobOfAppFile] of [app], an app of the matrix with the
/// admob module.
Map<String, String> _admobOfAppOf(MatrixApp app, String packageName) {
  final hook = app.hook!;
  final languages = hook.presentRoles.contains(localizationRole)
      ? localizationRole.localesIn(localizationRole.hookInput(hook))
      : const ['en'];
  const purpose = AdMobModule.trackingPurpose;
  String text(String value) => SmfNames.dartString(value);
  final purposes = StringBuffer();
  for (final language in languages) {
    final shown = language == 'en' ? purpose.en : purpose.textIn(language);
    purposes.writeln(
      '  ${text(language)}: ${shown == null ? 'null' : text(shown)},',
    );
  }
  final networks = StringBuffer();
  for (final network in AdMobModule.skAdNetworkIdentifiers) {
    networks.writeln('  ${text(network)},');
  }
  return {
    admobOfAppFile: '''
// What the admob module puts into the native files of the app, which the
// matrix of SMF writes from the module, the app entry role and the
// localization role of the app for the tests of the module, in test/admob.

/// The files of the app that the module puts lines into.
const String androidManifestFile = ${text(AppEntryRole.androidManifestFile)};
const String infoPlistFile = ${text(AppEntryRole.infoPlistFile)};
const String infoPlistTextsFile = ${text(AppEntryRole.infoPlistTextsFile)};
const String keepRulesFile = ${text(AppEntryRole.androidKeepRulesFile)};
const String gradleAppFile = ${text(AppEntryRole.gradleAppFile)};
const String iosStoreChecksFile = ${text(AppEntryRole.iosStoreChecksFile)};

/// The task of a build of the Android app for Google Play, and the build
/// configuration of an archive of the iOS app for the App Store, of the
/// flavor for a release.
const String androidStoreBuildTask = ${text(AppEntryRole.androidStoreBuildTask)};
const String iosStoreBuildConfiguration =
    ${text(AppEntryRole.iosStoreBuildConfiguration)};

/// The keys of the App IDs, of the delay of the app measurement and of the
/// purpose of App Tracking Transparency, and Google's sample App IDs.
const String androidAppIdKey = ${text(AdMobModule.androidAppIdKey)};
const String iosAppIdKey = ${text(AdMobModule.iosAppIdKey)};
const String androidSampleAppId = ${text(AdMobModule.androidSampleAppId)};
const String iosSampleAppId = ${text(AdMobModule.iosSampleAppId)};
const String samplePublisher = ${text(AdMobModule.samplePublisher)};
const String androidDelayMeasurementKey =
    ${text(AdMobModule.androidDelayMeasurementKey)};
const String iosDelayMeasurementKey = ${text(AdMobModule.iosDelayMeasurementKey)};
const String trackingPurposeKey = ${text(AdMobModule.trackingPurposeKey)};

/// The rule of R8 that keeps what WorkManager creates by reflection.
const String keepRule = ${text(AdMobModule.keepRule.rule)};

/// The SKAdNetwork identifiers of Info.plist, in their order.
const List<String> skAdNetworks = [
$networks];

/// The purpose of App Tracking Transparency by the code of each language of
/// the app: its translation, or null without one, and the English text for
/// English. An app without the localization role has English alone.
const Map<String, String?> trackingPurposes = {
$purposes};
''',
  };
}

/// The test of the entry that restores purchases on the settings screen,
/// which the template of the purchases role contributes, that the CLI keeps
/// in its `app_tests/purchases_setting`, for the apps with the purchases
/// role and the settings screen role, whichever modules provide them. Over
/// a service of purchases of the test that scripts what a provider answers:
/// - the settings screen shows the entry once, with its title and no result
///   before a restore, in each language of the app;
/// - a tap restores once, and the entry shows what the restore found: that
///   the premium access is back, that there was nothing to restore, or that
///   the restore failed, for every reason of a failure and for an error of
///   another kind, with the words of the provider below it in debug mode;
///   a screen reader reads the result as it comes;
/// - while a restore is on its way, the entry shows a spinner and no result
///   of an earlier restore, and a second tap restores nothing more;
/// - on a small phone with a large text size, the title and a long failure
///   stay in the row of the entry, in full, and the title and the text of
///   the failure keep their words whole.
///
/// The test knows only the two roles. The matrix writes the type of the
/// widget of the entry for it into [purchasesSettingFile], from the entries
/// of the settings screen role of the app, with the texts of the entry in
/// each language of the app, from the localization role. It opens the
/// settings screen with the helper of the tests of the settings screen
/// role, and takes the service of the test from the files of the test of
/// the purchases role ([purchasesRoleAppTest]), which runs in every app that
/// this test runs in. It has no probe for the start check: a restore could
/// ask for the store account on a device, and the walk of the routes goes
/// to the settings screen there.
Future<MatrixAppTest> purchasesSettingAppTest() async => MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/purchases_setting',
      appliesTo: (app) => app.hook!.presentRoles
          .containsAll(const [purchasesRole, settingsScreenRole]),
      generatedFiles: _purchasesSettingOf,
      roles: {purchasesRole},
    );

/// The path in an app of what the matrix writes for the test of the entry
/// that restores purchases on the settings screen:
/// `restorePurchasesSetting`, the type of the widget of the entry that the
/// template of the purchases role gives the settings screen role, and
/// `restoreTexts`, the texts of the entry in each language of the app, by
/// the code of the language: its title ([PurchasesRole.restoreTitle]) and
/// what it shows when a restore found premium access, when it found
/// nothing and when it failed ([PurchasesRole.restoreActive],
/// [PurchasesRole.restoreNone] and [PurchasesRole.restoreFailed]). The
/// languages are those of the localization role of the app
/// ([LocalizationRole.localesIn]), in its order, and English alone in an
/// app without the role, whose entry has the English texts.
const purchasesSettingFile = 'test/purchases_setting/setting.dart';

/// The file at [purchasesSettingFile] of [app], an app of the matrix with
/// the purchases role and the settings screen role, whose package is
/// [packageName].
///
/// It imports the file of the entry with the prefix `entry`. A text without
/// a translation into a language of the app is the English one there, as
/// the localization role says of the texts of an app. Throws a
/// [StateError] if the template of the purchases role gives the settings
/// screen no entry or more than one: the test taps one entry.
Map<String, String> _purchasesSettingOf(MatrixApp app, String packageName) {
  final hook = app.hook!;
  final entries = [
    for (final RoleData(:value, :origin)
        in settingsScreenRole.hookInput(hook).data)
      if (value is SettingsEntry &&
          origin == const RoleTemplateOrigin(purchasesRole))
        value,
  ];
  if (entries.length != 1) {
    throw StateError(
      'The template of the $purchasesRole gives the settings screen of '
      '${app.name} ${entries.length} entries, rather than the entry that '
      'restores purchases alone.',
    );
  }
  final widget = entries.single.widget;
  final languages = hook.presentRoles.contains(localizationRole)
      ? localizationRole.localesIn(localizationRole.hookInput(hook))
      : const ['en'];
  final texts = StringBuffer();
  for (final language in languages) {
    texts.writeln('  ${SmfNames.dartString(language)}: (');
    for (final (field, text) in const [
      ('title', PurchasesRole.restoreTitle),
      ('active', PurchasesRole.restoreActive),
      ('none', PurchasesRole.restoreNone),
      ('failed', PurchasesRole.restoreFailed),
    ]) {
      final value = SmfNames.dartString(text.textIn(language) ?? text.en);
      texts.writeln('    $field: $value,');
    }
    texts.writeln('  ),');
  }
  return {
    purchasesSettingFile: '''
// The entry that restores purchases on the settings screen and its texts,
// which the matrix of SMF writes from the data of the settings screen role
// and of the localization role of the app for the test of the entry, in
// test/purchases_setting.
import '${widget.import!.resolveUri(packageName)}' as entry;

/// The type of the widget of the entry that restores purchases, an entry of
/// the settings screen.
const Type restorePurchasesSetting = ${widget.codeWith('entry')};

/// The texts of the entry in one language: its title, and what it shows
/// when a restore found premium access, when it found nothing and when it
/// failed.
typedef RestoreTexts = ({
  String title,
  String active,
  String none,
  String failed,
});

/// The texts of the entry by the code of each language of the app, the first
/// of which the app uses when the device asks for none of them. An app
/// without the localization role has the English texts alone.
const Map<String, RestoreTexts> restoreTexts = {
$texts};
''',
  };
}

/// The name of the value of the build with which the start of an app on a
/// device tells the probe of `app_tests/flavors` that it asked for a flavor. A
/// build without it asks for none.
const startFlavorDefine = 'SMF_START_FLAVOR';

/// The arguments of the `flutter` tool that a build of an app as a release
/// takes too when CI starts it on a device, which the script of CI reads
/// ([startReleaseArgumentsFile]): the flavor that the app entry role names
/// for a release, since a command without `--flavor` builds its default
/// flavor in release mode too, and the same flavor for the probe of the
/// flavor, which sees whether it reached the app. So the script names no
/// flavor, and the release app that it starts is the one that a user gets.
final List<String> startReleaseBuildArguments = [
  '--flavor',
  AppEntryRole.releaseFlavor.name,
  '--dart-define=$startFlavorDefine=${AppEntryRole.releaseFlavor.name}',
];

/// The address of the REST API that the test of the REST role gives the role
/// in `.env`: a port with no listener, since the files of tests run at once
/// and no test binds a fixed port.
const _restBaseAddress = 'http://127.0.0.1:9/api/v1';

/// The test of the REST role that the CLI keeps in its `app_tests/rest_role`,
/// for the apps with the role, whichever module provides it, that [among]
/// accepts, or all of them. Each test but one makes a client of its own over
/// `createRestTransport()` and runs in real time, against a local server, so
/// it needs neither the start-up of the app nor a session:
/// - `appRest` takes its address from `.env`, a request reaches the server as
///   the code asked it, with no credential that the code did not give, and a
///   relative path without an address fails with `notConfigured` before
///   anything is sent;
/// - any status is a reply, which comes back as a response or a failure of a
///   closed set of reasons, and a connection that fails or breaks, also in a
///   TLS handshake, is the reason `network`, with no query in its hint;
/// - the token goes only to the origin of the address, also after a redirect,
///   which a provider leaves to the client;
/// - a 401 gets a new token once and repeats once;
/// - `GET` and `HEAD` repeat as the role says, keeping to `Retry-After`, and
///   other methods never do;
/// - a timeout covers a whole attempt, a cancel ends a call at once, and each
///   closes the connection;
/// - a debug build prints one line for each attempt, and neither the client nor
///   the provider prints or says a token, a query or a body.
///
/// The test knows only the role. It gives [RestRole.baseAddressKey] a value in
/// `.env`, so it names the role. Its probe, `probeRest()` of
/// `integration_test/rest_role/probe.dart`, reaches no machine off the device: a
/// `GET` and a `POST` reach a server of its own on the device, an exchange that
/// has to stop closes its connection, a request over `http://` fails as a
/// connection fails, and an app with an empty `.env`, as an app of CI has,
/// says so through the client of the app. The test runs the probe too.
Future<MatrixAppTest> restRoleAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/rest_role',
      appliesTo: (app) =>
          app.hook!.presentRoles.contains(restRole) &&
          (among?.call(app) ?? true),
      values: (app) => {
        'base_address': _restBaseAddress,
        'base_key': RestRole.baseAddressKey.name,
      },
      envValues: (app) => {RestRole.baseAddressKey.name: _restBaseAddress},
      roles: {restRole},
      startProbe: const MatrixStartProbe(
        'integration_test/rest_role/probe.dart',
        'probeRest',
      ),
    );

/// The test of the requests of the users of the session that the CLI keeps in
/// its `app_tests/rest_session`, for the apps with the REST role and the auth
/// role, whichever modules provide them, that [among] accepts, or all of them,
/// in each mode of the auth role. It runs the start-up of the app, and each
/// request in real time in a widget test:
/// - a request of the user of an account carries the token of the session, and
///   one without an account what the mode of the app says;
/// - after a sign-out, a request carries no token of the user who left;
/// - requests that a server refuses at the same time share one refresh, and
///   each repeats once;
/// - a refresh that fails for the network is the reason `network`, and a
///   session that ended on the server is `unauthorized`, with nobody signed in;
/// - a request of one user does not repeat as the next user;
/// - a second 401 is `unauthorized`, and signs nobody out.
///
/// It is a test of the REST role, whose template reads the token of the
/// session. It reads the mode of the app from `authMode` of the app, so the
/// matrix fills in nothing, and it uses the helpers of the test of the auth
/// role, which every such app has. It has no probe for the start check: nobody
/// can sign in on a device.
Future<MatrixAppTest> restSessionAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/rest_session',
      appliesTo: (app) =>
          app.hook!.presentRoles.containsAll({restRole, authRole}) &&
          (among?.call(app) ?? true),
      roles: {restRole},
    );

/// The test of the flavor of a running app that the CLI keeps in its
/// `app_tests/flavors`, for the apps that [among] accepts, or all of them,
/// whichever module provides the app entry: `appFlavor` of Flutter is the
/// default flavor that the role names ([AppEntryRole.defaultFlavor]), since
/// `flutter test` is a command without `--flavor`.
///
/// Only a run of the `flutter` tool shows what such a command builds, so the
/// rules of the role leave that value to this test, and a provider that names
/// another flavor of the role fails it.
///
/// Its probe, which the start check runs on a device, compares `appFlavor`
/// with the flavor that the build asked for, which a build tells it with a
/// value of the build ([startFlavorDefine]) and is the default flavor without
/// one. So the debug start of CI shows the default flavor on a device, on each
/// version of Flutter of the nightly run, and its release start the one in
/// [startReleaseBuildArguments]. The id and the name of the app on a device
/// are native, so no running app shows them.
///
/// The test knows only the role, and has no mocks. The matrix fills in the
/// flavor and the name of the value.
Future<MatrixAppTest> flavorsAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/flavors',
      appliesTo: among ?? (_) => true,
      values: (_) => {
        'default_flavor': AppEntryRole.defaultFlavor.name,
        'flavor_define': startFlavorDefine,
      },
      roles: {appEntryRole},
      startProbe: const MatrixStartProbe(
        'integration_test/flavors/probe.dart',
        'probeFlavor',
      ),
    );

/// The test of less motion that the CLI keeps in its
/// `app_tests/reduced_motion`, for the apps that [among] accepts, or all of
/// them, whichever module provides the app entry: once the app started with
/// `main()`, `MediaQuery.disableAnimationsOf` is true below its root while
/// Reduce Motion of iOS is on, which no Flutter puts there itself, or
/// "Remove animations" of Android.
///
/// The test starts the app with Reduce Motion on, turns it off and on again
/// while the app runs, and looks at a page, a dialog and a sheet over the
/// screens, and at the screen of a failed start. So a provider whose root
/// gives the screens a `MediaQuery` of its own from the view, which hides
/// what the template of the role puts around the root, fails it.
///
/// It has no mocks and no values. It has no probe for the start check: no
/// code of an app can change the setting of a device.
Future<MatrixAppTest> reducedMotionAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/reduced_motion',
      appliesTo: among ?? (_) => true,
      roles: {appEntryRole},
    );

/// The test of the theme role that the CLI keeps in its
/// `app_tests/theme_role`, for the apps with the role, whichever module
/// provides it, that [among] accepts, or all of them. Once the app started
/// with `main()`, it follows the device; a choice of a mode with
/// `appThemeMode.choose()` reaches the root `MaterialApp`, which takes the
/// mode, and the screen below it gets the light theme of the provider in
/// the light mode and its dark theme in the dark mode, the same colour
/// schemes that `createLightTheme()` and `createDarkTheme()` return for the
/// context of the root. A choice is saved under the key of the role, as
/// the name of the mode, and the next start, `initPreferences()` again,
/// has the mode whose name the test wrote under that key.
///
/// It is a test of the app entry role too. The root gets the mode from an
/// inherited widget around it, which its arguments read from its context,
/// so the test fails on a provider of the app entry whose root does not
/// rebuild when that widget notifies.
///
/// The test knows only the roles. The matrix fills in the key, which the
/// role publishes ([ThemeRole.modeKey]). It has no probe for the start
/// check: on a device the mode is the same Dart state as in a test, and the
/// platform side of the preferences, which does differ there, has the
/// probes of the preferences role and of its provider. The matrix of the
/// fixtures runs the test only in its apps with every module, which run
/// other tests already.
Future<MatrixAppTest> themeRoleAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/theme_role',
      appliesTo: (app) =>
          app.hook!.presentRoles.contains(themeRole) &&
          (among?.call(app) ?? true),
      values: _themeValuesOf,
      roles: {themeRole, appEntryRole},
    );

/// The values of the files of the tests of the theme role, the same in
/// every app: `mode_key`, the key of the theme mode in the preferences, as
/// the role publishes it.
Map<String, String> _themeValuesOf(MatrixApp app) =>
    const {'mode_key': ThemeRole.modeKey};

/// The path in an app of what the matrix writes for the test of the entry
/// of the theme mode that the CLI keeps in its `app_tests/theme_setting`:
/// `settingsLocation`, the location of the route that the provider of the
/// settings screen role names as the settings screen
/// ([SettingsScreenRole.screenIn]), created as `const` from its class of
/// the navigation of the router role, and `themeModeEntry`, the type of the
/// widget of the entry that the template of the theme role gives the
/// settings screen.
const themeSettingFile = 'test/theme_setting/theme_setting.dart';

/// The file at [themeSettingFile] of [app], an app of the matrix with the
/// theme role and the settings screen role, whose package is [packageName].
///
/// It imports the navigation of the router role without a prefix, and the
/// file of the entry with the prefix `entry`. Throws a [StateError] if the
/// provider of the settings screen role names no route of its own, or if
/// the template of the theme role gives the settings screen no entry or
/// more than one: the test taps the modes of one entry.
Map<String, String> _themeSettingOf(MatrixApp app, String packageName) {
  final input = settingsScreenRole.hookInput(app.hook!);
  final route = _settingsRouteOf(app, input);
  final entries = [
    for (final RoleData(:value, :origin) in input.data)
      if (value is SettingsEntry &&
          origin == const RoleTemplateOrigin(themeRole))
        value,
  ];
  if (entries.length != 1) {
    throw StateError(
      'The template of the $themeRole gives the settings screen of '
      '${app.name} ${entries.length} entries, rather than the entry of the '
      'theme mode alone.',
    );
  }
  final widget = entries.single.widget;
  // The template of the settings screen role rejects an entry whose widget
  // is not in a file of the app, so it has an import.
  final entry = widget.import!.resolveUri(packageName);
  return {
    themeSettingFile: '''
// The settings screen of the app and the entry of the theme mode, which the
// matrix of SMF writes from the data of the settings screen role of the app
// for the test of the entry, theme_setting_test.dart.
import '${_navigationOf(packageName)}';
import '$entry' as entry;

/// The location of the route that shows the settings screen.
const AppLocation settingsLocation = ${route.locationClass}();

/// The type of the widget of the entry of the theme mode on the settings
/// screen.
const Type themeModeEntry = ${widget.codeWith('entry')};
''',
  };
}

/// The test of the state management role that the CLI keeps in its
/// `app_tests/state_management_role`, for the apps whose modules and roles
/// give the role entries, whichever module provides it: in an app with a
/// state manager, such as one with the session of sign-in or with the theme
/// mode. It starts the app once with `main()`, and puts the watcher of
/// each entry into the overlay of the navigator at the root of the app,
/// which a guard of the routes that shows its target in place of the pages
/// leaves there: a widget that reads the bridge of the entry as the code of
/// the app does, which the provider gives the role
/// ([StateBridges.watch]). The function of each entry returns the same
/// listenable at each call, and each watcher has the value of that
/// listenable, at the start and once the controller of a role of the app
/// changed a value: the theme mode, the language and the session, where the
/// app has those roles. After each change the test shows frames for at most
/// two seconds until the watchers have the new values, rather than waiting
/// for the screens to settle.
///
/// The test knows only the roles. The matrix writes the entries of each app
/// and the changes of their values into [stateBridgesFile], from the data
/// of the state management role and the roles of the app. It has neither
/// mocks nor a probe for the start check: the bridges are Dart, and the
/// start of an app on a device builds the root wrappers of its provider
/// already.
Future<MatrixAppTest> stateManagementRoleAppTest() async => MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/state_management_role',
      appliesTo: (app) => _sharedStateOf(app).isNotEmpty,
      generatedFiles: _stateBridgesOf,
      roles: {stateManagementRole, themeRole, localizationRole, authRole},
    );

/// The entries of the state management role of [app], an app of the matrix,
/// in the order of the role ([StateManagementRole.sharedStateIn]), or none
/// in an app without the role, where its feeders give it data that does not
/// apply.
List<SharedState> _sharedStateOf(MatrixApp app) {
  final hook = app.hook!;
  if (!hook.presentRoles.contains(stateManagementRole)) return const [];
  return [
    for (final entry in stateManagementRole
        .sharedStateIn(stateManagementRole.hookInput(hook)))
      entry.state,
  ];
}

/// The path in an app of what the matrix writes for the test of the state
/// management role: `bridgeEntries`, the entries of the app in the order of
/// the role ([StateManagementRole.sharedStateIn]), each a `BridgeEntry` with
/// its name, its function and its watcher, the code that the provider of
/// the role gives for it ([StateBridges.watch]), `bridgeChanges`, the
/// changes of the values of entries of the app through the controllers of
/// their roles, in the order that the test makes them, each a
/// `BridgeChange` with the name of its entry, what it is and the call, and
/// `bridgeRestores`, the calls that put the values back when the test ends.
const stateBridgesFile = 'test/state_management_role/of_app.dart';

/// A change of the value of `entry`, an entry that the template of a role
/// gives the state management role, through the controller of the role:
/// what the change is, `what`, the file of the controller, `file`, the
/// call, `call`, which takes the prefix of that file, and the `imports`
/// that the call needs besides.
typedef _BridgeChange = ({
  SharedState entry,
  String what,
  String file,
  String Function(String prefix) call,
  List<ImportRef> imports,
});

/// What puts the value of `entry` back as the app had it at the start,
/// through the controller of its role in `file`: the call, `call`, which
/// takes the prefix of that file, and the `imports` that it needs besides.
typedef _BridgeRestore = ({
  SharedState entry,
  String file,
  String Function(String prefix) call,
  List<ImportRef> imports,
});

/// The library of Flutter with `ThemeMode`, which Flutter 3.50 deprecates
/// for `package:material_ui` and the apps keep, so the import ignores the
/// deprecation, as the code that SMF generates does: the matrix analyzes
/// the app with its tests, and that analysis fails on any issue.
const _themeMode = ImportRef(
  'package:flutter/material.dart',
  show: ['ThemeMode'],
  ignore: ['deprecated_member_use'],
);

/// The changes that the test of the state management role makes in an app
/// with the entries of the roles: the dark and then the light theme mode,
/// the last language of the app and then the languages of the device, and
/// the sign-up of a new account, which takes the place of whoever the mocks
/// of the modules signed in, and gives an anonymous user the account. Each
/// changes the value of its entry, whatever the value before: the theme
/// mode is that of the device and no language is chosen at the start, and
/// the address of the account is one of its own.
final List<_BridgeChange> _bridgeChanges = [
  for (final mode in ['dark', 'light'])
    (
      entry: ThemeRole.modeState,
      what: 'choosing the $mode theme mode',
      file: ThemeRole.themeModeFile,
      call: (prefix) => '$prefix.appThemeMode.choose(ThemeMode.$mode)',
      imports: const [_themeMode],
    ),
  (
    entry: LocalizationRole.localeState,
    what: 'choosing the last language of the app',
    file: LocalizationRole.appLocaleFile,
    call: (prefix) => '$prefix.appLocale.choose($prefix.appLocales.last)',
    imports: const [],
  ),
  (
    entry: LocalizationRole.localeState,
    what: 'following the languages of the device again',
    file: LocalizationRole.appLocaleFile,
    call: (prefix) => '$prefix.appLocale.choose(null)',
    imports: const [],
  ),
  (
    entry: AuthRole.sessionState,
    what: 'signing a new account up',
    file: AuthRole.sessionFile,
    call: (prefix) => '$prefix.appSession.signUp(\n'
        "      email: 'state-bridges@state-management-tests.example.com',\n"
        "      password: 'State-bridges-2468',\n"
        '    )',
    imports: const [],
  ),
];

/// What the test of the state management role puts back when it ends, so
/// that the app is as the test found it where a controller can take a value
/// back: the theme mode of the device, which the theme role saves, and the
/// languages of the device, which the last change of the language chose
/// already. No call takes the account that the test signed up away, which
/// stays signed in; the file of the test has that one test, so no other
/// test sees it.
final List<_BridgeRestore> _bridgeRestores = [
  (
    entry: ThemeRole.modeState,
    file: ThemeRole.themeModeFile,
    call: (prefix) => '$prefix.appThemeMode.choose(ThemeMode.system)',
    imports: const [_themeMode],
  ),
  (
    entry: LocalizationRole.localeState,
    file: LocalizationRole.appLocaleFile,
    call: (prefix) => '$prefix.appLocale.choose(null)',
    imports: const [],
  ),
];

/// The file at [stateBridgesFile] of [app], an app of the matrix whose
/// modules and roles give the state management role entries, whose package
/// is [packageName].
///
/// It imports the library of each function of an entry and of each
/// controller of a change once, with a prefix of its own (`entry0`, ...),
/// so that the names of two owners never clash, and the libraries of the
/// code of the watchers as the provider of the role gives them.
Map<String, String> _stateBridgesOf(MatrixApp app, String packageName) {
  final input = stateManagementRole.hookInput(app.hook!);
  final entries = _sharedStateOf(app);
  // The provider gives the role its bridges, which the module rule of the
  // role checks in every app with the role.
  final bridges = stateManagementRole.bridgesIn(input)!;
  final prefixes = <String, String>{};
  String prefixOf(ImportRef import) => prefixes.putIfAbsent(
        import.resolveUri(packageName),
        () => 'entry${prefixes.length}',
      );
  final imports = <ImportRef>[
    const ImportRef(
      'package:flutter/foundation.dart',
      show: ['ValueListenable'],
    ),
    const ImportRef(
      'package:flutter/widgets.dart',
      show: ['SizedBox', 'Widget'],
    ),
  ];
  final entriesCode = StringBuffer();
  for (final entry in entries) {
    final watcher = bridges.watch(
      entry,
      '(Object? value) => _shown(seen, value)',
    );
    imports.addAll(watcher.imports);
    entriesCode
      ..writeln('  (')
      ..writeln('    name: ${SmfNames.dartString(entry.name)},')
      ..writeln(
        '    listenable: '
        '${entry.listenable.codeWith(prefixOf(entry.listenable.import))},',
      )
      ..writeln('    watch: (seen) =>')
      ..writeln('        ${watcher.code},')
      ..writeln('  ),');
  }
  final names = {for (final entry in entries) entry.name};
  final changesCode = StringBuffer();
  for (final change in _bridgeChanges) {
    if (!names.contains(change.entry.name)) continue;
    final file = ImportRef.app(change.file.substring('lib/'.length));
    imports.addAll(change.imports);
    changesCode
      ..writeln('  (')
      ..writeln('    entry: ${SmfNames.dartString(change.entry.name)},')
      ..writeln('    what: ${SmfNames.dartString(change.what)},')
      ..writeln('    change: () => ${change.call(prefixOf(file))},')
      ..writeln('  ),');
  }
  final restoresCode = StringBuffer();
  for (final restore in _bridgeRestores) {
    if (!names.contains(restore.entry.name)) continue;
    final file = ImportRef.app(restore.file.substring('lib/'.length));
    imports.addAll(restore.imports);
    restoresCode.writeln('  () => ${restore.call(prefixOf(file))},');
  }
  final directives = [
    for (final import in ImportRef.merge(
      [
        ...imports,
        for (final MapEntry(key: uri, value: prefix) in prefixes.entries)
          ImportRef(uri, prefix: prefix),
      ],
      appName: packageName,
    ))
      import.toDirective(packageName),
  ];
  // A list of functions is no constant, and an empty one is.
  final changes = changesCode.isEmpty
      ? 'const List<BridgeChange> bridgeChanges = [];'
      : 'final List<BridgeChange> bridgeChanges = [\n$changesCode];';
  final restores = restoresCode.isEmpty
      ? 'const List<Future<void> Function()> bridgeRestores = [];'
      : 'final List<Future<void> Function()> bridgeRestores = [\n'
          '$restoresCode];';
  return {
    stateBridgesFile: '''
// The bridges of the state manager of the app and the changes of their
// values, which the matrix of SMF writes from the data of the state
// management role and from the roles of the app for the test of the role,
// state_bridges_test.dart.
${directives.join('\n')}

/// An entry of the app: its name, the function that returns the listenable
/// of its value, and its watcher, a widget that reads the bridge of the
/// entry as the code of the app does, which the provider of the role gives,
/// and calls seen with the value each time it builds.
typedef BridgeEntry = ({
  String name,
  ValueListenable<Object?> Function() listenable,
  Widget Function(void Function(Object? value) seen) watch,
});

/// The entries of the app, in the order of the state management role.
final List<BridgeEntry> bridgeEntries = [
$entriesCode];

/// A change of the value of an entry through the controller of its role:
/// the name of the entry, what the change is, and the call.
typedef BridgeChange = ({
  String entry,
  String what,
  Future<void> Function() change,
});

/// The changes that the test makes, in their order.
$changes

/// What the test puts back when it ends, through the controllers of the
/// roles of the app: the values that they had at the start, where a
/// controller can take a value back. No call takes a new account away.
$restores

/// Calls [seen] with [value], and shows nothing.
Widget _shown(void Function(Object? value) seen, Object? value) {
  seen(value);
  return const SizedBox.shrink();
}
''',
  };
}

/// The test of the router role that the CLI keeps in its
/// `app_tests/router_walk`, for the apps with the role, whichever module
/// provides it, that [among] accepts, or all of them: it starts the app
/// with `main()` and goes to each location of the app that needs no
/// values, at most [routerWalkLimit], with `go()` of the navigator of the
/// role. Each must show the page named after its route on top of the
/// innermost navigator on the screen, and the screen of the route, without
/// an `ErrorWidget` on the screen or an error that Flutter reports.
///
/// In an app with guards of the routes, the walk expects what the role
/// says. For a location that a guard keeps the user from, that is the page
/// and the screen of the target of that guard (`redirectOf()` of the
/// role): every location outside the flow of a gate, and for a guard that
/// stands for a condition, only the locations of the routes that ask for
/// the condition. The target of a gate takes the place of the stack, and
/// that of a guard of a condition opens over the page that the walk is on:
/// either way it is the page on top, which the walk looks at. For any other
/// location in a flow that is over, it is the screen that the app starts on
/// (`flowIsOver()` of the role). So its probe, `probeRoutes()`, which the
/// start check runs on a device, holds whichever guards allow there, where
/// no test can open one, such as a guard that asks for a signed-in user.
/// The test itself first fails on each guard that does not allow, by its
/// name, a guard of a condition too: under `flutter test`, the module of a
/// guard opens it for the tests of the app, in the mocks of its app test
/// ([MatrixAppTest.mocks]), so that the walk reaches every route outside
/// the flows and the tests of the other modules see the screens that they
/// expect. The screens of a flow are then for the tests of its module,
/// since the router shows them only while the guard does not allow.
///
/// The test knows only the role. The matrix writes the locations of each
/// app for it, from the routes and the guards of its router role, into
/// [routerWalkFile], next to the walk in
/// `integration_test/router_walk/walk.dart`. The matrix of the fixtures
/// runs it too, only in the apps with every module, which run other tests
/// already.
Future<MatrixAppTest> routerWalkAppTest({
  bool Function(MatrixApp app)? among,
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/router_walk',
      appliesTo: (app) =>
          app.hook!.presentRoles.contains(routerRole) &&
          (among?.call(app) ?? true),
      generatedFiles: _walkedLocationsOf,
      roles: {routerRole},
      startProbe: const MatrixStartProbe(
        'integration_test/router_walk/walk.dart',
        'probeRoutes',
      ),
    );

/// The path in an app of the locations that the walk of the test of the
/// router role goes to, which the matrix writes: `walkedLocations`, the
/// locations of the routes that need no values, each with the full name of
/// its route ([FacadeRoute.fullName]), the location, created as `const`
/// from its class of the navigation of the role, and the type of the screen
/// that the route shows. They are in the order of the routes of the app
/// ([RouterFacade.routes]).
///
/// The file also says what the router shows for each of them, with two
/// functions that every app gets, so that the walk is the same in an app
/// with guards of the routes ([RouterFacade.guards]) and in one without,
/// which has nothing of what the role generates for them:
/// - `shownFor(walked)`, the full name of the route and the type of the
///   screen that the router shows when it is asked to show `walked`, a
///   `ShownScreen`. In an app without guards, those are the ones of
///   `walked`. In an app with guards, they are the ones of the target of
///   the guard that keeps the user from `walked`, as `redirectOf()` of the
///   role says; else `startOfApp` for a location in a flow that is over,
///   as `flowIsOver()` of the role says; else the ones of `walked`. The
///   targets are in `guardTargets`, in the order of the guards, those of
///   the gates first and then those of the guards that stand for a
///   condition, each once, also those that are not among the first
///   [routerWalkLimit] locations.
///   `startOfApp` is the screen that the app starts on: that of the route
///   that the role chose ([RouterRole.startIn]), with the name of that
///   route, or the fallback start screen of the app entry role
///   ([AppEntryRole.fallbackStartScreen]) without the name of a route, in
///   an app that no route can start;
/// - `closedGuards()`, the full names of the guards that do not allow, in
///   the order of `routeGuards` of the role, a guard whose condition does
///   not hold among them; none in an app without guards.
const routerWalkFile = 'integration_test/router_walk/locations.dart';

/// The most locations that the walk of the test of the router role goes
/// to, the first of [routerWalkFile].
const routerWalkLimit = 20;

/// The file at [routerWalkFile] of [app], an app of the matrix with the
/// router role, whose package is [packageName].
///
/// It imports the navigation of the role without a prefix, since the names
/// of its classes differ from those of the file, and the file of every
/// screen once, with a prefix of its own, `screen0`, `screen1`, ..., so
/// that no name clashes. In an app with guards it imports the file of the
/// role that has them too, without a prefix either.
Map<String, String> _walkedLocationsOf(MatrixApp app, String packageName) {
  final input = routerRole.hookInput(app.hook!);
  final facade = routerRole.facadeOf(input);
  final routes = [
    for (final route in facade.routes)
      if (!route.hasRequiredParams) route,
  ].take(routerWalkLimit);
  final screens = <String, String>{};
  String prefixOf(ImportRef import) => screens.putIfAbsent(
        import.resolveUri(packageName),
        () => 'screen${screens.length}',
      );
  String walked(FacadeRoute route) {
    final screen = route.route.screen;
    return '  (\n'
        '    route: ${SmfNames.dartString(route.fullName)},\n'
        '    location: ${route.locationClass}(),\n'
        '    screen: ${prefixOf(screen.import)}.${screen.className},\n'
        '  ),\n';
  }

  final locations = routes.map(walked).join();
  // Each target once: two guards may show the same one, such as a gate and
  // a guard that stands for a condition.
  final targets = {for (final guard in facade.guards) guard.target};
  const fallback = AppEntryRole.fallbackStartScreen;
  final guards = targets.isEmpty
      ? _withoutGuards
      : _withGuards(
          targets: targets.map(walked).join(),
          start: switch (routerRole.startIn(input)) {
            final start? => (
                route: SmfNames.dartString(start.fullName),
                screen: '${prefixOf(start.route.screen.import)}.'
                    '${start.route.screen.className}',
              ),
            null => (
                route: 'null',
                screen: '${prefixOf(fallback.importRef)}.${fallback.name}',
              ),
          },
        );
  String ofRole(String file) =>
      ImportRef.app(file.substring('lib/'.length)).resolveUri(packageName);
  final imports = [
    "import '${ofRole(RouterRole.navigationFile)}';",
    if (targets.isNotEmpty) "import '${ofRole(RouterRole.appRouterFile)}';",
    for (final MapEntry(key: uri, value: prefix) in screens.entries)
      "import '$uri' as $prefix;",
  ]..sort();
  return {
    routerWalkFile: '''
// The locations of the app that need no values, at most $routerWalkLimit,
// and what the router shows for each, which the matrix of SMF writes from
// the data of the router role of the app for the walk of its routes,
// walk.dart.
${imports.join('\n')}

/// A location of the app that needs no values: the full name of its route,
/// the location, and the type of the screen that the route shows.
typedef WalkedLocation = ({String route, AppLocation location, Type screen});

/// What the router shows for a location: the full name of the route of the
/// page on top, or `null` for a screen that is no route of a module, and
/// the type of the screen.
typedef ShownScreen = ({String? route, Type screen});

/// The locations of the app that need no values, in the order of the
/// routes of the app.
const List<WalkedLocation> walkedLocations = [
$locations];
$guards''',
  };
}

/// What [routerWalkFile] says of the guards in an app without guards, which
/// has none of `redirectOf()`, `flowIsOver()` and `routeGuards` of the
/// router role.
const _withoutGuards = '''

/// What the router shows when it is asked to show [walked]: the page and
/// the screen of [walked] itself, since no module of the app has a guard of
/// the routes.
ShownScreen shownFor(WalkedLocation walked) =>
    (route: walked.route, screen: walked.screen);

/// The full names of the guards of the routes that do not allow: none,
/// since no module of the app has a guard.
List<String> closedGuards() => const [];
''';

/// What [routerWalkFile] says of the guards in an app with guards, whose
/// targets are [targets], each as a location of the walk, and which starts
/// on the screen [start]: the code of the full name of its route, or of
/// `null` for the fallback start screen, and the code of the type of the
/// screen.
String _withGuards({
  required String targets,
  required ({String route, String screen}) start,
}) =>
    '''

/// The targets of the guards of the routes of the app, in the order of the
/// guards: the location that the router shows while a guard does not
/// allow.
const List<WalkedLocation> guardTargets = [
$targets];

/// The screen that the app starts on, which the router shows in place of a
/// location in a flow that is over: that of the route that starts the app,
/// or the fallback start screen of the app entry, which is no route, in an
/// app that no route can start.
const ShownScreen startOfApp = (
  route: ${start.route},
  screen: ${start.screen},
);

/// What the router shows on top when it is asked to show [walked], as the
/// router role says: the target of the guard that keeps the user from it
/// (redirectOf()), in place of the stack for a gate, and over the page that
/// the user is on for a guard of a condition that [walked] asks for; or
/// else the screen that the app starts on if the flow of [walked] is over
/// (flowIsOver()), or else the page and the screen of [walked] itself.
ShownScreen shownFor(WalkedLocation walked) {
  final target = ${RouterRole.redirectOf}(walked.route);
  if (target != null) {
    final shown = guardTargets.firstWhere(
      (shown) => shown.route == target.routeName,
    );
    return (route: shown.route, screen: shown.screen);
  }
  if (${RouterRole.flowIsOver}(walked.route)) return startOfApp;
  return (route: walked.route, screen: walked.screen);
}

/// The full names of the guards of the routes that do not allow, in the
/// order of the guards.
List<String> closedGuards() => [
  for (final guard in ${RouterRole.routeGuards})
    if (!guard.allows.value) guard.name,
];
''';

/// The path in an app of what the matrix writes for the tests of the
/// settings screen role that the CLI keeps in its
/// `app_tests/settings_screen_role`: `settingsLocation`, the location of the
/// route that the provider of the role names as the settings screen
/// ([SettingsScreenRole.screenIn]), created as `const` from its class of
/// the navigation of the router role, `settingsScreen`, the type of the
/// screen that the route shows, `settingsEntries`, the types of the
/// widgets of the entries that the screen shows when a test reads it, in
/// the order of the role ([SettingsScreenRole.entriesIn]), and
/// `hiddenSettingsEntries`, those of the entries that it does not show
/// then. The two are getters, which ask the function of each entry that
/// has one ([SettingsEntry.showIf]).
const settingsScreenFile = 'test/settings_screen_role/settings.dart';

/// The file at [settingsScreenFile] of [app], an app of the matrix with
/// the settings screen role, whose package is [packageName].
///
/// It imports the navigation of the router role without a prefix, since the
/// names of its classes differ from those of the file, the file of the
/// screen with the prefix `screen`, and the file of every entry and of every
/// function of an entry once, with a prefix of its own, `entry0`, `entry1`,
/// ..., so that no name clashes. Throws a [StateError] if the provider of
/// the role names no route of its own, which the rules of the role report
/// in an app of the matrix.
Map<String, String> _settingsOf(MatrixApp app, String packageName) {
  final input = settingsScreenRole.hookInput(app.hook!);
  final route = _settingsRouteOf(app, input);
  final screen = route.route.screen;
  final prefixes = {screen.import.resolveUri(packageName): 'screen'};
  String prefixOf(ImportRef import) => prefixes.putIfAbsent(
        import.resolveUri(packageName),
        () => 'entry${prefixes.length - 1}',
      );
  final shown = StringBuffer();
  final hidden = StringBuffer();
  for (final entry in settingsScreenRole.entriesIn(input)) {
    // The template of the role rejects an entry whose widget or whose
    // function is not in a file of the app, so each has an import.
    final widget = entry.widget.codeWith(prefixOf(entry.widget.import!));
    final showIf = entry.showIf;
    if (showIf == null) {
      shown.writeln('  $widget,');
      continue;
    }
    final asked = '${showIf.codeWith(prefixOf(showIf.import))}()';
    shown.writeln('  if ($asked) $widget,');
    hidden.writeln('  if (!$asked) $widget,');
  }
  final imports = [
    "import '${_navigationOf(packageName)}';",
    for (final MapEntry(key: uri, value: prefix) in prefixes.entries)
      "import '$uri' as $prefix;",
  ]..sort();
  return {
    settingsScreenFile: '''
// The settings screen of the app and its entries, which the matrix of SMF
// writes from the data of the settings screen role of the app for the
// tests of the role, settings_screen_test.dart and
// settings_entries_test.dart.
${imports.join('\n')}

/// The location of the route that shows the settings screen.
const AppLocation settingsLocation = ${route.locationClass}();

/// The type of the settings screen.
const Type settingsScreen = screen.${screen.className};

/// The types of the widgets of the entries that the settings screen shows
/// now, in the order in which it shows them: an entry with a function that
/// says whether it shows only while the function returns true.
List<Type> get settingsEntries => [
$shown];

/// The types of the widgets of the entries that the settings screen does
/// not show now: those whose function returns false.
List<Type> get hiddenSettingsEntries => [${hidden.isEmpty ? '' : '\n$hidden'}];
''',
  };
}

/// The route that the provider of the settings screen role names as the
/// settings screen in [input], the input of the role in [app]. Throws a
/// [StateError] if it names no route of its own, which the rules of the
/// role report in an app of the matrix.
FacadeRoute _settingsRouteOf(
  MatrixApp app,
  RoleHookInput<SettingsData> input,
) {
  final route = settingsScreenRole.screenIn(input);
  if (route == null) {
    throw StateError(
      'No module of ${app.name} names a route of its own as the settings '
      'screen.',
    );
  }
  return route;
}

/// The URI of the navigation of the router role in the app whose package
/// is [packageName], which has the classes of the locations of the app.
String _navigationOf(String packageName) => ImportRef.app(
      RouterRole.navigationFile.substring('lib/'.length),
    ).resolveUri(packageName);

/// The path in an app of what the matrix writes for the tests of the
/// settings screen in each language that the settings module keeps in its
/// `app_tests/settings`: `appLanguages`, the codes of the languages of the
/// app ([LocalizationRole.localesIn]), and `chooseLanguage()`, which
/// chooses one of them for the app as its user does and completes once the
/// app saved the choice.
const settingsLanguagesFile = 'test/settings_languages.dart';

/// The file at [settingsLanguagesFile] of [app], an app of the matrix whose
/// package is [packageName].
///
/// In an app with the localization role, the languages are those of the
/// role, and choosing one goes through `appLocale` of the file of the role,
/// which the root of the app follows and which saves the choice in the
/// preferences of the app. An app without the role is in English, and has
/// no language to choose.
Map<String, String> _settingsLanguagesOf(MatrixApp app, String packageName) {
  const about = '''
// The languages of the app, which the matrix of SMF writes from the
// localization role of the app for the tests of the settings screen in each
// language, settings_language_test.dart and settings_reading_test.dart.''';
  final hook = app.hook!;
  if (!hook.presentRoles.contains(localizationRole)) {
    return {
      settingsLanguagesFile: '''
$about

/// The codes of the languages of the app: it has no texts in other
/// languages, so it is in English.
const List<String> appLanguages = ['en'];

/// The app has one language, so there is none to choose.
Future<void> chooseLanguage(String language) async {}
''',
    };
  }
  final languages = [
    for (final language
        in localizationRole.localesIn(localizationRole.hookInput(hook)))
      SmfNames.dartString(language),
  ];
  final appLocale = ImportRef.app(
    LocalizationRole.appLocaleFile.substring('lib/'.length),
  ).resolveUri(packageName);
  return {
    settingsLanguagesFile: '''
$about
import 'dart:ui';

import '$appLocale';

/// The codes of the languages of the app, the first of which the app is in
/// when the device asks for none of them.
const List<String> appLanguages = [${languages.join(', ')}];

/// Chooses [language], one of [appLanguages], as the language of the app,
/// as its user does. The app saves the choice in its preferences, and the
/// future completes once it did.
Future<void> chooseLanguage(String language) =>
    appLocale.choose(Locale(language));
''',
  };
}

/// The path in an app of what the matrix writes for the tests of the home
/// module: `homeTexts`, the texts of the screen of the module
/// ([HomeModule.texts]), each by its name, in each language of the app, by
/// the code of the language. The languages are those of the localization
/// role of the app ([LocalizationRole.localesIn]), in its order, and English
/// alone in an app without the role, whose screen has the English texts.
const homeTextsFile = 'test/home/texts.dart';

/// The file at [homeTextsFile] of [app], an app of the matrix.
///
/// A text of the module without a translation into a language of the app
/// is the English one there, as the localization role says of the texts of
/// an app.
Map<String, String> _homeTextsFileOf(MatrixApp app) {
  final texts = _textsByLanguageOf(app, HomeModule.texts);
  return {
    homeTextsFile: '''
// The texts of the start screen of the home module in each language of the
// app, which the matrix of SMF writes from the texts of the module and the
// languages of the localization role of the app for the tests of the
// module, in test/home.

/// The texts of the screen by the code of each language of the app, the
/// first of which the app uses when the device asks for none of them: each
/// text by its name in the module. An app without the localization role
/// has the English texts alone.
const Map<String, Map<String, String>> homeTexts = {
$texts};
''',
  };
}

/// The path in an app of what the matrix writes for the tests of the group
/// and of the back button of the settings screen that the settings module
/// keeps in its `app_tests/settings`: `settingsEntryCount`, how many
/// entries the screen shows when a test reads it, and
/// `settingsInMainNavigation`, whether the screen is a destination of the
/// main navigation of the app.
const settingsOfAppFile = 'test/settings_of_app.dart';

/// The file at [settingsOfAppFile] of [app], an app of the matrix with the
/// settings screen role, whose package is [packageName].
///
/// The entries are those of the role ([SettingsScreenRole.entriesIn]). An
/// entry with a function that says whether it shows
/// ([SettingsEntry.showIf]) counts only while the function returns true,
/// so the count is a getter, which asks the functions through an import of
/// the file of each with a prefix of its own. While the screen has no entry
/// to show, it has the note of the module for the developer of the app.
/// The screen is a destination when the app has the layout role and the
/// route of the settings screen ([SettingsScreenRole.screenIn]) is one of
/// the destinations of that role ([LayoutRole.destinationsIn]). The router
/// role refuses to push a location of the main navigation over it, so the
/// test of the back button pushes the screen only where it is no
/// destination.
Map<String, String> _settingsOfAppOf(MatrixApp app, String packageName) {
  final input = settingsScreenRole.hookInput(app.hook!);
  final destination = _settingsInMainNavigationOf(app);
  final entries = settingsScreenRole.entriesIn(input);
  final prefixes = <String, String>{};
  final counted = StringBuffer();
  for (final entry in entries) {
    final name = SmfNames.dartString(entry.widget.name);
    if (entry.showIf case final showIf?) {
      final prefix = prefixes.putIfAbsent(
        showIf.import.resolveUri(packageName),
        () => 'entry${prefixes.length}',
      );
      counted.writeln('  if (${showIf.codeWith(prefix)}()) $name,');
    } else {
      counted.writeln('  $name,');
    }
  }
  final imports = [
    for (final MapEntry(key: uri, value: prefix) in prefixes.entries)
      "import '$uri' as $prefix;",
  ]..sort();
  final count = prefixes.isEmpty ? '${entries.length}' : '[\n$counted].length';
  return {
    settingsOfAppFile: '''
// What the settings screen has in the app and where it is, which the matrix
// of SMF writes from the settings screen role and the layout role of the
// app for the tests of the settings module, settings_group_test.dart and
// settings_back_test.dart.
${imports.isEmpty ? '' : '${imports.join('\n')}\n'}
/// How many entries the settings screen shows now: the settings of the
/// modules of the app, an entry with a function that says whether it shows
/// only while the function returns true. Without any, the screen has a note
/// for the developer of the app.
int get settingsEntryCount => $count;

/// Whether the settings screen is a destination of the main navigation of
/// the app. Code cannot push such a screen on top of another one.
const bool settingsInMainNavigation = $destination;
''',
  };
}

/// Whether the settings screen of [app], an app of the matrix with the
/// settings screen role, is a destination of its main navigation: the app
/// has the layout role, and the route of the screen
/// ([SettingsScreenRole.screenIn]) is one of the destinations of that role
/// ([LayoutRole.destinationsIn]).
bool _settingsInMainNavigationOf(MatrixApp app) {
  final hook = app.hook!;
  final screen =
      settingsScreenRole.screenIn(settingsScreenRole.hookInput(hook));
  return hook.presentRoles.contains(layoutRole) &&
      layoutRole
          .destinationsIn(layoutRole.hookInput(hook))
          .any((route) => route.fullName == screen?.fullName);
}

/// The test of the DI role that the CLI keeps in its `app_tests/di_role`,
/// for the apps with the role, whichever module provides it, whose modules
/// register services, at least one of each of [lifetimes]: once the
/// start-up of the app ran, every service resolves, a singleton and a lazy
/// singleton to one instance; `resetDependencies()` removes them all, and
/// `registerDependencies()` registers them again.
///
/// The test knows only the role. The matrix writes the services of each
/// app for it, from the registrations of its DI role, into
/// [registeredServicesFile]. The matrix of the fixtures runs it too, in the
/// apps whose services have every lifetime. Its probe, `probeServices()` of
/// `integration_test/di_role/probe.dart`, resolves each service on a device
/// for the start check, a singleton and a lazy singleton twice, without
/// calling it or resetting the container.
Future<MatrixAppTest> diRoleAppTest({
  Set<DiLifetime> lifetimes = const {},
}) async =>
    MatrixAppTest(
      '${await appTestsDirectoryOf('smf_flutter_cli')}/di_role',
      appliesTo: (app) {
        if (!app.hook!.presentRoles.contains(diRole)) return false;
        final registered = {
          for (final registration in _servicesOf(app)) registration.lifetime,
        };
        return registered.isNotEmpty && registered.containsAll(lifetimes);
      },
      generatedFiles: _registeredServicesOf,
      roles: {diRole},
      startProbe: const MatrixStartProbe(
        'integration_test/di_role/probe.dart',
        'probeServices',
      ),
    );

/// The path in an app of the services that its modules register, which the
/// matrix writes for the test of the DI role: `registeredServices`, the
/// services in the order of their registration ([DiGraph.ordered]), each
/// with its name, such as `FixtureZone "utc"`, its lifetime, such as
/// `lazySingleton`, and a function that resolves it with `resolve()` of the
/// service locator of the role, by its type and its instance name.
const registeredServicesFile =
    'integration_test/di_role/registered_services.dart';

/// The file at [registeredServicesFile] of [app], an app of the matrix with
/// the DI role, whose package is [packageName].
///
/// It imports the service locator with the prefix `locator`, and the file
/// of every type of a service once, with a prefix of its own, `di0`, `di1`,
/// ..., so that no name clashes.
Map<String, String> _registeredServicesOf(
  MatrixApp app,
  String packageName,
) {
  final locator = ImportRef.app(
    DiRole.serviceLocatorFile.substring('lib/'.length),
  ).resolveUri(packageName);
  final prefixes = <String, String>{locator: 'locator'};
  String typeOf(TypeRef type) => switch (type.import) {
        null => type.name,
        final import => type.codeWith(
            prefixes.putIfAbsent(
              import.resolveUri(packageName),
              () => 'di${prefixes.length - 1}',
            ),
          ),
      };
  final services = StringBuffer();
  for (final registration in _servicesOf(app)) {
    final name = switch (registration.instanceName) {
      null => '',
      final name => 'instanceName: ${SmfNames.dartString(name)}',
    };
    services
      ..writeln('  (')
      ..writeln('    name: ${SmfNames.dartString('${registration.key}')},')
      ..writeln("    lifetime: '${registration.lifetime.name}',")
      ..writeln(
        '    resolve: () => '
        'locator.resolve<${typeOf(registration.type)}>($name),',
      )
      ..writeln('  ),');
  }
  final imports = [
    for (final MapEntry(key: uri, value: prefix) in prefixes.entries)
      "import '$uri' as $prefix;",
  ]..sort();
  return {
    registeredServicesFile: '''
// The services that the modules of the app register in its DI container,
// which the matrix of SMF writes from the data of the DI role of the app
// for the test of the role, di_role_test.dart.
${imports.join('\n')}

/// A service that the modules of the app register: its name, its lifetime,
/// and a function that resolves it with resolve() of the service locator.
typedef RegisteredService = ({
  String name,
  String lifetime,
  Object Function() resolve,
});

/// The services that the modules of the app register, in the order of
/// their registration.
final List<RegisteredService> registeredServices = [
$services];
''',
  };
}

/// The registrations of the DI role of [app], in the order of their
/// registration.
List<DiRegistration> _servicesOf(MatrixApp app) =>
    diRole.graphOf(diRole.hookInput(app.hook!)).ordered;

/// The path in an app of what the matrix writes for the tests of the
/// onboarding module: `startScreen`, the type of the screen that the app
/// starts on, which the app shows once the onboarding is finished.
const onboardingStartScreenFile = 'test/onboarding/start_screen.dart';

/// The file at [onboardingStartScreenFile] of [app], an app of the matrix
/// with the router role, whose package is [packageName]: the screen of the
/// route that the router role chose to start the app on, or the fallback
/// start screen of the app entry role when no route of its modules can
/// start it.
///
/// It imports the file of the screen with the prefix `screen`.
Map<String, String> _startScreenFileOf(MatrixApp app, String packageName) {
  final (import, screen) = _startScreenClassOf(app);
  return {
    onboardingStartScreenFile: '''
// The screen that the app starts on, which the matrix of SMF writes from
// the data of the router role of the app for the tests of the onboarding
// module that start the app.
import '${import.resolveUri(packageName)}' as screen;

/// The type of the screen that the app starts on: that of the route that
/// the router role chose, or the fallback start screen of the app entry
/// role in an app that no route can start.
const Type startScreen = screen.$screen;
''',
  };
}

/// The path in an app of what the matrix writes for the tests of the first
/// launch and of the question of the onboarding module: `onboardingTexts`,
/// the texts of the module ([OnboardingModule.texts]), each by its name, in
/// each language of the app, by the code of the language. The languages are
/// those of the localization role of the app
/// ([LocalizationRole.localesIn]), in its order, and English alone in an app
/// without the role, whose onboarding has the English texts.
const onboardingTextsFile = 'test/onboarding/texts.dart';

/// The file at [onboardingTextsFile] of [app], an app of the matrix.
///
/// A text of the module without a translation into a language of the app
/// is the English one there, as the localization role says of the texts of
/// an app.
Map<String, String> _onboardingTextsFileOf(MatrixApp app) {
  final texts = _textsByLanguageOf(app, OnboardingModule.texts);
  return {
    onboardingTextsFile: '''
// The texts of the onboarding in each language of the app, which the
// matrix of SMF writes from the texts of the onboarding module and the
// languages of the localization role of the app for the tests of the
// module, first_launch_test.dart and question_test.dart.

/// The texts of the onboarding by the code of each language of the app,
/// the first of which the app uses when the device asks for none of them:
/// each text by its name in the module. An app without the localization
/// role has the English texts alone.
const Map<String, Map<String, String>> onboardingTexts = {
$texts};
''',
  };
}

/// The path in an app of what the matrix writes for the test of the
/// language of the messages of Firebase Authentication that the
/// firebase_auth module keeps in its `app_tests/firebase_auth`:
/// `messageLanguages`, the codes of the languages in which the app asks
/// Firebase for its messages, those of the app
/// ([LocalizationRole.localesIn]), and `chooseLanguage()`, which chooses
/// one of them for the app as its user does, or lets the app follow the
/// device again.
const messageLanguagesFile = 'test/firebase_auth/languages.dart';

/// The file at [messageLanguagesFile] of [app], an app of the matrix whose
/// package is [packageName].
///
/// In an app with the localization role, the languages are those of the
/// role, and choosing one goes through `appLocale` of the file of the role.
/// An app without the role asks Firebase for no language, so the file has
/// none, and nothing to choose.
Map<String, String> _messageLanguagesOf(MatrixApp app, String packageName) {
  const about = '''
// The languages in which the app asks Firebase Authentication for its
// messages, which the matrix of SMF writes from the localization role of
// the app for the test of the calls of the firebase_auth module,
// calls_test.dart.''';
  final hook = app.hook!;
  if (!hook.presentRoles.contains(localizationRole)) {
    return {
      messageLanguagesFile: '''
$about

/// The codes of the languages in which the app asks for the messages: the
/// app has no languages of its own, so it asks for none, and Firebase sends
/// each message in the language of its template.
const List<String> messageLanguages = [];

/// The app has no language to choose.
Future<void> chooseLanguage(String? language) async {}
''',
    };
  }
  final languages = [
    for (final language
        in localizationRole.localesIn(localizationRole.hookInput(hook)))
      SmfNames.dartString(language),
  ];
  final appLocale = ImportRef.app(
    LocalizationRole.appLocaleFile.substring('lib/'.length),
  ).resolveUri(packageName);
  return {
    messageLanguagesFile: '''
$about
import 'dart:ui';

import '$appLocale';

/// The codes of the languages in which the app asks for the messages:
/// those of the app, the first of which the app is in when the device asks
/// for none of them.
const List<String> messageLanguages = [${languages.join(', ')}];

/// Chooses [language], one of [messageLanguages], as the language of the
/// app, as its user does, or with `null` lets the app follow the languages
/// of the device again.
Future<void> chooseLanguage(String? language) =>
    appLocale.choose(language == null ? null : Locale(language));
''',
  };
}

/// The path in an app of what the matrix writes for the tests of the
/// sign-in module: `startScreen`, the type of the screen that the app
/// starts on, which the app shows once its user may see it; `otherPages`,
/// a location of the app that is neither the one that the app starts on nor
/// in the flow of a guard, with the type of its screen, or nothing in an
/// app without such a route; `settingsLocation` and `settingsScreen`, the
/// location of the route that the provider of the settings screen role
/// names as the settings screen and the type of that screen,
/// `settingsInMainNavigation`, whether that screen is a destination of the
/// main navigation of the app, and `accountEntry`, the type of the widget
/// of the entry that the module gives that screen; and `signInTexts`, the
/// texts of the module
/// ([SignInModule.texts]), each by its name, in each language of the app,
/// by the code of the language. The languages are those of the
/// localization role of the app
/// ([LocalizationRole.localesIn]), in its order, and English alone in an
/// app without the role, whose screens have the English texts.
const signInOfAppFile = 'test/sign_in/of_app.dart';

/// The file at [signInOfAppFile] of [app], an app of the matrix with the
/// router role and the settings screen role, whose package is
/// [packageName].
///
/// The screen that the app starts on is that of the route that the router
/// role chose, or the fallback start screen of the app entry role when no
/// route of its modules can start it; the file imports its file with the
/// prefix `screen`. The settings screen and the entry come from the data of
/// the settings screen role, whichever module provides it: the entry is
/// the one that the module gave the role. The screen is a destination by
/// the layout role of the app. The router role refuses to push a location
/// of the main navigation over it, so the tests push the settings screen
/// over another page only where it is no destination. A text of the module
/// without a translation into a language of the app is the English one
/// there, as the localization role says of the texts of an app.
Map<String, String> _signInOfAppOf(MatrixApp app, String packageName) {
  final (import, screen) = _startScreenClassOf(app);
  final texts = _textsByLanguageOf(app, SignInModule.texts);
  // A page that a user may be on other than the one that the app starts
  // on: a route that needs no values, in no flow of a guard, that asks for
  // no condition.
  final input = routerRole.hookInput(app.hook!);
  final facade = routerRole.facadeOf(input);
  final start = routerRole.startIn(input);
  final inFlows = {
    for (final guard in facade.guards)
      for (final route in guard.flow) route.fullName,
  };
  final other = [
    for (final route in facade.routes)
      if (!route.hasRequiredParams &&
          route.fullName != start?.fullName &&
          !inFlows.contains(route.fullName) &&
          route.route.conditions.isEmpty)
        route,
  ].firstOrNull;
  final otherScreen = other?.route.screen;
  final otherPage = other == null
      ? ''
      : '  (location: ${other.locationClass}(), '
          'screen: other.${otherScreen!.className}),\n';
  final otherImport = otherScreen == null
      ? ''
      : "import '${otherScreen.import.resolveUri(packageName)}' "
          'as other;\n';
  final settingsInput = settingsScreenRole.hookInput(app.hook!);
  final settings = _settingsRouteOf(app, settingsInput);
  final entries = [
    for (final RoleData(:value, :origin) in settingsInput.data)
      if (value is SettingsEntry &&
          origin == const ModuleOrigin(SignInModule.id))
        value,
  ];
  if (entries.length != 1) {
    throw StateError(
      'The module ${SignInModule.id} gives the settings screen of '
      '${app.name} ${entries.length} entries, rather than the entry of the '
      'account alone.',
    );
  }
  final entry = entries.single.widget;
  final settingsScreen = settings.route.screen;
  return {
    signInOfAppFile: '''
// What the tests of the sign-in module, in test/sign_in, need to know of
// the app, which the matrix of SMF writes from the data of the router role
// of the app and of the settings screen role of the app, from the texts of
// the module and from the languages of the localization role of the app.
import '${_navigationOf(packageName)}';
import '${entry.import!.resolveUri(packageName)}' as entry;
import '${settingsScreen.import.resolveUri(packageName)}' as settings;
${otherImport}import '${import.resolveUri(packageName)}' as screen;

/// The type of the screen that the app starts on: that of the route that
/// the router role chose, or the fallback start screen of the app entry
/// role in an app that no route can start.
const Type startScreen = screen.$screen;

/// A location of the app that is neither the one that the app starts on
/// nor in the flow of a guard, with the type of its screen, for a user who
/// is somewhere else in the app; empty in an app without such a route.
const List<({AppLocation location, Type screen})> otherPages = [
$otherPage];

/// The location of the route that shows the settings screen.
const AppLocation settingsLocation = ${settings.locationClass}();

/// The type of the settings screen.
const Type settingsScreen = settings.${settingsScreen.className};

/// Whether the settings screen is a destination of the main navigation of
/// the app. Code cannot push such a screen on top of another one.
const bool settingsInMainNavigation = ${_settingsInMainNavigationOf(app)};

/// The type of the widget of the entry of the account on the settings
/// screen.
const Type accountEntry = ${entry.codeWith('entry')};

/// The texts of the screens of sign-in by the code of each language of the
/// app, the first of which the app uses when the device asks for none of
/// them: each text by its name in the module. An app without the
/// localization role has the English texts alone.
const Map<String, Map<String, String>> signInTexts = {
$texts};
''',
  };
}

/// The values that the test of the paywall module gives the keys of the
/// module in .env, the same in every app: an address of the terms of use,
/// which its link opens, and none of the privacy policy, whose link the
/// paywall then leaves out and whose key its note for the developer names.
Map<String, String?> _paywallLinksOf(MatrixApp app) => {
      PaywallModule.termsKey.name: 'https://example.com/terms',
      PaywallModule.privacyKey.name: '',
    };

/// The address of the tests in `.env` for the key of the email_feedback
/// module, with a `+`, which the link of a mail must keep as `%2B`: with
/// it, the provider of the feedback role has what it needs in the tests of
/// every app, as the role asks of the mocks of every provider.
Map<String, String?> _emailFeedbackAddressOf(MatrixApp app) => {
      EmailFeedbackModule.addressKey.name: 'feedback+tests@example.com',
    };

/// The path in an app of what the matrix writes for the tests of the
/// email_feedback module: `emailFeedbackTexts`, the texts of the module
/// ([EmailFeedbackModule.texts]), each by its name, in each language of the
/// app, by the code of the language, and `releaseFlavor`, the flavor for a
/// release ([AppEntryRole.releaseFlavor]), which the mail does not name. The
/// languages are those of the localization role of the app
/// ([LocalizationRole.localesIn]), in its order, and English alone in an app
/// without the role.
const emailFeedbackOfAppFile = 'test/email_feedback/of_app.dart';

/// The file at [emailFeedbackOfAppFile] of [app], an app of the matrix with
/// the email_feedback module.
Map<String, String> _emailFeedbackOfAppOf(MatrixApp app, String packageName) {
  final texts = _textsByLanguageOf(app, EmailFeedbackModule.texts);
  return {
    emailFeedbackOfAppFile: '''
// The texts of the email_feedback module in each language of the app, and
// the flavor for a release, which the matrix of SMF writes from the texts of
// the module, the languages of the localization role of the app and the
// flavors of the app entry role for the tests of the module, in
// test/email_feedback.

/// The texts of the module by their names, by the code of each language of
/// the app, the first of which the app uses when the device asks for none
/// of them. An app without the localization role has the English texts
/// alone.
const Map<String, Map<String, String>> emailFeedbackTexts = {
$texts};

/// The flavor for a release, which users install from a store: the mail
/// does not name it.
const String releaseFlavor = ${SmfNames.dartString(AppEntryRole.releaseFlavor.name)};
''',
  };
}

/// The path in an app of what the matrix writes for the tests of the
/// paywall module: `startScreen`, the type of the screen that the app
/// starts on; `settingsLocation` and `settingsScreen`, the location of the
/// route that the provider of the settings screen role names as the
/// settings screen and the type of that screen, `settingsInMainNavigation`,
/// whether that screen is a destination of the main navigation of the app,
/// and `subscriptionEntry`, the type of the widget of the entry that the
/// module gives that screen, each `null` or `false` in an app without a
/// settings screen; and `paywallTexts`, the texts of the module
/// ([PaywallModule.texts], with [PaywallModule.settingTexts] in an app with
/// a settings screen and [PaywallModule.stepTexts] in an app with an
/// onboarding), each by its name, in each language of the app, by the code
/// of the language. The languages are those of the localization
/// role of the app ([LocalizationRole.localesIn]), in its order, and
/// English alone in an app without the role.
const paywallOfAppFile = 'test/paywall/of_app.dart';

/// The file at [paywallOfAppFile] of [app], an app of the matrix with the
/// router role, whose package is [packageName].
///
/// The screen that the app starts on is that of the route that the router
/// role chose, or the fallback start screen of the app entry role; the file
/// imports its file with the prefix `screen`. The settings screen and the
/// entry come from the data of the settings screen role, whichever module
/// provides it: the entry is the one that the module gave the role.
Map<String, String> _paywallOfAppOf(MatrixApp app, String packageName) {
  final (import, screen) = _startScreenClassOf(app);
  final hasSettings = app.hook!.presentRoles.contains(settingsScreenRole);
  final hasOnboarding = app.hook!.presentRoles.contains(onboardingScreenRole);
  final texts = _textsByLanguageOf(
    app,
    TextsData([
      ...PaywallModule.texts.texts,
      if (hasSettings) ...PaywallModule.settingTexts.texts,
      if (hasOnboarding) ...PaywallModule.stepTexts.texts,
    ]),
  );
  var settingsImports = '';
  var settings = '''
/// The location of the route that shows the settings screen, or `null` in
/// an app without one.
const AppLocation? settingsLocation = null;

/// The type of the settings screen, or `null` in an app without one.
const Type? settingsScreen = null;

/// Whether the settings screen is a destination of the main navigation of
/// the app. Code cannot push such a screen on top of another one.
const bool settingsInMainNavigation = false;

/// The type of the widget of the entry of the subscription on the settings
/// screen, or `null` in an app without one.
const Type? subscriptionEntry = null;
''';
  if (hasSettings) {
    final input = settingsScreenRole.hookInput(app.hook!);
    final route = _settingsRouteOf(app, input);
    final entries = [
      for (final RoleData(:value, :origin) in input.data)
        if (value is SettingsEntry &&
            origin == const ModuleOrigin(PaywallModule.id))
          value,
    ];
    if (entries.length != 1) {
      throw StateError(
        'The module ${PaywallModule.id} gives the settings screen of '
        '${app.name} ${entries.length} entries, rather than the entry of the '
        'subscription alone.',
      );
    }
    final entry = entries.single.widget;
    final settingsScreen = route.route.screen;
    settingsImports =
        "import '${entry.import!.resolveUri(packageName)}' as entry;\n"
        "import '${settingsScreen.import.resolveUri(packageName)}' "
        'as settings;\n';
    settings = '''
// The constants have the types of an app without a settings screen, where
// they are `null`, so that the tests read them alike in every app.
// ignore_for_file: unnecessary_nullable_for_final_variable_declarations

/// The location of the route that shows the settings screen, or `null` in
/// an app without one.
const AppLocation? settingsLocation = ${route.locationClass}();

/// The type of the settings screen, or `null` in an app without one.
const Type? settingsScreen = settings.${settingsScreen.className};

/// Whether the settings screen is a destination of the main navigation of
/// the app. Code cannot push such a screen on top of another one.
const bool settingsInMainNavigation = ${_settingsInMainNavigationOf(app)};

/// The type of the widget of the entry of the subscription on the settings
/// screen, or `null` in an app without one.
const Type? subscriptionEntry = ${entry.codeWith('entry')};
''';
  }
  return {
    paywallOfAppFile: '''
// What the tests of the paywall module, in test/paywall, need to know of
// the app, which the matrix of SMF writes from the data of the router role
// of the app and of the settings screen role of the app, from the texts of
// the module and from the languages of the localization role of the app.
import '${_navigationOf(packageName)}';
${settingsImports}import '${import.resolveUri(packageName)}' as screen;

/// The type of the screen that the app starts on: that of the route that
/// the router role chose, or the fallback start screen of the app entry
/// role in an app that no route can start.
const Type startScreen = screen.$screen;

$settings
/// The texts of the paywall by the code of each language of the app, the
/// first of which the app uses when the device asks for none of them: each
/// text by its name in the module. An app without the localization role has
/// the English texts alone.
const Map<String, Map<String, String>> paywallTexts = {
$texts};
''',
  };
}

/// The path in an app of what the matrix writes for the test of the step of
/// the paywall module in the onboarding: `onboardingScreen`, the type of the
/// screen of the route that the provider of the onboarding screen role
/// names ([OnboardingScreenRole.screenIn]), and `newOnboardingScreen()`,
/// which creates one as that route does.
const paywallStepOnboardingFile = 'test/paywall_step/onboarding.dart';

/// The file at [paywallStepOnboardingFile] of [app], an app of the matrix
/// with the paywall module and the onboarding screen role, whose package is
/// [packageName].
///
/// Throws a [StateError] if no module names a route of its own as the
/// onboarding screen, which the rules of the role report in an app of the
/// matrix.
Map<String, String> _paywallStepOf(MatrixApp app, String packageName) {
  final route = onboardingScreenRole.screenIn(
    onboardingScreenRole.hookInput(app.hook!),
  );
  if (route == null) {
    throw StateError(
      'No module of ${app.name} names a route of its own as the onboarding '
      'screen.',
    );
  }
  final screen = route.route.screen;
  return {
    paywallStepOnboardingFile: '''
// The onboarding screen of the app, which the matrix of SMF writes from the
// data of the onboarding screen role of the app for the test of the step of
// the paywall module in the onboarding.
import 'package:flutter/widgets.dart';
import '${screen.import.resolveUri(packageName)}' as screen;

/// The type of the onboarding screen: that of the route that the provider
/// of the onboarding screen role names.
const Type onboardingScreen = screen.${screen.className};

/// Creates an onboarding screen, as the route of the screen does.
Widget newOnboardingScreen() => screen.${screen.className}();
''',
  };
}

/// The file and the name of the class of the screen that [app], an app of
/// the matrix with the router role, starts on: the screen of the route
/// that the role chose to start the app on, or the fallback start screen of
/// the app entry role when no route of its modules can start it.
(ImportRef, String) _startScreenClassOf(MatrixApp app) {
  final start = routerRole.startIn(routerRole.hookInput(app.hook!))?.route;
  return switch (start?.screen) {
    final screen? => (screen.import, screen.className),
    null => (
        AppEntryRole.fallbackStartScreen.importRef,
        AppEntryRole.fallbackStartScreen.name,
      ),
  };
}

/// The path in an app of what the matrix writes for the tests of the
/// update_required module: `startScreen`, the type of the screen that the
/// app starts on, which the app shows while its version may run;
/// `updateRequiredTexts`, the texts of the module
/// ([UpdateRequiredModule.texts]), each by its name, in each language of the
/// app, by the code of the language; `minimumParameter`, the parameter of
/// remote config with the lowest version that may run
/// ([UpdateRequiredModule.minimumVersion]); and `appStoreIdKey`, the key of
/// `.env` with the App Store ID of the app ([ReviewRole.appStoreIdKey]),
/// which a debug build names on iOS without it. The languages are those of
/// the localization role of the app ([LocalizationRole.localesIn]), in its
/// order, and English alone in an app without the role.
const updateRequiredOfAppFile = 'test/update_required/of_app.dart';

/// The file at [updateRequiredOfAppFile] of [app], an app of the matrix with
/// the update_required module, whose package is [packageName].
Map<String, String> _updateRequiredOfAppOf(
  MatrixApp app,
  String packageName,
) {
  final (import, screen) = _startScreenClassOf(app);
  final texts = _textsByLanguageOf(app, UpdateRequiredModule.texts);
  return {
    updateRequiredOfAppFile: '''
// The screen that the app starts on, the texts of the update_required module
// in each language of the app, the parameter of remote config with the
// lowest version and the key of the App Store ID, which the matrix of SMF
// writes from the data of the roles of the app for the tests of the module,
// in test/update_required.
import '${import.resolveUri(packageName)}' as screen;

/// The type of the screen that the app starts on: that of the route that
/// the router role chose, or the fallback start screen of the app entry
/// role in an app that no route can start.
const Type startScreen = screen.$screen;

/// The texts of the module by their names, by the code of each language of
/// the app, the first of which the app uses when the device asks for none
/// of them. An app without the localization role has the English texts
/// alone.
const Map<String, Map<String, String>> updateRequiredTexts = {
$texts};

/// The parameter of remote config with the lowest version of the app that
/// may run.
const String minimumParameter = ${SmfNames.dartString(UpdateRequiredModule.minimumVersion.name)};

/// The key of `.env` with the App Store ID of the app, without which the app
/// has no store page on iOS.
const String appStoreIdKey = ${SmfNames.dartString(ReviewRole.appStoreIdKey.name)};
''',
  };
}

/// The entries of a Dart map of the [texts] of a module in each language
/// of [app], an app of the matrix: for the code of each language, each
/// text by its name. The languages are those of the localization role of
/// the app, in its order, or English alone in an app without the role. A
/// text without a translation into a language is the English one there.
String _textsByLanguageOf(MatrixApp app, TextsData texts) {
  final hook = app.hook!;
  final languages = hook.presentRoles.contains(localizationRole)
      ? localizationRole.localesIn(localizationRole.hookInput(hook))
      : const ['en'];
  final entries = StringBuffer();
  for (final language in languages) {
    entries.writeln('  ${SmfNames.dartString(language)}: {');
    for (final text in texts.texts) {
      final name = SmfNames.dartString(text.name);
      final shown = SmfNames.dartString(text.textIn(language) ?? text.en);
      entries.writeln('    $name: $shown,');
    }
    entries.writeln('  },');
  }
  return '$entries';
}

/// The name under which the listener of Firebase Analytics logs the
/// screen that [app] starts on: the full name of the route that the router
/// role chose for it, such as `home.home`, or `/` for the fallback start
/// screen of its app entry, when no route of its modules can start it.
String _startScreenOf(MatrixApp app) =>
    routerRole.startIn(routerRole.hookInput(app.hook!))?.fullName ?? '/';

/// The value that the test of the posthog module gives its project token in
/// .env: a token of the tests in the apps with the DI role, such as the app
/// of the module with a DI container and the apps with every module, and
/// none in the others, whose tests check the app without PostHog. The host
/// stays empty, which is the US Cloud of PostHog.
Map<String, String?> _posthogTokenOf(MatrixApp app) => {
      PostHogModule.projectTokenKey.name:
          app.hook!.presentRoles.contains(diRole) ? 'phc_tests' : '',
      PostHogModule.hostKey.name: '',
    };

/// Whether [app], an app with the analytics role, collects analytics from
/// its first start, as the role chose (`--analytics-collection`): from the
/// choice of the role, which an app that got no value of the option has too,
/// not from the options that the matrix gives `smf create`.
bool _collectedFromFirstStartOf(MatrixApp app) =>
    analyticsRole.collectionIn(analyticsRole.hookInput(app.hook!)) ==
    AnalyticsCollection.on;

/// Whether an app of the matrix has the module [id].
bool Function(MatrixApp app) _has(ModuleId id) =>
    (app) => app.modules.contains(id);
