import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/purchases/app_purchases.dart';
import 'paywall_state.dart';
import 'paywall_texts.dart';
import 'paywall_widgets.dart';

/// A card for each plan of [shown], one below the other, which come in one
/// after another once they are there.
class PlanCards extends StatelessWidget {
  /// Creates the cards.
  const PlanCards({
    required this.plans,
    required this.shown,
    required this.state,
    required this.onSelect,
    required this.plansIn,
    super.key,
  });

  /// The plans of the current offer, among which a plan is the best value.
  final List<Plan> plans;

  /// The plans of [plans] that have a card.
  final List<Plan> shown;

  /// The state of the paywall, with the plan that is selected.
  final PaywallState state;

  /// Selects a plan. While a call is on its way, the cards take no tap.
  final void Function(Plan plan) onSelect;

  /// Lets the cards come in.
  final Animation<double> plansIn;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, plan) in shown.indexed) ...[
        if (index > 0) const SizedBox(height: 12),
        Rise(
          // The card of a plan stays its own when others come in above it.
          key: ObjectKey(plan),
          animation: plansIn,
          order: index,
          child: PlanCard(
            words: planWordsOf(context, plan, plans),
            selected: plan == state.selected,
            onTap: state.busy == null ? () => onSelect(plan) : null,
          ),
        ),
      ],
    ],
  );
}

/// The button that selects a plan on the paywall: a box with [child], what
/// the look says of the plan.
///
/// The box of the selected plan has a border and a tint in the accent of the
/// theme of the app, `colorScheme.secondary`, and the others a hairline. A
/// screen reader reads the [words] of the plan as one button of a group of
/// which one is chosen: TalkBack as a radio button that is checked or not,
/// and VoiceOver as a button, of which the chosen one is selected.
class PlanButton extends StatelessWidget {
  /// Creates the button.
  const PlanButton({
    required this.words,
    required this.selected,
    required this.onTap,
    this.child,
    super.key,
  });

  /// What the paywall says of the plan.
  final PlanWords words;

  /// Whether the plan is the selected one.
  final bool selected;

  /// Selects the plan, or `null` while the button takes no tap.
  final VoidCallback? onTap;

  /// What the box shows, or `null` for a box behind something else.
  final Widget? child;

