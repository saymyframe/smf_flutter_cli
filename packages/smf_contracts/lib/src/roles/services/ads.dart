part of '../services.dart';

/// The ads role; see [AdsRole].
const adsRole = AdsRole._();

/// The role of the ads of the app: a banner at the bottom of the screen,
/// interstitial ads at the natural breaks of the app, and the consent that
/// the users of some regions give before an app shows them ads.
///
/// The role's template generates these files, whichever module provides
/// the role:
/// - [serviceFile] with `AdsService`, the interface that the provider
///   implements, and the types of its answers, `AdsConsent`, `AdsBanner`
///   and `AdsInterstitial`;
/// - [controllerFile] with `appAds`, the `AppAdsController` of the app,
///   and `AdsPolicy` with the numbers of when an interstitial ad is due;
/// - [bannerFile] with `AppBannerAd`, a banner for the bottom of a screen,
///   which the template gives the [LayoutRole] as a [ShellStrip], so that
///   the main navigation shows it on every destination in an app with a
///   layout. Elsewhere the code of the app puts it where a banner belongs;
/// - [startFile] with `AdsStart`, which tells `appAds` of the first frame of
///   the app, and which the template puts into [AppEntryRole.appBuilder].
///
/// The provider contributes its implementation of `AdsService` as an
/// [AdsImplementation], created with the app. The role registers nothing in
/// a DI container: the code of an app uses `appAds`, a top-level variable,
/// and no module or template of another role reaches the service of the
/// provider.
///
/// The template also writes the section [readmeHeading] of the README of
/// the app, from its render hook, since the section tells of the guards of
/// the routes, of the entry of the settings screen and of what makes the
/// app ad-free, which depend on the app. In the guide for coding agents of
/// the app, the template writes the note of the role under its
/// description, and a note of the entry of the settings screen in an app
/// with the [SettingsScreenRole]. It lists the steps by hand
/// [storeDeclarationsStep] and [appAdsTxtStep], which every provider needs.
///
/// ## Consent
///
/// `Future<void> initAds()` creates the service with the provider's
/// function and starts `appAds` with it; `bootstrap()` awaits it in its last
/// phase ([AppEntryRole.bootstrapLate]), and it waits for no network. The
/// start reads what the consent framework of the provider kept from an
/// earlier start, and then asks the framework again without waiting for it.
/// `appAds.canRequestAds` tells whether the framework allows ads, which
/// tells nothing of what the user chose, and `appAds.privacyOptionsRequired`
/// whether the app must offer the privacy options, which
/// `appAds.showPrivacyOptions()` opens.
///
/// The app requests no ad, and does not initialize the SDK of the provider,
/// before the consent framework allows ads: `appAds` starts the SDK once a
/// start, once the framework allows ads and the app is not ad-free, and
/// `appAds.showsAds` holds from then on while both hold. The consent form
/// shows once a launch, after the first frame of the app, once the
/// framework answered, while the app is not ad-free, and outside the flows
/// of the guards of the routes, such as an onboarding or a sign-in: over
/// the first screen after them.
///
/// ## Ad-free
///
/// A module or the template of a role that knows when a user sees no ads,
/// such as the [PurchasesRole] with premium access, gives the role an
/// [AdFree] source, a function of a file of its own that returns a
/// `ValueListenable<bool>`, and feeds the role (see
/// [ModuleDescriptor.feeds] and [Role.feeds]). While any source holds,
/// `appAds.adFree` holds: no banner loads or shows, no interstitial ad
/// shows, the next one is dropped, and the consent form does not show,
/// since it would ask for consent to ads that the user does not get. Once no
/// source holds, the form shows over the next screen outside a flow of a
/// guard.
///
/// ## Interstitial ads
///
/// The app shows an interstitial ad only where its code calls
/// `appAds.showInterstitialIfDue()`, at a natural break, never at the start
/// or the end of a use of the app. One is due as `AdsPolicy` says: not in
/// the first minute after the first frame (`AdsPolicy.quietAfterStart`),
/// not within three minutes of the last one (`AdsPolicy.between`), at most
/// at one call of two (`AdsPolicy.callsPerInterstitial`), while the app
/// shows ads and no consent form, and outside the flows of the guards of
/// the routes, before and after the wait for the ad. The first call loads
/// the ad that a later call shows, and each ad that showed loads the next.
/// A call while another is on its way completes with `false`, and no call
/// throws.
///
/// The template knows the guards of the routes through what the
/// [RouterRole] publishes, which the role uses, as the [ReviewRole] does:
/// in an app with guards, a gate that does not allow keeps the user in its
/// flow, and so does a screen of the flow of any guard on top, which the
/// template hears of through a listener of [RouterRole.screenListeners].
/// The listener only notes the screen and has `appAds` look at the consent
/// form again in a microtask, so it changes nothing while the app builds.
///
/// ## The entry of the settings screen
///
/// In an app with the [SettingsScreenRole], the template generates
/// [privacySettingFile] with `PrivacySetting`, an entry that opens the
/// privacy options on a tap, and shows a snack bar when they do not open.
/// Its function `adsPrivacySettingShows()` ([SettingsEntry.showIf]) shows
/// it only while `appAds.privacyOptionsRequired` holds. Its texts are
/// [privacySettingTitle] and [privacySettingFailed], in English and in
/// Ukrainian, which the template gives the [LocalizationRole] only in an app
/// with a settings screen. In an app without one, the README and the note
/// of the role tell the developer to offer a control of the app that calls
/// `appAds.showPrivacyOptions()` while the privacy options are required.
///
/// ## What a provider keeps to
///
/// The contract of `AdsService` is in [serviceFile]. In short:
/// - `consent` reads what the consent framework kept, without the network,
///   and on a first launch allows no ads; `updateConsent` asks the framework
///   and answers as `consent` on a failure;
/// - `showConsentFormIfRequired` shows the form only when the framework
///   requires it, and completes once the user closed it;
/// - `start` starts the SDK of the provider, which `appAds` calls once a
///   start, once the framework allows ads;
/// - `bannerHeight` tells the height of a banner without requesting an ad;
/// - no call requests an ad, nor starts the SDK, while the framework does
///   not allow ads, and no call throws but `showPrivacyOptions`.
///
/// Only a running app shows whether a provider keeps to it.
///
/// ## Rules
///
/// The structural rules of the role read the index of each Dart file of an
/// app, so they see what a file itself imports and calls:
/// - `ads.factory_calls`: no file of a module, and none of the template of
///   another role, calls `createAdsService()`, and of such files only those
///   of the provider's implementation, the files of its class and of its
///   function, import or export [serviceFile];
/// - `ads.start_calls`: only the file of `bootstrap()` calls `initAds()`,
///   and no file of a module or of the template of another role calls
///   `appAds.start()`, which `initAds()` and tests call;
/// - `ads.implementation_factories`: the function of the implementation is
///   in its file and takes no arguments;
/// - `ads.ad_free_functions`: the function of each [AdFree] source is a
///   top-level function in its file that takes no arguments and returns a
///   `ValueListenable<bool>`;
/// - `ads.placements`: no file of a module, and none of the template of
///   another role, calls or tears off `appAds.showInterstitialIfDue()` or
///   creates `AppBannerAd`, but for [LayoutRole.stripFile], which the
///   template of the layout role renders from the data of that role. So no
///   module puts ads into every app that has it: the code of the app
///   decides where ads show.
///
/// They do not see a `part` file of a library that imports
/// [controllerFile], a file that reaches it through an export of another
/// file of the app, or `appAds` under another name.
///
/// ## Tests
///
/// A test creates an `AppAdsController` of its own, with a clock of its
/// own, and starts it with a service of its own, which scripts what a
/// provider answers, and with sources of ad-free of its own. A test tells
/// such a controller of the first frame with `noteFirstFrame()`. It runs
/// `initAds()` again to see what the next launch of the app finds.
///
/// The mocks of the platform side of every provider, with which the tests
/// of the apps run, keep to one convention, so that the tests of the role
/// hold with each:
/// - a first launch finds that the user needs to consent, as in the
///   European Economic Area: no ads, and the privacy options are required;
/// - the consent form shows when it is asked for, the user consents, and
///   ads are allowed. The next launch keeps that;
/// - a banner of any width loads, with that width and a height above zero,
///   and the provider tells that height before the load;
/// - an interstitial ad loads and shows, and the user closes it;
/// - the privacy options open, and the user closes them.
final class AdsRole extends Role<AdsData> {
  const AdsRole._();

