// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/purchases/app_purchases.dart';
import 'paywall_benefits.dart';
import 'paywall_plans.dart';
import 'paywall_state.dart';
import 'paywall_texts.dart';
import 'paywall_widgets.dart';

/// The look `trial` of the paywall: how the free trial of the selected plan
/// goes, step by step, with the card of that plan, and a button that shows
/// the other plans too.
///
/// The paywall shows it only when a plan has a free trial, and selects that
/// plan. Once all plans show, the user may select one without a trial. Then
/// the headline and the steps give way together to what premium access
/// gives, so that the paywall never tells of a trial that the plan has not.
/// The cards stay where they are then, under the finger of the user.
class TrialLook extends StatefulWidget {
  /// Creates the look.
  const TrialLook({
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
  State<TrialLook> createState() => _TrialLookState();
}

class _TrialLookState extends State<TrialLook> {
  /// Whether the user asked for all plans.
  var _asked = false;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final plans = widget.plans;
    final selected = state.selected;
    final trial = selected == null ? null : freeTrialOf(selected);
    // Only among all plans does the user select another plan than the one
    // that the look starts with. So they show then, also when the look is
    // built anew.
    final all = _asked || selected != trialPlanOf(plans);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Rise(
          animation: widget.entrance,
          order: 0,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              // First, so that it stays the same widget whatever follows.
              PaywallCrossfade(
                child: selected != null && trial != null
                    ? _TrialSteps(plan: selected, trial: trial)
                    : const _WithoutTrial(),
              ),
              // The steps of the other plans keep their room, unseen and
              // untold, so that no selection moves the cards below.
              for (final plan in plans)
                if (freeTrialOf(plan) case final other? when plan != selected)
                  Visibility(
                    visible: false,
                    maintainState: true,
                    maintainAnimation: true,
                    maintainSize: true,
                    child: _TrialSteps(plan: plan, trial: other),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Rise(
          animation: widget.entrance,
          order: 1,
          child: PlanCards(
            plans: plans,
            shown: [
              for (final plan in plans)
                if (all || plan == selected) plan,
            ],
            state: state,
            onSelect: widget.onSelect,
            plansIn: widget.plansIn,
          ),
        ),
        if (!all && plans.length > 1) ...[
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () => setState(() => _asked = true),
              child: PaywallWords(
                {{{text_all_plans}}},
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// What the look says over a plan without a free trial: the headline of the
/// look `compare` and what premium access gives.
class _WithoutTrial extends StatelessWidget {
  const _WithoutTrial();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PaywallHeadline({{{text_headline}}}),
      const SizedBox(height: 24),
      const BenefitList(),
    ],
  );
}

/// How the free trial of [plan], as long as [trial], goes: what the user
/// gets today, until when a cancellation costs nothing, and when the plan
/// starts, with its price.
class _TrialSteps extends StatelessWidget {
  const _TrialSteps({required this.plan, required this.trial});

  final Plan plan;
  final OfferLength trial;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PaywallHeadline({{{text_trial_headline}}}),
      const SizedBox(height: 24),
      TrialStep(
        icon: Icons.lock_open_rounded,
        title: {{{text_trial_today}}},
        text: {{{text_trial_today_text}}},
        first: true,
      ),
      TrialStep(
        icon: Icons.event_available_rounded,
        title: {{{text_trial_until}}},
        text: {{{text_trial_until_text}}},
      ),
      TrialStep(
        icon: Icons.workspace_premium_rounded,
        title: afterTrialTextOf(context, trial),
        text: planStartsTextOf(context, plan),
        last: true,
      ),
    ],
  );
}

/// A step of a free trial: a cell with an icon, as those of the card of
/// premium access, with a line down to the cell of the next step, and what
/// happens then. A screen reader reads the title and the text of the step
/// at once.
class TrialStep extends StatelessWidget {
  /// Creates the step.
  const TrialStep({
    required this.icon,
    required this.title,
    required this.text,
    this.first = false,
    this.last = false,
    super.key,
  });

  /// The icon in the cell of the step.
  final IconData icon;

  /// When the step is, such as today.
  final String title;

  /// What happens then.
  final String text;

  /// Whether the step is the first one, whose cell is in the colours of
  /// the card of premium access.
  final bool first;

  /// Whether the step is the last one, which has no line.
  final bool last;

  /// The size of the cell, and the width of the line below its middle.
  static const _cell = 44.0;
  static const _line = 3.0;

  /// By how much the texts of the step grow at most with the text size of
  /// the device: more than twice, and the title stays smaller than the
  /// headline of the look, which grows only by half.
  static const _growth = 2.4;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // The title grows with the text size of the device as much as the text
    // below it, so it stays the larger one.
    final title = PaywallWords(
      this.title,
      style: theme.textTheme.titleMedium,
      maxScaleFactor: _growth,
    );
    return MergeSemantics(
      child: Stack(
        children: [
          // The line is as long as the texts beside it are high.
          if (!last)
            PositionedDirectional(
              start: (_cell - _line) / 2,
              top: _cell,
              bottom: 0,
              width: _line,
              child: ColoredBox(color: colors.secondaryContainer),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ColoredBox(
                color: first ? brandGreen : colors.secondaryContainer,
                child: SizedBox.square(
                  dimension: _cell,
                  child: Icon(
                    icon,
                    size: 22,
                    color: first ? brandAccent : colors.onSecondaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: 2, bottom: last ? 0 : 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title,
                      const SizedBox(height: 2),
                      PaywallWords(
                        text,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        maxScaleFactor: _growth,
                        title: title,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
