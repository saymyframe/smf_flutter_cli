// A test that continuous integration runs in the apps with the revenuecat
// module: the check of the access that the probe of the module starts in
// the start check (checkAccess of integration_test/revenuecat/probe.dart).
// Once RevenueCat knows the customer, it writes a request for the
// entitlement premium until an hour from now into the temporary directory
// of the app, which .github/scripts/start_app.sh of the repository of SMF
// answers in CI with a grant of RevenueCat, and then its verdict: `passed`
// once appPurchases shows that access, and `failed: ` and the problem when
// it shows access that ends at another time or renews, none in time, or
// access before the check asked for it, which then asks for nothing, as it
// does when RevenueCat is not configured or gives no customer info in the
// time of the check. It asks once RevenueCat gives the customer info, also
// after a read that RevenueCat fails or answers late, as on a device of CI
// whose network comes up after the start of the app. Neither the request
// nor the verdict has the key of RevenueCat. Here the test answers, with a
// grant of the backend of the mocks of RevenueCat, which reaches the app
// once the check reads the customer info anew.
//
// It has a file of its own, since the probe starts the check once in a run
// of the app, and the start-up of the app runs once in a test file. The
// start-up runs first, as on a device, with the mocks of the platform side
// of every module of the app, which the matrix sets up before the tests of
// each test file (flutter_test_config.dart), and a device of its own of the
// mocks of RevenueCat. The temporary directory of the app is one of the
// test.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/purchases/app_purchases.dart';
import 'package:{{app_name}}/core/purchases/purchases_service.dart';
import 'package:{{app_name}}/core/purchases/revenuecat_purchases_service.dart';

import '../../integration_test/revenuecat/probe.dart';
import '../revenuecat_mocks.dart';
import 'revenuecat.dart';

/// A service of purchases of the test, which is not that of RevenueCat.
final class _OtherPurchases implements PurchasesService {
  @override
  Future<void> identify(String? userId) async {}

  @override
  Future<AppAccess> access() async => const NoAccess();

  @override
  Stream<AppAccess> get accessChanges => const Stream.empty();

  @override
  Future<List<Plan>> plans() async => const [];

  @override
  Future<AppAccess?> purchase(Plan plan) async => null;

  @override
  Future<AppAccess> restore() async => const NoAccess();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A widget test fails after ten minutes by default; a test that hangs
  // fails sooner.
  const timeout = Timeout(Duration(minutes: 2));

  late MockRevenueCat revenueCat;
  late Directory temporary;

  setUpAll(() => revenueCat = mockRevenueCat());
  setUp(() => temporary = Directory.systemTemp.createTempSync('revenuecat_'));
  tearDown(() => temporary.deleteSync(recursive: true));

  File request() => File('${temporary.path}/smf_start_request_revenuecat');
  File report() => File('${temporary.path}/smf_start_report_revenuecat');

  /// The text of [file] once the check wrote it, in at most 10 seconds.
  Future<String?> written(File file) async {
    final until = DateTime.now().add(const Duration(seconds: 10));
    while (!file.existsSync() && DateTime.now().isBefore(until)) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    return file.existsSync() ? file.readAsStringSync().trim() : null;
  }

  /// Runs [action] in real time, and returns the lines that the check of
  /// the access printed meanwhile. A widget test ends with debugPrint as it
  /// began.
  Future<List<String>> checking(
    WidgetTester tester,
    Future<void> Function() action,
  ) async {
    final printed = <String>[];
    final previous = debugPrint;
    debugPrint = (message, {wrapWidth}) {
      if (message case final line?
          when line.startsWith('The check of the access')) {
        printed.add(line);
      }
    };
    try {
      await inRealTime(tester, 'checking the access', action);
    } finally {
      debugPrint = previous;
    }
    return printed;
  }

  /// Starts the purchases of the app with a user that no logIn named. The
  /// first such user of a test file takes over what the user of the device
  /// bought, as the mocks of another module may have, such as one that
  /// opens a guard of premium access for the tests of the app; so a test
  /// starts with a throwaway user first.
  Future<void> startWithNewUser(WidgetTester tester, String name) {
    final user = freshUser(name);
    return inRealTime(
      tester,
      'starting the purchases',
      () => appPurchases.start(createPurchasesService(), userId: () => user),
    );
  }

  /// The keys of the tests, which neither a request nor a verdict may have.
  Matcher withoutKeys() => allOf(
        isNot(contains(googleKeyOfTests)),
        isNot(contains(appleKeyOfTests)),
      );