  /// The path of the file with `AdsService`, which the provider implements.
  static const serviceFile = 'lib/core/ads/ads_service.dart';

  /// The path of the file with `appAds`, which the code of the app uses.
  static const controllerFile = 'lib/core/ads/app_ads.dart';

  /// The path of the file with `AppBannerAd`, the banner that the code of
  /// the app puts where a banner belongs, and that the main navigation
  /// shows in an app with a layout.
  static const bannerFile = 'lib/core/ads/app_banner_ad.dart';

  /// The path of the file with `AdsStart`, which the template puts around
  /// the content of the app ([AppEntryRole.appBuilder]), so that every
  /// provider of the app entry has `appAds` hear of the first frame.
  static const startFile = 'lib/core/ads/ads_start.dart';

  /// The path of the file with `PrivacySetting`, the entry of the settings
  /// screen, and `adsPrivacySettingShows()`, which only an app with the
  /// [SettingsScreenRole] has. So it is no file of the [interface] of the
  /// role: the provider of the settings screen creates the entry, and no
  /// other code names it.
  static const privacySettingFile = 'lib/core/ads/privacy_setting.dart';

  /// The heading of the section of the README of the app in which the
  /// template tells how the app shows ads. The section of a provider can
  /// refer to it.
  static const readmeHeading = 'Ads';