  /// The space between the edge of the box and its content. The border of
  /// the selected plan is wider, and the content stays where it is.
  static const inset = 17.0;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = colors.secondary;
    final radius = BorderRadius.circular(20);
    final border = selected ? 2.0 : 1.0;
    return Semantics(
      container: true,
      button: true,
      inMutuallyExclusiveGroup: true,
      // As the radio buttons of Flutter do: Android takes a plan for one of
      // a group only with a checked state. VoiceOver does not announce that
      // state, so there the chosen plan is selected too.
      checked: selected,
      selected: switch (defaultTargetPlatform) {
        TargetPlatform.iOS || TargetPlatform.macOS => selected,
        _ => null,
      },
      label: words.spoken,
      onTap: onTap,
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: _selectionTimeOf(context),
        curve: Easing.standard,
        decoration: BoxDecoration(
          color: selected
              ? Color.alphaBlend(accent.withValues(alpha: 0.08), colors.surface)
              : colors.surfaceContainerLow,
          borderRadius: radius,
          border: Border.all(
            color: selected ? accent : colors.outlineVariant,
            width: border,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.all(inset - border),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// How long a plan takes to look selected, or no time in an app that asks
/// for less motion.
Duration _selectionTimeOf(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Durations.short4;

/// The card of a plan on the paywall, as wide as the paywall: a radio dot,
/// the name of the plan, its price, the most prominent text of the card,
/// with what follows it, and what its intro offer gives, if it has one.
class PlanCard extends StatelessWidget {
  /// Creates the card.
  const PlanCard({
    required this.words,
    required this.selected,
    required this.onTap,
    super.key,
  });

  /// What the card says of the plan.
  final PlanWords words;

  /// Whether the plan is the selected one.
  final bool selected;

  /// Selects the plan, or `null` while the card takes no tap.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PlanButton(
      words: words,
      selected: selected,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: _RadioDot(
              selected: selected,
              duration: _selectionTimeOf(context),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The badge follows the name, and goes below it where both
                // do not fit one line.
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // No larger than the price, which grows only by half
                    // too.
                    PaywallWords(
                      words.name,
                      style: theme.textTheme.titleMedium,
                      maxScaleFactor: 1.5,
                    ),
                    if (words.badge case final badge?)
                      Pill(badge, strong: true),
                  ],
                ),
                const SizedBox(height: 4),
                // The price grows only by half with the text size of the
                // device, so that it keeps to its line.
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.5,
                  child: _CardPrice(words),
                ),
                if (words.offer case final offer?) ...[
                  const SizedBox(height: 10),
                  Pill(offer),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The price of a plan on its [PlanCard] with what follows it, such as
/// `/ month`: on one line, or where that is too long for the card, below each
/// other, each with its words whole.
class _CardPrice extends StatelessWidget {
  const _CardPrice(this.words);

  final PlanWords words;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final priceStyle = planPriceStyleOf(context);
    final suffixStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final line = TextSpan(
      children: [
        TextSpan(text: words.price, style: priceStyle),
        if (words.suffix case final suffix?)
          TextSpan(
            text: '\u00A0${suffix.replaceAll(' ', '\u00A0')}',
            style: suffixStyle,
          ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(
            style: paintedStyleOf(context, null),
            children: [line],
          ),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout(maxWidth: constraints.maxWidth);
        final fits = !painter.didExceedMaxLines;
        painter.dispose();
        if (fits) return Text.rich(line);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PaywallWords(words.price, style: priceStyle),
            if (words.suffix case final suffix?)
              PaywallWords(suffix, style: suffixStyle),
          ],
        );
      },
    );
  }
}

/// The style of the price of a plan, the most prominent text of its card.
TextStyle? planPriceStyleOf(BuildContext context) =>
    Theme.of(context).textTheme.headlineSmall?.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

/// The dot of a [PlanCard] that tells whether the plan is selected: a ring
/// in the accent of the theme with a dot inside for the selected plan, and
/// a ring of the outline for the others.
class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected, required this.duration});

  final bool selected;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: duration,
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? colors.secondary : Colors.transparent,
        border: Border.all(
          color: selected ? colors.secondary : colors.outline,
          width: 1.5,
        ),
      ),
      child: Center(
        child: AnimatedContainer(
          duration: duration,
          width: selected ? 8 : 0,
          height: selected ? 8 : 0,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.onSecondary,
          ),
        ),
      ),
    );
  }
}

/// What the paywall shows in the place of the plans while they load.
class PlanSkeletons extends StatelessWidget {
  /// Creates the skeletons.
  const PlanSkeletons({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [PlanSkeleton(), SizedBox(height: 12), PlanSkeleton()],
  );
}

/// What the paywall shows in the place of a plan while the plans load: a
/// card of the size of a plan with grey bars, which does not move, so that
/// the paywall settles.
class PlanSkeleton extends StatelessWidget {
  /// Creates the skeleton.
  const PlanSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: colors.outlineVariant, width: 1.5),
              ),
            ),
            const SizedBox(width: 14),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 3),
                SkeletonBar(width: 96, height: 14),
                SizedBox(height: 12),
                SkeletonBar(width: 140, height: 22),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What the paywall shows in the place of the plans when they did not
/// load: that they are not available, and the button that loads them
/// again.
class PlansUnavailable extends StatelessWidget {
  /// Creates the message.
  const PlansUnavailable({required this.onRetry, super.key});

  /// Loads the plans again.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // As wide as the plans would be.
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 32,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                {{{text_plans_unavailable}}},
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: PaywallWords(
                {{{text_try_again}}},
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
