// A test that continuous integration runs in the apps with the
// firebase_remote_config module, on the real Firebase packages, whose
// platform side is a device and a project in memory
// (firebase_remote_config_mocks.dart): the probe of the module
// (integration_test/firebase_remote_config/probe.dart), which the start
// check runs on a device, finds nothing while a fetch of the service of the
// app ends, and tells of a fetch that Firebase fails, with the error of
// Firebase, such as that of a project without the Firebase Remote Config
// API. A fetch that does not reach the backend tells nothing of the project,
// as on a device of CI whose network is not up yet: the probe fetches again
// after a fetch that Firebase fails for the network, and finds nothing when
// no fetch reached the backend in its time, failed for the network or
// unanswered. Firebase for Android does not name the network when it has no
// token of the installation, so the probe then asks whether the device
// reaches Firebase, which the test answers, without a network of its own.
// Nor does a fetch that Firebase throttles, as for a while
// after the backend failed a fetch as unavailable, which it does now and
// then. The test asks problemsOfFetch, whose problems the probe
// returns, since the probe also starts the check of a value of remote config
// once in a run of the app, which delivery_test.dart checks.
//
// The probe fetches through the service of the app, so the start-up of the
// app runs first, as on a device, with the mocks of the platform side of
// every module of the app, which the matrix sets up before the tests of
// each test file (flutter_test_config.dart), and on a device of the test.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../integration_test/firebase_remote_config/probe.dart';
import '../firebase_remote_config_mocks.dart';
import 'service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MockFirebaseRemoteConfig device;

  setUpAll(() => device = mockFirebaseRemoteConfig());

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  const timeout = Timeout(Duration(minutes: 2));

  const needs = 'The Firebase project of the build needs the Firebase '
      'Remote Config API (firebaseremoteconfig.googleapis.com), and the API '
      'key of the app must allow it.';

  /// Runs [action] in real time, and returns the lines that the probe
  /// printed meanwhile. A widget test ends with debugPrint as it began.
  Future<List<String>> probing(
    WidgetTester tester,
    Future<void> Function() action,
  ) async {
    final printed = <String>[];
    final previous = debugPrint;
    debugPrint = (message, {wrapWidth}) {
      if (message case final line?
          when line.startsWith('The probe of firebase_remote_config')) {
        printed.add(line);
      }
    };
    try {
      await inRealTime(tester, 'probing', action);
    } finally {
      debugPrint = previous;
    }
    return printed;
  }

  testWidgets(
    'the probe finds nothing while a fetch ends, and tells of a fetch that '
    'Firebase fails, such as that of a project without the API',
    (tester) async {
      await startUp(tester);
      late List<String> fetching;
      late List<String> failing;
      late List<String> forbidden;
      late List<String> methods;

      await inRealTime(tester, 'probing', () async {
        device.calls.clear();
        fetching = await problemsOfFetch();
        methods = device.methods;
        // What the plugin sends when Firebase gives the app no token, as
        // with an API key that the project refuses.
        device.failNext(
          'fetch',
          code: 'internal',
          message: 'Failed to get installations token.',
          times: 2,
        );
        failing = await problemsOfFetch(
          interval: const Duration(milliseconds: 50),
          reachesFirebase: () async => true,
        );
        // What the plugin on iOS sends for a project whose Firebase Remote
        // Config API is not enabled, which the backend answers with 403.
        device.failNext(
          'fetch',
          code: 'forbidden',
          message: 'Internal Error. Status code: 403. You may have to enable '
              'the Remote Config API on Google Cloud Platform for your '
              'Firebase project.',
        );
        forbidden = await problemsOfFetch();
      });

      expect(fetching, isEmpty);
      expect(
        methods,
        contains('fetch'),
        reason: 'The probe fetches itself, and reads no status of an earlier '
            'fetch, which Firebase on iOS does not update after a failure.',
      );
      expect(
        methods,
        isNot(contains('activate')),
        reason: 'The probe leaves the values of the app as they are.',
      );
      expect(failing, [
        'A fetch of Firebase Remote Config failed: '
            '[firebase_remote_config/internal] Failed to get installations '
            'token. $needs',
      ]);
      expect(forbidden, [
        'A fetch of Firebase Remote Config failed: '
            '[firebase_remote_config/forbidden] Internal Error. Status code: '
            '403. You may have to enable the Remote Config API on Google '
            'Cloud Platform for your Firebase project. $needs',
      ]);
    },
    timeout: timeout,
  );

  testWidgets(
    'the probe fetches again after a fetch that Firebase fails for the '
    'network, as on a device of CI whose network is not up yet, and finds '
    'nothing when no fetch reached the backend in its time',
    (tester) async {
      await startUp(tester);
      late List<String> afterNetwork;
      late List<String> fetches;
      late List<String> offline;
      late List<String> unanswered;

      final printedLate = await probing(tester, () async {
        device.calls.clear();
        // What the plugin on iOS sends for a fetch whose request timed out,
        // which the plugin turns into the code network-error.
        device.failNext(
          'fetch',
          code: 'internal',
          message: 'The request timed out.',
        );
        afterNetwork = await problemsOfFetch(
          interval: const Duration(milliseconds: 50),
        );
        fetches = [
          for (final method in device.methods)
            if (method == 'fetch') method,
        ];
      });
      final printedOffline = await probing(tester, () async {
        device.failNext(
          'fetch',
          code: 'internal',
          message: 'The request timed out.',
        );
        offline = await problemsOfFetch(
          timeout: const Duration(milliseconds: 300),
          interval: const Duration(seconds: 1),
        );
      });
      final printedUnanswered = await probing(tester, () async {
        final hold = device.holdNext('fetch');
        unanswered = await problemsOfFetch(
          timeout: const Duration(milliseconds: 200),
        );
        hold.complete();
      });

      expect(
        afterNetwork,
        isEmpty,
        reason: 'Once the network is up, the next fetch ends.',
      );
      expect(
        fetches,
        ['fetch', 'fetch'],
        reason: 'The probe fetches again after a fetch that Firebase failed '
            'for the network.',
      );
      expect(printedLate, [
        'The probe of firebase_remote_config fetches again in 50 ms, since '
            'Firebase failed its last fetch for the network with '
            '[firebase_remote_config/network-error] The request timed out.',
      ]);
      expect(
        offline,
        isEmpty,
        reason: 'A fetch that does not reach the backend tells nothing of '
            'the project.',
      );
      expect(printedOffline, [
        'The probe of firebase_remote_config finds nothing of the Firebase '
            'project: no fetch reached Firebase Remote Config in 300 ms, as '
            'on a device whose network is not up yet, since Firebase failed '
            'its last fetch for the network with '
            '[firebase_remote_config/network-error] The request timed out.',
      ]);
      expect(
        unanswered,
        isEmpty,
        reason: 'A fetch that Firebase leaves unanswered tells nothing of '
            'the project either.',
      );
      expect(
        printedUnanswered,
        [
          'The probe of firebase_remote_config finds nothing of the Firebase '
              'project: no fetch reached Firebase Remote Config in 200 ms, '
              'as on a device whose network is not up yet, since Firebase '
              'left its last fetch unanswered.',
        ],
        reason: 'The probes of the start check share a minute, so the probe '
            'waits for a fetch only as long as it says.',
      );
    },
    timeout: timeout,
  );

  testWidgets(
    'the probe fetches again after a fetch that Firebase fails without a '
    'token of the installation, as Firebase for Android does without the '
    'network, and finds nothing while the device does not reach Firebase',
    (tester) async {
      await startUp(tester);
      // What the plugin on Android sends then. The message names no network,
      // so the plugin keeps the code internal.
      void failWithoutToken({int times = 1}) => device.failNext(
            'fetch',
            code: 'internal',
            message: 'Firebase Installations failed to get installation auth '
                'token for fetch.',
            times: times,
          );
      late List<String> offline;
      late List<String> late;
      late List<String> fetches;

      final printedOffline = await probing(tester, () async {
        failWithoutToken(times: 100);
        offline = await problemsOfFetch(
          timeout: const Duration(milliseconds: 300),
          interval: const Duration(milliseconds: 50),
          reachesFirebase: () async => false,
        );
      });
      await probing(tester, () async {
        device.calls.clear();
        // The network comes up between the fetch and the question whether
        // the device reaches Firebase.
        failWithoutToken();
        late = await problemsOfFetch(
          interval: const Duration(milliseconds: 50),
          reachesFirebase: () async => true,
        );
        fetches = [
          for (final method in device.methods)
            if (method == 'fetch') method,
        ];
      });

      expect(
        offline,
        isEmpty,
        reason: 'A device without a network tells nothing of the project.',
      );
      expect(
        printedOffline.last,
        'The probe of firebase_remote_config finds nothing of the Firebase '
        'project: no fetch reached Firebase Remote Config in 300 ms, as on a '
        'device whose network is not up yet, since Firebase failed its last '
        'fetch on a device that does not reach Firebase with '
        '[firebase_remote_config/internal] Firebase Installations failed to '
        'get installation auth token for fetch.',
      );
      expect(
        late,
        isEmpty,
        reason: 'Once the network is up, the next fetch ends.',
      );
      expect(fetches, ['fetch', 'fetch']);
    },
    timeout: timeout,
  );

  testWidgets(
    'the probe finds nothing when Firebase throttles the fetch, as for a '
    'while after the backend failed a fetch as unavailable',
    (tester) async {
      await startUp(tester);
      late List<String> throttled;
      late List<String> methods;

      final printed = await probing(tester, () async {
        device.calls.clear();
        // What the plugin on Android sends for a fetch that the SDK keeps
        // from the backend for a minute or more after the backend answered
        // a fetch with 503, and for a fetch that the backend answered with
        // 429.
        device.failNext(
          'fetch',
          code: 'throttled',
          message: 'frequency of requests exceeds throttled limits',
        );
        throttled = await problemsOfFetch(
          interval: const Duration(milliseconds: 50),
        );
        methods = device.methods;
      });

      expect(
        throttled,
        isEmpty,
        reason: 'A fetch that Firebase throttles tells nothing of the '
            'project: the backend failed or refused a fetch for a while.',
      );
      expect(
        [
          for (final method in methods)
            if (method == 'fetch') method,
        ],
        ['fetch'],
        reason: 'Firebase throttles longer than the probes of the start '
            'check have, so the probe does not fetch again.',
      );
      expect(printed, [
        'The probe of firebase_remote_config finds nothing of the Firebase '
            'project: Firebase has the app wait before it fetches again, as '
            'after a fetch that the backend refused for too many requests or '
            'failed as unavailable, with [firebase_remote_config/throttled] '
            'frequency of requests exceeds throttled limits',
      ]);
    },
    timeout: timeout,
  );
}