  /// The banner of the app as a strip of the main navigation, which the
  /// template gives the [LayoutRole]: in an app with a layout, the main
  /// navigation shows it on every destination.
  static const bannerStrip = ShellStrip(
    widget: TypeRef(
      'AppBannerAd',
      import: ImportRef.app('core/ads/app_banner_ad.dart'),
    ),
  );

  /// The step by hand in which the developer of the app declares in both
  /// stores that the app shows ads, and what it collects for them: in Play
  /// Console the declaration of the ads and of the advertising ID, and in
  /// App Store Connect the data of the app that the ads use. Every provider
  /// needs it, so the step is of the role.
  static const storeDeclarationsStep = ManualStep(
    ManualStepId.role(adsRole, 'store_declarations'),
    'Declare the ads of the app in Play Console and App Store Connect',
  );

  /// The step by hand in which the developer of the app publishes the file
  /// `app-ads.txt` of the ad networks of the app on the website of the app,
  /// which ad networks look for before they pay for the ads of an app.
  static const appAdsTxtStep = ManualStep(
    ManualStepId.role(adsRole, 'app_ads_txt'),
    'Publish app-ads.txt on the website of the app',
  );

  /// The title of the entry of the settings screen, a text of the template
  /// of the role in an app with a settings screen.
  static const privacySettingTitle = LocalizedText(
    'privacySettingTitle',
    en: 'Privacy',
    translations: {'uk': 'Конфіденційність'},
  );

  /// What the entry shows when the privacy options did not open.
  static const privacySettingFailed = LocalizedText(
    'privacySettingFailed',
    en: "Couldn't open the privacy choices.",
    translations: {'uk': 'Не вдалося відкрити налаштування конфіденційності.'},
  );

  /// The implementation of `AdsService`, which the template renders from
  /// the provider's [AdsImplementation]; modules do not contribute to it.
  static const implementations = SocketRef<CodeSocket>.role(
    adsRole,
    'implementations',
    CodeSocket(),
  );

  @override
  String get id => 'ads';

  @override
  String get description => 'Ads';

  @override
  RoleCardinality get cardinality => RoleCardinality.atMostOne;

  /// The router, whose guards keep the consent form and the interstitial
  /// ads out of their flows, the settings screen, to which the template
  /// gives the entry that opens the privacy options, and the languages of
  /// the app, in which that entry shows its texts.
  @override
  Set<Role> get uses => {routerRole, settingsScreenRole, localizationRole};

  /// The layout, to which the template gives the banner of the app as a
  /// strip of the main navigation: the files of the role are the same in an
  /// app with a layout and in one without.
  @override
  Set<Role> get feeds => {layoutRole};

  @override
  List<SocketRef> get sockets => const [implementations];

  @override
  RoleInterface get interface => const RoleInterface(
        files: [serviceFile, controllerFile, bannerFile, startFile],
      );

  @override
  RoleTemplate<AdsData> get template => const _AdsTemplate();

  @override
  List<ModuleRule<AdsData>> get moduleRules => const [
        ModuleRule(
          id: _implementationsRuleId,
          description: _implementationsRuleDescription,
          check: _checkImplementations,
        ),
        ModuleRule(
          id: 'ads.ad_free',
          description: 'Each source of ad-free of a module is a function of a '
              'file of the app that the bricks of the module generate, with a '
              'reason of one line.',
          check: _checkAdFree,
        ),
      ];

