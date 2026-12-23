import 'package:smf_contracts/smf_contracts.dart';
import 'package:smf_paywall/src/paywall_module.dart';

/// The heading of the section of the module in the README of the app.
const readmeHeading = 'Paywall';

/// The names of the keys of the module in `.env`.
final String _terms = PaywallModule.termsKey.name;
final String _privacy = PaywallModule.privacyKey.name;

/// The section of the module in the README of the app, which also has the
/// section of the purchases role: where the plans come from, how the app
/// sells from a button and keeps a screen of its own for premium access,
/// the looks of the paywall and what chooses one, what an app with analytics
/// logs of the looks, what the paywall shows of the rules of the stores, the
/// lengths of intro offers that it names, the values of `.env`, where the
/// benefits are, where the screen of the subscription is reached from, and
/// the step of the onboarding in an app with one.
final String readmeSection = '''
The paywall is at `/paywall`, in `lib/features/paywall/`. It shows the plans of the current offer of the purchases of the app (see the section ${PurchasesRole.readmeHeading}) with the price that the store gives, how often each plan renews and its free trial or lower price at first. A yearly plan that costs less than twelve months of a monthly plan in the same currency is the best value. The button buys the selected plan, and the paywall restores purchases and links to your terms of use and your privacy policy.

The screen of the subscription, at `/paywall/subscription`, is only for a user with premium access. It shows the plan, when it renews or ends, and a button to the page of the store where the user manages or cancels it. A request for it from a user without the access opens the paywall over the page first. In an app with a settings screen, its entry Subscription leads there. In an app without one, open it from a screen of yours with `context.nav.paywall.subscription().push<void>()`, so that the user finds where to cancel.

No screen of the paywall closes itself or navigates after a purchase. The route `/paywall/subscription` asks for premium access, and the guard `paywall.hasPremium` stands for it: once the user has the access, the router closes the paywall and shows the route. To sell from a button of yours, navigate to a route that needs premium access, as above. To keep a screen of your own for users with the access, list `PurchasesRole.premium` in the `conditions` of its route in a module, or add its full name to the `routes` of `paywall.hasPremium` in `${RouterRole.routeGuards}`. Do not navigate to `/paywall` itself for a user with premium access: the router shows the screen that the app starts on then.

The paywall has three looks, the values of `PaywallLook` in `lib/features/paywall/paywall_look.dart`:

- `cards`: the card of premium access, the benefits and a card for each plan. It is the look of a new app.
- `compare`: a table of what the app has without premium access and with it, and the plans below it.
- `trial`: how the free trial of a plan goes, step by step, with that plan and a button that shows the other plans. It selects the first yearly plan with a free trial of a length that the paywall names, or else the first plan with one. When no plan has such a trial, the paywall shows `cards`: for a user who had the trial already, since the stores offer one only once to a user, and for a trial of another length, such as 5 or 30 days. The lengths are listed below.

In an app with remote config, the parameter `${PaywallModule.lookKey.name}` names the look, and a value that is none of the three is `cards`. In an app without it, change the look in `currentPaywallLook()` of that file. The paywall reads the look when its first plans arrive, and keeps it for as long as it is open. So a value that arrives while the plans load still counts, a later one shows the next time, and a paywall whose plans arrive before the app got its first values has the default. The app does not remind the user that a free trial ends, so do not promise it in the texts of `trial`.

In an app with analytics, the paywall logs two events on its own, wherever it opens, so that you can compare the looks. In an app without analytics they go nowhere:

- `paywall_shown`, once for each paywall, when its plans arrive while the user has no premium access. Its parameter `look` is the look that the app asked for, and `shown_look` is the one that the user sees: `cards` for a user of `trial` whose plans have no free trial.
- `paywall_purchased`, when the button of the paywall bought a plan that gave the user premium access. It has the same two parameters, and `plan`: `week`, `month`, `two_months`, `three_months`, `six_months`, `year`, `lifetime` for a plan paid once, or `other` for another period. It is never the id of the product. The event belongs to the look, not to the buyer: if the user signs out or changes before the store answers, it is logged for whoever is the user then, though the buyer got the access.

In an A/B test, `look` is the group of a user, also of one who saw `cards` in its place. Count a user from `paywall_shown` on, so that users who never saw the paywall do not count. `look` is `cards` also for a user whose app got no value of remote config yet, which the event does not tell from a value that you set. Compare purchases by `look` and not by the screen: the paywall closes as soon as the access arrives, so analytics that give an event the current screen may give `paywall_purchased` the screen that comes after the paywall. That event leaves out a restore, and a purchase that the store approves later, such as one that a parent approves: the access comes without the paywall then. So it compares looks, and the provider of purchases counts the sales.

The paywall shows what the App Store and Google Play ask of a screen that sells a plan: the full price of each plan most clearly, the length of a free trial and the price after it right below the button, that the plan renews until the user cancels it in the store, a way to restore purchases, the links to the terms of use and the privacy policy, and a close button that stays in sight. A plan paid once says that it is no subscription. The close button is there only when a page is below the paywall, so push `/paywall` rather than go to it: a paywall that `go()` shows alone has no close button.

A text of the app has no parameters, so the paywall names the periods and the lengths of intro offers that the stores have: a plan that renews every week, every 1, 2, 3 or 6 months, or every year, and an intro offer of 3 days, 1 or 2 weeks, 1, 2, 3 or 6 months, or 1 year. A plan of another period shows the title of its product in the store, and an intro offer of another length is a free trial or an introductory price without its length. `lib/features/paywall/paywall_texts.dart` puts these texts together.

The benefits on the paywall are one list for all looks, `paywallBenefits()` in `lib/features/paywall/paywall_benefits.dart`, and texts of the module: `benefitBasics`, `benefitAll`, `benefitNew` and `benefitSupport`. Change them to what your app has. The first step of `trial` also says what opens with premium access, in the text `trialTodayText`, so change it together with them. A benefit marked `alsoFree`, such as `benefitBasics`, is one that a user has without premium access too: the table of `compare` shows it in both columns, and the other looks leave it out. In an app with localization, they are texts of the app, which that file reads as `context.l10n.paywallBenefitAll` and so on: change them where the provider of the localization keeps the texts of the app, in each language. In an app without it, they are the English texts in that file, and `trialTodayText` is the one in `lib/features/paywall/paywall_look_trial.dart`.

Put the addresses of your terms of use and of your privacy policy into `$_terms` and `$_privacy` in `${EnvRole.dotEnvFile}` (see the section ${EnvRole.readmeHeading}). The App Store asks a paywall to link to both. While a value is empty or is no web address, the paywall leaves its link out, but on iOS the terms of use then lead to the standard license agreement of Apple. A debug build shows a note for you at the bottom of the paywall, which names the keys that are empty and, when the plans did not load, what the provider of purchases says about it, such as that its key is missing.

In an app with an onboarding, the onboarding offers premium access on a page of its own, after the pages that ask for permissions, while the user has none. Its button shows the paywall over the onboarding, and the onboarding goes on once the user closes the paywall or buys a plan. Not now goes on without the paywall. The page shows no price: the prices are on the paywall. Its texts are texts of the module too, and you change them the way you change the benefits.

In an app with sign-in, a user may buy before signing in. A sign-up keeps the purchase in the new account, while a sign-in to an account that exists already leaves the purchase with the user of the device until the user restores it.
''';