  testWidgets(
    'the probe asks once for premium access for the user of the app until '
    'an hour from now, and reports that it reached the app as asked for, '
    'without the key',
    (tester) async {
      await startUp(tester);
      // A user without purchases, whatever the mocks of the other modules
      // bought for the user of the device.
      await startWithNewUser(tester, 'throwaway');
      await startWithNewUser(tester, 'probed');
      late List<String> problems;
      String? requested;
      String? verdict;
      var askedAgain = true;
      final before = DateTime.now();

      final printed = await checking(tester, () async {
        problems = await IOOverrides.runZoned(
          () => probeRevenueCat(() async {}),
          getSystemTempDirectory: () => temporary,
        );
        requested = await written(request());
        if (requested == null) return;
        final asked = jsonDecode(requested!) as Map<String, Object?>;
        revenueCat.grant(
          asked['appUserId']! as String,
          until: DateTime.fromMillisecondsSinceEpoch(
            asked['expiresAt']! as int,
            isUtc: true,
          ),
        );
        verdict = await written(report());
        // The probe of a second run of the start check asks for nothing.
        request().deleteSync();
        await IOOverrides.runZoned(
          () => probeRevenueCat(() async {}),
          getSystemTempDirectory: () => temporary,
        );
        await Future<void>.delayed(const Duration(milliseconds: 200));
        askedAgain = request().existsSync();
      });

      expect(problems, isEmpty);
      expect(requested, isNotNull, reason: 'The probe asked for nothing.');
      final asked = jsonDecode(requested!) as Map<String, Object?>;
      expect(asked.keys, {'appUserId', 'entitlement', 'expiresAt'});
      expect(asked['appUserId'], revenueCat.appUserId);
      expect(asked['entitlement'], 'premium');
      final expiresAt = asked['expiresAt']! as int;
      expect(expiresAt % 1000, 0, reason: 'Whole seconds.');
      final hour = before.add(const Duration(hours: 1)).millisecondsSinceEpoch;
      expect(expiresAt, inInclusiveRange(hour - 1000, hour + 60000));
      expect(verdict, 'passed');
      expect(askedAgain, isFalse);
      expect(requested, withoutKeys());
      expect(printed.join('\n'), withoutKeys());
      expect(printed, contains('The check of the access passed'));
      expect(
        appPurchases.value,
        isA<PremiumAccess>()
            .having((access) => access.renews, 'renews', isFalse)
            .having(
              (access) => access.expiresAt,
              'expiresAt',
              DateTime.fromMillisecondsSinceEpoch(expiresAt, isUtc: true),
            ),
      );
    },
    timeout: timeout,
  );

  testWidgets(
    'the check reports access that ends later or earlier than it asked for '
    'or renews, no access in its time, and access before it asked, for '
    'which it asks nothing',
    (tester) async {
      await startUp(tester);
      const short = Duration(milliseconds: 600);
      const interval = Duration(milliseconds: 50);
      late String otherEnd;
      late String none;
      late String before;
      String? requestBefore;

      await startWithNewUser(tester, 'throwaway');

      /// The verdict of the check on access that ends [after] the end that
      /// it asks for, or before it if [after] is negative, and renews with
      /// [renews], for a user that no logIn named.
      Future<String> grantedAndChecked(
        String user,
        Duration after, {
        bool renews = false,
      }) async {
        await startWithNewUser(tester, user);
        late String verdict;
        await checking(tester, () async {
          if (request().existsSync()) request().deleteSync();
          final check = checkAccess(
            directory: temporary,
            wait: const Duration(seconds: 5),
            interval: interval,
          );
          final asked = jsonDecode((await written(request()))!) as Map;
          revenueCat.grant(
            asked['appUserId']! as String,
            until: DateTime.fromMillisecondsSinceEpoch(
              asked['expiresAt']! as int,
              isUtc: true,
            ).add(after),
            renews: renews,
          );
          verdict = await check;
        });
        return verdict;
      }

      otherEnd = await grantedAndChecked('later', const Duration(hours: 3));
      final earlier =
          await grantedAndChecked('earlier', const Duration(minutes: -30));
      final renewing =
          await grantedAndChecked('renewing', Duration.zero, renews: true);

      await startWithNewUser(tester, 'none');
      await checking(tester, () async {
        none = await checkAccess(
          directory: temporary,
          wait: short,
          interval: interval,
        );
      });

      await startWithNewUser(tester, 'buyer');
      await checking(tester, () async {
        final plans = await appPurchases.plans();
        await appPurchases.purchase(plans.last);
        request().deleteSync();
        before = await checkAccess(
          directory: temporary,
          wait: short,
          interval: interval,
        );
        requestBefore = await written(request()).timeout(
          const Duration(seconds: 1),
          onTimeout: () => null,
        );
      });

      expect(
        otherEnd,
        matches(
          RegExp(
            r'^failed: the app shows premium access \(ends at \S+, does not '
            r'renew\) rather than the access that the check asked for, which '
            r'ends at \S+ and does not renew$',
          ),
        ),
      );
      for (final (verdict, what) in [
        (earlier, 'does not renew'),
        (renewing, 'renews'),
      ]) {
        expect(
          verdict,
          matches(
            RegExp(
              '^failed: the app shows premium access \\(ends at \\S+, $what\\) '
              'rather than the access that the check asked for, which ends at '
              r'\S+ and does not renew$',
            ),
          ),
        );
      }
      expect(
        none,
        startsWith(
          'failed: the app shows no premium access 600 ms after the check '
          'asked for it, in the state ',
        ),
      );
      expect(
        before,
        'failed: the app shows premium access (never ends, does not renew) '
        'before the check asked for any, which the user of a new install does '
        'not have',
      );
      expect(requestBefore, isNull);
      expect(report().readAsStringSync().trim(), before);
    },
    timeout: timeout,
  );