  @override
  List<StructuralRule<AdsData>> get structuralRules => const [
        StructuralRule(
          id: 'ads.factory_calls',
          description: 'No module calls createAdsService(), and only the files '
              'of the implementation of the provider import the file of '
              'AdsService: the code of the app shows ads through appAds.',
          check: _checkAdsService,
        ),
        StructuralRule(
          id: 'ads.start_calls',
          description: 'Only bootstrap() calls initAds(), and no module calls '
              'appAds.start().',
          check: _checkAdsStart,
        ),
        StructuralRule(
          id: 'ads.implementation_factories',
          description: 'The function of every implementation is in its file '
              'and takes no arguments.',
          check: _checkImplementationFactories,
        ),
        StructuralRule(
          id: 'ads.ad_free_functions',
          description: 'The function of every source of ad-free is a '
              'top-level function in its file that requires no arguments and '
              'returns a ValueListenable<bool>.',
          check: _checkAdFreeFunctions,
        ),
        StructuralRule(
          id: 'ads.placements',
          description: 'No module calls or tears off '
              'appAds.showInterstitialIfDue(), or creates AppBannerAd: the '
              'code of the app decides where ads show, and the main '
              'navigation shows the banner of its strip.',
          check: _checkAdPlacements,
        ),
      ];

  /// The sources of ad-free of the app in [input], the input of a hook of
  /// this role or of its provider, in the order of the data of the role
  /// ([RoleHookInput.data]): those of the modules, in the order the modules
  /// were selected, and then those of the templates of roles.
  List<AdFree> adFreeIn(RoleHookInput<Object> input) => [
        for (final data in dataIn(input))
          if (data.value case final AdFree source) source,
      ];
}

/// What the [AdsRole] takes from the app: the [AdsImplementation] of its
/// provider, and an [AdFree] source from each module or template of a role
/// that knows when a user sees no ads.
@immutable
sealed class AdsData {
  const AdsData();
}

/// The implementation of `AdsService` that the provider of the [AdsRole]
/// contributes, created with the app:
///
/// ```dart
/// adsRole.data(
///   const AdsImplementation(
///     type: TypeRef('NetworkAdsService', import: file),
///     create: FactoryRef('createNetworkAdsService', import: file),
///   ),
/// )
/// ```
///
/// It has no asynchronous form: the service reads what the consent
/// framework kept in `consent`, which the controller of the role awaits
/// within the start of the app.
@immutable
final class AdsImplementation extends AdsData {
  /// An implementation of [type] that [create] returns.
  const AdsImplementation({required this.type, required this.create});

  /// The class of the implementation.
  final TypeRef type;

  /// The function that returns the implementation.
  final FactoryRef create;

  /// The implementation as the service roles take one.
  RoleImplementation get implementation =>
      RoleImplementation(type: type, create: create);

  @override
  String toString() => 'implementation $type';
}

/// The longest reason of an [AdFree] source, which the README of the app
/// lists.
const _maxReason = 100;

/// A source of ad-free: while it holds, the app shows no ads to the user,
/// such as while the user has premium access.
///
/// ```dart
/// adsRole.data(
///   const AdFree(
///     listenable: FunctionRef(
///       'premiumListenable',
///       import: ImportRef.app('core/purchases/app_purchases.dart'),
///     ),
///     reason: 'the user has premium access',
///   ),
/// )
/// ```
///
/// Its owner, a module or the template of a role, feeds the role (see
/// [ModuleDescriptor.feeds] and [Role.feeds]): the data applies only where
/// the role is present, and the owner renders the same files whether it is
/// or not.
@immutable
final class AdFree extends AdsData {
  /// Creates the source whose [listenable] holds while the user sees no ads,
  /// for [reason].
  const AdFree({required this.listenable, required this.reason});

  /// The top-level function of a file of the app, without parameters, that
  /// returns a `ValueListenable<bool>`, which holds while the user sees no
  /// ads: the same listenable at each call. The rule `ads.ad_free_functions`
  /// checks it.
  final FunctionRef listenable;

  /// When the user sees no ads, as one line of at most 100 characters that
  /// follows "No ads show while", such as `the user has premium access`. The
  /// README of the app lists it.
  final String reason;

  /// Describes what is wrong with the source on its own, or returns an
  /// empty list.
  List<String> problems() {
    final what = 'The source of ad-free ${listenable.name}';
    final problems = [...listenable.problems()];
    if (!listenable.import.isAppFile) {
      problems.add(
        '$what is of ${listenable.import.uri}, which is no file of the app.',
      );
    }
    if (reason.trim().isEmpty) {
      problems.add('$what has no reason.');
    } else if (reason != reason.trim() ||
        reason.contains('\n') ||
        reason.contains('\r')) {
      problems.add(
        '$what has a reason that is not one line of text without spaces '
        'around it.',
      );
    }
    if (reason.length > _maxReason) {
      problems.add(
        '$what has a reason of ${reason.length} characters; at most '
        '$_maxReason fit.',
      );
    }
    return problems;
  }

