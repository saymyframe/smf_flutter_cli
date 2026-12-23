import 'dart:async';

import '../../core/purchases/app_purchases.dart';
import 'paywall_look.dart';
import 'paywall_state.dart';

/// The look that the app asked for when the first plans of a paywall arrived,
/// and the one that the paywall shows (see [shownLookOf]). They differ for a
/// user of the look `trial` whose plans have no free trial, who sees `cards`
/// and yet does not count as a user of `cards`.
typedef PaywallLooks = ({PaywallLook asked, PaywallLook shown});

/// Tells who listens to [paywallEvents] what the user did. It keeps nothing:
/// without a listener, as in an app without analytics, an event goes nowhere.
final StreamController<({String name, Map<String, Object> parameters})>
_events = StreamController.broadcast();

/// The stream of [_events], which has another object for it at each read.
final Stream<({String name, Map<String, Object> parameters})> _stream =
    _events.stream;

/// What the paywall tells the analytics of the app, wherever it opens, so that
/// its looks can be compared. It is the same broadcast stream at each call.
///
/// - `paywall_shown`, once for each paywall, when its first plans arrive: the
///   `look` that the app asked for, and the `shown_look` that the user sees.
///   A paywall whose user got premium access before the plans does not count:
///   it is about to close.
/// - `paywall_purchased`, when the button of the paywall bought a plan that
///   gave the user premium access: the same two, and the `plan` by how often
///   it renews: `week`, `month`, `two_months`, `three_months`, `six_months`,
///   `year`, `lifetime` or `other`. A restore sends nothing, and neither does
///   a purchase that the store approves later, since the access comes without
///   the paywall then. The paywall closes as soon as the access arrives, which
///   is before the purchase returns, so analytics that give an event the
///   current screen may give this one the screen that comes after the paywall.
///   It belongs to the look, not to the buyer: if the user signs out or changes
///   before the store answers, it is logged for whoever is the user then, though
///   the buyer got the access.
///
/// An app with analytics logs them. In an app without analytics nothing
/// listens, and they go nowhere.
Stream<({String name, Map<String, Object> parameters})> paywallEvents() =>
    _stream;

/// Tells that the user sees the plans of a paywall in one of its [looks].
void tellPaywallShown(PaywallLooks looks) =>
    _events.add((name: 'paywall_shown', parameters: _parametersOf(looks)));

/// Tells that the user bought [plan] on a paywall with [looks].
void tellPaywallPurchased(PaywallLooks looks, Plan plan) => _events.add((
  name: 'paywall_purchased',
  parameters: {..._parametersOf(looks), 'plan': _planOf(plan)},
));

/// The parameters that both events have.
Map<String, Object> _parametersOf(PaywallLooks looks) => {
  'look': looks.asked.name,
  'shown_look': looks.shown.name,
};

/// How an event names [plan]: by its [PlanTerm] in snake_case, such as `year`
/// or `two_months`, `lifetime` for a plan paid once, and `other` for a period
/// that the paywall has no words for.
///
/// It is never the id of the plan, which differs between the stores and may
/// change with the offer, so the events of all of them add up.
String _planOf(Plan plan) => switch (plan.period) {
  null => 'lifetime',
  final period => switch (termOf(period)) {
    PlanTerm.week => 'week',
    PlanTerm.month => 'month',
    PlanTerm.twoMonths => 'two_months',
    PlanTerm.threeMonths => 'three_months',
    PlanTerm.sixMonths => 'six_months',
    PlanTerm.year => 'year',
    null => 'other',
  },
};
