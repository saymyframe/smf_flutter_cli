// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/purchases/app_purchases.dart';
import 'paywall_benefits.dart';
import 'paywall_card.dart';
import 'paywall_plans.dart';
import 'paywall_state.dart';
import 'paywall_widgets.dart';

/// The look `cards` of the paywall: the card of premium access, what it
/// gives, and a card for each plan of the current offer.
///
/// It is also what the paywall shows in any look while the plans did not
/// load, since the other looks are about the plans.
class CardsLook extends StatelessWidget {
  /// Creates the look.
  const CardsLook({
    required this.state,
    required this.onSelect,
    required this.onRetry,
    required this.entrance,
    required this.plansIn,
    super.key,
  });

  /// The state of the paywall.
  final PaywallState state;

  /// Selects a plan.
  final void Function(Plan plan) onSelect;

  /// Loads the plans again, after they did not load.
  final VoidCallback onRetry;

  /// Lets the parts of the paywall rise in one after another.
  final Animation<double> entrance;

  /// Lets the plans come in one after another once they are there.
  final Animation<double> plansIn;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Rise(
        animation: entrance,
        order: 0,
        child: PremiumCard(animation: entrance, premium: {{{text_premium}}}),
      ),
      const SizedBox(height: 24),
      Rise(animation: entrance, order: 1, child: const BenefitList()),
      const SizedBox(height: 24),
      Rise(animation: entrance, order: 2, child: PaywallCrossfade(child: _plans)),
    ],
  );

  /// The plans: grey cards while they load, a card for each of them, or
  /// what the paywall says when they did not load, with the button that
  /// loads them again.
  Widget get _plans {
    final plans = state.plans;
    if (plans != null) {
      return PlanCards(
        plans: plans,
        shown: plans,
        state: state,
        onSelect: onSelect,
        plansIn: plansIn,
      );
    }
    if (state.loadFailure != null) return PlansUnavailable(onRetry: onRetry);
    return const PlanSkeletons();
  }
}