  @override
  String toString() => 'source of ad-free ${listenable.name}';
}

/// The problems of the sources of ad-free of the module of [input]: those
/// of a source on its own, and a function in a file that the bricks of the
/// module, those that apply in the app, do not generate.
///
/// The template of the role checks the sources of the templates of roles.
List<SmfIssue> _checkAdFree(ModuleRuleInput<AdsData> input) {
  final origin = ModuleOrigin(input.module.id);
  final generated = textTemplatesOf(input.contributions);
  return [
    for (final RoleData(:value) in input.data)
      if (value case final AdFree source)
        if (source.problems() case final problems when problems.isNotEmpty)
          for (final problem in problems) SmfIssue(problem, origin: origin)
        else if (!generated.containsKey('lib/${source.listenable.import.uri}'))
          SmfIssue(
            'The function ${source.listenable.name} of a source of ad-free is '
            'in lib/${source.listenable.import.uri}, which the bricks of the '
            'module do not generate.',
            hint: 'Generate the file in a brick of the module, in every app '
                'with the module.',
            origin: origin,
            path: 'lib/${source.listenable.import.uri}',
          ),
  ];
}

/// The problems with the functions of the sources of ad-free of the app in
/// [input]: a function missing from its file of the app, one that needs
/// arguments, since the template calls it without any, and one that does
/// not say that it returns a `ValueListenable<bool>`.
///
/// The module rule `ads.ad_free` and the template of the role report a
/// function outside the app.
List<SmfIssue> _checkAdFreeFunctions(StructuralRuleInput<AdsData> input) => [
      for (final RoleData(:value, :origin) in input.roleInput.data)
        if (value case final AdFree source
            when source.listenable.import.isAppFile)
          for (final issue in RequiredFunction(
            source.listenable.name,
            path: 'lib/${source.listenable.import.uri}',
            returnType: 'ValueListenable<bool>',
          ).checkIn(input.files))
            SmfIssue(
              'The function of the $source: ${issue.message}',
              hint: 'The template of the role calls it without arguments, and '
                  'follows the ValueListenable<bool> that it returns.',
              origin: origin,
              path: issue.path,
            ),
    ];

/// The problems with the service of the provider in [input]; see
/// [_checkServiceReach].
///
/// Code that reached the service would request ads around `appAds`, which
/// is what keeps the app to the consent framework and to the ad-free state.
List<SmfIssue> _checkAdsService(StructuralRuleInput<AdsData> input) =>
    _checkServiceReach(
      input,
      factory: 'createAdsService',
      service: 'AdsService',
      serviceFile: AdsRole.serviceFile,
      controllerFile: AdsRole.controllerFile,
      hint: 'Show ads through appAds of ${AdsRole.controllerFile} and '
          'AppBannerAd of ${AdsRole.bannerFile}.',
    );

/// The problems with the start of `appAds` in [input]; see
/// [_checkControllerStart].
List<SmfIssue> _checkAdsStart(StructuralRuleInput<AdsData> input) =>
    _checkControllerStart(
      input,
      init: 'initAds',
      controller: 'appAds',
      controllerFile: AdsRole.controllerFile,
      hint: 'The role starts the ads in bootstrap(), which reads the consent '
          'that the consent framework kept.',
    );

/// The hint of the problems of [_checkAdPlacements].
const _placementHint = 'The code of the app decides where ads show; the main '
    'navigation shows the banner of its strip.';

/// The problems of the files of modules, and of the templates of other
/// roles, in [input] that put ads into the app themselves: a Dart file that
/// calls `appAds.showInterstitialIfDue()` or tears it off, or that creates
/// `AppBannerAd`, but for [LayoutRole.stripFile], which the template of the
/// layout role renders from the strips that the role gets.
///
/// Only the code of the app knows its natural breaks, and where a banner
/// belongs.
List<SmfIssue> _checkAdPlacements(StructuralRuleInput<AdsData> input) {
  final issues = <SmfIssue>[];
  for (final MapEntry(key: path, value: index) in input.files.entries) {
    final owner = input.owners[path];
    if (path == LayoutRole.stripFile || !_usesController(owner, adsRole)) {
      continue;
    }
    final uses = [
      if (invokesOn(
        index,
        'appAds',
        'showInterstitialIfDue',
        AdsRole.controllerFile,
      ))
        'calls appAds.showInterstitialIfDue()'
      else if (readsOn(
        index,
        'appAds',
        'showInterstitialIfDue',
        AdsRole.controllerFile,
      ))
        // A tear-off, such as the callback of a button, shows an ad when it
        // is called.
        'tears off appAds.showInterstitialIfDue',
      if (usesSymbols(index, {'AppBannerAd'}, AdsRole.bannerFile))
        'creates AppBannerAd',
    ];
    for (final use in uses) {
      issues.add(
        SmfIssue(
          '$path $use, which no module does.',
          hint: _placementHint,
          origin: owner,
          path: path,
        ),
      );
    }
  }
  return issues;
}

