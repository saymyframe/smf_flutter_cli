// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/purchases/app_purchases.dart';
import 'paywall_benefits.dart';
import 'paywall_plans.dart';
import 'paywall_state.dart';
import 'paywall_texts.dart';
import 'paywall_widgets.dart';

/// The look `compare` of the paywall: a table of what the app has without
/// premium access and with it, and the plans below it, two of them side by
/// side.
class CompareLook extends StatelessWidget {
  /// Creates the look.
  const CompareLook({
    required this.state,
    required this.plans,
    required this.onSelect,
    required this.entrance,
    required this.plansIn,
    super.key,
  });

  /// The state of the paywall.
  final PaywallState state;

  /// The plans of [state].
  final List<Plan> plans;

  /// Selects a plan.
  final void Function(Plan plan) onSelect;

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
        child: PaywallHeadline({{{text_headline}}}),
      ),
      const SizedBox(height: 20),
      Rise(animation: entrance, order: 1, child: const _Table()),
      const SizedBox(height: 20),
      Rise(
        animation: entrance,
        order: 2,
        child: LayoutBuilder(
          builder: (context, constraints) =>
              PlanTiles.fit(context, plans, constraints.maxWidth)
              ? PlanTiles(
                  plans: plans,
                  state: state,
                  onSelect: onSelect,
                  plansIn: plansIn,
                )
              : PlanCards(
                  plans: plans,
                  shown: plans,
                  state: state,
                  onSelect: onSelect,
                  plansIn: plansIn,
                ),
        ),
      ),
    ],
  );
}

/// What a user has without premium access and with it, a row for each of
/// the benefits. The column of premium access is a strip in the colours of
/// the card of premium access.
///
/// A screen reader reads a row at once: what the user has, and for each
/// column whether it is included.
class _Table extends StatelessWidget {
  const _Table();

  /// The widths of the two columns with the checks. The texts of the rows
  /// take the rest.
  static const _free = 64.0;
  static const _premium = 92.0;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    // The columns are narrow, so their texts grow only by half with the
    // text size of the device.
    maxScaleFactor: 1.5,
    child: Stack(
      children: [
        const PositionedDirectional(
          top: 0,
          bottom: 0,
          end: 0,
          width: _premium,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: brandGreen,
              borderRadius: BorderRadius.all(Radius.circular(20)),
            ),
          ),
        ),
        Column(
          children: [
            const _TableHead(),
            for (final benefit in paywallBenefits(context)) _TableRow(benefit),
            const SizedBox(height: 4),
          ],
        ),
      ],
    ),
  );
}

/// The names of the columns, which each row tells a screen reader.
class _TableHead extends StatelessWidget {
  const _TableHead();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );
    Widget name(String text, {required double width, required Color color}) =>
        SizedBox(
          width: width,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: PaywallWords(
              text,
              textAlign: TextAlign.center,
              style: style?.copyWith(color: color),
            ),
          ),
        );
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            const Spacer(),
            name(
              {{{text_column_free}}},
              width: _Table._free,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            name(
              {{{text_premium}}},
              width: _Table._premium,
              color: brandAccent,
            ),
          ],
        ),
      ),
    );
  }
}

/// A row of the table: a benefit, and for each column whether it has it.
class _TableRow extends StatelessWidget {
  const _TableRow(this.benefit);

  final PaywallBenefit benefit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final free = {{{text_column_free}}};
    final premium = {{{text_premium}}};
    final included = {{{text_included}}};
    final notIncluded = {{{text_not_included}}};
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: colors.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            children: [
              Expanded(
                child: PaywallWords(
                  benefit.text,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
              SizedBox(
                width: _Table._free,
                child: benefit.alsoFree
                    ? Icon(
                        Icons.check_rounded,
                        size: 20,
                        color: colors.onSurface,
                        semanticLabel: '$free: $included',
                      )
                    : Icon(
                        Icons.remove_rounded,
                        size: 20,
                        color: colors.onSurfaceVariant,
                        semanticLabel: '$free: $notIncluded',
                      ),
              ),
              SizedBox(
                width: _Table._premium,
                child: Icon(
                  Icons.check_rounded,
                  size: 22,
                  color: brandAccent,
                  semanticLabel: '$premium: $included',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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

  /// The space between the two tiles.
  static const _gap = 12.0;

  /// Whether the paywall shows [plans] as tiles in a place of [width]: two
  /// plans, on any phone but the narrowest ones, whose text is not large and
  /// whose prices fit their tiles. Any other plans are cards, since a tile
  /// has room for few words.
  static bool fit(BuildContext context, List<Plan> plans, double width) =>
      plans.length == 2 &&
      width >= 320 &&
      hasRoomyText(context) &&
      _pricesFit(context, plans, (width - _gap) / 2 - 2 * PlanButton.inset);

  /// Whether the price of each of [plans] fits [room] on one line in its
  /// full size: a price is the most prominent text of its plan, so none
  /// gets smaller for its tile.
  static bool _pricesFit(BuildContext context, List<Plan> plans, double room) {
    final style = paintedStyleOf(context, planPriceStyleOf(context));
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    final fit = plans.every((plan) {
      painter
        ..text = TextSpan(text: plan.price, style: style)
        ..layout();
      return painter.width <= room;
    });
    painter.dispose();
    return fit;
  }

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
        spacing: _gap,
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
          // It fits its line (see PlanTiles.fit).
          Text(words.price, style: planPriceStyleOf(context)),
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
                color: colors.onSecondaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