  testWidgets(
    'the check asks once RevenueCat gives the customer info, also after a '
    'read that RevenueCat fails and one that it answers only after a while, '
    'as on a device of CI whose network comes up after the start of the app',
    (tester) async {
      await startUp(tester);
      const interval = Duration(milliseconds: 50);
      await startWithNewUser(tester, 'throwaway');

      /// The verdict of the check for a user that no logIn named, and what
      /// the check printed. Right before the check starts, [first] scripts
      /// the first read of the customer info, once the purchases of the app
      /// read theirs; [meanwhile] runs once the check started. The test
      /// grants the access that the check asks for.
      Future<(String, List<String>)> checked(
        String user, {
        required void Function() first,
        Future<void> Function()? meanwhile,
      }) async {
        await startWithNewUser(tester, user);
        late String verdict;
        final printed = await checking(tester, () async {
          if (request().existsSync()) request().deleteSync();
          first();
          final check = checkAccess(
            directory: temporary,
            wait: const Duration(seconds: 5),
            interval: interval,
          );
          await meanwhile?.call();
          // A check that asks for nothing tells why in its verdict.
          if (await written(request()) case final requested?) {
            final asked = jsonDecode(requested) as Map;
            revenueCat.grant(
              asked['appUserId']! as String,
              until: DateTime.fromMillisecondsSinceEpoch(
                asked['expiresAt']! as int,
                isUtc: true,
              ),
            );
          }
          verdict = await check;
        });
        return (verdict, printed);
      }

      // An Android emulator of CI that resolves no host yet: RevenueCat
      // fails the read at once.
      final (afterFailure, printedAfterFailure) = await checked(
        'failed first',
        first: () => revenueCat.failNext(
          'getCustomerInfo',
          '10',
          message: 'Error performing request.',
          underlying: 'Unable to resolve host "api.revenuecat.com": No '
              'address associated with hostname',
        ),
      );
      // An iOS simulator of CI whose network is not up yet: RevenueCat
      // answers the read once it is, here after 11 seconds, longer than the
      // 10 seconds of a read of the probe.
      late Completer<void> held;
      final (afterLateAnswer, _) = await checked(
        'answered late',
        first: () => held = revenueCat.holdNext('getCustomerInfo'),
        meanwhile: () async {
          await Future<void>.delayed(const Duration(seconds: 11));
          held.complete();
        },
      );

      expect(
        afterFailure,
        'passed',
        reason: 'The check reads the customer info again after a read that '
            'RevenueCat fails, and asks once it has it.',
      );
      expect(
        printedAfterFailure,
        contains(
          'The check of the access read no customer info, since it failed '
          'the last read with 10 Error performing request. (Unable to resolve '
          'host "api.revenuecat.com": No address associated with hostname). '
          'It reads it again in 50 ms.',
        ),
      );
      expect(
        afterLateAnswer,
        'passed',
        reason: 'The check waits for a read that RevenueCat answers late, and '
            'asks once it has the customer info.',
      );
    },
    timeout: timeout,
  );

