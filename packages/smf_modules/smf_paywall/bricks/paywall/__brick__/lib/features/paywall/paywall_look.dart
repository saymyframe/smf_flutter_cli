/// How the paywall sells premium access. The frame around a look is the
/// same for all of them: the close button, the button that buys, the terms
/// of the store and the links.
enum PaywallLook {
  /// The card of premium access, the benefits, and a card for each plan.
  cards,

  /// A table of what the app has without premium access and with it, and
  /// the plans below it.
  compare,

  /// How the free trial of a plan goes, step by step, with that plan. The
  /// paywall shows [cards] instead when no plan has a free trial that it
  /// can tell the length of, as for a user who had the trial already.
  trial,
}

{{#has_remote_config}}/// The look that the app asks for now, which counts for a paywall when its
/// first plans arrive: the value of the parameter `paywall_look` of remote
/// config, and [PaywallLook.cards] for a value that is no look of this app.{{/has_remote_config}}{{^has_remote_config}}/// The look that the app asks for, which counts for a paywall when its first
/// plans arrive. Change it here to another value of [PaywallLook].{{/has_remote_config}}
PaywallLook currentPaywallLook() => {{{asked_look}}};
