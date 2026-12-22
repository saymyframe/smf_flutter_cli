import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_paywall/src/paywall_module.dart';

/// The heading of the section of the module in the guide for coding agents
/// of the app.
const agentHeading = 'Paywall';

/// The note of the module in the guide for coding agents, in every app with
/// the module: where its screens are and what shows and closes them, how to
/// sell from a button, which files are the views and which the state, which
/// looks the paywall has and what chooses one, what an app with analytics
/// logs of them, where the plans get their words and a failure its text, what
/// the links need in `.env`, whose a purchase made before a sign-in is, and
/// what a widget test minds while a call is on its way.
///
/// What a router does with a guard of the routes is for the router role to
/// tell, and what `appPurchases` does is for the purchases role: each has
/// a section of its own in the guide of every app with the module.
final String agentNote = '''
- The paywall is `PaywallScreen`, the route `paywall.paywall` at `/paywall`, in `lib/features/paywall/`. The screen of the subscription is `SubscriptionScreen`, the route `paywall.subscription` at `/paywall/subscription`, which asks for the condition `PurchasesRole.premium`. The guard `paywall.hasPremium` of `${RouterRole.routeGuards}` stands for it, with `paywallHasPremium()` of `lib/features/paywall/paywall_guards.dart`, which returns `appPurchases.hasPremium`.
- No screen of the paywall closes itself or navigates after a purchase or a restore. The access changes, and the router closes the paywall and shows the route that was asked for. To sell from a button, navigate to a route that needs premium access, such as `context.nav.paywall.subscription().push<void>()`. For a user without the access, the router opens the paywall over the page first. A route of your own needs the access when a module lists `PurchasesRole.premium` in its `conditions`, or when its full name is among the `routes` of `paywall.hasPremium` in `${RouterRole.routeGuards}`.
- Never push `/paywall` for a user with premium access: the flow of the guard is over, so the router shows the screen that the app starts on.
- The views and the state are in different files. The views are `PaywallView` of `lib/features/paywall/paywall_view.dart` and `SubscriptionView` of `lib/features/paywall/subscription_view.dart`, with the widgets of `lib/features/paywall/paywall_widgets.dart`, the cards of the plans in `lib/features/paywall/paywall_plans.dart` and the card of `lib/features/paywall/paywall_card.dart`. They are plain Flutter widgets: a view gets the state and callbacks, and imports nothing that manages state. Its state is a `PaywallState` of `lib/features/paywall/paywall_state.dart`, which stays busy after a purchase or a restore for as long as the user has premium access.
- `PaywallView` is the frame of the paywall, and the part between its close button and its button to buy is one of the looks of `PaywallLook` in `lib/features/paywall/paywall_look.dart`, each in a file of its own: `CardsLook` of `lib/features/paywall/paywall_look_cards.dart`, `CompareLook` of `lib/features/paywall/paywall_look_compare.dart` and `TrialLook` of `lib/features/paywall/paywall_look_trial.dart`. `currentPaywallLook()` returns the look that the app asks for: the parameter `${PaywallModule.lookKey.name}` in an app with remote config, where an unknown value is `cards`, and otherwise the value written there. A paywall reads it when its first plans arrive, and these plans decide the look that shows (`shownLookOf()` of `lib/features/paywall/paywall_state.dart`): `cards` in place of `trial` when no plan has a free trial of a length in `OfferLength` there, as for a user who had the trial already or for a trial of 30 days. `PaywallState.look` keeps it for as long as the paywall is open, and every state names it. Until the plans arrive, `compare` and `trial` show the same grey shapes.
- In an app with analytics, the paywall logs `paywall_shown` once for each paywall, when its first plans arrive while the user has no premium access, and `paywall_purchased` when a purchase on it gave premium access, but not for a restore or for a purchase that the store approves later. Both have the parameters `look`, which the app asked for, and `shown_look`, which the user sees, and the purchase has `plan`, how often the plan renews, such as `year`, `two_months` or `lifetime`, never its id. The paywall closes as soon as the access arrives, so analytics that give an event the current screen may give the purchase the screen that comes after the paywall: tell the looks apart by `look`, not by the screen. They come from `paywallEvents()` of `lib/features/paywall/paywall_events.dart`, which the state of the paywall tells, so never log them a second time. In an app without analytics nobody listens to it.
- The look `trial` never tells of a trial that the selected plan has not, and it promises no reminder, since the app sends none. Keep it so, and add neither a switch that turns the free trial on nor the price of a month to a yearly plan: a review of the stores may refuse them.
- The benefits on the paywall are the list `paywallBenefits()` of `lib/features/paywall/paywall_benefits.dart`, for all looks. They are texts of the module, `benefitBasics`, `benefitAll`, `benefitNew` and `benefitSupport`: change them to what your app has, together with `trialTodayText`, the text of the look `trial` that says what opens today, and mark with `alsoFree` what a user has without premium access too, which only the table of `compare` shows. With localization, that file reads them as `context.l10n.paywallBenefitAll` and so on: change them where the provider of the localization keeps the texts of the app, in each language. Without it, they are English texts in that file, and `trialTodayText` is one in `lib/features/paywall/paywall_look_trial.dart`.
- A plan gets its name, the suffix of its price and the length of its intro offer in `lib/features/paywall/paywall_texts.dart`, from the `period` of the plan and of its `introOffer`. A text has no parameters, so the file has a text for each period that the stores have, and the price is the one that the store gives. A failure gets its text in `failureTextOf()` there, which has a text for every `PurchasesFailureReason`, and `PaywallMessage` shows the `developerHint` of a failure in debug mode only.
- `lib/features/paywall/paywall_links.dart` reads the addresses of the terms of use and of the privacy policy from `${PaywallModule.termsKey.name}` and `${PaywallModule.privacyKey.name}` of `${EnvRole.dotEnvFile}`, and opens a link with `url_launcher`. While a value is empty, the paywall leaves its link out, but for the terms of use on iOS, which lead to the standard license agreement of Apple, and a debug build names the key in a note for the developer.
- In an app with sign-in, a user may buy before signing in. A sign-up keeps the purchase in the new account, while a sign-in to an account that exists already leaves it with the user of the device until a restore.
- While a purchase is on its way, and after one that gave premium access, the button spins, and so does the link of a restore. A widget test that waits with `pumpAndSettle()` returns only once the router closed the paywall, so until then it shows frames with `pump()`.
''';

