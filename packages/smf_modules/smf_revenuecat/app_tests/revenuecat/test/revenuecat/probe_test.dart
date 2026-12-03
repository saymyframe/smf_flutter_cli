// A test that continuous integration runs in the apps with the revenuecat
// module: the probe of the module, which the start check runs on a device,
// finds no problem after the start-up of the app, with the key of the tests,
// nor for a user with premium access, nor for a grant of the backend that
// reaches the app while the probe reads it, nor when RevenueCat fails the
// read of the customer info or leaves it unanswered, as on a device whose
// network is not up yet. It reports an access of the app that RevenueCat
// does not give, also while RevenueCat leaves the read unanswered, plans
// that differ from the packages of the current offering, a configured
// RevenueCat in an app without a key, and purchases that are not those of
// RevenueCat. The test asks problemsOf, whose problems the probe returns,
// since the probe also starts the check of the access once in a run of the
// app, which access_check_test.dart checks.
//
// The start-up of the app runs first, as on a device, with the mocks of the
// platform side of every module of the app, which the matrix sets up before
// the tests of each test file (flutter_test_config.dart), and a device of
// its own of the mocks of RevenueCat, which the test takes before the
// start-up.
import 'package:flutter_test/flutter_test.dart';
import 'package:purchases_flutter/purchases_flutter.dart' show Purchases;
import 'package:{{app_name}}/core/purchases/app_purchases.dart';
import 'package:{{app_name}}/core/purchases/purchases_service.dart';
import 'package:{{app_name}}/core/purchases/revenuecat_purchases_service.dart';

import '../../integration_test/revenuecat/probe.dart';
import '../revenuecat_mocks.dart';
import 'revenuecat.dart';

/// A service of purchases of the test, which is not that of RevenueCat:
/// premium access for good when [premium], and plans of [planIds].
final class _OtherPurchases implements PurchasesService {
  _OtherPurchases({this.premium = false, this.planIds = const []});

  final bool premium;
  final List<String> planIds;

  @override
  Future<void> identify(String? userId) async {}

  @override
  Future<AppAccess> access() async =>
      premium ? const PremiumAccess() : const NoAccess();

  @override
  Stream<AppAccess> get accessChanges => const Stream.empty();

  @override
  Future<List<Plan>> plans() async => [
        for (final id in planIds)
          Plan(
            id: id,
            title: id,
            price: r'$1.00',
            amount: 1,
            currencyCode: 'USD',
          ),
      ];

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
  setUpAll(() => revenueCat = mockRevenueCat());

  testWidgets(
    'finds no problem after the start-up, nor for a user with premium access, '
    'nor for a grant that reaches the app while the probe reads the customer '
    'info, and reports an access of the app that RevenueCat does not give',
    (tester) async {
      await startUp(tester);
      late List<String> afterStartUp;
      late List<String> withPremium;
      late List<String> withGrant;
      late List<String> withOtherAccess;

      await inRealTime(tester, 'the probe after the start-up', () async {
        afterStartUp = await problemsOf(createPurchasesService());
      });
      for (final user in [freshUser('throwaway'), freshUser('probed')]) {
        await inRealTime(
          tester,
          'starting the purchases',
          () =>
              appPurchases.start(createPurchasesService(), userId: () => user),
        );
      }
      await inRealTime(tester, 'a purchase and the probe', () async {
        final plans = await appPurchases.plans();
        await appPurchases.purchase(plans.last);
        withPremium = await problemsOf(createPurchasesService());
      });
      final granted = freshUser('granted');
      await inRealTime(tester, 'a grant and the probe', () async {
        await appPurchases.start(
          createPurchasesService(),
          userId: () => granted,
        );
        revenueCat.grant(granted, until: DateTime.utc(2099));
        await Purchases.invalidateCustomerInfoCache();
        withGrant = await problemsOf(createPurchasesService());
      });

      await inRealTime(
        tester,
        'a user without purchases',
        () => appPurchases.start(
          createPurchasesService(),
          userId: () => freshUser('none'),
        ),
      );
      await inRealTime(tester, 'another service and the probe', () async {
        // The app shows the premium access of a service of the test, which
        // RevenueCat does not give its user.
        await appPurchases.start(
          _OtherPurchases(
            premium: true,
            planIds: const [r'$rc_monthly', r'$rc_annual', r'$rc_lifetime'],
          ),
          userId: () => 'a user',
        );
        withOtherAccess = await problemsOf(createPurchasesService());
      });

      expect(afterStartUp, isEmpty);
      expect(withPremium, isEmpty);
      expect(
        withGrant,
        isEmpty,
        reason: 'The read of the customer info tells the app of the grant, '
            'and the probe compares what the app shows once it has the info.',
      );
      // Nor are its plans those of the packages: each costs $1.00, and none
      // has a period.
      expect(withOtherAccess, [
        'The app shows premium access, but the entitlement premium is not '
            'active in RevenueCat.',
        r'The plan $rc_monthly of the app costs $1.00, but its package in '
            r'RevenueCat costs $4.99.',
        r'The plan $rc_monthly of the app has no period, but its product in '
            'RevenueCat renews every P1M.',
        r'The plan $rc_annual of the app costs $1.00, but its package in '
            r'RevenueCat costs $39.99.',
        r'The plan $rc_annual of the app has no period, but its product in '
            'RevenueCat renews every P1Y.',
        r'The plan $rc_lifetime of the app costs $1.00, but its package in '
            r'RevenueCat costs $99.99.',
      ]);
    },
    timeout: timeout,
  );