/// The texts of the entry of the settings screen, each with the variable
/// of its brick that reads it.
const Map<String, LocalizedText> _adsSettingTexts = {
  'text_title': AdsRole.privacySettingTitle,
  'text_failed': AdsRole.privacySettingFailed,
};

/// The file of `appAds`, as code imports it.
const _adsImport = ImportRef.app('core/ads/app_ads.dart');

/// The file of the entry of the settings screen, as code imports it.
const _adsSettingImport = ImportRef.app('core/ads/privacy_setting.dart');

/// The widget that tells `appAds` of the first frame of the app, around the
/// content of the app.
const _adsStart = Fragment.wrap(
  'AdsStart(child: ',
  ')',
  imports: [ImportRef.app('core/ads/ads_start.dart')],
);

/// The listener of the screen that the template gives the router in an app
/// with guards, so that the app shows no consent form and no interstitial
/// ad in the flow of a guard.
const _adsScreenListener = 'noteScreenForAds';

/// The sources of ad-free of the app of [input], each with the code that
/// calls its function through an import of its file with a prefix of the
/// template's own, `free0` for the first file, and those imports.
({List<String> calls, List<ImportRef> imports}) _adFreeCodeOf(
  RoleHookInput<AdsData> input,
) {
  final files = <String, ImportRef>{};
  final calls = <String>[];
  for (final source in adsRole.adFreeIn(input)) {
    final import = source.listenable.import;
    final prefixed = files.putIfAbsent(
      import.uri,
      () => import.withPrefix('free${files.length}'),
    );
    calls.add('${source.listenable.codeWith(prefixed.prefix)}()');
  }
  return (calls: calls, imports: [...files.values]);
}

/// The section of the role in the README of an app: how the app shows ads
/// and asks for consent, the banner and where it goes, the interstitial ads
/// and when they are due, the privacy options, which [settings] and
/// [guards] change, and what makes the app ad-free, from [adFree]. It holds
/// with every provider and names none.
String _adsReadme({
  required bool guards,
  required bool settings,
  required List<AdFree> adFree,
}) {
  final flows = guards
      ? ', outside the flows of the guards of the routes, such as an '
          'onboarding or a sign-in: over the first screen after them'
      : '';
  final interstitialFlows =
      guards ? ', and never in the flow of a guard of the routes' : '';
  final privacy = settings
      ? 'the entry `PrivacySetting` of the settings screen, in '
          '`${AdsRole.privacySettingFile}`, opens them, and the screen shows '
          'it only then.'
      : 'this app has no settings screen, so show a control of your own, '
          'such as a button on a screen of the account, that calls '
          '`appAds.showPrivacyOptions()` while `appAds.privacyOptionsRequired` '
          'holds.';
  final reasons = [for (final source in adFree) source.reason];
  final sources = adFree.isEmpty
      ? 'Nothing in this app makes a user ad-free, so every user sees ads.'
      : 'No banner, no interstitial ad and no consent form show while '
          '${reasons.join(', or while ')}: `appAds.adFree` holds then.';
  return '''
The app shows ads through `appAds` in `${AdsRole.controllerFile}`, once the consent framework of the provider of the ads allows them: before it does, the app requests no ad and does not initialize the SDK of the provider. At each start the app reads what the framework kept and asks it again, without holding the first frame. When the framework requires consent, as in the European Economic Area, the United Kingdom and Switzerland, the consent form shows once a launch, after the first frame$flows. `appAds.canRequestAds` tells whether the framework allows ads, which tells nothing of what the user chose, and `appAds.showsAds` whether the app shows them.

The banner is `AppBannerAd` of `${AdsRole.bannerFile}`. In an app with a main navigation, the layout shows it on every destination, between the screen and the bar, in `AppShellStrip`. Elsewhere, put `const AppBannerAd()` at the bottom of a screen where a banner belongs, never on a screen without content of the app, such as a sign-in. While a banner loads, it keeps the room of the banner, so that the screen does not move under the finger of the user when the banner comes, and without an ad it takes no room.

Interstitial ads show only where the code of the app calls `appAds.showInterstitialIfDue()`. Call it at a natural break, such as between two levels of a game:

```dart
await saveLevel(level);
await appAds.showInterstitialIfDue();
```

An interstitial ad is due as `AdsPolicy` in that file says: not in the first minute after a launch (`AdsPolicy.quietAfterStart`), not within three minutes of the last one (`AdsPolicy.between`), and at one call of two at most (`AdsPolicy.callsPerInterstitial`)$interstitialFlows. Change the numbers there. Never call it when the app starts or when the user leaves it.

While `appAds.privacyOptionsRequired` holds, the app must let the user change what the consent form asked, through `appAds.showPrivacyOptions()`: $privacy

$sources

Which builds show test ads, and where the IDs of the ads of the app go, the section of the provider of the ads tells.
''';
}

