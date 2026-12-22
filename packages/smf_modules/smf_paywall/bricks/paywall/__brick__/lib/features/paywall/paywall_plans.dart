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

/// Two plans side by side, each in a tile as high as the higher one of the
/// two, for the look `compare`, whose table leaves less room for the plans.
class PlanTiles extends StatelessWidget {
  /// Creates the tiles of [plans].
  const PlanTiles({
    required this.plans,
    required this.state,
    required this.onSelect,
    required this.plansIn,
    super.key,
  });

  /// The plans of the current offer.
  final List<Plan> plans;

  /// The state of the paywall, with the plan that is selected.
  final PaywallState state;

  /// Selects a plan. While a call is on its way, the tiles take no tap.
  final void Function(Plan plan) onSelect;

  /// Lets the tiles come in.
  final Animation<double> plansIn;

  /// Whether the paywall shows [plans] as tiles in a place of [width]: two
  /// plans, on any phone but the narrowest ones, whose text is not large.
  /// Any other plans are cards, since a tile has room for few words.
  static bool fit(BuildContext context, List<Plan> plans, double width) =>
      plans.length == 2 && width >= 320 && hasRoomyText(context);

  @override
  Widget build(BuildContext context) => Rise(
    animation: plansIn,
    order: 0,
    // A text that keeps its words whole has no height before its layout, so
    // no widget can ask the two for it. The words give the row its height,
    // and the boxes behind them take it.
    child: Stack(
      children: [
        Positioned.fill(
          child: _beside([
            for (final plan in plans)
              PlanButton(
                words: planWordsOf(context, plan, plans),
                selected: plan == state.selected,
                onTap: state.busy == null ? () => onSelect(plan) : null,
              ),
          ], alignment: CrossAxisAlignment.stretch),
        ),
        // The box of a plan takes the tap and tells the plan to a screen
        // reader.
        IgnorePointer(
          child: ExcludeSemantics(
            child: _beside([
              for (final plan in plans)
                _TileWords(
                  words: planWordsOf(context, plan, plans),
                  selected: plan == state.selected,
                ),
            ], alignment: CrossAxisAlignment.start),
          ),
        ),
      ],
    ),
  );

  Widget _beside(List<Widget> tiles, {required CrossAxisAlignment alignment}) =>
      Row(
        crossAxisAlignment: alignment,
        spacing: 12,
        children: [for (final tile in tiles) Expanded(child: tile)],
      );
}

/// What a tile of [PlanTiles] says of its plan.
class _TileWords extends StatelessWidget {
  const _TileWords({required this.words, required this.selected});

  final PlanWords words;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.all(PlanButton.inset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: PaywallWords(
                  words.name,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 22,
                color: selected ? colors.secondary : colors.outline,
              ),
            ],
          ),
          const SizedBox(height: 8),
          // The price of a store has no space at which it may break in
          // some languages, and gets smaller where it is long.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(words.price, style: planPriceStyleOf(context)),
          ),
          if (words.suffix case final suffix?)
            PaywallWords(
              suffix,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          if (words.badge case final badge?) ...[
            const SizedBox(height: 10),
            Pill(badge, strong: true),
          ],
          if (words.offer case final offer?) ...[
            SizedBox(height: words.badge == null ? 10 : 6),
            PaywallWords(
              offer,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.secondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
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
