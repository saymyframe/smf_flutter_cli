// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'paywall_widgets.dart';

/// Something that a user with premium access has.
@immutable
final class PaywallBenefit {
  /// Creates the benefit.
  const PaywallBenefit(this.text, {this.alsoFree = false});

  /// What the user has, in the language of the app.
  final String text;

  /// Whether a user without premium access has it too. The table of the
  /// look `compare` says so, and the list of the benefits leaves it out,
  /// since it is no reason to buy a plan.
  final bool alsoFree;
}

/// What a user with premium access has: the rows of the table of the look
/// `compare`, and without what is also free, the benefits of the other
/// looks. Change it to what premium access gives in your app, and with it
/// the text of the first step of the look `trial`, in
/// `paywall_look_trial.dart`, which says what opens today.
List<PaywallBenefit> paywallBenefits(BuildContext context) => [
  PaywallBenefit({{{text_benefit_basics}}}, alsoFree: true),
  PaywallBenefit({{{text_benefit_all}}}),
  PaywallBenefit({{{text_benefit_new}}}),
  PaywallBenefit({{{text_benefit_support}}}),
];

/// What premium access gives, one line below the other, each with a check
/// in the accent of the theme of the app.
class BenefitList extends StatelessWidget {
  /// Creates the list of the benefits that are not also free.
  const BenefitList({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final benefits = [
      for (final benefit in paywallBenefits(context))
        if (!benefit.alsoFree) benefit.text,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, benefit) in benefits.indexed) ...[
          if (index > 0) const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: colors.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              // With a large text size, a long word gets smaller rather
              // than break.
              Expanded(
                child: PaywallWords(benefit, style: theme.textTheme.bodyLarge),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