/// What the role adds to its note in an app with a settings screen: the
/// entry that opens the privacy options, which only such an app has.
const String _adsSettingAgentNote = '''
- `PrivacySetting` in `${AdsRole.privacySettingFile}`, an entry of the settings screen, opens the privacy options of the ads, and shows only while `appAds.privacyOptionsRequired` holds.
''';

/// The template of the [AdsRole]: the files of the role, the implementation
/// of the provider and the start of the ads in `bootstrap()`, the banner as
/// a strip of the main navigation, the widget that tells of the first
/// frame, the entry of the settings screen with its texts, the section of
/// the role in the README of the app, its notes for coding agents and its
/// steps by hand.
final class _AdsTemplate extends _ServiceTemplate<AdsData> {
  const _AdsTemplate();

  @override
  Role<AdsData> get role => adsRole;

  @override
  RoleImplementation? implementationOf(AdsData data) => switch (data) {
        AdsImplementation(:final implementation) => implementation,
        AdFree() => null,
      };

  @override
  String get implementationClass => 'AdsImplementation';

  @override
  MasonBundle get bundle => adsRoleBundle;

  @override
  String get file => AdsRole.controllerFile;

  @override
  String get service => 'AdsService';

  @override
  String get factory => 'createAdsService';

  @override
  String get initFunction => 'initAds';

  @override
  String get variable => '_adsService';

  @override
  SocketRef<CodeSocket> get implementations => AdsRole.implementations;

  /// `initAds()` starts the ads once the services of the app are ready, in
  /// the last phase of `bootstrap()`, after the start of what makes the app
  /// ad-free, such as the purchases.
  @override
  SocketRef<CodeSocket> get _bootstrapSocket => AppEntryRole.bootstrapLate;

  /// The note of the role in the guide for coding agents: when the app
  /// shows ads, where the banner goes, where the code of an app shows an
  /// interstitial ad, the privacy options, and which functions of the role
  /// are not for the code of the app.
  @override
  String get agentNote => '''
- `appAds` in `$file` shows ads only once the consent framework of the provider allows them (`appAds.canRequestAds`), and none while `appAds.adFree` holds; `appAds.showsAds` tells whether it shows them. It asks for consent itself, once a launch, after the first frame and outside the flows of the guards of the routes.
- The banner is `AppBannerAd` of `${AdsRole.bannerFile}`. In an app with a main navigation, the layout shows it on every destination, in `AppShellStrip`. Elsewhere, put `const AppBannerAd()` at the bottom of a screen where a banner belongs, never on a screen without content of the app, such as a sign-in.
- `await appAds.showInterstitialIfDue()` at a natural break, such as between two levels of a game, shows an interstitial ad when `AdsPolicy` says that one is due. Never call it when the app starts or the user leaves it.
- While `appAds.privacyOptionsRequired` holds, the app offers a control that calls `appAds.showPrivacyOptions()`.
- A new provider implements `$service` of `${AdsRole.serviceFile}`, and only the files of that implementation import it. The code of the app calls neither `$initFunction()`, `$factory()` nor `appAds.start()`.
''';