  testWidgets(
    'finds no problem when RevenueCat gives no customer info, as on a device '
    'of CI whose network is not up yet, whether it fails the read or leaves '
    'it unanswered, and reports the premium access that the app shows then',
    (tester) async {
      await startUp(tester);
      late List<String> failed;
      late List<String> unanswered;
      late List<String> withOtherAccess;

      // A user without purchases, whatever the tests before bought.
      for (final user in [freshUser('throwaway'), freshUser('offline')]) {
        await inRealTime(
          tester,
          'starting the purchases',
          () =>
              appPurchases.start(createPurchasesService(), userId: () => user),
        );
      }
      await inRealTime(tester, 'the probe', () async {
        // An Android emulator of CI that resolves no host yet: RevenueCat
        // fails the read at once.
        final service = createPurchasesService();
        revenueCat.failNext(
          'getCustomerInfo',
          '10',
          message: 'Error performing request.',
          underlying: 'Unable to resolve host "api.revenuecat.com": No '
              'address associated with hostname',
        );
        failed = await problemsOf(service);
        // An iOS simulator of CI whose network is not up yet: RevenueCat
        // leaves the read unanswered until it is, longer than the 10
        // seconds that the probe waits for a read.
        final held = revenueCat.holdNext('getCustomerInfo');
        unanswered = await problemsOf(service);
        held.complete();
      });
      await inRealTime(tester, 'another service and the probe', () async {
        await appPurchases.start(
          _OtherPurchases(premium: true),
          userId: () => 'a user',
        );
        final held = revenueCat.holdNext('getCustomerInfo');
        withOtherAccess = await problemsOf(
          createPurchasesService(),
          wait: const Duration(milliseconds: 200),
        );
        held.complete();
      });

      expect(
        failed,
        isEmpty,
        reason: 'A read that RevenueCat fails leaves the app nothing to show, '
            'no premium access and no plans.',
      );
      expect(
        unanswered,
        isEmpty,
        reason: 'A read that RevenueCat leaves unanswered leaves the app '
            'nothing to show either, and the probe reads no plans then, '
            'which RevenueCat would leave unanswered too.',
      );
      expect(withOtherAccess, [
        'The app shows premium access, but RevenueCat gives no customer info: '
            'it does not answer the read in 200 ms.',
      ]);
    },
    timeout: timeout,
  );

  testWidgets(
    'reports a configured RevenueCat in an app without a key, and purchases '
    'that are not those of RevenueCat',
    (tester) async {
      await startUp(tester);
      late List<String> withoutKey;
      late List<String> ofOther;

      await inRealTime(tester, 'the probe', () async {
        withoutKey = await problemsOf(
          RevenueCatPurchasesService(const RevenueCatKey.none('No key.')),
        );
        ofOther = await problemsOf(_OtherPurchases());
      });

      expect(withoutKey, [
        'RevenueCat is configured, though the app has no key for it: No key.',
      ]);
      expect(ofOther, [
        'The purchases of the app are not those of RevenueCat.',
      ]);
    },
    timeout: timeout,
  );
}
