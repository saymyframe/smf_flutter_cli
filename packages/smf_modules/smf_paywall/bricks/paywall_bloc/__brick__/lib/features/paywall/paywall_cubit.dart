import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/purchases/app_purchases.dart';
import 'paywall_events.dart';
import 'paywall_look.dart';
import 'paywall_state.dart';

/// The state of the paywall: it loads the plans of the current offer, buys
/// the selected plan and restores purchases through the purchases of the
/// app, and tells which call is on its way and what the last one ended
/// with.
class PaywallCubit extends Cubit<PaywallState> {
  /// Creates the cubit that buys through [_purchases] and opens a link with
  /// [_openLink], and loads the plans. [_askedLook] tells the look that the
  /// app asks for at the moment, which counts once the first plans arrive.
  PaywallCubit(this._purchases, this._openLink, this._askedLook)
    : super(PaywallState(look: lookBeforePlans(_askedLook()))) {
    _purchases.hasPremium.addListener(_follow);
    unawaited(load());
  }

  final AppPurchasesController _purchases;
  final Future<void> Function(Uri url) _openLink;
  final PaywallLook Function() _askedLook;

  /// The look that the app asked for when the first plans arrived and the
  /// one that the paywall shows, once these plans decided them.
  PaywallLooks? _looks;

  /// Whether a purchase or a restore of this cubit is on its way.
  var _calling = false;

  /// Loads the plans of the current offer, and selects the plan that the
  /// paywall selects first. The first plans that arrive also decide the look
  /// for as long as the paywall is open.
  Future<void> load() async {
    if (state.busy != null) return;
    emit(PaywallState(look: _looks?.shown ?? lookBeforePlans(_askedLook())));
    try {
      final plans = await _purchases.plans();
      if (isClosed) return;
      final look = (_looks ??= _decideLooks(plans)).shown;
      emit(
        PaywallState(
          look: look,
          plans: plans,
          selected: preselectedPlan(plans, look),
        ),
      );
    } on PurchasesFailure catch (failure) {
      if (!isClosed) emit(PaywallState(look: state.look, loadFailure: failure));
    }
  }

  /// Reads the look that the app asks for, now that the first [plans] of the
  /// paywall are there, decides with them which one it shows, and tells
  /// [paywallEvents] both, unless the user has premium access by now: the
  /// paywall is about to close then, though it is open still.
  PaywallLooks _decideLooks(List<Plan> plans) {
    final asked = _askedLook();
    final looks = (asked: asked, shown: shownLookOf(asked, plans));
    if (!_purchases.hasPremium.value) tellPaywallShown(looks);
    return looks;
  }

  /// Selects [plan], unless a call is on its way.
  void select(Plan plan) {
    if (state.busy != null) return;
    emit(state.selecting(plan));
  }

  /// Buys the selected plan.
  ///
  /// Once the user has premium access, the router closes the paywall, so
  /// the state stays busy for as long as the user has it. When the user
  /// cancels, the state is again as it was, and a payment that waits for an
  /// approval tells the user so.
  Future<void> purchase() async {
    final plan = state.selected;
    final looks = _looks;
    if (plan == null || looks == null) return;
    await _run(PaywallAction.purchase, () async {
      final bought = await _purchases.purchase(plan);
      // Also when the paywall is closed by now, as by the router, which
      // hears of the access first.
      if (bought) tellPaywallPurchased(looks, plan);
      return bought;
    });
  }

  /// Restores what the store account of the user bought.
  ///
  /// Once the user has premium access, the router closes the paywall, so
  /// the state stays busy for as long as the user has it. A restore that
  /// finds nothing tells the user so.
  Future<void> restore() => _run(
    PaywallAction.restore,
    () async => await _purchases.restore() is PremiumAccess,
    otherwise: PaywallNotice.nothingToRestore,
  );

  /// Opens [url], a link of the paywall.
  Future<void> openLink(Uri url) => _openLink(url);

  /// Makes [call], the call of [action], unless a call is on its way or the
  /// plans load. [call] returns whether the user has premium access then,
  /// and the state stays busy if so. Otherwise it is idle again, with the
  /// notice [otherwise], if any.
  Future<void> _run(
    PaywallAction action,
    Future<bool> Function() call, {
    PaywallNotice? otherwise,
  }) async {
    if (state.busy != null || state.loading) return;
    _calling = true;
    emit(state.busyWith(action));
    final bool premium;
    try {
      premium = await call();
    } on PurchasesFailure catch (failure) {
      _calling = false;
      // The user may have left the paywall while the call was on its way.
      if (isClosed) return;
      emit(
        failure.reason == PurchasesFailureReason.pending
            ? state.idle(notice: PaywallNotice.pending)
            : state.idle(failure: failure),
      );
      return;
    }
    _calling = false;
    if (isClosed) return;
    if (premium) {
      _follow();
    } else {
      emit(state.idle(notice: otherwise));
    }
  }

  /// Ends the busy state that a call left once the user has no premium
  /// access: the access ended again before the router took the paywall
  /// away, and the paywall is back.
  void _follow() {
    if (_calling || isClosed || state.busy == null) return;
    if (!_purchases.hasPremium.value) emit(state.idle());
  }

  @override
  Future<void> close() {
    _purchases.hasPremium.removeListener(_follow);
    return super.close();
  }
}