  /// The bricks, the banner as a strip of the main navigation, the widget
  /// that tells of the first frame, the entry with its texts, the notes of
  /// the role and its steps by hand. The role registers nothing in a DI
  /// container: the code of an app uses `appAds`, not the service of the
  /// provider.
  @override
  List<Contribution> contribute(ModuleContext context) => [
        BrickContribution(bundle),
        AppEntryRole.agentSections.entry(
          role.description,
          AgentNote.ofRole(agentNote),
        ),
        // The data needs no condition: it applies only with the layout.
        layoutRole.data(AdsRole.bannerStrip),
        const SocketContribution.wrap(AppEntryRole.appBuilder, _adsStart),
        // Only an app with a settings screen gets the entry and its texts.
        BrickContribution(
          adsRoleSettingBundle,
          when: const {settingsScreenRole},
        ),
        settingsScreenRole.data(
          const SettingsEntry(
            widget: TypeRef('PrivacySetting', import: _adsSettingImport),
            showIf: FunctionRef(
              'adsPrivacySettingShows',
              import: _adsSettingImport,
            ),
          ),
        ),
        localizationRole.data(
          TextsData([..._adsSettingTexts.values]),
          when: const {settingsScreenRole},
        ),
        AppEntryRole.agentSections.entry(
          role.description,
          AgentNote.ofRole(_adsSettingAgentNote),
          when: const {settingsScreenRole},
        ),
        AdsRole.storeDeclarationsStep,
        AdsRole.appAdsTxtStep,
      ];

  /// Checks the implementation, and what the module rule `ads.ad_free`
  /// cannot see: the sources of ad-free of the templates of roles, which
  /// that rule does not read. Each problem of a source has the template that
  /// gave it as its origin.
  @override
  List<SmfIssue> validate(RoleHookInput<AdsData> input) => [
        ...super.validate(input),
        for (final RoleData(:value, :origin) in input.data)
          if ((origin, value)
              case (final RoleTemplateOrigin template, final AdFree source))
            for (final problem in source.problems())
              SmfIssue(problem, origin: template),
      ];

  /// The implementation, the listener of the screen in an app with guards
  /// of the routes, the section of the role in the README of the app, and
  /// the variables of the bricks: the code that tells whether the user is
  /// in the flow of a guard, and the code that reads each text of the entry
  /// of the settings screen.
  @override
  RoleOutput render(RoleHookInput<AdsData> input) {
    final guardFlows = _guardFlowsOf(
      input,
      listener: _adsScreenListener,
      purpose: 'shows no consent form and no interstitial ad',
      then: 'scheduleMicrotask(appAds._checkForm);',
    );
    final guards = guardFlows is Fragment;
    return RoleOutput(
      fragments: [
        ...super.render(input).fragments,
        if (guards)
          const SocketContribution.item(
            RouterRole.screenListeners,
            Fragment(_adsScreenListener, imports: [_adsImport]),
          ),
        AppEntryRole.readmeSections.entry(
          AdsRole.readmeHeading,
          _adsReadme(
            guards: guards,
            settings: input.has(settingsScreenRole),
            adFree: adsRole.adFreeIn(input),
          ),
        ),
      ],
      vars: {
        'guard_flows': guardFlows,
        for (final MapEntry(key: variable, value: text)
            in _adsSettingTexts.entries)
          variable: localizationRole.expressionOf(
            input,
            const RoleTemplateOrigin(adsRole),
            text,
          ),
      },
    );
  }

  /// `bootstrap()` always awaits `initAds()`, which starts `appAds`.
  @override
  String bootstrap({required bool hasAsync}) => 'await $initFunction();';

  /// The files of the functions of the sources of ad-free of the app of
  /// [input], which `initAds()` calls, each with a prefix of its own.
  @override
  List<ImportRef> _singleImports(RoleHookInput<AdsData> input) =>
      _adFreeCodeOf(input).imports;

  /// The service of the provider, and `initAds()`, which creates it with the
  /// only implementation in [all] and starts `appAds` with it and with the
  /// sources of ad-free of the app of [input].
  ///
  /// It may run again, so the variable is not final.
  @override
  String _single(List<_Prefixed> all, RoleHookInput<AdsData> input) {
    final (:implementation, :prefix) = all.single;
    final factory = implementation.factory.codeWith(prefix);
    final calls = _adFreeCodeOf(input).calls;
    final start = calls.isEmpty
        ? '  await appAds.start($variable);'
        : '  await appAds.start(\n'
            '    $variable,\n'
            '    adFree: [${calls.join(', ')}],\n'
            '  );';
    return '''
late $service $variable;

/// Creates the service of the provider of the ads and starts [appAds] with
/// it; `bootstrap()` awaits it in its last phase, and nothing else in the
/// app calls it. It waits for no network.
///
/// It may run again, as a test does to see what the next launch of the app
/// finds: it creates the service anew, with what the consent framework
/// kept, and starts [appAds] with it.
Future<void> $initFunction() async {
  $variable = $factory();
$start
}''';
  }
}