/// What the note of the module adds in an app whose screens keep their
/// state in cubits: where the state of a screen is, which file gives it the
/// purchases of the app, and how a widget reads the access of the user.
const blocAgentNote = '''
- The state of each screen is a cubit in a file next to it: `PaywallCubit` and `SubscriptionCubit`. The screen provides its cubit and builds its view from the state. A cubit takes the purchases through its constructor, and `PaywallCubit` also a function that tells the look that the app asks for, so a test creates one with an `AppPurchasesController` and a look of its own. `lib/features/paywall/paywall_composition.dart` creates the cubits with `appPurchases`.
- A widget reads the access of the user with `context.watch<PremiumCubit>().state`, an `AppAccess`. The root of the app provides the `PremiumCubit` of `lib/features/paywall/premium_cubit.dart`, which follows `appPurchases`.
''';

/// What the note of the module adds in an app whose screens keep their
/// state in providers: where the state of the paywall is, which provider
/// gives it the purchases of the app, and how a widget reads the access of
/// the user.
const riverpodAgentNote = '''
- The state of the paywall is `paywallProvider` of `lib/features/paywall/paywall_notifier.dart`, with its `Notifier`, which lasts as long as the paywall. It buys through `appPurchasesProvider` of `lib/features/paywall/purchases_provider.dart`, which a test overrides with an `AppPurchasesController` of its own, opens a link with `paywallLinkOpenerProvider` there, and gets the look that the app asks for from `askedPaywallLookProvider` there.
- A widget reads the access of the user with `ref.watch(premiumProvider)`, an `AppAccess`. `premiumProvider` of `lib/features/paywall/purchases_provider.dart` follows `appPurchases`.
''';

/// What the note of the module adds in an app with an onboarding: the step
/// that offers premium access, which only such an app has, how it shows
/// the paywall outside the router and who closes it.
const stepAgentNote = '''
- The onboarding offers premium access on a page of its own, the step `paywall.offer`, while the user has none: `paywallStepShows()` of `lib/features/paywall/paywall_step.dart`. Its button calls `showPaywall()` there, which pushes `PaywallScreen` on the navigator at the root of the app, over the onboarding. It does so because a guard of the routes may keep the router from showing `/paywall` while the onboarding is on. The router does not know that route, so `showPaywall()` closes it itself once the user has premium access. The onboarding goes on once the paywall is closed. The texts of the page are the texts `stepTitle`, `stepText`, `stepAction` and `stepLater` of the module.
''';