  testWidgets(
    'the check asks for nothing when RevenueCat gives no customer info in its '
    'time, and tells what RevenueCat answered last',
    (tester) async {
      await startUp(tester);
      await startWithNewUser(tester, 'throwaway');
      await startWithNewUser(tester, 'no info');
      late String unanswered;
      late String failed;

      await checking(tester, () async {
        final held = revenueCat.holdNext('getCustomerInfo');
        unanswered = await checkAccess(
          directory: temporary,
          answerWait: const Duration(milliseconds: 300),
        );
        // The read that RevenueCat left unanswered ends before the next
        // read, which RevenueCat fails.
        held.complete();
        await Future<void>.delayed(Duration.zero);
        // The time of the check ends before it would read again.
        revenueCat.failNext(
          'getCustomerInfo',
          '10',
          message: 'Error performing request.',
        );
        failed = await checkAccess(
          directory: temporary,
          answerWait: const Duration(milliseconds: 40),
          interval: const Duration(milliseconds: 50),
        );
      });

      expect(
        unanswered,
        'failed: RevenueCat gave no customer info in the 300 ms that the '
        'check waits for it, so it asked for no access: it left the last read '
        'unanswered',
      );
      expect(
        failed,
        'failed: RevenueCat gave no customer info in the 40 ms that the check '
        'waits for it, so it asked for no access: it failed the last read '
        'with 10 Error performing request.',
      );
      expect(request().existsSync(), isFalse);
      expect(report().readAsStringSync().trim(), failed);
    },
    timeout: timeout,
  );

  testWidgets(
    'the check of a release build, which takes no key of the Test Store and '
    'whose files nobody reads, prints nothing when it asks for nothing, and '
    'still writes its verdict; that of a debug build prints it',
    (tester) async {
      await startUp(tester);
      // A service without a key, created in real time, as the check runs.
      RevenueCatPurchasesService withoutKey() => RevenueCatPurchasesService(
            const RevenueCatKey.none('REVENUECAT_GOOGLE_KEY has no value.'),
          );
      late String released;
      late String debugged;

      final ofRelease = await checking(tester, () async {
        released = await checkAccess(
          service: withoutKey(),
          directory: temporary,
          release: true,
        );
      });
      final verdictOfRelease = report().readAsStringSync().trim();
      final ofDebug = await checking(tester, () async {
        debugged = await checkAccess(
          service: withoutKey(),
          directory: temporary,
        );
      });

      const verdict = 'failed: RevenueCat is not configured in this build, so '
          'no access can reach the app: REVENUECAT_GOOGLE_KEY has no value.';
      expect(released, verdict);
      expect(verdictOfRelease, verdict);
      expect(ofRelease, isEmpty);
      expect(debugged, verdict);
      expect(ofDebug, ['The check of the access $verdict']);
      expect(request().existsSync(), isFalse);
    },
    timeout: timeout,
  );

  testWidgets(
    'the check asks for nothing when RevenueCat is not configured, without '
    'a key or with one that RevenueCat refused, and tells why, or when the '
    'purchases of the app are not those of RevenueCat',
    (tester) async {
      await startUp(tester);
      late String withoutKey;
      late String refused;
      late String ofOther;

      await checking(tester, () async {
        withoutKey = await checkAccess(
          service: RevenueCatPurchasesService(
            const RevenueCatKey.none('REVENUECAT_TEST_KEY has no value.'),
          ),
          directory: temporary,
        );
        // RevenueCat on Android refuses to start with an empty key, and
        // stays as it was.
        refused = await checkAccess(
          service: RevenueCatPurchasesService(
            const RevenueCatKey('REVENUECAT_GOOGLE_KEY', ''),
          ),
          directory: temporary,
        );
        ofOther = await checkAccess(
          service: _OtherPurchases(),
          directory: temporary,
        );
      });

      expect(
        withoutKey,
        'failed: RevenueCat is not configured in this build, so no access can '
        'reach the app: REVENUECAT_TEST_KEY has no value.',
      );
      expect(
        refused,
        'failed: RevenueCat is not configured in this build, so no access can '
        'reach the app: RevenueCat refused to start with '
        'REVENUECAT_GOOGLE_KEY: API key must be set. Get this from the '
        'RevenueCat web app',
      );
      expect(revenueCat.apiKey, googleKeyOfTests);
      expect(
        ofOther,
        'failed: the purchases of the app are not those of RevenueCat',
      );
      expect(request().existsSync(), isFalse);
      expect(report().readAsStringSync().trim(), ofOther);
    },
    timeout: timeout,
  );
}
