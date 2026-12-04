import 'package:flutter/widgets.dart';

/// What the main navigation shows on every destination, between the screen
/// of the destination and the bar, as wide as the main navigation: the
/// widgets that other parts of the app give it, such as a banner, one below
/// the other. Without them it shows nothing and takes no room.
///
/// Each widget that shows something keeps itself above the inset of the
/// device at the bottom that its MediaQuery gives it: the main navigation
/// gives it that inset where nothing below the strip takes it.
class AppShellStrip extends StatelessWidget {
  /// Creates the strip of the main navigation.
  const AppShellStrip({super.key});

  @override
  Widget build(BuildContext context) => {{{strips}}};
}
